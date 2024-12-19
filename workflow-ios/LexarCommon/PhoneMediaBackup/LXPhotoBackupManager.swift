//
//  LXPhotoBackupManager.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/3.
//
import Photos
import Foundation
import SDWebImageWebPCoder

enum PhotoFormat: String {
    case heif = "heif"
    case heic = "heic"
    case jpeg = "jpeg"
    case jpg = "jpg"
    case png = "png"
    case raw = "rawImage"
    case gif = "gif"
    case livePhotos = "livephoto"
}

enum VideoFormat: String {
    case hevc = "hevc"
    case h264 = "h264"
    case mov = "mov"
    case mp4 = "mp4"
}

enum BackupStatus: Equatable {
    case idle
    case checking
    case checkDone // New status to indicate checking is done and system is ready to scan
    case scanning // 仅自动备启用scan
    case pending // 未开自动备份时，只计算文件数量 ，也不扫描文件
    case backuping
    case backupDone
    case backupedWithError
}

// 相册备份线程管理
struct PhotoBackupQueueManager {
//    static let photoScanQueue: DispatchQueue = DispatchQueue(label: "com.lexar.photo_scanQueue", qos: .userInitiated, attributes: .concurrent)
//    DispatchQueue.global(qos: .userInitiated).async
//    static let photobackTransferQueue: DispatchQueue = DispatchQueue(label: "com.lexar.photoback_transferQueue", qos: .userInitiated, attributes: .concurrent)
//    static let photobackTransferQueue: DispatchQueue = DispatchQueue.global(qos: .userInitiated)
    static let photobackTransferQueue: DispatchQueue = DispatchQueue.global(qos: .userInitiated)
}

class LXPhotoBackupManager {

    // Singleton instance
    static let shared = LXPhotoBackupManager()
    
    private let imageManager = PHCachingImageManager()
    private let fileManager = FileManager.default
    
    private var backedUpIdentifiers = Set<String>()
    
    private var unbackedAssets: [MediaItem] = []
    
    // Change the protection level of currentBackupStatus from private to internal/private(set) so it can be read externally
    private var _currentBackupStatus: BackupStatus = .idle
    private var _isCancelled: Bool = false // 新增的取消标识
    
    let photobackupTransferQueue: DispatchQueue = DispatchQueue(label: "com.lexar.photobackupTransferQueue", qos: .userInitiated, attributes: .concurrent)
    
    var isCancelled: Bool {
         get {
             return PhotoBackupQueueManager.photobackTransferQueue.sync {
                 return _isCancelled
             }
         }
         set {
             PhotoBackupQueueManager.photobackTransferQueue.async(flags: .barrier) {
                 self._isCancelled = newValue
             }
         }
     }
    
    // 使用DispatchQueue.global来保护 currentBackupStatus 的读写操作
    var currentBackupStatus: BackupStatus {
        get {
            return PhotoBackupQueueManager.photobackTransferQueue.sync {
                return _currentBackupStatus
            }
        }
        set {
            PhotoBackupQueueManager.photobackTransferQueue.async(flags: .barrier) {
                self._currentBackupStatus = newValue
            }
        }
    }
    
    private var activeInputStreams: [InputStream] = []
    private var activeOutputStreams: [OutputStream] = []
    private let streamAccessQueue = DispatchQueue(label: "com.backup.streamAccessQueue")
            
    private init() {}
        
    func createOrRetrieveBackupFolderInSSD(usbURL: URL) -> URL {
        // Generate the backup folder name using LXPhotoBackupManager
        let rootBackupFolderName = LXPhotoBackupManager.shared.generateBackupFolderName()
        
        // Append the generated backup folder name to the USB URL
        let backupFolderURL = usbURL.appendingPathComponent(rootBackupFolderName)
        
        // Make sure the security-scoped resource is properly accessed
        if usbURL.startAccessingSecurityScopedResource() {
            defer {
                usbURL.stopAccessingSecurityScopedResource() // Always stop accessing when done
            }
            
            // Check if the folder exists, if not create it
            if !fileManager.fileExists(atPath: backupFolderURL.path) {
                do {
                    // Attempt to create the folder
                    try fileManager.createDirectory(at: backupFolderURL, withIntermediateDirectories: true, attributes: nil)
                    print("[createOrRetrieveBackupFolderInSSD] Backup folder created at \(backupFolderURL)")
                } catch {
                    print("[createOrRetrieveBackupFolderInSSD] Failed to create backup folder: \(error.localizedDescription)")
                    return URL(string: "-")! // Return an invalid URL on failure
                }
            } else {
                print("[createOrRetrieveBackupFolderInSSD] Backup folder already exists at \(backupFolderURL)")
            }
            
            return backupFolderURL
        } else {
            print("Failed to access the security-scoped resource.")
            return URL(string: "-")! // Return an invalid URL on failure
        }
    }
        
    // Create year , month and day subfolders based on a given date
    func createSubfolders(in backupFolderURL: URL, for date: Date?) -> URL? {
        let calendar = Calendar.current
        
        // If the date is available, extract the year, month, and day
        if let date = date {
            let year = calendar.component(.year, from: date)
            let month = calendar.component(.month, from: date)
            let day = calendar.component(.day, from: date)
            
            // Create the year folder (e.g., 2022, 2023, etc.)
            let yearFolderURL = backupFolderURL.appendingPathComponent("\(year)")
            
            // Create the month folder inside the year folder (e.g., 01, 02, etc.)
            let monthFolderURL = yearFolderURL.appendingPathComponent(String(format: "%02d", month))
            
            // Create the day folder inside the month folder (e.g., 2022-01-15, 2023-05-20, etc.)
            let dayFolderName = String(format: "%04d-%02d-%02d", year, month, day)
            let dayFolderURL = monthFolderURL.appendingPathComponent(dayFolderName)
            
            // Check if the day folder already exists, if not, create it
            if !fileManager.fileExists(atPath: dayFolderURL.path) {
                do {
                    // Ensure all intermediate directories are created (year, month, day)
                    try fileManager.createDirectory(at: dayFolderURL, withIntermediateDirectories: true, attributes: nil)
                    // Year, month, and day folder created
                   //  print("Year, month, and day folder created: \(dayFolderURL.path)")
                } catch {
                    print(message: "Failed to create folder: \(error.localizedDescription)")
                    return nil
                }
            } else {
                // Year, month, and day folder already exists
               // print("Year, month, and day folder already exists: \(dayFolderURL.path)")
            }
            
            return dayFolderURL
        } else {
            // Handle unknown dates by creating an "Unknown" folder
            let unknownFolderURL = backupFolderURL.appendingPathComponent("Unknown")
            
            // Check if the "Unknown" folder exists, if not create the folder
            if !fileManager.fileExists(atPath: unknownFolderURL.path) {
                do {
                    try fileManager.createDirectory(at: unknownFolderURL, withIntermediateDirectories: true, attributes: nil)
                    print("Unknown folder created: \(unknownFolderURL.path)")
                } catch {
                    print("Failed to create Unknown folder: \(error.localizedDescription)")
                    return nil
                }
            } else {
                print("Unknown folder already exists: \(unknownFolderURL.path)")
            }
            
            return unknownFolderURL
        }
    }
            
    // generateSubFolderURL for Backup of media to SSD
    func generateSubFolderURL(_ asset: PHAsset, _ ssdUrl: URL) -> URL {
        // Try to generate the subfolder based on the asset's creation date
        var subSSDUrl: URL?
        
        if let creationDate = asset.creationDate {
            subSSDUrl = createSubfolders(in: ssdUrl, for: creationDate)
        } else {
            // Use "Unknown" folder for assets with no creation date
            subSSDUrl = createSubfolders(in: ssdUrl, for: nil)
        }
        
        // Return subSSDUrl if it is not nil, otherwise use ssdUrl directly
        return subSSDUrl ?? ssdUrl
    }
    
    // Helper to get image file extension
    func getImageExtension(asset: PHAsset) -> String {
        return PhotoFormat.jpeg.rawValue // Defaulting to jpeg, you can customize as needed
    }
    
    // Helper to get video file extension
    private func getVideoExtension(asset: PHAsset) -> String {
        return VideoFormat.mov.rawValue // Defaulting to mov, you can customize as needed
    }
    
    // 获取备份文件名
    func safeFileName(asset: PHAsset) -> String {
        return asset.localIdentifier.replacingOccurrences(of: "/", with: "_")
    }
     
    func isSupportAutoBackup()-> Bool{
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
    }
    
    // Helper method to check if the photos backup setup is complete
    func isBackupSetupFinished() -> Bool {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
    }
       
    // Helper methods to estimate file size and copy time
    private func estimateImageSize(_ asset: PHAsset) -> Int64 {
        // Fetch asset resources to get the actual size of the image
        let assetResources = PHAssetResource.assetResources(for: asset)
        guard let imageResource = assetResources.first(where: { $0.type == .photo }) else {
            // Default value if we can't determine the size
            return 500_000 // 500 KB as default
        }

        let fileSize = imageResource.value(forKey: "fileSize") as? Int64 ?? 500_000 // Fallback to default 500 KB if unknown
        return fileSize
    }

    private func estimateVideoSize(_ asset: PHAsset) -> Int64 {
        // Fetch asset resources to get the actual size of the video
        let assetResources = PHAssetResource.assetResources(for: asset)
        guard let videoResource = assetResources.first(where: { $0.type == .video }) else {
            // Default value if we can't determine the size
            return 50_000_000 // 50 MB as default
        }

        let fileSize = videoResource.value(forKey: "fileSize") as? Int64 ?? 50_000_000 // Fallback to default 50 MB if unknown
        return fileSize
    }
    
    private func estimateLivePhotoSize(_ asset: PHAsset) -> Int64 {
        // Fetch asset resources to get the actual size of the live photo
        let assetResources = PHAssetResource.assetResources(for: asset)
        
        // Get the photo resource (image part of the live photo)
        let imageResource = assetResources.first(where: { $0.type == .photo })
        let imageSize = imageResource?.value(forKey: "fileSize") as? Int64 ?? 500_000 // 500 KB as default
        
        // Get the paired video resource (motion part of the live photo)
        let videoResource = assetResources.first(where: { $0.type == .pairedVideo })
        let videoSize = videoResource?.value(forKey: "fileSize") as? Int64 ?? 50_000_000 // 50 MB as default
        
        // Sum both the image and video sizes to get the total live photo size
        return imageSize + videoSize
    }
    
    func estimateAssetSize(_ asset: PHAsset) -> Int64 {
        let fileSize: Int64
        switch asset.mediaType {
        case .image:
            if asset.mediaSubtypes.contains(.photoLive) {
                fileSize = estimateLivePhotoSize(asset) // Handle LivePhoto
            } else {
                fileSize = estimateImageSize(asset) // Handle regular images
            }
        case .video:
            fileSize = estimateVideoSize(asset) // Handle videos
        default:
            fileSize = 0 // Unsupported media types default to 0
        }
        return fileSize
    }

