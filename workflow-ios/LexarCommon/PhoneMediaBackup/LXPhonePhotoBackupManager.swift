////
////  LXPhonePhotoBackupManager.swift
////  workflow-ios
////
////  Created by Comic Zhang on 2024/9/23.
////
//
//
//import Photos
//import Foundation
//import SDWebImageWebPCoder
//
////enum PhotoFormat: String {
////    case heif = "heif"
////    case heic = "heic"
////    case jpeg = "jpeg"
////    case jpg = "jpg"
////    case png = "png"
////    case raw = "rawImage"
////    case gif = "gif"
////    case livePhotos = "livephoto"
////}
////
////enum VideoFormat: String {
////    case hevc = "hevc"
////    case h264 = "h264"
////    case mov = "mov"
////    case mp4 = "mp4"
////}
////
////enum BackupStatus: Equatable {
////    case idle
////    case checking
////    case checkDone // New status to indicate checking is done and system is ready to scan
////    case scanning // 仅自动备启用scan
////    case pending // 未开自动备份时，只计算文件数量 ，也不扫描文件
////    case backuping
////    case backupDone
////    case backupedWithError
////}
//
//class LXPhonePhotoBackupManager {
//    
//    // Singleton instance
//    static let shared = LXPhonePhotoBackupManager()
//    
//    private let imageManager = PHCachingImageManager()
//    private let fileManager = FileManager.default
//    
//    private var backedUpIdentifiers = Set<String>()
//    
//    private var unbackedAssets: [MediaItem] = []
//    
//    // Change the protection level of currentBackupStatus from private to internal/private(set) so it can be read externally
//    private var _currentBackupStatus: BackupStatus = .idle
//    
//    // 使用DispatchQueue.global来保护 currentBackupStatus 的读写操作
//    var currentBackupStatus: BackupStatus {
//        get {
//            return DispatchQueue.global(qos: .userInitiated).sync {
//                return _currentBackupStatus
//            }
//        }
//        set {
//            DispatchQueue.global(qos: .userInitiated).async(flags: .barrier) {
//                self._currentBackupStatus = newValue
//            }
//        }
//    }
//    
//    // Method to expose the current backup status safely
//    public func getCurrentBackupStatus() -> BackupStatus {
//        return DispatchQueue.global(qos: .userInitiated).sync {
//            return self._currentBackupStatus
//        }
//    }
//    
//    private init() {}
//    
//    func createOrRetrieveBackupFolderInSSD(usbURL: URL) -> URL {
//        // Generate the backup folder name using LXPhonePhotoBackupManager
//        let rootBackupFolderName = LXPhonePhotoBackupManager.shared.generateBackupFolderName()
//        
//        // Append the generated backup folder name to the USB URL
//        let backupFolderURL = usbURL.appendingPathComponent(rootBackupFolderName)
//        
//        // Make sure the security-scoped resource is properly accessed
//        if usbURL.startAccessingSecurityScopedResource() {
//            defer {
//                usbURL.stopAccessingSecurityScopedResource() // Always stop accessing when done
//            }
//            
//            // Check if the folder exists, if not create it
//            if !fileManager.fileExists(atPath: backupFolderURL.path) {
//                do {
//                    // Attempt to create the folder
//                    try fileManager.createDirectory(at: backupFolderURL, withIntermediateDirectories: true, attributes: nil)
//                    print("[createOrRetrieveBackupFolderInSSD] Backup folder created at \(backupFolderURL)")
//                } catch {
//                    print("[createOrRetrieveBackupFolderInSSD] Failed to create backup folder: \(error.localizedDescription)")
//                    return URL(string: "-")! // Return an invalid URL on failure
//                }
//            } else {
//                print("[createOrRetrieveBackupFolderInSSD] Backup folder already exists at \(backupFolderURL)")
//            }
//            
//            return backupFolderURL
//        } else {
//            print("Failed to access the security-scoped resource.")
//            return URL(string: "-")! // Return an invalid URL on failure
//        }
//    }
//    
//    // Create year , month and day subfolders based on a given date
//    func createSubfolders(in backupFolderURL: URL, for date: Date?) -> URL? {
//        let calendar = Calendar.current
//        
//        // If the date is available, extract the year, month, and day
//        if let date = date {
//            let year = calendar.component(.year, from: date)
//            let month = calendar.component(.month, from: date)
//            let day = calendar.component(.day, from: date)
//            
//            // Create the year folder (e.g., 2022, 2023, etc.)
//            let yearFolderURL = backupFolderURL.appendingPathComponent("\(year)")
//            
//            // Create the month folder inside the year folder (e.g., 01, 02, etc.)
//            let monthFolderURL = yearFolderURL.appendingPathComponent(String(format: "%02d", month))
//            
//            // Create the day folder inside the month folder (e.g., 2022-01-15, 2023-05-20, etc.)
//            let dayFolderName = String(format: "%04d-%02d-%02d", year, month, day)
//            let dayFolderURL = monthFolderURL.appendingPathComponent(dayFolderName)
//            
//            // Check if the day folder already exists, if not, create it
//            if !fileManager.fileExists(atPath: dayFolderURL.path) {
//                do {
//                    // Ensure all intermediate directories are created (year, month, day)
//                    try fileManager.createDirectory(at: dayFolderURL, withIntermediateDirectories: true, attributes: nil)
//                    print("Year, month, and day folder created: \(dayFolderURL.path)")
//                } catch {
//                    print("Failed to create folder: \(error.localizedDescription)")
//                    return nil
//                }
//            } else {
//                print("Year, month, and day folder already exists: \(dayFolderURL.path)")
//            }
//            
//            return dayFolderURL
//        } else {
//            // Handle unknown dates by creating an "Unknown" folder
//            let unknownFolderURL = backupFolderURL.appendingPathComponent("Unknown")
//            
//            // Check if the "Unknown" folder exists, if not create the folder
//            if !fileManager.fileExists(atPath: unknownFolderURL.path) {
//                do {
//                    try fileManager.createDirectory(at: unknownFolderURL, withIntermediateDirectories: true, attributes: nil)
//                    print("Unknown folder created: \(unknownFolderURL.path)")
//                } catch {
//                    print("Failed to create Unknown folder: \(error.localizedDescription)")
//                    return nil
//                }
//            } else {
//                print("Unknown folder already exists: \(unknownFolderURL.path)")
//            }
//            
//            return unknownFolderURL
//        }
//    }
//    
//    // Backup Live Photos (including photo and video components)
//    func backupLivePhoto(_ asset: PHAsset, to ssdUrl: URL, completion: @escaping (Bool) -> Void) {
//        let assetResources = PHAssetResource.assetResources(for: asset)
//        
//        let imageResource = assetResources.first { $0.type == .photo }
//        let videoResource = assetResources.first { $0.type == .pairedVideo }
//        
//        guard let imageResource = imageResource, let videoResource = videoResource else {
//            completion(false)
//            return
//        }
//        
//        let subSSDUrl =  generateSubFolderURL(asset, ssdUrl)
//        
//        
//        // Use localIdentifier as the file name, replacing invalid characters with an underscore
//        let safeFileName = self.safeFileName(asset: asset)
//        
//        // Append correct file extensions to the base filename
//        let imagePath = subSSDUrl.appendingPathComponent("\(safeFileName).jpeg")
//        let videoPath = subSSDUrl.appendingPathComponent("\(safeFileName).mov")
//        
//        // Check if the file already exists
//        if self.fileManager.fileExists(atPath: imagePath.path) {
//            print("File already exists at: \(imagePath)")
//            completion(false)
//            return
//        }
//        
//        let manager = PHAssetResourceManager.default()
//        // Backup image component
//        manager.writeData(for: imageResource, toFile: imagePath, options: nil) { error in
//            if let error = error {
//                print("Failed to backup image: \(error)")
//                completion(false)
//                return
//            }
//            
//            // Backup video component
//            manager.writeData(for: videoResource, toFile: videoPath, options: nil) { error in
//                if let error = error {
//                    print("Failed to backup video: \(error)")
//                    completion(false)
//                    return
//                }
//                
//                completion(true)
//            }
//        }
//    }
//    
//    // generateSubFolderURL for Backup of media to SSD
//    func generateSubFolderURL(_ asset: PHAsset, _ ssdUrl: URL) -> URL {
//        // Try to generate the subfolder based on the asset's creation date
//        var subSSDUrl: URL?
//        
//        if let creationDate = asset.creationDate {
//            subSSDUrl = createSubfolders(in: ssdUrl, for: creationDate)
//        } else {
//            // Use "Unknown" folder for assets with no creation date
//            subSSDUrl = createSubfolders(in: ssdUrl, for: nil)
//        }
//        
//        // Return subSSDUrl if it is not nil, otherwise use ssdUrl directly
//        return subSSDUrl ?? ssdUrl
//    }
//    
//    // Helper to get image file extension
//    func getImageExtension(asset: PHAsset) -> String {
//        return PhotoFormat.jpeg.rawValue // Defaulting to jpeg, you can customize as needed
//    }
//    
//    // Helper to get video file extension
//    private func getVideoExtension(asset: PHAsset) -> String {
//        return VideoFormat.mov.rawValue // Defaulting to mov, you can customize as needed
//    }
//    
//    // 获取备份文件名
//    func safeFileName(asset: PHAsset) -> String {
//        return asset.localIdentifier.replacingOccurrences(of: "/", with: "_")
//    }
//    
//    func isSupportAutoBackup()-> Bool{
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
//    }
//    
//    // Helper method to check if the photos backup setup is complete
//    func isBackupSetupFinished() -> Bool {
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
//    }
//    
//    func checkAndScanForUnbackedAssets(ssdURL: URL, completion: @escaping ([MediaItem], Int64, TimeInterval) -> Void) {
//        // 异步执行检查操作
//        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
//            guard let self = self else { return }
//            
//            // 确保我们不处于 checking、scanning 或 backuping 状态
//            guard currentBackupStatus != .checking, currentBackupStatus != .scanning, currentBackupStatus != .backuping else {
//                print("[checkAndScanForUnbackedAssets] 已经在执行备份操作。")
//                return
//            }
//            
//            // 设置状态为 'checking'，以便计算未备份的资产
//            currentBackupStatus = .checking
//            
//            // 清除之前的未备份资产
//            clearUnbackedAssets()
//            
//            // 获取用户选择的相册
//            guard let selectedAlbumsWithAssets = self.retriveUserSelectedPhotosBackupAlbums() else {
//                print("[checkAndScanForUnbackedAssets] 无选中的相册。")
//                completion([], 0, 0)
//                return
//            }
//            
//            // 从 SSD 中加载所有文件名
//            LXExternalSSDMediaAccess.shared.loadMediaFileNamesFromDisk(url: ssdURL) { [weak self] ssdFileNames in
//                guard let self = self else { return }
//                
//                // 从用户选择的相册中获取媒体项目
//                LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums(albums: selectedAlbumsWithAssets) { [weak self] selectedMediaItems in
//                    guard let self = self else { return }
//                    
//                    // 初始化一个数组来保存未备份的媒体项
//                    //                    var unbackedMediaItems: [MediaItem] = []
//                    
//                    // 对比每个选中的媒体项目与 SSD 文件名
//                    for mediaItem in selectedMediaItems {
//                        let safeAssetFileName = self.safeFileName(asset: mediaItem.asset!)
//                        
//                        // 如果资产的文件名不在 SSD 文件名中，标记为未备份
//                        if !ssdFileNames.contains(safeAssetFileName) {
//                            unbackedAssets.append(mediaItem)
//                            mediaItem.updateBackupStatus(.unknown)  // 更新为未备份状态
//                        } else {
//                            mediaItem.updateBackupStatus(.backupCompleted)  // 更新为已备份状态
//                        }
//                    }
//                    
//                    print(message: "[checkAndScanForUnbackedAssets]-- unbackedAssets:\(unbackedAssets.count)")
//                    
//                    // 检查完成后，如果启用了自动备份，则移动到扫描阶段
//                    self.currentBackupStatus = .checkDone // 完成检查
//                    
//                    if self.isSupportAutoBackup() {
//                        self.currentBackupStatus = .scanning
//                        self.scanAssetsForSizeAndTime(self.unbackedAssets, completion: completion)
//                    } else {
//                        self.currentBackupStatus = .pending
//                        DispatchQueue.main.async {
//                            completion([], 0, 0) // 如果未启用自动备份，则状态设置为待处理
//                        }
//                    }
//                }
//            }
//        }
//    }
//    
//    private func scanAssetsForSizeAndTime(_ mediaItems: [MediaItem], completion: @escaping ([MediaItem], Int64, TimeInterval) -> Void) {
//        // 计算这些媒体项目的总大小和预估的复制时间
//        DispatchQueue.global(qos: .userInitiated).async {
//            // 确保扫描不会被其他操作中断，并且当前状态为 checkDone 或 scanning
//            guard self.currentBackupStatus == .checkDone || self.currentBackupStatus == .scanning else {
//                print("[scanAssetsForSizeAndTime] 无效操作。当前状态: \(self.currentBackupStatus)")
//                return
//            }
//            
//            // Log the start time after the guard check
//            let startTime = Date()
//            print("[scanAssetsForSizeAndTime] 开始扫描，媒体项目数量: \(mediaItems.count)")
//            
//            // 从 checkDone 状态转换为 scanning 状态
//            self.currentBackupStatus = .scanning
//            var totalSize: Int64 = 0 // 单位: 字节
//            var estimatedCopyTime: TimeInterval = 0
//            
//            for mediaItem in mediaItems {
//                guard let asset = mediaItem.asset else { continue } // 确保每个 mediaItem 都有一个有效的 PHAsset
//                
//                // 根据媒体类型估算大小和复制时间
//                if asset.mediaType == .image {
//                    totalSize += self.estimateImageSize(asset)
//                    estimatedCopyTime += self.estimateCopyTime(asset)
//                } else if asset.mediaType == .video {
//                    totalSize += self.estimateVideoSize(asset)
//                    estimatedCopyTime += self.estimateCopyTime(asset)
//                }
//            }
//            
//            // 记录耗时
//            let endTime = Date()
//            let duration = endTime.timeIntervalSince(startTime)
//            print("[scanAssetsForSizeAndTime] 扫描完成，耗时: \(duration) 秒，总大小: \(totalSize) 字节，估算复制时间: \(estimatedCopyTime) 秒")
//            
//            // 设置状态为 idle 并完成操作
//            self.currentBackupStatus = .idle
//            DispatchQueue.main.async {
//                completion(mediaItems, totalSize, estimatedCopyTime)
//            }
//        }
//    }
//    
//    // Helper methods to estimate file size and copy time
//    
//    private func estimateImageSize(_ asset: PHAsset) -> Int64 {
//        // Fetch asset resources to get the actual size of the image
//        let assetResources = PHAssetResource.assetResources(for: asset)
//        guard let imageResource = assetResources.first(where: { $0.type == .photo }) else {
//            // Default value if we can't determine the size
//            return 500_000 // 500 KB as default
//        }
//        
//        let fileSize = imageResource.value(forKey: "fileSize") as? Int64 ?? 500_000 // Fallback to default 500 KB if unknown
//        return fileSize
//    }
//    
//    private func estimateVideoSize(_ asset: PHAsset) -> Int64 {
//        // Fetch asset resources to get the actual size of the video
//        let assetResources = PHAssetResource.assetResources(for: asset)
//        guard let videoResource = assetResources.first(where: { $0.type == .video }) else {
//            // Default value if we can't determine the size
//            return 50_000_000 // 50 MB as default
//        }
//        
//        let fileSize = videoResource.value(forKey: "fileSize") as? Int64 ?? 50_000_000 // Fallback to default 50 MB if unknown
//        return fileSize
//    }
//    
//    private func estimateLivePhotoSize(_ asset: PHAsset) -> Int64 {
//        // Fetch asset resources to get the actual size of the live photo
//        let assetResources = PHAssetResource.assetResources(for: asset)
//        
//        // Get the photo resource (image part of the live photo)
//        let imageResource = assetResources.first(where: { $0.type == .photo })
//        let imageSize = imageResource?.value(forKey: "fileSize") as? Int64 ?? 500_000 // 500 KB as default
//        
//        // Get the paired video resource (motion part of the live photo)
//        let videoResource = assetResources.first(where: { $0.type == .pairedVideo })
//        let videoSize = videoResource?.value(forKey: "fileSize") as? Int64 ?? 50_000_000 // 50 MB as default
//        
//        // Sum both the image and video sizes to get the total live photo size
//        return imageSize + videoSize
//    }
//    
//    // Estimate the copy time based on file size and speed of copying (in bytes per second)
//    private func estimateCopyTime(_ asset: PHAsset) -> TimeInterval {
//        let fileSize: Int64
//        
//        if asset.mediaType == .image {
//            fileSize = estimateImageSize(asset)
//        } else if asset.mediaType == .video {
//            fileSize = estimateVideoSize(asset)
//        } else {
//            return 1.0 // Fallback, 1 second if media type is unknown
//        }
//        
//        // Assume an average copying speed (customize or calculate based on actual speed)
//        let copyingSpeedInBytesPerSecond: Double = 20_000_000 // Example: 20 MB/s copying speed
//        
//        // Copy time in seconds
//        let copyTime = Double(fileSize) / copyingSpeedInBytesPerSecond
//        return copyTime
//    }
//    
//    
//    // Helper method to clear any unbacked media items before scanning
//    private func clearUnbackedAssets() {
//        unbackedAssets.removeAll()
//    }
//    
//    // Method to retrieve saved unbacked assets
//    func getUnbackedAssets() -> [MediaItem] {
//        return unbackedAssets
//    }
//    
//    // Method to clear cache safely (clearing unbackedAssets)
//    func clearCache() {
//        DispatchQueue.global(qos: .userInitiated).async(flags: .barrier) {
//            self.clearUnbackedAssets()
//        }
//    }
//    
//    func generateBackupFolderName() -> String {
//        let deviceModel = UIDevice.current.modelName // This will get the phone model, e.g., iPhone15
//        let backupFolderName = "Lexar Photos Backup" + "/" + deviceModel
//        return backupFolderName
//    }
//    
//    /// 存储 用户选择备份的相册
//    func storeUserSelectedPhotosBackupAlbums(_ albums: [Album]) {
//        let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
//        do {
//            let data = try JSONEncoder().encode(albums)
//            mmkv.set(data, forKey: Module_FilesManager_keys.k_photos_backup_albums)
//        } catch {
//            print("Failed to encode albums: \(error)")
//        }
//    }
//    
//    /// 读取 用户选择备份的相册
//    func retriveUserSelectedPhotosBackupAlbums() -> [Album]? {
//        let mmkv = LexarMMKVManager.shared.MMKV_Module_Files()
//        guard let data = mmkv.data(forKey: Module_FilesManager_keys.k_photos_backup_albums) else {
//            return nil
//        }
//        do {
//            let albums = try JSONDecoder().decode([Album].self, from: data)
//            return albums
//        } catch {
//            print("Failed to decode albums: \(error)")
//            return nil
//        }
//    }
//    
//    
//    // MARK: -- 清理操作
//    func cancelBackup() {
//        // Set the status to canceled or idle
//        currentBackupStatus = .idle
//        
//        // Cancel any file operations
//        cancelFileOperations()
//        
//        // Clear unbacked assets or progress if needed
//        clearUnbackedAssets()
//        
//        // TODO:Comic
//        print("[LXPhonePhotoBackupManager] Backup task canceled and resources cleared.")
//    }
//    
//    // Helper method to cancel file operations
//    private func cancelFileOperations() {
//        // TODO:Comic
//    }
//    
//}
//
//extension LXPhonePhotoBackupManager {
////    func isMediaFile(_ fileURL: URL) -> Bool {
////        return isFileSupported(fileName: fileURL.lastPathComponent)
////    }
//        
//    func groupMediaByDay(_ mediaItems: [MediaItem]) -> [MediaSection] {
//        // TODO:Comic 这里要传入参数是用户选择要过滤的数据
//        return groupMediaByViewType(mediaItems, viewType: .filter_view_day, mediaType: FilterRuleType.filter_type_all)
//    }
//   
////    func groupMediaByViewType(_ mediaItems: [MediaItem], viewType: FilterRuleType) -> [MediaSection] {
////        let titleFormatter = DateFormatter() // For generating the group title key
////        let displayFormatter = DateFormatter() // For generating the display title
////
////        // Set date formats based on the view type
////        switch viewType {
////        case .filter_view_day:
////            titleFormatter.dateFormat = "yyyy-MM-dd" // Group by day
////            displayFormatter.dateFormat = "E, MMM d, yyyy" // Display format for day
////        case .filter_view_month:
////            titleFormatter.dateFormat = "yyyy-MM" // Group by month
////            displayFormatter.dateFormat = "MMMM yyyy" // Display format for month
////        case .filter_view_year:
////            titleFormatter.dateFormat = "yyyy" // Group by year
////            displayFormatter.dateFormat = "yyyy" // Display format for year
////        default:
////            titleFormatter.dateFormat = "yyyy-MM-dd" // Default grouping by day
////            displayFormatter.dateFormat = "E, MMM d, yyyy" // Default display format
////        }
////
////        // Step 1: Sort mediaItems in descending order of creationDate
////        let sortedMediaItems = mediaItems.sorted { $0.creationDate > $1.creationDate }
////        
////        var groupedItems = [String: [MediaItem]]()
////
////        // Step 2: Group sorted items by the formatted date key (day, month, or year)
////        for item in sortedMediaItems {
////            let titleDate = titleFormatter.string(from: item.creationDate) // Generate title key
////            if groupedItems[titleDate] != nil {
////                groupedItems[titleDate]?.append(item)
////            } else {
////                groupedItems[titleDate] = [item]
////            }
////        }
////
////        // Step 3: Create MediaSection and assign displayTitle based on the group key
////        var sections: [MediaSection] = groupedItems.map { (key, value) in
////            let displayTitle = displayFormatter.string(from: value.first?.creationDate ?? Date())
////            return MediaSection(title: key, displayTitle: displayTitle, items: value)
////        }
////
////        // Step 4: Sort sections by title (converted to Date) in descending order
////        sections.sort {
////            if let date1 = titleFormatter.date(from: $0.title), let date2 = titleFormatter.date(from: $1.title) {
////                return date1 > date2 // Descending order for sections
////            }
////            return false
////        }
////
////        return sections
////    }
//    
//    func groupMediaByViewType(_ mediaItems: [MediaItem], viewType: FilterRuleType, mediaType: FilterRuleType) -> [MediaSection] {
//        let titleFormatter = DateFormatter() // For generating the group title key
//        let displayFormatter = DateFormatter() // For generating the display title
//        
//        // Set date formats based on the view type
//        switch viewType {
//        case .filter_view_day:
//            titleFormatter.dateFormat = "yyyy-MM-dd" // Group by day
//            displayFormatter.dateFormat = "E, MMM d, yyyy" // Display format for day
//        case .filter_view_month:
//            titleFormatter.dateFormat = "yyyy-MM" // Group by month
//            displayFormatter.dateFormat = "MMMM yyyy" // Display format for month
//        case .filter_view_year:
//            titleFormatter.dateFormat = "yyyy" // Group by year
//            displayFormatter.dateFormat = "yyyy" // Display format for year
//        default:
//            titleFormatter.dateFormat = "yyyy-MM-dd" // Default grouping by day
//            displayFormatter.dateFormat = "E, MMM d, yyyy" // Default display format
//        }
//        
//        // Step 1: Filter mediaItems by mediaType
//        let filteredItems = mediaItems.filter { item in
//            switch mediaType {
//            case .filter_type_photo:
//                if let asset = item.asset {
//                    return asset.mediaType == .image // Using asset mediaType to determine if it's a photo
//                } else {
//                    return item.mediaItemType == .MediaItem_image || item.mediaItemType == .MediaItem_livephoto // Using mediaItemType when asset is nil
//                }
//            case .filter_type_video:
//                if let asset = item.asset {
//                    return asset.mediaType == .video // Using asset mediaType to determine if it's a video
//                } else {
//                    return item.mediaItemType == .MediaItem_video // Using mediaItemType when asset is nil
//                }
//            default:
//                return true // .filter_type_all includes all media items
//            }
//        }
//        
//        // Step 2: Sort filtered items in descending order of creationDate
//        let sortedMediaItems = filteredItems.sorted { $0.creationDate > $1.creationDate }
//        
//        // Step 3: Group sorted items by the formatted date key (day, month, or year)
//        var groupedItems = [String: [MediaItem]]()
//        for item in sortedMediaItems {
//            let titleDate = titleFormatter.string(from: item.creationDate)
//            groupedItems[titleDate, default: []].append(item)
//        }
//        
//        // Step 4: Create MediaSection and assign displayTitle based on the group key
//        var sections: [MediaSection] = groupedItems.map { (key, value) in
//            let displayTitle = displayFormatter.string(from: value.first?.creationDate ?? Date())
//            return MediaSection(title: key, displayTitle: displayTitle, items: value)
//        }
//        
//        // Step 5: Sort sections by title (converted to Date) in descending order
//        sections.sort {
//            if let date1 = titleFormatter.date(from: $0.title), let date2 = titleFormatter.date(from: $1.title) {
//                return date1 > date2
//            }
//            return false
//        }
//        
//        return sections
//    }
//    
//    // TODO:Comic 先放到这里，后面看要不要支持
//    private func isGIF(asset: PHAsset, completion: @escaping (Bool) -> Void) {
//        let options = PHImageRequestOptions()
//        options.isSynchronous = false
//        
//        PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { (imageData, dataUTI, orientation, info) in
//            if let uti = dataUTI {
//                // 使用 UTType 检查是否为 GIF
//                if let type = UTType(uti) {
//                    completion(type == UTType.gif)
//                } else {
//                    completion(false)
//                }
//            } else {
//                completion(false)
//            }
//        }
//    }
//}
//
//extension LXPhonePhotoBackupManager
//{
//    //MARK:--begin
//    func backupPhotosToSSD_V2(
//        _ mediaItems: [MediaItem],
//        diskPath: URL,
//        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
//        preBackupCompletion: @escaping ([MediaItem]) -> Void,
//        completion: @escaping (Bool, Error?) -> Void
//    ) {
//        DispatchQueue.global(qos: .userInitiated).async {
//            guard self.currentBackupStatus != .checking,
//                  self.currentBackupStatus != .scanning,
//                  self.currentBackupStatus != .backuping else {
//                completion(false, NSError(domain: "BackupError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Backup is already in progress."]))
//                return
//            }
//            
//            self.currentBackupStatus = .backuping
//            
//            let totalItems = mediaItems.count
//            var overallCompletedItems = 0
//            var failedItems = 0
//            var batchBackupItems: [MediaItem] = [] // Track backed-up items for 50-item batch
//            var backedUpIdentifiers = Set<String>()
//            var preBackupCompletionCalled = false // New flag to ensure callback is called once
//            
//            let dispatchGroup = DispatchGroup()
//            let progressManager = BackupProgressManager(totalAssets: totalItems)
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
//                    self.backupImage_V2(mediaItem, to: diskPath, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getAverageCopySpeed()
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
//                    self.backupLivePhoto_V2(mediaItem, to: diskPath, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getAverageCopySpeed()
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
//                    self.backupVideo_V2(mediaItem, to: diskPath, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getAverageCopySpeed()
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
//    
//    private func handleBackupCompletion(
//        success: Bool,
//        identifier: String,
//        mediaItem: MediaItem,
//        totalItems: Int,
//        progressManager: BackupProgressManager,
//        startTime: Date,
//        overallCompletedItems: inout Int,
//        failedItems: inout Int,
//        batchBackupItems: inout [MediaItem], // Track backed-up items
//        preBackupCompletionCalled: inout Bool, // New flag to check if callback was already called
//        preBackupCompletion: @escaping ([MediaItem]) -> Void,
//        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void
//    ) {
//        if success {
//            let endTime = Date()
//            let copyTime = endTime.timeIntervalSince(startTime)
//            let fileSize: Int64
//            
//            switch mediaItem.mediaItemType {
//            case .MediaItem_image:
//                fileSize = self.estimateImageSize(mediaItem.asset!)
//            case .MediaItem_video:
//                fileSize = self.estimateVideoSize(mediaItem.asset!)
//            case .MediaItem_livephoto:
//                fileSize = self.estimateLivePhotoSize(mediaItem.asset!)
//            default:
//                fileSize = 0
//            }
//            
//            progressManager.assetExportCompleted(fileSize: fileSize, copyDuration: copyTime)
//            overallCompletedItems += 1
//            
//            // Add item to the batch for preBackupCompletion
//            batchBackupItems.append(mediaItem)
//            
//            // Check if the preBackupCompletion should be called (only once after 50 items)
//            if !preBackupCompletionCalled && overallCompletedItems >= 50 {
//                preBackupCompletionCalled = true
//                preBackupCompletion(batchBackupItems) // Trigger the callback
//                // Post notification to update SSD list when preBackupCompletion is called
//                NotificationCenter.default.post(name: .preBackupCompletionUpdated, object: nil, userInfo: ["batchBackupItems": batchBackupItems])
//                          
//            }
//            
//            let overallProgress = Double(overallCompletedItems) / Double(totalItems)
//            let realTimeSpeed = progressManager.getRealTimeCopySpeed()
//            let averageSpeed = progressManager.getAverageCopySpeed()
//            
//            NotificationCenter.default.post(name: .backupProgressUpdated, object: nil, userInfo: [
//                "overallProgress": overallProgress,
//                "backedUp": overallCompletedItems,
//                "remaining": totalItems - overallCompletedItems,
//                "realTimeSpeed": realTimeSpeed,
//                "averageSpeed": averageSpeed,
//                "identifier": identifier
//            ])
//            
//            progressHandler(identifier, overallProgress, overallCompletedItems, totalItems - overallCompletedItems, realTimeSpeed, averageSpeed)
//        } else {
//            // Track failed items
//            failedItems += 1
//        }
//    }
//    
//    func backupAlbumsToSSD_V2(
//        selectedAlbumsWithAssets: [Album],
//        usbURL: URL,
//        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
//        preBackupCompletion: @escaping ([MediaItem]) -> Void,  // New preBackupCompletion callback
//        completion: @escaping (Bool, Error?) -> Void
//    ) {
//        DispatchQueue.global(qos: .userInitiated).async {
//            let backupFolderURL = self.createOrRetrieveBackupFolderInSSD(usbURL: usbURL)
//            
//            // 获取所有媒体项
//            LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums(albums: selectedAlbumsWithAssets) { [weak self] mediaItems in
//                guard let self = self else { return }
//
//                print(message: "[DataResource-check]-- backupAlbumsToSSD_V2  mediaItems:\(mediaItems.count)")
//                // 直接调用 backupPhotosToSSD_V2 来备份所有媒体项
//                self.backupPhotosToSSD_V2(
//                    mediaItems,
//                    diskPath: backupFolderURL,
//                    progressHandler: progressHandler,
//                    preBackupCompletion: preBackupCompletion,  // Pass the preBackupCompletion callback
//                    completion: completion
//                )
//            }
//        }
//    }
//    
//    //MARK:--end
//    private func backupLivePhoto_V2(_ mediaItem: MediaItem, to ssdUrl: URL, progressHandler: @escaping (Double, Double) -> Void, completion: @escaping (Bool) -> Void) {
//        let asset = mediaItem.asset ?? PHAsset()
//        
//        let assetResources = PHAssetResource.assetResources(for: asset)
//
//        // Get the image and video resources for the live photo
//        guard let imageResource = assetResources.first(where: { $0.type == .photo }),
//              let videoResource = assetResources.first(where: { $0.type == .pairedVideo }) else {
//            mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//            completion(false)
//            return
//        }
//
//        let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
//        let imageFileUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension("jpeg")
//        let videoFileUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension("mov")
//        
//        // Use creationDate, fallback to modificationDate, then fallback to current date
//        let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
//
//        let manager = PHAssetResourceManager.default()
//
//        var totalBytesCopied: Int64 = 0
//        let totalSize: Int64 = estimateImageSize(asset) + estimateVideoSize(asset)
//        let startTime = Date()
//        
//        // 标记媒体项的状态为等待备份
//        mediaItem.updateBackupStatus(.waitingForBackup)
//
//        // Backup the image part of the Live Photo
//        manager.writeData(for: imageResource, toFile: imageFileUrl, options: nil) { error in
//            if let error = error as NSError? {
//                // Check for iCloud or account-related errors
//                if error.domain == "com.apple.accounts" && error.code == 7 {
//                    print("[backupLivePhoto_V2] iCloud access issue: \(error.localizedDescription)")
//                    completion(false)
//                    return
//                } else if error.domain == "PHPhotosErrorDomain" && error.code == 3164 {
//                    print("[backupLivePhoto_V2] The asset is stored in iCloud and not available locally.")
//                    completion(false)
//                    return
//                }
//                print("[backupLivePhoto_V2] Failed to backup image: \(error.localizedDescription)")
//                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//                completion(false)
//                return
//            }
//
//            // Update total bytes copied
//            totalBytesCopied += self.estimateImageSize(asset)
//
//            // Calculate progress and speed after image backup
//            let progress = Double(totalBytesCopied) / Double(totalSize)
//            let elapsedTime = Date().timeIntervalSince(startTime)
//            let speed = elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
//            progressHandler(progress, speed)
//
//            // Backup the video part of the Live Photo
//            manager.writeData(for: videoResource, toFile: videoFileUrl, options: nil) { error in
//                if let error = error as NSError? {
//                    // Check for iCloud or account-related errors
//                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//                    if error.domain == "com.apple.accounts" && error.code == 7 {
//                        print("[backupLivePhoto_V2] iCloud access issue: \(error.localizedDescription)")
//                        completion(false)
//                        return
//                    } else if error.domain == "PHPhotosErrorDomain" && error.code == 3164 {
//                        print("[backupLivePhoto_V2] The asset is stored in iCloud and not available locally.")
//                        completion(false)
//                        return
//                    }
//                    print("[backupLivePhoto_V2] Failed to backup image: \(error.localizedDescription)")
//                    completion(false)
//                    return
//                }
//
//                // Calculate final progress and speed after both image and video backups
//                let finalProgress = Double(totalBytesCopied) / Double(totalSize)
//                let finalElapsedTime = Date().timeIntervalSince(startTime)
//                let finalSpeed = finalElapsedTime > 0 ? Double(totalBytesCopied) / finalElapsedTime : 0.0
//                progressHandler(finalProgress, finalSpeed)
//                
//                // Save both image and video URLs back to the MediaItem
//                mediaItem.imgUrl = imageFileUrl
//                mediaItem.videoUrl = videoFileUrl
//                mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
//                
//                // Set the creation date for both image and video files
//                do {
//                    // Set the creation date for the image file
//                    var imageAttributes = try self.fileManager.attributesOfItem(atPath: imageFileUrl.path)
//                    imageAttributes[FileAttributeKey.creationDate] = creationDate
//                    try self.fileManager.setAttributes(imageAttributes, ofItemAtPath: imageFileUrl.path)
//                    print("Image creation date set to: \(creationDate)")
//
//                    // Set the creation date for the video file
//                    var videoAttributes = try self.fileManager.attributesOfItem(atPath: videoFileUrl.path)
//                    videoAttributes[FileAttributeKey.creationDate] = creationDate
//                    try self.fileManager.setAttributes(videoAttributes, ofItemAtPath: videoFileUrl.path)
//                    print("Video creation date set to: \(creationDate)")
//
//                    // Completion handler called when backup is done for both image and video
//                    completion(true)
//                } catch {
//                    print("Failed to set creation date: \(error.localizedDescription)")
//                    completion(true)
//                }
//            }
//        }
//    }
//    
//    private func backupLivePhoto_V3(
//        _ mediaItem: MediaItem,
//        to ssdUrl: URL,
//        progressHandler: @escaping (Double, Double) -> Void,
//        completion: @escaping (Bool) -> Void
//    ) {
//        guard let asset = mediaItem.asset else {
//            completion(false)
//            return
//        }
//
//        let assetResources = PHAssetResource.assetResources(for: asset)
//
//        // Get the image and video resources for the live photo
//        guard let imageResource = assetResources.first(where: { $0.type == .photo }),
//              let videoResource = assetResources.first(where: { $0.type == .pairedVideo }) else {
//            mediaItem.updateBackupStatus(.backupFailed)
//            completion(false)
//            return
//        }
//
//        let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
//        let imageFileUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension("jpeg")
//        let videoFileUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension("mov")
//
//        let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
//        mediaItem.updateBackupStatus(.waitingForBackup)
//
//        let dispatchGroup = DispatchGroup()
//        var successImage = false
//        var successVideo = false
//
//        // Write the image file concurrently
//        dispatchGroup.enter()
//        writeResourceToDisk(resource: imageResource, to: imageFileUrl, estimatedSize: estimateImageSize(asset)) { progress, speed in
//            progressHandler(progress / 2, speed) // Image progress contributes 50%
//        } completion: { success in
//            successImage = success
//            dispatchGroup.leave()
//        }
//
//        // Write the video file concurrently
//        dispatchGroup.enter()
//        writeResourceToDisk(resource: videoResource, to: videoFileUrl, estimatedSize: estimateVideoSize(asset)) { progress, speed in
//            progressHandler(0.5 + progress / 2, speed) // Video progress contributes the other 50%
//        } completion: { success in
//            successVideo = success
//            dispatchGroup.leave()
//        }
//
//        // Notify when both writes are complete
//        dispatchGroup.notify(queue: .main) {
//            if successImage && successVideo {
//                mediaItem.imgUrl = imageFileUrl
//                mediaItem.videoUrl = videoFileUrl
//                mediaItem.updateBackupStatus(.backupCompleted)
//
//                do {
//                    try self.setFileCreationDate(filePath: imageFileUrl.path, creationDate: creationDate)
//                    try self.setFileCreationDate(filePath: videoFileUrl.path, creationDate: creationDate)
//                    completion(true)
//                } catch {
//                    print("[backupLivePhoto_V2] Failed to set creation date: \(error.localizedDescription)")
//                    completion(true) // Completion with minor issue
//                }
//            } else {
//                mediaItem.updateBackupStatus(.backupFailed)
//                completion(false)
//            }
//        }
//    }
//
//    // Helper function for streaming resource to disk
//    private func writeResourceToDisk(
//        resource: PHAssetResource,
//        to fileUrl: URL,
//        estimatedSize: Int64,
//        progressHandler: @escaping (Double, Double) -> Void,
//        completion: @escaping (Bool) -> Void
//    ) {
//        guard let outputStream = OutputStream(url: fileUrl, append: false) else {
//            completion(false)
//            return
//        }
//        outputStream.open()
//
//        let bufferSize = 64 * 1024 // 64 KB buffer size
//        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
//        defer { buffer.deallocate() }
//
//        var totalBytesCopied: Int64 = 0
//        let startTime = Date()
//
//        PHAssetResourceManager.default().requestData(for: resource, options: nil, dataReceivedHandler: { (data) in
//            data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
//                guard let baseAddress = bytes.baseAddress else { return }
//                let bytePointer = baseAddress.assumingMemoryBound(to: UInt8.self)
//                let bytesToWrite = bytes.count
//
//                var bytesWritten = 0
//                while bytesWritten < bytesToWrite {
//                    let writeCount = outputStream.write(bytePointer.advanced(by: bytesWritten), maxLength: bytesToWrite - bytesWritten)
//                    if writeCount < 0 {
//                        print("[writeResourceToDisk] Error writing to output stream")
//                        outputStream.close()
//                        completion(false)
//                        return
//                    }
//                    bytesWritten += writeCount
//                    totalBytesCopied += Int64(writeCount)
//
//                    let progress = Double(totalBytesCopied) / Double(estimatedSize)
//                    let elapsedTime = Date().timeIntervalSince(startTime)
//                    let speed = elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
//                    progressHandler(progress, speed)
//                }
//            }
//        }) { error in
//            outputStream.close()
//            if let error = error {
//                print("[writeResourceToDisk] Error writing resource: \(error.localizedDescription)")
//                completion(false)
//            } else {
//                completion(true)
//            }
//        }
//    }
//
//    // Helper function to set file creation date
//    private func setFileCreationDate(filePath: String, creationDate: Date) throws {
//        var attributes = try self.fileManager.attributesOfItem(atPath: filePath)
//        attributes[FileAttributeKey.creationDate] = creationDate
//        try self.fileManager.setAttributes(attributes, ofItemAtPath: filePath)
//    }
//    
//    
//    private func backupImage_V2(_ mediaItem: MediaItem, to ssdUrl: URL, progressHandler: @escaping (Double, Double) -> Void, completion: @escaping (Bool) -> Void) {
//        let asset = mediaItem.asset ?? PHAsset()
//        
//        let options = PHImageRequestOptions()
//        options.deliveryMode = .highQualityFormat
//        options.isSynchronous = true
//        options.isNetworkAccessAllowed = false
//
//        let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
//        let fileExtension = getImageExtension(asset: asset)
//        let imageSaveUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension(fileExtension)
//        
//        // Use creationDate, fallback to modificationDate, then fallback to current date
//        let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
//        
//        mediaItem.updateBackupStatus(.waitingForBackup) // 更新状态为等待备份
//        
//        // 检查是否为 WebP 格式
//        let isWebP = fileExtension.lowercased() == "webp"
//
//        imageManager.requestImageDataAndOrientation(for: asset, options: options) { data, _, _, info in
//            guard let imageData = data else {
//                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//                completion(false)
//                return
//            }
//            
//            if let isInCloud = info?[PHImageResultIsInCloudKey] as? Bool, isInCloud {
//                print("[backupImage_V2] Photo is in iCloud. Downloading it locally...")
//                // You can handle iCloud download here
//            }
//            
//            // 如果是 WebP 格式，使用 SDWebImageWebPCoder 解码
//            var dataToWrite = imageData
////            if isWebP, let webpImage = SDImageWebPCoder.shared.decodedImage(with: imageData, options: nil),
////               let jpegData = webpImage.jpegData(compressionQuality: 1.0) {
////                dataToWrite = jpegData
////            }
//            if isWebP{
//                print(message: "[backupImage_V2_Webp]--isWebP")
//            }
//            
//            // 打开输入和输出流进行数据写入
//            let fileSize = Int64(dataToWrite.count)
//            let inputStream = InputStream(data: dataToWrite)
//            inputStream.open()
//
////            let fileSize = Int64(imageData.count)
////            let inputStream = InputStream(data: imageData)
////            inputStream.open()
//
//            guard let outputStream = OutputStream(url: imageSaveUrl, append: false) else {
//                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//                completion(false)
//                return
//            }
//
//            outputStream.open()
//
//            let bufferSize = 64 * 1024 // 64 KB buffer size
//            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
//            defer { buffer.deallocate() }
//
//            var totalBytesCopied: Int64 = 0
//            let startTime = Date()
//
//            while inputStream.hasBytesAvailable {
//                let bytesRead = inputStream.read(buffer, maxLength: bufferSize)
//                if bytesRead > 0 {
//                    let bytesWritten = outputStream.write(buffer, maxLength: bytesRead)
//                    if bytesWritten > 0 {
//                        totalBytesCopied += Int64(bytesWritten)
//                        let progress = Double(totalBytesCopied) / Double(fileSize)
//                        let elapsedTime = Date().timeIntervalSince(startTime)
//                        let speedInBytesPerSecond = elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
//                        progressHandler(progress, speedInBytesPerSecond)
//                    } else {
//                        print("Error writing image chunk to disk")
//                        mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//                        completion(false)
//                        return
//                    }
//                } else if bytesRead < 0 {
//                    print("Error reading image chunk from source")
//                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//                    completion(false)
//                    return
//                } else {
//                    break
//                }
//            }
//
//            inputStream.close()
//            outputStream.close()
//            
//            // Save the image URL back to the MediaItem
//            mediaItem.imgUrl = imageSaveUrl
//
//            // Set the creation date, falling back to modificationDate or current date if necessary
//            do {
//                var attributes = try self.fileManager.attributesOfItem(atPath: imageSaveUrl.path)
//                attributes[FileAttributeKey.creationDate] = creationDate
//                try self.fileManager.setAttributes(attributes, ofItemAtPath: imageSaveUrl.path)
//                print("Creation date set to: \(creationDate)")
//            } catch {
//                print("Failed to set creation date: \(error.localizedDescription)")
//                completion(false)
//            }
//            
//            mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
//            completion(true)
//        }
//    }
//    
//    private func backupVideo_V2(_ mediaItem: MediaItem, to ssdUrl: URL, progressHandler: @escaping (Double, Double) -> Void, completion: @escaping (Bool) -> Void) {
//        let asset = mediaItem.asset ?? PHAsset()
//        
//        let options = PHVideoRequestOptions()
//        options.deliveryMode = .highQualityFormat
//        options.isNetworkAccessAllowed = false
//        options.version = .original
//        
//
//        let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
//        let fileSize = estimateVideoSize(asset)
//        
//        // Use creationDate, fallback to modificationDate, then fallback to current date
//        let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
//        
//        mediaItem.updateBackupStatus(.waitingForBackup) // 更新状态为等待备份
//
//        imageManager.requestAVAsset(forVideo: asset, options: options) { (avAsset, _, _) in
//            guard let urlAsset = avAsset as? AVURLAsset else {
//                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//                completion(false)
//                return
//            }
//
//            let videoSaveUrl = subSSDUrl.appendingPathComponent(self.safeFileName(asset: asset)).appendingPathExtension("mov")
//
//            guard let inputStream = InputStream(url: urlAsset.url), inputStream.streamStatus == .notOpen else {
//                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//                completion(false)
//                return
//            }
//
//            inputStream.open()
//
//            guard let outputStream = OutputStream(url: videoSaveUrl, append: false) else {
//                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//                completion(false)
//                return
//            }
//
//            outputStream.open()
//
//            let bufferSize = 64 * 1024 // 64 KB buffer size
//            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
//            defer { buffer.deallocate() }
//
//            var totalBytesCopied: Int64 = 0
//            let startTime = Date()
//
//            while inputStream.hasBytesAvailable {
//                let bytesRead = inputStream.read(buffer, maxLength: bufferSize)
//                if bytesRead > 0 {
//                    let bytesWritten = outputStream.write(buffer, maxLength: bytesRead)
//                    if bytesWritten > 0 {
//                        totalBytesCopied += Int64(bytesWritten)
//
//                        let progress = Double(totalBytesCopied) / Double(fileSize)
//                        let elapsedTime = Date().timeIntervalSince(startTime)
//                        let speedInBytesPerSecond = elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
//
//                        progressHandler(progress, speedInBytesPerSecond)
//                    } else {
//                        print("Error writing video chunk to disk")
//                        mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//                        completion(false)
//                        return
//                    }
//                } else if bytesRead < 0 {
//                    print("Error reading video chunk from source")
//                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
//                    completion(false)
//                    return
//                } else {
//                    break
//                }
//            }
//
//            inputStream.close()
//            outputStream.close()
//            
//            // Save video URL back to the MediaItem
//            mediaItem.videoUrl = videoSaveUrl
//
//            // Set the creation date, falling back to modificationDate or current date if necessary
//            do {
//                var attributes = try self.fileManager.attributesOfItem(atPath: videoSaveUrl.path)
//                attributes[FileAttributeKey.creationDate] = creationDate
//                try self.fileManager.setAttributes(attributes, ofItemAtPath: videoSaveUrl.path)
//                print("Creation date set to: \(creationDate)")
//            } catch {
//                print("Failed to set creation date: \(error.localizedDescription)")
//                completion(false)
//            }
//            mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
//            completion(true)
//        }
//    }
//    
//    // 检查最近一次备份的磁盘能否访问 TODO:Comic 收归一下到处散落的方法
//    func isBackupedSSDAccessible() -> Bool {
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        
//        // Retrieve the bookmark data for the backup disk URL
//        guard let bookmarkData = kv.data(forKey: Module_FilesManager_keys.k_photos_backup_disk_url) else {
//            return false
//        }
//        
//        // Check if the external SSD is accessible
//        return LXExternalSSDMediaAccess.shared.isSSDAccessible(bookmarkData: bookmarkData)
//    }
//    
//  // MARK:-- 分页处理
//    func backupAlbumsToSSD_V3(
//        selectedAlbumsWithAssets: [Album],
//        usbURL: URL,
//        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
//        preBackupCompletion: @escaping ([MediaItem]) -> Void,
//        completion: @escaping (Bool, Error?) -> Void
//    ) {
//        DispatchQueue.global(qos: .userInitiated).async {
//            guard self.currentBackupStatus != .checking,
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
//                    totalItems += mediaItems.count // Accumulate total items as pages are processed
//                    progressManager.totalAssets = totalItems // Update total assets in progress manager
//                    
//                    self.unbackedAssets.append(contentsOf: mediaItems)
//                
//                    print(message: "[Backup-----Test]--[fetchAlbumsWithSelectedAlbums_V2]--分页：totalItems:\(totalItems)")
//                    
//                    if !isSupportAutoBackup() {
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
//                            print(message: "[Backup-----Test]--[fetchAlbumsWithSelectedAlbums_V2-progressHandler]--分页：totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems)")
//                            let overallProgress = Double(overallCompletedItems) / Double(totalItems)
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
//                            
//                        },
//                        preBackupCompletion: preBackupCompletion,
//                        singleItemCompleteHandler: { identifier, completedInBatch, remainingInBatch, realTimeSpeed, averageSpeed in
//                            // Update the global overallCompletedItems
//                            overallCompletedItems += 1
//                            let overallProgress = Double(overallCompletedItems) / Double(totalItems)
//                            
//                            print(message: "[Backup-----Test]--[fetchAlbumsWithSelectedAlbums_V2-singleItemCompleteHandler]--分页：totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems)")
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
//                        if !success {
//                            print("Page backup failed: \(error?.localizedDescription ?? "Unknown error")")
//                            failedItems += 1 // Track the failure
//                        }
//                        dispatchGroup.leave() // Leave the dispatch group for this page
//                    }
//                        )
//                },
//                completion: { _ in
//                    // Notify only after all pages and backups are completed
//                    dispatchGroup.notify(queue: .main) {
//                        if !self.isSupportAutoBackup() {
//                            // Set the status to pending as auto backup is not enabled
//                            self.currentBackupStatus = .pending
//                            
//                            // Send notification to update the final status and total items
//                            NotificationCenter.default.post(name: .backupProgressUpdated, object: nil, userInfo: [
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
//                        print("[Backup-----Test]--[backupAlbumsToSSD_V3] -- totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems)")
//                        
//                        // Determine the final result based on the overall backup status
//                        if overallCompletedItems == totalItems {
//                            // All items were successfully backed up
//                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": totalItems])
//                            completion(true, nil)
//                        } else if overallCompletedItems == 0 {
//                            // No items were backed up
//                            let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "No items were backed up."])
//                            NotificationCenter.default.post(name: .backupFailed, object: nil, userInfo: ["error": error])
//                            completion(false, error)
//                        } else {
//                            // Some items were backed up, but some failed
//                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": failedItems, "total": totalItems])
//                            completion(true, nil)
//                        }
//                    }
//                }
//            )
//        }
//    }
//    
//    func backupPhotosToSSD_V3(
//        _ mediaItems: [MediaItem],
//        diskPath: URL,
//        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
//        preBackupCompletion: @escaping ([MediaItem]) -> Void,
//        singleItemCompleteHandler: @escaping (String, Int, Int, Double, Double) -> Void,
//        completion: @escaping (Bool, Error?) -> Void
//    ) {
//        DispatchQueue.global(qos: .userInitiated).async {
////            guard self.currentBackupStatus != .checking,
////                  self.currentBackupStatus != .scanning,
////                  self.currentBackupStatus != .backuping else {
////                completion(false, NSError(domain: "BackupError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Backup is already in progress."]))
////                return
////            }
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
//                    self.backupImage_V2(mediaItem, to: diskPath, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getAverageCopySpeed()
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
//                    self.backupLivePhoto_V3(mediaItem, to: diskPath, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getAverageCopySpeed()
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
//                    self.backupVideo_V2(mediaItem, to: diskPath, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getAverageCopySpeed()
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
//    
//    
//    
//    private func handleBackupCompletion_V3(
//        success: Bool,
//        identifier: String,
//        mediaItem: MediaItem,
//        totalItems: Int,
//        progressManager: BackupProgressManager,
//        startTime: Date,
//        overallCompletedItems: inout Int,
//        failedItems: inout Int,
//        batchBackupItems: inout [MediaItem],
//        preBackupCompletionCalled: inout Bool,
//        preBackupCompletion: @escaping ([MediaItem]) -> Void,
//        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
//        singleItemCompleteHandler: @escaping (String, Int, Int, Double, Double) -> Void,
//        completion: @escaping (Bool, Error?) -> Void
//    ) {
//        if success {
//            overallCompletedItems += 1
//            batchBackupItems.append(mediaItem)
//            
//            // Check if preBackupCompletion should be called after 50 items
//            if !preBackupCompletionCalled && overallCompletedItems >= 50 {
//                preBackupCompletionCalled = true
//                preBackupCompletion(batchBackupItems) // Trigger the callback
//                
//                print(message: "[handleBackupCompletion_V3]--preBackupCompletion")
//                
//                // Post notification to update SSD list when preBackupCompletion is called
//                NotificationCenter.default.post(name: .preBackupCompletionUpdated, object: nil, userInfo: ["batchBackupItems": batchBackupItems])
//                
//                // Clear batch after sending to prevent duplicate items in future calls
//                batchBackupItems.removeAll()
//            }
//            
//            // Calculate speeds for this item
//            let endTime = Date()
//            let copyTime = endTime.timeIntervalSince(startTime)
//            let fileSize: Int64
//            
//            switch mediaItem.mediaItemType {
//            case .MediaItem_image:
//                fileSize = self.estimateImageSize(mediaItem.asset!)
//            case .MediaItem_video:
//                fileSize = self.estimateVideoSize(mediaItem.asset!)
//            case .MediaItem_livephoto:
//                fileSize = self.estimateLivePhotoSize(mediaItem.asset!)
//            default:
//                fileSize = 0
//            }
//            
//            progressManager.assetExportCompleted(fileSize: fileSize, copyDuration: copyTime)
//
//            
//            let overallProgress = Double(overallCompletedItems) / Double(totalItems)
//            let realTimeSpeed = progressManager.getRealTimeCopySpeed()
//            let averageSpeed = progressManager.getAverageCopySpeed()
//            
//            
//            // Invoke single item completion handler to pass these metrics up the chain
//            singleItemCompleteHandler(identifier, overallCompletedItems, totalItems - overallCompletedItems, realTimeSpeed, averageSpeed)
//            
//        } else {
//            // Track failed items
//            failedItems += 1
//        }
//        
//        if overallCompletedItems + failedItems == totalItems {
//            // Call the completion handler once all items are processed
//            if failedItems == 0 {
//                completion(true, nil)
//            } else {
//                let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "Some items failed to back up."])
//                completion(false, error)
//            }
//        }
//    }
//    
//    func checkAndScanForUnbackedAssets_V2(ssdURL: URL, completion: @escaping ([MediaItem], Int64, TimeInterval) -> Void, sizeCompletion: @escaping (Int64, TimeInterval) -> Void) {
//        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
//            guard let self = self else { return }
//            
//            // Ensure we are not already in the middle of a backup or checking operation
//            guard self.currentBackupStatus != .checking,
//                  self.currentBackupStatus != .scanning,
//                  self.currentBackupStatus != .backuping else {
//                print("[checkAndScanForUnbackedAssets_V2] Backup operation is already in progress.")
//                return
//            }
//            
//            // Set status to 'checking'
//            self.currentBackupStatus = .checking
//            self.clearUnbackedAssets()
//            
//            // Log the start time
//            let startTime = Date()
//            print("[checkAndScanForUnbackedAssets_V2] 开始扫描未备份文件")
//            
//            // Retrieve user-selected albums
//            guard let selectedAlbumsWithAssets = self.retriveUserSelectedPhotosBackupAlbums() else {
//                print("[checkAndScanForUnbackedAssets_V2] No selected albums found.")
//                completion([], 0, 0)
//                return
//            }
//            
//            var totalUnbackedSize: Int64 = 0
//            var estimatedCopyTime: TimeInterval = 0
//            var unbackedAssets: [MediaItem] = []
//            
//            let mmkv = LexarMMKVManager().MMKV_Module_Files()
//            let rule = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_rules, defaultValue: FilterRuleType.rule_photo_video.rawValue)
//            
//            // Fetch albums with selected assets in a paginated manner
//            LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums_V2(albums: selectedAlbumsWithAssets,backupfilterType: FilterRuleType(rawValue: rule) ?? FilterRuleType.rule_photo_video, pageCompletion: { [weak self] mediaItems, isLastPage in
//                guard let self = self else { return }
//                
//                for mediaItem in mediaItems {
//                    guard let asset = mediaItem.asset else { continue }
//                    
//                    // Construct the expected file path on the SSD for each media item
//                    if let fileURL = self.constructSSDPathForAsset(asset: mediaItem.asset!, in: ssdURL) {
//                        
//                        if !FileManager.default.fileExists(atPath: fileURL.path) {
//                            unbackedAssets.append(mediaItem)
//                            mediaItem.updateBackupStatus(.unknown)
//                            
//                            // Calculate the size and estimated time directly
//                            let fileSize = (asset.mediaType == .image) ? self.estimateImageSize(asset) : self.estimateVideoSize(asset)
//                            totalUnbackedSize += fileSize
//                            estimatedCopyTime += self.estimateCopyTime(fileSize: fileSize)
//                        } else {
//                            mediaItem.updateBackupStatus(.backupCompleted)
//                        }
//                    }
//                }
//                
//                // If it's the last page, finalize and return the data
//                if isLastPage {
//                    self.currentBackupStatus = .checkDone
//                    
//                    // Calculate the elapsed time and log it
//                    let endTime = Date()
//                    let elapsedTime = endTime.timeIntervalSince(startTime)
//                    print("[checkAndScanForUnbackedAssets_V2] 未备份文件扫描完成，耗时: \(elapsedTime) 秒，未备份文件数量: \(unbackedAssets.count) totalUnbackedSize:\(totalUnbackedSize)")
//                    
//                    // If auto-backup is enabled, proceed directly with the calculated size and time
//                    if self.isSupportAutoBackup() {
////                        self.currentBackupStatus = .scanning
//                        self.currentBackupStatus = .idle
//                        DispatchQueue.main.async {
//                            completion(unbackedAssets, totalUnbackedSize, estimatedCopyTime)
//                        }
//                        
//                        self.calculateSizeAndTimeForUnbackedAssets(unbackedAssets, sizeCompletion: sizeCompletion)
//                    } else {
//                        // Set status to pending if auto-backup is not enabled
//                        self.currentBackupStatus = .pending
//                        DispatchQueue.main.async {
//                            completion([], 0, 0)
//                        }
//                    }
//                }
//            }, completion: { _ in
//                // Final completion block for when all batches have been processed
//                print("[checkAndScanForUnbackedAssets_V2] Completed checking. Unbacked assets count: \(unbackedAssets.count)")
//            })
//        }
//    }
//    
//    
//    // New asynchronous method to calculate total size and estimated copy time
//    private func calculateSizeAndTimeForUnbackedAssets(_ mediaItems: [MediaItem], sizeCompletion: @escaping (Int64, TimeInterval) -> Void) {
//        DispatchQueue.global(qos: .background).async { [weak self] in
//            guard let self = self else { return }
//            
//            var totalSize: Int64 = 0
//            var estimatedCopyTime: TimeInterval = 0
//            
//            for mediaItem in mediaItems {
//                guard let asset = mediaItem.asset else { continue }
//                
//                // Calculate size and time based on media type
//                let fileSize = (asset.mediaType == .image) ? self.estimateImageSize(asset) : self.estimateVideoSize(asset)
//                totalSize += fileSize
//                estimatedCopyTime += self.estimateCopyTime(fileSize: fileSize)
//            }
//            
//            // Update size and time asynchronously
//            DispatchQueue.main.async {
//                sizeCompletion(totalSize, estimatedCopyTime)
//            }
//        }
//    }
//    
//    
//    
//    // Helper function to construct the expected file path in SSD based on asset's creation date
//    private func constructSSDPathForAsset(asset: PHAsset, in backupFolderURL: URL) -> URL? {
//        let subFolderURL = self.generateSubFolderURL(asset, backupFolderURL)
//        let safeFileName = self.safeFileName(asset: asset)
//
//        if asset.mediaType == .image {
//            if asset.mediaSubtypes.contains(.photoLive) {
//                // For live photos, return only the image component path with "jpeg" extension
//                return subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension("jpeg")
//            } else {
//                // For regular images, construct the path with the image extension
//                let fileExtension = self.getImageExtension(asset: asset) // Assuming this returns "jpeg" or appropriate format
//                return subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension(fileExtension)
//            }
//        } else if asset.mediaType == .video {
//            // For videos, construct the path with a "mov" extension
//            return subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension("mov")
//        } else {
//            // Unsupported media type
//            return nil
//        }
//    }
//
//    // Helper function to estimate copy time based on file size
//    private func estimateCopyTime(fileSize: Int64) -> TimeInterval {
//        let copySpeedInBytesPerSecond: Double = 20_000_000 // Assume an average copying speed (e.g., 20 MB/s)
//        return Double(fileSize) / copySpeedInBytesPerSecond
//    }
//    
//    // MARK: -- Batch bein
//    
//    // MARK: -- Batch End
//}
//
//
//// Extension to divide array into chunks for batch processing
////extension Array {
////    func chunked(into size: Int) -> [[Element]] {
////        stride(from: 0, to: count, by: size).map {
////            Array(self[$0..<Swift.min($0 + size, count)])
////        }
////    }
////}
//
//
////class BackupProgressManager {
////    var totalAssets: Int
////    private var completedAssets: Int = 0
////    private var currentAssetProgress: Double = 0.0
////    private var totalCopyTime: TimeInterval = 0.0 // Track total copy time
////    private var totalBytesCopied: Int64 = 0 // Track total bytes copied
////    
////    init(totalAssets: Int) {
////        self.totalAssets = totalAssets
////    }
////
////    // Update single asset progress
////    func updateAssetProgress(_ progress: Double) {
////        currentAssetProgress = progress
////    }
////
////    // Call this method when a single asset copy completes
////    func assetExportCompleted(fileSize: Int64, copyDuration: TimeInterval) {
////        completedAssets += 1
////        totalBytesCopied += fileSize
////        totalCopyTime += copyDuration
////        currentAssetProgress = 0.0
////    }
////
////    // Get single asset progress
////    func getSingleAssetProgress() -> Double {
////        return currentAssetProgress
////    }
////
////    // Get overall progress (completed assets + current asset's progress)
////    func getOverallProgress() -> Double {
////        let totalProgress = Double(completedAssets) + currentAssetProgress
////        return totalProgress / Double(totalAssets)
////    }
////
////    // Get remaining files
////    func getRemainingAssets() -> Int {
////        return totalAssets - completedAssets
////    }
////
////    // Get real-time copy speed (in bytes per second)
//////    func getRealTimeCopySpeed() -> Double {
//////        return totalBytesCopied > 0 && totalCopyTime > 0 ? Double(totalBytesCopied) / totalCopyTime : 0.0
//////    }
////    
////    // Calculate the real-time copy speed for a specific file
////    func getRealTimeCopySpeed(fileSize: Int64, copyTime: TimeInterval) -> Double {
////        return fileSize > 0 && copyTime > 0 ? Double(fileSize) / copyTime : 0.0
////    }
////    
////    // Calculate the average copy speed for all completed assets
////    func getAverageCopySpeed() -> Double {
////        return totalBytesCopied > 0 && totalCopyTime > 0 ? Double(totalBytesCopied) / totalCopyTime : 0.0
////    }
////}