    // Estimate the copy time based on file size and speed of copying (in bytes per second)
    private func estimateCopyTime(_ asset: PHAsset) -> TimeInterval {
        let fileSize: Int64

        if asset.mediaType == .image {
            fileSize = estimateImageSize(asset)
        } else if asset.mediaType == .video {
            fileSize = estimateVideoSize(asset)
        } else {
            return 1.0 // Fallback, 1 second if media type is unknown
        }

        // Assume an average copying speed (customize or calculate based on actual speed)
        let copyingSpeedInBytesPerSecond: Double = 20_000_000 // Example: 20 MB/s copying speed

        // Copy time in seconds
        let copyTime = Double(fileSize) / copyingSpeedInBytesPerSecond
        return copyTime
    }


    // Helper method to clear any unbacked media items before scanning
//    private func clearUnbackedAssets() {
//        unbackedAssets.removeAll()
//    }
//
//    // Method to retrieve saved unbacked assets
//    func getUnbackedAssets() -> [MediaItem] {
//        return unbackedAssets
//    }
    
    // Method to clear unbacked assets asynchronously
    private func clearUnbackedAssets() {
        PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
            self?.unbackedAssets.removeAll()
        }
    }
    
    // Asynchronous method to retrieve saved unbacked assets
    func getUnbackedAssets(completion: @escaping ([MediaItem]) -> Void) {
        PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
            guard let self = self else { return }
            
            // Filter assets to get only unbacked ones
            let unbackedAssets = self.unbackedAssets.filter { !$0.isBackupCompleted }
            print(message: "[getUnbackedAssets]-- \(unbackedAssets.count)")
            completion(unbackedAssets)
        }
    }
    
    // Method to clear cache safely (clearing unbackedAssets)
    func clearCache() {
        PhotoBackupQueueManager.photobackTransferQueue.async(flags: .barrier) {
            self.clearUnbackedAssets()
        }
    }
    
    func generateBackupFolderName() -> String {
        let deviceModel = UIDevice.current.modelName // This will get the phone model, e.g., iPhone15
        let backupFolderName = "Lexar Photos Backup" + "/" + deviceModel
        return backupFolderName
    }
        
    /// 存储 用户选择备份的相册
    func storeUserSelectedPhotosBackupAlbums(_ albums: [Album]) {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
        do {
            let data = try JSONEncoder().encode(albums)
            mmkv.set(data, forKey: Module_FilesManager_keys.k_photos_backup_albums)
        } catch {
            print("Failed to encode albums: \(error)")
        }
    }
    
    /// 读取 用户选择备份的相册
    func retriveUserSelectedPhotosBackupAlbums() -> [Album]? {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
        guard let data = mmkv.data(forKey: Module_FilesManager_keys.k_photos_backup_albums) else {
            return nil
        }
        do {
            let albums = try JSONDecoder().decode([Album].self, from: data)
            return albums
        } catch {
            print("Failed to decode albums: \(error)")
            return nil
        }
    }
    
    
    // MARK: -- 清理操作    
    // Helper method to cancel file operations
    private func cancelFileOperations() {
        streamAccessQueue.async {
            self.activeInputStreams.forEach { inputStream in
                inputStream.close()
            }
            self.activeInputStreams.removeAll()
            print("[cancelBackup] All InputStreams closed and cleaned up")
            
            self.activeOutputStreams.forEach { outputStream in
                outputStream.close()
            }
            self.activeOutputStreams.removeAll()
            print("[cancelBackup] All OutputStreams closed and cleaned up")
        }
    }
    
    // 取消备份并退出
    func cancel() {
        print("[LXPhotoBackupManager] Backup task canceled and resources cleared.")
        
        self.isCancelled = true // 设置取消标识
        
        // Call the method to leave and clear all dispatch groups
        cancelFileOperations()
        
        clearCache()
        
        // 延迟1到2秒后重置 `isCancelled` TODO:Comic
        PhotoBackupQueueManager.photobackTransferQueue.asyncAfter(deadline: .now() + 2.0) {
            self.isCancelled = false // 重置取消标识
            self.currentBackupStatus = .idle
            print("[LXPhotoBackupManager] isCancelled flag reset after delay.")
        }
    }

    
    // 全局重置方法，清空状态和所有相关属性
    func reset() {
        // TODO:Comic 这里如果快速进退可能会出现问题
        self.isCancelled = false
        self.currentBackupStatus = .idle
        print("[reset] Backup status has been reset to idle.")
    }
    
}


extension LXPhotoBackupManager {
//    func isMediaFile(_ fileURL: URL) -> Bool {
//        return isFileSupported(fileName: fileURL.lastPathComponent)
//    }
        
    // Modify the function to accept mediaType as a parameter
    func groupMediaByDay(_ mediaItems: [MediaItem], mediaType: FilterRuleType) -> [MediaSection] {
        return groupMediaByViewType(mediaItems, viewType: .filter_view_day, mediaType: mediaType)
    }

    func groupMediaByViewType(_ mediaItems: [MediaItem], viewType: FilterRuleType, mediaType: FilterRuleType) -> [MediaSection] {
        let titleFormatter = DateFormatter() // For generating the group title key
        let displayFormatter = DateFormatter() // For generating the display title
        
        // Set date formats based on the view type
        switch viewType {
        case .filter_view_day:
            titleFormatter.dateFormat = "yyyy-MM-dd" // Group by day
            displayFormatter.dateFormat = "E, MMM d, yyyy" // Display format for day
        case .filter_view_month:
            titleFormatter.dateFormat = "yyyy-MM" // Group by month
            displayFormatter.dateFormat = "MMMM yyyy" // Display format for month
        case .filter_view_year:
            titleFormatter.dateFormat = "yyyy" // Group by year
            displayFormatter.dateFormat = "yyyy" // Display format for year
        default:
            titleFormatter.dateFormat = "yyyy-MM-dd" // Default grouping by day
            displayFormatter.dateFormat = "E, MMM d, yyyy" // Default display format
        }
        
        // Step 1: Filter mediaItems by mediaType
        let filteredItems = mediaItems.filter { item in
            switch mediaType {
            case .filter_type_photo:
                if let asset = item.asset {
                    return asset.mediaType == .image // Using asset mediaType to determine if it's a photo
                } else {
                    return item.mediaItemType == .MediaItem_image || item.mediaItemType == .MediaItem_livephoto // Using mediaItemType when asset is nil
                }
            case .filter_type_video:
                if let asset = item.asset {
                    return asset.mediaType == .video // Using asset mediaType to determine if it's a video
                } else {
                    return item.mediaItemType == .MediaItem_video // Using mediaItemType when asset is nil
                }
            default:
                return true // .filter_type_all includes all media items
            }
        }
        
        // Step 2: Sort filtered items in descending order of creationDate
        let sortedMediaItems = filteredItems.sorted { $0.creationDate > $1.creationDate }
        
        // Step 3: Group sorted items by the formatted date key (day, month, or year)
        var groupedItems = [String: [MediaItem]]()
        for item in sortedMediaItems {
            let titleDate = titleFormatter.string(from: item.creationDate)
            groupedItems[titleDate, default: []].append(item)
        }
        
        // Step 4: Create MediaSection and assign displayTitle based on the group key
        var sections: [MediaSection] = groupedItems.map { (key, value) in
            let displayTitle = displayFormatter.string(from: value.first?.creationDate ?? Date())
            return MediaSection(title: key, displayTitle: displayTitle, items: value)
        }
        
        // Step 5: Sort sections by title (converted to Date) in descending order
        sections.sort {
            if let date1 = titleFormatter.date(from: $0.title), let date2 = titleFormatter.date(from: $1.title) {
                return date1 > date2
            }
            return false
        }
        
        return sections
    }
    
    // TODO:Comic 先放到这里，后面看要不要支持
    private func isGIF(asset: PHAsset, completion: @escaping (Bool) -> Void) {
        let options = PHImageRequestOptions()
        options.isSynchronous = false
        
        PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { (imageData, dataUTI, orientation, info) in
            if let uti = dataUTI {
                // 使用 UTType 检查是否为 GIF
                if let type = UTType(uti) {
                    completion(type == UTType.gif)
                } else {
                    completion(false)
                }
            } else {
                completion(false)
            }
        }
    }
}

extension LXPhotoBackupManager
{
    //MARK:--begin
//    func backupPhotosToSSD_V2(
//        _ mediaItems: [MediaItem],
//        diskPath: URL,
//        inputProgressManager: BackupProgressManager? = nil, // 默认参数为nil
//        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
//        preBackupCompletion: @escaping ([MediaItem]) -> Void,
//        completion: @escaping (Bool, Error?) -> Void
//    ) {
//        PhotoBackupQueueManager.photobackTransferQueue.async {
//            guard !self.isCancelled,
//                  self.currentBackupStatus != .checking,
//                  self.currentBackupStatus != .scanning,
//                  self.currentBackupStatus != .backuping else {
//                completion(false, NSError(domain: "BackupError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Backup is already in progress."]))
//                return
//            }
//            
//            self.currentBackupStatus = .backuping
//            
//           
//            
//            let totalItems = mediaItems.count
//            var overallCompletedItems = 0
//            var failedItems = 0
//            var batchBackupItems: [MediaItem] = [] // Track backed-up items for 50-item batch
//            var backedUpIdentifiers = Set<String>()
//            var preBackupCompletionCalled = false // New flag to ensure callback is called once
//            
//            let dispatchGroup = DispatchGroup()
////            let progressManager = BackupProgressManager(totalAssets: totalItems)
//            // 如果传入的 progressManager 是空的，就创建一个新的
//            let progressManager = inputProgressManager ?? BackupProgressManager(totalAssets: mediaItems.count)
//            
//            for i in 0..<totalItems {
//                let mediaItem = mediaItems[i]
//                let identifier = mediaItem.asset?.localIdentifier ?? ""
//                
//                if backedUpIdentifiers.contains(identifier) {
//                    continue // Skip already backed up items
//                }
//                
//                dispatchGroup.enter()
//                
//                let startTime = Date()
//                var fileSize: Int64 = 0
//                
//                // Switch to handle different media types
//                switch mediaItem.mediaItemType {
//                case .MediaItem_image:
//                    fileSize = self.estimateImageSize(mediaItem.asset!)
//                    self.backupImage_V2(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getRealTimeCopySpeed()
//                        let progress = progressManager.getOverallProgress()
//                        progressHandler(identifier, progress, overallCompletedItems, totalItems - overallCompletedItems, speed, averageSpeed)
//                    }) { success in
//                        self.handleBackupCompletion(
//                            success: success,
//                            identifier: identifier,
//                            mediaItem: mediaItem,
//                            totalItems: totalItems,
//                            progressManager: progressManager,
//                            startTime: startTime,
//                            overallCompletedItems: &overallCompletedItems,
//                            failedItems: &failedItems,
//                            batchBackupItems: &batchBackupItems,
//                            preBackupCompletionCalled: &preBackupCompletionCalled, // Pass the flag
//                            preBackupCompletion: preBackupCompletion,
//                            progressHandler: progressHandler
//                        )
//                        dispatchGroup.leave()
//                    }
//                    
//                case .MediaItem_livephoto:
//                    fileSize = self.estimateLivePhotoSize(mediaItem.asset!)
//                    self.backupLivePhoto_V3(mediaItem, to: diskPath,progressManager: progressManager, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getRealTimeCopySpeed()
//                        let progress = progressManager.getOverallProgress()
//                        progressHandler(identifier, progress, overallCompletedItems, totalItems - overallCompletedItems, speed, averageSpeed)
//                    }) { success in
//                        self.handleBackupCompletion(
//                            success: success,
//                            identifier: identifier,
//                            mediaItem: mediaItem,
//                            totalItems: totalItems,
//                            progressManager: progressManager,
//                            startTime: startTime,
//                            overallCompletedItems: &overallCompletedItems,
//                            failedItems: &failedItems,
//                            batchBackupItems: &batchBackupItems,
//                            preBackupCompletionCalled: &preBackupCompletionCalled, // Pass the flag
//                            preBackupCompletion: preBackupCompletion,
//                            progressHandler: progressHandler
//                        )
//                        dispatchGroup.leave()
//                    }
//                    
//                case .MediaItem_video:
//                    fileSize = self.estimateVideoSize(mediaItem.asset!)
//                    self.backupVideo_V2(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getRealTimeCopySpeed()
//                        let progress = progressManager.getOverallProgress()
//                        progressHandler(identifier, progress, overallCompletedItems, totalItems - overallCompletedItems, speed, averageSpeed)
//                    }) { success in
//                        self.handleBackupCompletion(
//                            success: success,
//                            identifier: identifier,
//                            mediaItem: mediaItem,
//                            totalItems: totalItems,
//                            progressManager: progressManager,
//                            startTime: startTime,
//                            overallCompletedItems: &overallCompletedItems,
//                            failedItems: &failedItems,
//                            batchBackupItems: &batchBackupItems,
//                            preBackupCompletionCalled: &preBackupCompletionCalled, // Pass the flag
//                            preBackupCompletion: preBackupCompletion,
//                            progressHandler: progressHandler
//                        )
//                        dispatchGroup.leave()
//                    }
//                    
//                default:
//                    dispatchGroup.leave() // Unknown media item type
//                }
//            }
//            
//            dispatchGroup.notify(queue: .main) {
//                self.currentBackupStatus = .backupDone
//                print(message: "[CoimcTest][backupPhotosToSSD_V2] -- totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems)")
//                
//                if overallCompletedItems == totalItems {
//                    NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": totalItems])
//                    completion(true, nil)
//                } else if overallCompletedItems == 0 {
//                    let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "No items were backed up."])
//                    NotificationCenter.default.post(name: .backupFailed, object: nil, userInfo: ["error": error])
//                    completion(false, error)
//                } else {
//                    NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": failedItems, "total": totalItems])
//                    completion(true, nil)
//                }
//            }
//        }
//    }

    func backupPhotosToSSD_V2(
        _ mediaItems: [MediaItem],
        diskPath: URL,
        inputProgressManager: BackupProgressManager? = nil,
        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
        preBackupCompletion: @escaping ([MediaItem]) -> Void,
        completion: @escaping (Bool, Error?) -> Void
    ) {
        PhotoBackupQueueManager.photobackTransferQueue.async {
            guard !self.isCancelled,
                  self.currentBackupStatus != .checking,
                  self.currentBackupStatus != .scanning,
                  self.currentBackupStatus != .backuping else {
                completion(false, NSError(domain: "BackupError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Backup is already in progress."]))
                return
            }

            self.currentBackupStatus = .backuping
            
            let dispatchGroup = DispatchGroup()
            
            // 如果传入的 progressManager 是空的，就创建一个新的
            let progressManager = inputProgressManager ?? BackupProgressManager(totalAssets: mediaItems.count)

            self.backupPhotosToSSD_V2_Internal(
                mediaItems,
                diskPath: diskPath,
                progressManager: progressManager,
                dispatchGroup: dispatchGroup,
                progressHandler: { identifier, overallProgress, completedItems, remainingItems, realTimeSpeed, averageSpeed in
                    
                    progressHandler(identifier, overallProgress, completedItems, remainingItems, realTimeSpeed, averageSpeed)
                },
                preBackupCompletion: preBackupCompletion,
                completion: { success, error in
                    // Set status to backupDone once the internal process is complete
//                    self.currentBackupStatus = .backupDone // 设置状态为已完成
                    
                    print(message: "totalAssets: \(progressManager.totalAssets) getCompletedAssets: \(progressManager.getCompletedAssets()) mediaItems :\(mediaItems.count) ")
                    
//                    if success {
//                        if progressManager.totalAssets == progressManager.getCompletedAssets() {
//                            // 所有任务成功完成
//                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": mediaItems.count])
//                        } else {
//                            // 部分任务失败
//                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": mediaItems.count - progressManager.totalAssets, "total": mediaItems.count])
//                        }
//                        completion(true, nil)
//                    } else {
//                        // 发生错误
//                        let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "Backup failed with errors."])
//                        NotificationCenter.default.post(name: .backupFailed, object: nil, userInfo: ["error": error])
//                        completion(false, error)
//                    }
                }
            )
            
            // 等待所有任务完成后调用 notify
            dispatchGroup.notify(queue: .main) {
                self.currentBackupStatus = .backupDone // 设置状态为已完成
                print(message: "[backupPhotosToSSD_V2-backupPhotosToSSD_V2_Internal-dispatchGroup.notify] totalAssets: \(progressManager.totalAssets) getCompletedAssets: \(progressManager.getCompletedAssets()) mediaItems :\(mediaItems.count) ")
                
                if progressManager.totalAssets == progressManager.getCompletedAssets() {
                    // 所有任务成功完成
                    NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": mediaItems.count])
                } else {
                    // 部分任务失败
                    NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": mediaItems.count - progressManager.totalAssets, "total": mediaItems.count])
                }
                completion(true, nil)
            }
        }
    }
    
    func backupPhotosToSSD_V2_Internal(
        _ mediaItems: [MediaItem],
        diskPath: URL,
        progressManager: BackupProgressManager,
        dispatchGroup: DispatchGroup,
        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
        preBackupCompletion: @escaping ([MediaItem]) -> Void,
        completion: @escaping (Bool, Error?) -> Void
    ) {
        var overallCompletedItems = 0
        var failedItems = 0
        var batchBackupItems: [MediaItem] = [] // 用于追踪已经备份的项
        var backedUpIdentifiers = Set<String>()
        var preBackupCompletionCalled = false

        for mediaItem in mediaItems {
            let identifier = mediaItem.asset?.localIdentifier ?? ""

            if backedUpIdentifiers.contains(identifier) {
                continue // 如果已备份，则跳过
            }

            dispatchGroup.enter()

            let startTime = Date()

            // 处理不同类型的媒体项
            switch mediaItem.mediaItemType {
            case .MediaItem_image:
                self.backupImage_V2(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
                    let averageSpeed = progressManager.getRealTimeCopySpeed()
                    let progress = progressManager.getOverallProgress()
                    progressHandler(identifier, progress, overallCompletedItems, mediaItems.count - overallCompletedItems, speed, averageSpeed)
                }) { success in
                    self.handleBackupCompletion(
                        success: success,
                        identifier: identifier,
                        mediaItem: mediaItem,
                        totalItems: mediaItems.count,
                        progressManager: progressManager,
                        startTime: startTime,
                        overallCompletedItems: &overallCompletedItems,
                        failedItems: &failedItems,
                        batchBackupItems: &batchBackupItems,
                        preBackupCompletionCalled: &preBackupCompletionCalled,
                        preBackupCompletion: preBackupCompletion,
                        progressHandler: progressHandler
                    )
                    dispatchGroup.leave()
                }

            case .MediaItem_livephoto:
                self.backupLivePhoto_V3(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
                    let averageSpeed = progressManager.getRealTimeCopySpeed()
                    let progress = progressManager.getOverallProgress()
                    progressHandler(identifier, progress, overallCompletedItems, mediaItems.count - overallCompletedItems, speed, averageSpeed)
                }) { success in
                    self.handleBackupCompletion(
                        success: success,
                        identifier: identifier,
                        mediaItem: mediaItem,
                        totalItems: mediaItems.count,
                        progressManager: progressManager,
                        startTime: startTime,
                        overallCompletedItems: &overallCompletedItems,
                        failedItems: &failedItems,
                        batchBackupItems: &batchBackupItems,
                        preBackupCompletionCalled: &preBackupCompletionCalled,
                        preBackupCompletion: preBackupCompletion,
                        progressHandler: progressHandler
                    )
                    dispatchGroup.leave()
                }

            case .MediaItem_video:
                self.backupVideo_V2(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
                    let averageSpeed = progressManager.getRealTimeCopySpeed()
                    let progress = progressManager.getOverallProgress()
                    progressHandler(identifier, progress, overallCompletedItems, mediaItems.count - overallCompletedItems, speed, averageSpeed)
                }) { success in
                    self.handleBackupCompletion(
                        success: success,
                        identifier: identifier,
                        mediaItem: mediaItem,
                        totalItems: mediaItems.count,
                        progressManager: progressManager,
                        startTime: startTime,
                        overallCompletedItems: &overallCompletedItems,
                        failedItems: &failedItems,
                        batchBackupItems: &batchBackupItems,
                        preBackupCompletionCalled: &preBackupCompletionCalled,
                        preBackupCompletion: preBackupCompletion,
                        progressHandler: progressHandler
                    )
                    dispatchGroup.leave()
                }

            default:
                dispatchGroup.leave() // 不支持的媒体类型
            }
        }

        // TODO:Comic[dispatchGroup]移动
//        dispatchGroup.notify(queue: .main) {
//            if overallCompletedItems == mediaItems.count {
//                completion(true, nil)
//            } else if overallCompletedItems == 0 {
//                let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "No items were backed up."])
//                completion(false, error)
//            } else {
//                completion(true, nil)
//            }
//        }
    }
    
    
    private func handleBackupCompletion(
        success: Bool,
        identifier: String,
        mediaItem: MediaItem,
        totalItems: Int,
        progressManager: BackupProgressManager,
        startTime: Date,
        overallCompletedItems: inout Int,
        failedItems: inout Int,
        batchBackupItems: inout [MediaItem], // Track backed-up items
        preBackupCompletionCalled: inout Bool, // New flag to check if callback was already called
        preBackupCompletion: @escaping ([MediaItem]) -> Void,
        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void
    ) {
        if success {
            let endTime = Date()
            let copyTime = endTime.timeIntervalSince(startTime)
            let fileSize: Int64
            
            switch mediaItem.mediaItemType {
            case .MediaItem_image:
                fileSize = self.estimateImageSize(mediaItem.asset!)
            case .MediaItem_video:
                fileSize = self.estimateVideoSize(mediaItem.asset!)
            case .MediaItem_livephoto:
                fileSize = self.estimateLivePhotoSize(mediaItem.asset!)
            default:
                fileSize = 0
            }
            
            progressManager.assetExportCompleted(fileSize: fileSize, copyDuration: copyTime)
            overallCompletedItems += 1
            
            // Add item to the batch for preBackupCompletion
            batchBackupItems.append(mediaItem)
            
            // Check if the preBackupCompletion should be called (only once after 50 items)
            if !preBackupCompletionCalled && overallCompletedItems >= 50 {
                preBackupCompletionCalled = true
                preBackupCompletion(batchBackupItems) // Trigger the callback
                // Post notification to update SSD list when preBackupCompletion is called
                NotificationCenter.default.post(name: .preBackupCompletionUpdated, object: nil, userInfo: ["batchBackupItems": batchBackupItems])
            }
            
//            let overallProgress = Double(overallCompletedItems) / Double(totalItems)
            let overallProgress = progressManager.getOverallProgress()
            let realTimeSpeed = progressManager.getRealTimeCopySpeed()
            let averageSpeed = progressManager.getRealTimeCopySpeed()
            
            // 并发任务的时候同步一下
            let totalItems = progressManager.totalAssets
            let overallCompletedItems = progressManager.getCompletedAssets()
            
            NotificationCenter.default.post(name: .backupProgressUpdated, object: nil, userInfo: [
                "overallProgress": overallProgress,
                "backedUp": overallCompletedItems,
                "remaining": totalItems - overallCompletedItems,
                "realTimeSpeed": realTimeSpeed,
                "averageSpeed": averageSpeed,
                "identifier": identifier
            ])
            
            progressHandler(identifier, overallProgress, overallCompletedItems, totalItems - overallCompletedItems, realTimeSpeed, averageSpeed)
        } else {
            // Track failed items
            failedItems += 1
        }
    }
    
    // Helper function for streaming resource to disk
    private func writeResourceToDisk(
        resource: PHAssetResource,
        to fileUrl: URL,
        estimatedSize: Int64,
        progressManager: BackupProgressManager, // 新增参数
        progressHandler: @escaping (Double, Double) -> Void,
        completion: @escaping (Bool) -> Void
    ) {
        guard let outputStream = OutputStream(url: fileUrl, append: false) else {
            PhotoBackupQueueManager.photobackTransferQueue.async {
                completion(false)
            }
            return
        }
        outputStream.open()
        self.addActiveStreams(inputStream: nil, outputStream: outputStream)
        
        let bufferSize = 64 * 1024 // 64 KB buffer size
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }
        
        var totalBytesCopied: Int64 = 0
        let startTime = Date()
        
        PHAssetResourceManager.default().requestData(for: resource, options: nil, dataReceivedHandler: { (data) in
            data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
                guard let baseAddress = bytes.baseAddress else { return }
                let bytePointer = baseAddress.assumingMemoryBound(to: UInt8.self)
                let bytesToWrite = bytes.count
                
                var bytesWritten = 0
                while bytesWritten < bytesToWrite {
                    let writeCount = outputStream.write(bytePointer.advanced(by: bytesWritten), maxLength: bytesToWrite - bytesWritten)
                    if writeCount < 0 {
                        print("[writeResourceToDisk] Error writing to output stream, status: \(outputStream.streamStatus), error: \(String(describing: outputStream.streamError))")
                        self.removeActiveStreams(inputStream: nil, outputStream: outputStream)
                        outputStream.close()
                        PhotoBackupQueueManager.photobackTransferQueue.async {
                            completion(false)
                        }
                        return
                    }
                    bytesWritten += writeCount
                    totalBytesCopied += Int64(writeCount)
                    
                    let progress = Double(totalBytesCopied) / Double(estimatedSize)
                    let elapsedTime = Date().timeIntervalSince(startTime)
                    let speed = elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
                
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        progressHandler(progress, speed)
                        // 调用 progressManager 更新复制的字节数
                        progressManager.updateCopiedBytes(bytesWritten: Int64(writeCount))
                    }
                }
            }
        }) { error in
            self.removeActiveStreams(inputStream: nil, outputStream: outputStream)
            outputStream.close()
            if let error = error {
                print("[writeResourceToDisk] Error writing resource: \(error.localizedDescription)")
                
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    completion(false)
                }
                
            } else {
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    completion(true)
                }
            }
        }
    }
    
    
    private func backupLivePhoto_V3(
        _ mediaItem: MediaItem,
        to ssdUrl: URL,
        progressManager: BackupProgressManager, // 新增参数
        progressHandler: @escaping (Double, Double) -> Void,
        completion: @escaping (Bool) -> Void
    ) {
        guard !self.isCancelled else {
            completion(false)
            return
        }
        
        guard let asset = mediaItem.asset else {
            completion(false)
            return
        }
        
        let assetResources = PHAssetResource.assetResources(for: asset)
        
        // 获取图片和视频资源
        guard let imageResource = assetResources.first(where: { $0.type == .photo }),
              let videoResource = assetResources.first(where: { $0.type == .pairedVideo }) else {
            mediaItem.updateBackupStatus(.backupFailed)
            completion(false)
            return
        }
        
        let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
        let imageFileUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension("jpeg")
        let videoFileUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension("mov")
        let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
        
        mediaItem.updateBackupStatus(.waitingForBackup)
        
        // 使用计数器来跟踪任务完成状态
        var completedTasks = 0
        var successImage = false
        var successVideo = false
        
        // 写入图片
        writeResourceToDisk(resource: imageResource, to: imageFileUrl, estimatedSize: estimateImageSize(asset),progressManager: progressManager) { progress, speed in
            PhotoBackupQueueManager.photobackTransferQueue.async {
                progressHandler(progress / 2, speed) // 图片进度贡献 50%
            }
        } completion: { success in
            successImage = success
            completedTasks += 1
            if completedTasks == 2 {
                self.finalizeBackup(successImage: successImage, successVideo: successVideo, mediaItem: mediaItem, imageFileUrl: imageFileUrl, videoFileUrl: videoFileUrl, creationDate: creationDate,progressManager: progressManager, completion: completion)
            }
        }
        
        // 写入视频
        writeResourceToDisk(resource: videoResource, to: videoFileUrl, estimatedSize: estimateVideoSize(asset),progressManager: progressManager) { progress, speed in
            PhotoBackupQueueManager.photobackTransferQueue.async {
                progressHandler(0.5 + progress / 2, speed) // 视频进度贡献 50%
            }
        } completion: { success in
            successVideo = success
            completedTasks += 1
            if completedTasks == 2 {
                self.finalizeBackup(successImage: successImage, successVideo: successVideo, mediaItem: mediaItem, imageFileUrl: imageFileUrl, videoFileUrl: videoFileUrl, creationDate: creationDate, progressManager: progressManager,completion: completion)
            }
        }
    }

    private func finalizeBackup(
        successImage: Bool,
        successVideo: Bool,
        mediaItem: MediaItem,
        imageFileUrl: URL,
        videoFileUrl: URL,
        creationDate: Date,
        progressManager: BackupProgressManager, // 新增参数
        completion: @escaping (Bool) -> Void
    ) {
        if successImage && successVideo {
            mediaItem.imgUrl = imageFileUrl
            mediaItem.videoUrl = videoFileUrl
            mediaItem.updateBackupStatus(.backupCompleted)
            
            do {
                try self.setFileCreationDate(filePath: imageFileUrl.path, creationDate: creationDate)
                try self.setFileCreationDate(filePath: videoFileUrl.path, creationDate: creationDate)
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    completion(true)
                }
            } catch {
                print("[backupLivePhoto_V3] Failed to set creation date: \(error.localizedDescription)")
                completion(true)
            }
        } else {
            mediaItem.updateBackupStatus(.backupFailed)
            completion(false)
        }
    }
    
    
    // Helper function to set file creation date
    private func setFileCreationDate(filePath: String, creationDate: Date) throws {
        var attributes = try self.fileManager.attributesOfItem(atPath: filePath)
        attributes[FileAttributeKey.creationDate] = creationDate
        try self.fileManager.setAttributes(attributes, ofItemAtPath: filePath)
    }
    
    
    private func backupImage_V2(_ mediaItem: MediaItem, 
                                to ssdUrl: URL,
                                progressManager: BackupProgressManager, // 增加的参数
                                progressHandler: @escaping (Double, Double) -> Void,
                                completion: @escaping (Bool) -> Void) {
        // Cancelling判断，不再执行新任务
        guard !self.isCancelled else {
            completion(false)
            return
        }
        
        let asset = mediaItem.asset ?? PHAsset()
        
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isSynchronous = true
        options.isNetworkAccessAllowed = false
        
        let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
        let fileExtension = getImageExtension(asset: asset)
        let imageSaveUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension(fileExtension)
        
        // Use creationDate, fallback to modificationDate, then fallback to current date
        let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
        
        mediaItem.updateBackupStatus(.waitingForBackup) // 更新状态为等待备份
        
        // 检查是否为 WebP 格式
        let isWebP = fileExtension.lowercased() == "webp"
        
        imageManager.requestImageDataAndOrientation(for: asset, options: options) { data, _, _, info in
            guard let imageData = data else {
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                    completion(false)
                }
                return
            }
            
            if let isInCloud = info?[PHImageResultIsInCloudKey] as? Bool, isInCloud {
                print("[backupImage_V2] Photo is in iCloud. Downloading it locally...")
                // You can handle iCloud download here
            }
            
            // 如果是 WebP 格式，使用 SDWebImageWebPCoder 解码
            var dataToWrite = imageData
            //            if isWebP, let webpImage = SDImageWebPCoder.shared.decodedImage(with: imageData, options: nil),
            //               let jpegData = webpImage.jpegData(compressionQuality: 1.0) {
            //                dataToWrite = jpegData
            //            }
            if isWebP{
                print(message: "[backupImage_V2_Webp]--isWebP")
            }
            
            // 打开输入和输出流进行数据写入
            let fileSize = Int64(dataToWrite.count)
            let inputStream = InputStream(data: dataToWrite)
            inputStream.open()
            
            //            let fileSize = Int64(imageData.count)
            //            let inputStream = InputStream(data: imageData)
            //            inputStream.open()
            
            guard let outputStream = OutputStream(url: imageSaveUrl, append: false) else {
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                    completion(false)
                }
                return
            }
            
            outputStream.open()
            self.addActiveStreams(inputStream: inputStream, outputStream: outputStream)
            
            let bufferSize = 64 * 1024 // 64 KB buffer size
            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
            defer { buffer.deallocate() }
            
            var totalBytesCopied: Int64 = 0
            let startTime = Date()
            
            while inputStream.hasBytesAvailable {
                let bytesRead = inputStream.read(buffer, maxLength: bufferSize)
                if bytesRead > 0 {
                    let bytesWritten = outputStream.write(buffer, maxLength: bytesRead)
                    if bytesWritten > 0 {
                        totalBytesCopied += Int64(bytesWritten)
                        let progress = Double(totalBytesCopied) / Double(fileSize)
                        let elapsedTime = Date().timeIntervalSince(startTime)
                        let speedInBytesPerSecond = elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
                        PhotoBackupQueueManager.photobackTransferQueue.async {
                            progressManager.updateCopiedBytes(bytesWritten:Int64(bytesWritten))
                            progressHandler(progress, speedInBytesPerSecond)
                        }
                       
                    } else {
                        print("Error writing image chunk to disk")
                        PhotoBackupQueueManager.photobackTransferQueue.async {
                            mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                            completion(false)
                        }
                        return
                    }
                } else if bytesRead < 0 {
                    print("Error reading image chunk from source")
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                        completion(false)
                    }
                    return
                } else {
                    break
                }
            }
            
            inputStream.close()
            outputStream.close()
            // Removing streams
            self.removeActiveStreams(inputStream: inputStream, outputStream: outputStream)
            
            // Save the image URL back to the MediaItem
            PhotoBackupQueueManager.photobackTransferQueue.async {
                mediaItem.imgUrl = imageSaveUrl
            }
           
            // Set the creation date, falling back to modificationDate or current date if necessary
            do {
                var attributes = try self.fileManager.attributesOfItem(atPath: imageSaveUrl.path)
                attributes[FileAttributeKey.creationDate] = creationDate
                try self.fileManager.setAttributes(attributes, ofItemAtPath: imageSaveUrl.path)
                print("Creation date set to: \(creationDate)")
            } catch {
                print("Failed to set creation date: \(error.localizedDescription)")
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    completion(false)
                }
            }
            
            PhotoBackupQueueManager.photobackTransferQueue.async {
                mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
                completion(true)
            }
            
        }
    }
    
    private func backupVideo_V2(_ mediaItem: MediaItem, 
                                to ssdUrl: URL,
                                progressManager: BackupProgressManager, // 增加的参数
                                progressHandler: @escaping (Double, Double) -> Void,
                                completion: @escaping (Bool) -> Void) {
        guard !self.isCancelled else {
            completion(false)
            return
        }
        
        let asset = mediaItem.asset ?? PHAsset()
        
        let options = PHVideoRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = false
        options.version = .original
        
        
        let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
        let fileSize = estimateVideoSize(asset)
        
        // Use creationDate, fallback to modificationDate, then fallback to current date
        let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
        
        mediaItem.updateBackupStatus(.waitingForBackup) // 更新状态为等待备份
        
        imageManager.requestAVAsset(forVideo: asset, options: options) { (avAsset, _, _) in
            guard let urlAsset = avAsset as? AVURLAsset else {
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                    completion(false)
                }
                return
            }
            
            let videoSaveUrl = subSSDUrl.appendingPathComponent(self.safeFileName(asset: asset)).appendingPathExtension("mov")
            
            guard let inputStream = InputStream(url: urlAsset.url), inputStream.streamStatus == .notOpen else {
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                    completion(false)
                }
                return
            }
            
            inputStream.open()
            
            guard let outputStream = OutputStream(url: videoSaveUrl, append: false) else {
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                    completion(false)
                }
                return
            }
            
            outputStream.open()
            
            self.addActiveStreams(inputStream: inputStream, outputStream: outputStream)
            
            let bufferSize = 64 * 1024 // 64 KB buffer size
            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
            defer { buffer.deallocate() }
            
            var totalBytesCopied: Int64 = 0
            let startTime = Date()
            var lastUpdateTime = Date() // [新增] 上次更新的时间
            var lastBytesCopied: Int64 = 0 // [新增] 上次更新的字节数
            
            while inputStream.hasBytesAvailable {
                let bytesRead = inputStream.read(buffer, maxLength: bufferSize)
                if bytesRead > 0 {
                    let bytesWritten = outputStream.write(buffer, maxLength: bytesRead)
                    if bytesWritten > 0 {
                        totalBytesCopied += Int64(bytesWritten)
                        
                        let progress = Double(totalBytesCopied) / Double(fileSize)
      
//                        let speedInBytesPerSecond = Double(totalBytesCopied) / elapsedTime
                        let currentTime = Date() // [新增] 当前时间
                        let interval = currentTime.timeIntervalSince(lastUpdateTime) // [新增] 距离上次更新的时间间隔
                        
                        let elapsedTime = Date().timeIntervalSince(startTime)
                        let speedInBytesPerSecond = elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
                        PhotoBackupQueueManager.photobackTransferQueue.async {
                            progressManager.updateCopiedBytes(bytesWritten:Int64 (bytesWritten)) // [新增] 增量更新
                            progressHandler(progress, speedInBytesPerSecond)
                        }
                    
                        // TODO:Comic
//                         progressManager.assetExportCompleted(fileSize: Int64(bytesWritten), copyDuration: elapsedTime)

                       
                    } else {
                        print("Error writing video chunk to disk")
                        PhotoBackupQueueManager.photobackTransferQueue.async {
                            mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                            completion(false)
                        }
                        return
                    }
                } else if bytesRead < 0 {
                    print("Error reading video chunk from source")
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                        completion(false)
                    }
                    return
                } else {
                    break
                }
            }
            
            inputStream.close()
            outputStream.close()
            // Removing streams
            self.removeActiveStreams(inputStream: inputStream, outputStream: outputStream)
            
            let elapsedTime = Date().timeIntervalSince(startTime)
            
            // Save video URL back to the MediaItem
            PhotoBackupQueueManager.photobackTransferQueue.async {
                progressManager.assetExportCompleted(fileSize: Int64(totalBytesCopied), copyDuration: elapsedTime)
                mediaItem.videoUrl = videoSaveUrl
            }
           
            // Set the creation date, falling back to modificationDate or current date if necessary
            do {
                var attributes = try self.fileManager.attributesOfItem(atPath: videoSaveUrl.path)
                attributes[FileAttributeKey.creationDate] = creationDate
                try self.fileManager.setAttributes(attributes, ofItemAtPath: videoSaveUrl.path)
                print("Creation date set to: \(creationDate)")
            } catch {
                print("Failed to set creation date: \(error.localizedDescription)")
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    // TODO:Comic 这里要不要设置错误状态
                    completion(false)
                }
               
            }
            PhotoBackupQueueManager.photobackTransferQueue.async {
                mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
                completion(true)
            }
        }
    }
    
    // 检查最近一次备份的磁盘能否访问 TODO:Comic 收归一下到处散落的方法
    func isBackupedSSDAccessible() -> Bool {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        
        // Retrieve the bookmark data for the backup disk URL
        guard let bookmarkData = kv.data(forKey: Module_FilesManager_keys.k_photos_backup_disk_url) else {
            return false
        }
        
        // Check if the external SSD is accessible
        return LXExternalSSDMediaAccess.shared.isSSDAccessible(bookmarkData: bookmarkData)
    }
    
    // MARK:-- 分页处理
//    func backupAlbumsToSSD_V3(
//        selectedAlbumsWithAssets: [Album],
//        usbURL: URL,
//        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
//        preBackupCompletion: @escaping ([MediaItem]) -> Void,
//        completion: @escaping (Bool, Error?) -> Void,
//        sizeCalculationCompletion: @escaping (Int64) -> Void // New callback for size calculation
//    ) {
//        PhotoBackupQueueManager.photobackTransferQueue.async {
//            guard !self.isCancelled,
//                  self.currentBackupStatus != .checking,
//                  self.currentBackupStatus != .scanning,
//                  self.currentBackupStatus != .backuping else {
//                completion(false, NSError(domain: "BackupError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Backup is already in progress."]))
//                return
//            }
//            
//            // Set the backup status at the start of the process
//            self.currentBackupStatus = .backuping
//            
//            let backupFolderURL = self.createOrRetrieveBackupFolderInSSD(usbURL: usbURL)
//            let dispatchGroup = DispatchGroup() // Use for parallel backup management
//            var totalItems = 0 // Track the total number of items across all pages
//            var overallCompletedItems = 0 // Track the overall completion count
//            var failedItems = 0 // Track failed items across pages
//            
//            let progressManager = BackupProgressManager(totalAssets: 0) // Manage speed and progress
//            
//            let mmkv = LexarMMKVManager().MMKV_Module_Files()
//            let rule = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_rules, defaultValue: FilterRuleType.rule_photo_video.rawValue)
//            
//            self.clearUnbackedAssets()
//            
//            // Fetch albums in a paginated manner
//            LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums_V2(
//                albums: selectedAlbumsWithAssets,
//                backupfilterType: FilterRuleType(rawValue: rule) ?? FilterRuleType.rule_photo_video,
//                pageCompletion: { [weak self] mediaItems, isLastPage in
//                    guard let self = self else { return }
//                    
//                    self.unbackedAssets.append(contentsOf: mediaItems)
//                    print(message: "[fetchAlbumsWithSelectedAlbums_V2]--分页：totalItems:\(mediaItems.count)")
//                    
//                    // 取消并退当前任务，此时不再处理新的分页任务
//                    if self.isCancelled {
//                        print(message: "[backupAlbumsToSSD_V3]--[fetchAlbumsWithSelectedAlbums_V2]--cancelling")
//                        completion(false, nil)
//                        return
//                    }
//                    
//                    if !self.isSupportAutoBackup() {
//                        print(message: "[backupAlbumsToSSD_V3] -- Auto backup not enabled.")
//                        
//                        // Set the backup status to pending to reflect the state
//                        self.currentBackupStatus = .pending
//                        
//                        // Notify observers that auto backup is not enabled, with an initial total count of zero
//                        NotificationCenter.default.post(name: .autoBackupNotEnabled, object: nil, userInfo: [
//                            "status": "pending",
//                            "totalItems": totalItems,
//                            "message": "Auto backup is not enabled. Backup process is pending."
//                        ])
//                        
//                        // Complete the function early and inform completion handler
//                        completion(false, nil)
//                        return
//                    }
//                    
//                    dispatchGroup.enter() // Enter dispatch group for the current page
//                    self.backupPhotosToSSD_V3(
//                        mediaItems,
//                        diskPath: backupFolderURL,
//                        progressHandler: { identifier, itemProgress, completedInPage, remainingInPage, realTimeSpeed, averageSpeed in
//                            // Calculate cumulative progress across all pages
//                            print(message: "[fetchAlbumsWithSelectedAlbums_V2-progressHandler]--分页：totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems) realTimeCopySpeed:\(progressManager.getRealTimeCopySpeed())")
//                            
//                            let totalAssets = progressManager.totalAssets
//                            totalItems = totalAssets
//                            // Set overallProgress to zero if totalItems is zero, otherwise calculate normally
//                            //                                let overallProgress = totalAssets == 0 ? 0.0 : Double(overallCompletedItems) / Double(totalAssets)
//                            let overallProgress = progressManager.getOverallProgress()
//                            
//                            // Call the main progressHandler with cumulative stats
//                            progressHandler(
//                                identifier,
//                                overallProgress,
//                                overallCompletedItems,
//                                totalItems - overallCompletedItems,
//                                realTimeSpeed,
//                                averageSpeed
//                            )
//                            
//                        },
//                        preBackupCompletion: preBackupCompletion,
//                        singleItemCompleteHandler: { identifier, completedInBatch, remainingInBatch, realTimeSpeed, averageSpeed in
//                            // Update the global overallCompletedItems
//                            overallCompletedItems += 1
//                            
//                            let totalAssets = progressManager.totalAssets
//                            totalItems = totalAssets
//                            // Set overallProgress to zero if totalItems is zero, otherwise calculate normally
//                            //                                let overallProgress = totalAssets == 0 ? 0.0 : Double(overallCompletedItems) / Double(totalAssets)
//                            let overallProgress = progressManager.getOverallProgress()
//                            
//                            print(message: "[fetchAlbumsWithSelectedAlbums_V2-singleItemCompleteHandler]--分页：overallProgress:\(overallProgress) overallCompletedItems:\(overallCompletedItems) realTimeCopySpeed:\(progressManager.getRealTimeCopySpeed())")
//                            
//                            NotificationCenter.default.post(name: .backupProgressUpdated, object: nil, userInfo: [
//                                "overallProgress": overallProgress,
//                                "backedUp": overallCompletedItems,
//                                "remaining": totalItems - overallCompletedItems,
//                                "realTimeSpeed": realTimeSpeed,
//                                "averageSpeed": averageSpeed,
//                                "identifier": identifier
//                            ])
//                            
//                            // Update the main progressHandler for overall progress
//                            progressHandler(
//                                identifier,
//                                overallProgress,
//                                overallCompletedItems,
//                                totalItems - overallCompletedItems,
//                                realTimeSpeed,
//                                averageSpeed
//                            )
//                        },
//                        completion: { success, error in
//                            if !success {
//                                print(message: "Page backup failed: \(error?.localizedDescription ?? "Unknown error")")
//                                failedItems += 1 // Track the failure
//                            }
//                            // TODO:Comic crash
//                            dispatchGroup.leave() // Leave the dispatch group for this page
//                        }
//                    )
//                },
//                completion: { totalAssets in // Updated parameter to capture total assets
//                    print("[backupAlbumsToSSD_V33] --fetchAlbumsWithSelectedAlbums_V2 -- totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems)")
//                    // Notify only after all pages and backups are completed
//                    dispatchGroup.notify(queue: DispatchQueue.global(qos: .userInitiated)) {
//                        if !self.isSupportAutoBackup() {
//                            // Set the status to pending as auto backup is not enabled
//                            self.currentBackupStatus = .pending
//                            
//                            // Send notification to update the final status and total items
//                            NotificationCenter.default.post(name: .backupProgressUpdated, object: nil, userInfo: [
//                                "overallProgress": 0.0,
//                                "status": "pending",
//                                "overallCompletedItems": 0,
//                                "totalItems": totalItems,
//                                "message": "Auto backup is not enabled. Backup process is pending."
//                            ])
//                            
//                            // Complete with a normal response, without error
//                            completion(false, nil)
//                            return
//                        }
//                        
//                        // If backup process is supported and completed
//                        self.currentBackupStatus = .backupDone
//                        print(message: "[backupAlbumsToSSD_V33] --backupPhotosToSSD_V3 -- totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems)")
//                        
//                        DispatchQueue.main.async {
//                            // Determine the final result based on the overall backup status
//                            if overallCompletedItems == totalItems {
//                                // All items were successfully backed up
//                                NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": totalItems])
//                                completion(true, nil)
//                            } else if overallCompletedItems == 0 {
//                                // No items were backed up
//                                let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "No items were backed up."])
//                                NotificationCenter.default.post(name: .backupFailed, object: nil, userInfo: ["error": error])
//                                completion(false, error)
//                            } else {
//                                // Some items were backed up, but some failed
//                                NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": failedItems, "total": totalItems])
//                                completion(true, nil)
//                            }
//                        }
//                    }
//                },countCompletion: { totalCount in
//                    progressManager.totalAssets = totalCount
//                    print(message: "[backupAlbumsToSSD_V3--countCompletion] Total asset count from countCompletion: \(totalCount) progressManager.totalAssets:\(progressManager.totalAssets)")
//                },
//                sizeCalculationCompletion: { totalSize in
//                    progressManager.updateTotalSize(totalSize)
//                    sizeCalculationCompletion(totalSize)
//                    print(message: "[backupAlbumsToSSD_V3--sizeCalculationCompletion]--Total size of assets: \(totalSize) bytes")
//                }
//            )
//        }
//    }
    
    func backupAlbumsToSSD_V3(
        selectedAlbumsWithAssets: [Album],
        usbURL: URL,
        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
        preBackupCompletion: @escaping ([MediaItem]) -> Void,
        completion: @escaping (Bool, Error?) -> Void,
        sizeCalculationCompletion: @escaping (Int64) -> Void // New callback for size calculation
    ) {
        PhotoBackupQueueManager.photobackTransferQueue.async {
            guard !self.isCancelled,
                  self.currentBackupStatus != .checking,
                  self.currentBackupStatus != .scanning,
                  self.currentBackupStatus != .backuping else {
                completion(false, NSError(domain: "BackupError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Backup is already in progress."]))
                return
            }
            
            // Set the backup status at the start of the process
            self.currentBackupStatus = .backuping
            
            let backupFolderURL = self.createOrRetrieveBackupFolderInSSD(usbURL: usbURL)
            var totalItems = 0 // Track the total number of items
            var overallCompletedItems = 0 // Track the overall completion count
            var failedItems = 0 // Track failed items
            
            let progressManager = BackupProgressManager(totalAssets: 0) // Manage speed and progress
            
            let mmkv = LexarMMKVManager().MMKV_Module_Files()
            let rule = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_rules, defaultValue: FilterRuleType.rule_photo_video.rawValue)
            
            self.clearUnbackedAssets()
            
            // Create the shared dispatchGroup here
            let dispatchGroup = DispatchGroup() // 创建共享的 dispatchGroup
            
            // Fetch albums and backup media
            LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums_V2(
                albums: selectedAlbumsWithAssets,
                backupfilterType: FilterRuleType(rawValue: rule) ?? FilterRuleType.rule_photo_video,
                pageCompletion: { [weak self] mediaItems, isLastPage in
                    guard let self = self else { return }
                    
                    self.unbackedAssets.append(contentsOf: mediaItems)
                    print(message: "[fetchAlbumsWithSelectedAlbums_V2]--totalItems:\(mediaItems.count)")
                    
                    // Cancel the task if needed
                    if self.isCancelled {
                        print(message: "[backupAlbumsToSSD_V3]--[fetchAlbumsWithSelectedAlbums_V2]--cancelling")
                        completion(false, nil)
                        return
                    }
                    
                    if !self.isSupportAutoBackup() {
                        print(message: "[backupAlbumsToSSD_V3] -- Auto backup not enabled.")
                        
                        // Set the backup status to pending to reflect the state
                        self.currentBackupStatus = .pending
                        
                        // Notify observers that auto backup is not enabled, with an initial total count of zero
                        NotificationCenter.default.post(name: .autoBackupNotEnabled, object: nil, userInfo: [
                            "status": "pending",
                            "totalItems": totalItems,
                            "message": "Auto backup is not enabled. Backup process is pending."
                        ])
                        
                        // Complete the function early and inform completion handler
                        completion(false, nil)
                        return
                    }
                    
                    // Directly call backupPhotosToSSD_V2_Internal without dispatchGroup
                    self.backupPhotosToSSD_V2_Internal(
                        mediaItems,
                        diskPath: backupFolderURL,
                        progressManager: progressManager,
                        dispatchGroup: dispatchGroup, // 传入共享的 dispatchGroup
                        progressHandler: { identifier, itemProgress, completedInPage, remainingInPage, realTimeSpeed, averageSpeed in
                            // Cumulative progress calculation across all pages
                  
                            let totalAssets = progressManager.totalAssets
                            totalItems = totalAssets
                            let overallProgress = progressManager.getOverallProgress()
                    
                            // Use getCompletedAssets to fetch the completed items safely
                            let overallCompletedItems = progressManager.getCompletedAssets()
                            
                            print(message: "[backupPhotosToSSD_V2_Internal-progressHandler]--totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems) realTimeCopySpeed:\(progressManager.getRealTimeCopySpeed())")

//                            NotificationCenter.default.post(name: .backupProgressUpdated, object: nil, userInfo: [
//                                "overallProgress": overallProgress,
//                                "backedUp": overallCompletedItems,
//                                "remaining": totalItems - overallCompletedItems,
//                                "realTimeSpeed": realTimeSpeed,
//                                "averageSpeed": averageSpeed,
//                                "identifier": identifier
//                            ])
                            
                            // Call the main progressHandler with cumulative stats
                            progressHandler(
                                identifier,
                                overallProgress,
                                overallCompletedItems,
                                totalItems - overallCompletedItems,
                                realTimeSpeed,
                                averageSpeed
                            )
                        },
                        preBackupCompletion: preBackupCompletion,
                        completion: { success, error in
                            if !success {
                                print(message: "Page backup failed: \(error?.localizedDescription ?? "Unknown error")")
                                failedItems += 1 // Track failure
                            }
                            
                            overallCompletedItems = progressManager.getCompletedAssets()
                            
//                            DispatchQueue.main.async {
//                                if success {
//                                    if  overallCompletedItems == progressManager.totalAssets {
//                                        // 所有任务成功完成
//                                        NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": totalItems])
//                                        completion(true, nil)
//                                    } else {
//                                        // 部分任务失败
////                                        NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": progressManager.totalAssets - overallCompletedItems  , "total": progressManager.totalAssets])
//                                        // TODO：Comic 这里不需要处理，待验证
//                                    }
//                             
//                                } else {
//                                    self.currentBackupStatus = .backupDone
//                                    let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "No items were backed up."])
//                                    NotificationCenter.default.post(name: .backupFailed, object: nil, userInfo: ["error": error])
//                                    completion(false, error)
//                                }
//                            }
                            
                            print(message: "[backupAlbumsToSSD_V3-progressHandler]--totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems)")
                           
                            // Final result based on the overall backup status
//                            DispatchQueue.main.async {
//                                if overallCompletedItems == totalItems {
//                                    self.currentBackupStatus = .backupDone
//                                    NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": totalItems])
//                                    completion(true, nil)
//                                } else if overallCompletedItems == 0 {
//                                    self.currentBackupStatus = .backupDone
//                                    let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "No items were backed up."])
//                                    NotificationCenter.default.post(name: .backupFailed, object: nil, userInfo: ["error": error])
//                                    completion(false, error)
//                                } else {
////                                    NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": failedItems, "total": totalItems])
////                                    completion(true, nil)
//                                }
//                            }
                        }
                    )
                },
                completion: { totalAssets in
                    totalItems = totalAssets.count // Set totalItems after countCompletion
                    print("[backupAlbumsToSSD_V33] --fetchAlbumsWithSelectedAlbums_V2 -- totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems)")
                    
//                    // After backup completes, evaluate final results
//                    if !self.isSupportAutoBackup() {
//                        // If auto backup is not enabled
//                        self.currentBackupStatus = .pending
//                        
//                        // Send notification for the final status
//                        NotificationCenter.default.post(name: .backupProgressUpdated, object: nil, userInfo: [
//                            "overallProgress": 0.0,
//                            "status": "pending",
//                            "overallCompletedItems": 0,
//                            "totalItems": totalItems,
//                            "message": "Auto backup is not enabled. Backup process is pending."
//                        ])
//                        
//                        // Complete the function
//                        completion(false, nil)
//                        return
//                    }
                    
                    // If the backup process is completed
//                    self.currentBackupStatus = .backupDone
//                    print(message: "[backupAlbumsToSSD_V33] --backupPhotosToSSD_V3 -- totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems)")
//                    
//                    DispatchQueue.main.async {
//                        // Final result based on the overall backup status
//                        if overallCompletedItems == totalItems {
//                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": totalItems])
//                            completion(true, nil)
//                        } else if overallCompletedItems == 0 {
//                            let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "No items were backed up."])
//                            NotificationCenter.default.post(name: .backupFailed, object: nil, userInfo: ["error": error])
//                            completion(false, error)
//                        } else {
//                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": failedItems, "total": totalItems])
//                            completion(true, nil)
//                        }
//                    }
                },
                countCompletion: { totalCount in
                    progressManager.totalAssets = totalCount
                    totalItems = totalCount // Set totalItems from countCompletion
                    print(message: "[backupAlbumsToSSD_V3--countCompletion] Total asset count: \(totalCount) progressManager.totalAssets:\(progressManager.totalAssets)")
                },
                sizeCalculationCompletion: { totalSize in
                    progressManager.updateTotalSize(totalSize)
//                    sizeCalculationCompletion(totalSize)
                    print(message: "[backupAlbumsToSSD_V3--sizeCalculationCompletion]--Total size: \(totalSize) bytes")
                }
            )
            
            // 调用 dispatchGroup.notify 确保所有分页任务完成后再执行
            dispatchGroup.notify(queue: .main) {
                self.currentBackupStatus = .backupDone // 设置状态为已完成
                overallCompletedItems = progressManager.getCompletedAssets()
                totalItems = progressManager.totalAssets
              
                print(message: "[backupAlbumsToSSD_V3-dispatchGroup]--totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems)")
                if totalItems > 0
                {
                    if totalItems == overallCompletedItems {
                        // 所有任务成功完成
                        NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": totalItems])
                    } else {
    //                    // 部分任务失败
                        NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": totalItems - overallCompletedItems, "total": totalItems])
                    }
                    completion(true, nil)
                }
            }
        }
    }
    
//    func backupPhotosToSSD_V3(
//        _ mediaItems: [MediaItem],
//        diskPath: URL,
//        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
//        preBackupCompletion: @escaping ([MediaItem]) -> Void,
//        singleItemCompleteHandler: @escaping (String, Int, Int, Double, Double) -> Void,
//        completion: @escaping (Bool, Error?) -> Void
//    ) {
//        PhotoBackupQueueManager.photobackTransferQueue.async {
//            guard !self.isCancelled  else {
//                completion(false, NSError(domain: "BackupError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Backingup operation is isCancelled."]))
//                return
//            }
//            
//            self.currentBackupStatus = .backuping
//            
//            let totalItems = mediaItems.count
//            var overallCompletedItems = 0
//            var failedItems = 0
//            var batchBackupItems: [MediaItem] = [] // Track backed-up items for batch processing
//            var backedUpIdentifiers = Set<String>()
//            var preBackupCompletionCalled = false // New flag to ensure callback is called once
//            
//            let progressManager = BackupProgressManager(totalAssets: totalItems)
//            
//            print(message: "[backupPhotosToSSD_V3] -- totalItems:\(totalItems)")
//            // Iterate over each media item for backup
//            for mediaItem in mediaItems {
//                let identifier = mediaItem.asset?.localIdentifier ?? ""
//                
//                if backedUpIdentifiers.contains(identifier) {
//                    continue // Skip already backed up items
//                }
//                
//                // Backup each item (no dispatch group here)
//                let startTime = Date()
//                var fileSize: Int64 = 0
//                
//                // Handle different media types
//                switch mediaItem.mediaItemType {
//                case .MediaItem_image:
//                    fileSize = self.estimateImageSize(mediaItem.asset!)
//                    self.backupImage_V2(mediaItem, to: diskPath, progressManager: progressManager,progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getRealTimeCopySpeed()
//                        let progress = progressManager.getOverallProgress()
//                        progressHandler(identifier, progress, overallCompletedItems, totalItems - overallCompletedItems, speed, averageSpeed)
//                    }) { success in
//                        self.handleBackupCompletion_V3(
//                            success: success,
//                            identifier: identifier,
//                            mediaItem: mediaItem,
//                            totalItems: totalItems,
//                            progressManager: progressManager,
//                            startTime: startTime,
//                            overallCompletedItems: &overallCompletedItems,
//                            failedItems: &failedItems,
//                            batchBackupItems: &batchBackupItems,
//                            preBackupCompletionCalled: &preBackupCompletionCalled,
//                            preBackupCompletion: preBackupCompletion,
//                            progressHandler: progressHandler,
//                            singleItemCompleteHandler: singleItemCompleteHandler,
//                            completion: completion // Complete once all items in this page are processed
//                        )
//                    }
//                    
//                case .MediaItem_livephoto:
//                    fileSize = self.estimateLivePhotoSize(mediaItem.asset!)
//                    self.backupLivePhoto_V3(mediaItem, to: diskPath, progressManager: progressManager,progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getRealTimeCopySpeed()
//                        let progress = progressManager.getOverallProgress()
//                        progressHandler(identifier, progress, overallCompletedItems, totalItems - overallCompletedItems, speed, averageSpeed)
//                    }) { success in
//                        self.handleBackupCompletion_V3(
//                            success: success,
//                            identifier: identifier,
//                            mediaItem: mediaItem,
//                            totalItems: totalItems,
//                            progressManager: progressManager,
//                            startTime: startTime,
//                            overallCompletedItems: &overallCompletedItems,
//                            failedItems: &failedItems,
//                            batchBackupItems: &batchBackupItems,
//                            preBackupCompletionCalled: &preBackupCompletionCalled,
//                            preBackupCompletion: preBackupCompletion,
//                            progressHandler: progressHandler,
//                            singleItemCompleteHandler: singleItemCompleteHandler,
//                            completion: completion
//                        )
//                    }
//                    
//                case .MediaItem_video:
//                    fileSize = self.estimateVideoSize(mediaItem.asset!)
//                    self.backupVideo_V2(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getRealTimeCopySpeed()
//                        let progress = progressManager.getOverallProgress()
//                        progressHandler(identifier, progress, overallCompletedItems, totalItems - overallCompletedItems, speed, averageSpeed)
//                    }) { success in
//                        self.handleBackupCompletion_V3(
//                            success: success,
//                            identifier: identifier,
//                            mediaItem: mediaItem,
//                            totalItems: totalItems,
//                            progressManager: progressManager,
//                            startTime: startTime,
//                            overallCompletedItems: &overallCompletedItems,
//                            failedItems: &failedItems,
//                            batchBackupItems: &batchBackupItems,
//                            preBackupCompletionCalled: &preBackupCompletionCalled,
//                            preBackupCompletion: preBackupCompletion,
//                            progressHandler: progressHandler,
//                            singleItemCompleteHandler: singleItemCompleteHandler,
//                            completion: completion
//                        )
//                    }
//                    
//                default:
//                    // Skip unknown media item type
//                    continue
//                }
//            }
//        }
//    }
    
    private func handleBackupCompletion_V3(
        success: Bool,
        identifier: String,
        mediaItem: MediaItem,
        totalItems: Int,
        progressManager: BackupProgressManager,
        startTime: Date,
        overallCompletedItems: inout Int,
        failedItems: inout Int,
        batchBackupItems: inout [MediaItem],
        preBackupCompletionCalled: inout Bool,
        preBackupCompletion: @escaping ([MediaItem]) -> Void,
        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
        singleItemCompleteHandler: @escaping (String, Int, Int, Double, Double) -> Void,
        completion: @escaping (Bool, Error?) -> Void
    ) {
        if success {
            overallCompletedItems += 1
            batchBackupItems.append(mediaItem)
            
            // Check if preBackupCompletion should be called after 50 items
            if !preBackupCompletionCalled && overallCompletedItems >= 50 {
                preBackupCompletionCalled = true
                preBackupCompletion(batchBackupItems) // Trigger the callback
                
                print(message: "[handleBackupCompletion_V3]--preBackupCompletion")
                
                // Post notification to update SSD list when preBackupCompletion is called
                NotificationCenter.default.post(name: .preBackupCompletionUpdated, object: nil, userInfo: ["batchBackupItems": batchBackupItems])
                
                // Clear batch after sending to prevent duplicate items in future calls
                batchBackupItems.removeAll()
            }
            
            // Calculate speeds for this item
            let endTime = Date()
            let copyTime = endTime.timeIntervalSince(startTime)
            let fileSize: Int64
            
            switch mediaItem.mediaItemType {
            case .MediaItem_image:
                fileSize = self.estimateImageSize(mediaItem.asset!)
            case .MediaItem_video:
                fileSize = self.estimateVideoSize(mediaItem.asset!)
            case .MediaItem_livephoto:
                fileSize = self.estimateLivePhotoSize(mediaItem.asset!)
            default:
                fileSize = 0
            }
            
            progressManager.assetExportCompleted(fileSize: fileSize, copyDuration: copyTime)
            
            
//            let overallProgress = Double(overallCompletedItems) / Double(totalItems)
            let overallProgress = progressManager.getOverallProgress()
            let realTimeSpeed = progressManager.getRealTimeCopySpeed()
            let averageSpeed = progressManager.getAverageCopySpeed()
            
            
            // Invoke single item completion handler to pass these metrics up the chain
            singleItemCompleteHandler(identifier, overallCompletedItems, totalItems - overallCompletedItems, realTimeSpeed, averageSpeed)
            
        } else {
            // Track failed items
            failedItems += 1
        }
        
        if overallCompletedItems + failedItems == totalItems {
            // Call the completion handler once all items are processed
            if failedItems == 0 {
                completion(true, nil)
            } else {
                let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "Some items failed to back up."])
                completion(false, error)
            }
        }
    }
    
    func checkAndScanForUnbackedAssets_V2(ssdURL: URL, completion: @escaping ([MediaItem], Int64, TimeInterval,BackupProgressManager) -> Void, sizeCompletion: @escaping (Int64, TimeInterval) -> Void) {
        PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
            guard let self = self else { return }
            
            // Ensure we are not already in the middle of a backup or checking operation
            guard !self.isCancelled,
                  self.currentBackupStatus != .checking,
                  self.currentBackupStatus != .scanning,
                  self.currentBackupStatus != .backuping else {
                print("[checkAndScanForUnbackedAssets_V2] Backup operation is already in progress.")
                print("[checkAndScanForUnbackedAssets_V2] Current Backup Status: \(self.currentBackupStatus)")
                print("[checkAndScanForUnbackedAssets_V2] Is Cancelled: \(self.isCancelled)")
                return
            }
            
            // Set status to 'checking'
            self.currentBackupStatus = .checking
            self.clearUnbackedAssets()
            
            // Log the start time
            let startTime = Date()
            // Retrieve user-selected albums and check if there are available albums
            let allAlbums = LXPhotosAccess.shared.loadAlbums()
            print("[checkAndScanForUnbackedAssets_V2] 开始扫描未备份文件 Total albums available: \(allAlbums.count)")
            
            // Verify there are albums available and that user-selected albums are retrieved
            guard allAlbums.count > 0, let selectedAlbumsWithAssets = self.retriveUserSelectedPhotosBackupAlbums() else {
                print("[checkAndScanForUnbackedAssets_V2] No selected albums or no available albums.")
                completion([], 0, 0, BackupProgressManager(totalAssets: 0))
                return
            }
            
            var totalUnbackedSize: Int64 = 0
            var estimatedCopyTime: TimeInterval = 0
            self.unbackedAssets = []  // Reset unbackedAssets at the beginning of the check
            
            let mmkv = LexarMMKVManager().MMKV_Module_Files()
            let rule = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_rules, defaultValue: FilterRuleType.rule_photo_video.rawValue)
            
            // Fetch albums with selected assets in a paginated manner
            LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums_V2(
                albums: selectedAlbumsWithAssets,
                backupfilterType: FilterRuleType(rawValue: rule) ?? FilterRuleType.rule_photo_video,
                pageCompletion: { [weak self] mediaItems, isLastPage in
                    guard let self = self else { return }
                    
                    // Check if the operation was cancelled
                    guard !self.isCancelled else {
                        print("[checkAndScanForUnbackedAssets_V2] Operation cancelled during page processing.")
                        completion([], 0, 0,BackupProgressManager(totalAssets: 0))
                        return
                    }
                    
                    for mediaItem in mediaItems {
                        guard let asset = mediaItem.asset else { continue }
                        // Construct the expected file path on the SSD for each media item
                        if let fileURL = self.constructSSDPathForAsset(asset: asset, in: ssdURL) {
                            if !FileManager.default.fileExists(atPath: fileURL.path) {
                                unbackedAssets.append(mediaItem)
                                mediaItem.updateBackupStatus(.unknown)
                            } else {
                                mediaItem.updateBackupStatus(.backupCompleted)
                            }
                        }
                    }
                    
                    // If it's the last page, finalize and return the data
                    if isLastPage {
                        guard !self.isCancelled else {
                            print("[checkAndScanForUnbackedAssets_V2] Operation cancelled before finalizing.")
                            completion([], 0, 0,BackupProgressManager(totalAssets: 0))
                            return
                        }
                        
                        self.currentBackupStatus = .checkDone
                        
                        // Calculate the elapsed time and log it
                        let endTime = Date()
                        let elapsedTime = endTime.timeIntervalSince(startTime)
                        print("[checkAndScanForUnbackedAssets_V2] 未备份文件扫描完成，耗时: \(elapsedTime) 秒，未备份文件数量: \(self.unbackedAssets.count) /Users/comiczhang/Documents/workspace/workflow/feature2/workflow-ios/LexarCommon/CommonUItotalUnbackedSize:\(totalUnbackedSize)")
                        
                        
                        // Create the `ProgressManager` after determining the total number of assets
                        let progressManager = BackupProgressManager(totalAssets: self.unbackedAssets.count)
                        
                        // If auto-backup is enabled, proceed directly with the calculated size and time
                        if self.isSupportAutoBackup() {
                            //                        self.currentBackupStatus = .scanning
                            self.currentBackupStatus = .idle
                            DispatchQueue.main.async {
                                completion(self.unbackedAssets, totalUnbackedSize, estimatedCopyTime,progressManager)
                            }
                            
                            self.calculateSizeAndTimeForUnbackedAssets(self.unbackedAssets,progressManager:progressManager, sizeCompletion: sizeCompletion)
                        } else {
                            // Set status to pending if auto-backup is not enabled
                            self.currentBackupStatus = .pending
                            DispatchQueue.main.async {
                                completion([], 0, 0, progressManager)
                            }
                        }
                    }
                }, completion: { _ in
                    // Final completion block for when all batches have been processed
                    print(message: "[checkAndScanForUnbackedAssets_V2]--[FinalCompletion] Completed checking. Unbacked assets count: \(self.unbackedAssets.count)")
                },countCompletion: { totalCount in
                    print(message: "[checkAndScanForUnbackedAssets_V2]--[countCompletion] Total asset count from countCompletion: \(totalCount)")
                },sizeCalculationCompletion: { totalSize in
                    print(message: "[sizeCalculationCompletion]--Total size of assets: \(totalSize) bytes")
                    sizeCompletion(totalSize,0.0)
                })
        }
    }
    
    // New asynchronous method to calculate total size and estimated copy time
    private func calculateSizeAndTimeForUnbackedAssets(_ mediaItems: [MediaItem], progressManager: BackupProgressManager, sizeCompletion: @escaping (Int64, TimeInterval) -> Void) {
        let startTime = Date() // 记录开始时间
        DispatchQueue.global(qos: .background).async { [weak self] in
            guard let self = self else { return }
            
            var totalSize: Int64 = 0
            var estimatedCopyTime: TimeInterval = 0
            
            for mediaItem in mediaItems {
                guard let asset = mediaItem.asset else { continue }
                
                // Calculate size and time based on media type
                let fileSize: Int64
                switch asset.mediaType {
                case .image:
                    if asset.mediaSubtypes.contains(.photoLive) {
                        fileSize = self.estimateLivePhotoSize(asset)
                    } else {
                        fileSize = self.estimateImageSize(asset)
                    }
                case .video:
                    fileSize = self.estimateVideoSize(asset)
                default:
                    fileSize = 0 // Unsupported media type
                }
                
                totalSize += fileSize
                estimatedCopyTime += self.estimateCopyTime(fileSize: fileSize)
            }
            
            progressManager.updateTotalSize(totalSize)
            
            // 打印耗时
            let endTime = Date()
            let duration = endTime.timeIntervalSince(startTime)
            print("[calculateSizeAndTimeForUnbackedAssets] 耗时: \(duration) 秒 totalSize:\(totalSize)")
            
            // Update size and time asynchronously
            DispatchQueue.main.async {
                sizeCompletion(totalSize, estimatedCopyTime)
            }
        }
    }
    
    // Helper function to construct the expected file path in SSD based on asset's creation date
    private func constructSSDPathForAsset(asset: PHAsset, in backupFolderURL: URL) -> URL? {
        let subFolderURL = self.generateSubFolderURL(asset, backupFolderURL)
        let safeFileName = self.safeFileName(asset: asset)
        
        if asset.mediaType == .image {
            if asset.mediaSubtypes.contains(.photoLive) {
                // For live photos, return only the image component path with "jpeg" extension
                return subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension("jpeg")
            } else {
                // For regular images, construct the path with the image extension
                let fileExtension = self.getImageExtension(asset: asset) // Assuming this returns "jpeg" or appropriate format
                return subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension(fileExtension)
            }
        } else if asset.mediaType == .video {
            // For videos, construct the path with a "mov" extension
            return subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension("mov")
        } else {
            // Unsupported media type
            return nil
        }
    }
    
    // Helper function to estimate copy time based on file size
    private func estimateCopyTime(fileSize: Int64) -> TimeInterval {
        let copySpeedInBytesPerSecond: Double = 20_000_000 // Assume an average copying speed (e.g., 20 MB/s)
        return Double(fileSize) / copySpeedInBytesPerSecond
    }
    
    
    //MARK:-- s
    // Method to add input and output streams to active lists
    private func addActiveStreams(inputStream: InputStream?, outputStream: OutputStream?) {
        streamAccessQueue.async {
            if let input = inputStream {
                self.activeInputStreams.append(input)
            }
            if let output = outputStream {
                self.activeOutputStreams.append(output)
            }
        }
    }
    
    private func removeActiveStreams(inputStream: InputStream?, outputStream: OutputStream?) {
        streamAccessQueue.sync(flags: .barrier) {
            if let input = inputStream, self.activeInputStreams.contains(input) {
                input.close()
                self.activeInputStreams.removeAll { $0 == input }
            }
            if let output = outputStream, self.activeOutputStreams.contains(output) {
                output.close()
                self.activeOutputStreams.removeAll { $0 == output }
            }
        }
    }
}


// Extension to divide array into chunks for batch processing
extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}
