//
//  LXPhotoBackupManager.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/3.
//
import Photos
import Foundation
import SDWebImageWebPCoder

// 照片文件类型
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

// 视频文件类型
enum VideoFormat: String {
    case hevc = "hevc"
    case h264 = "h264"
    case mov = "mov"
    case mp4 = "mp4"
}

// 备份状态
enum BackupStatus: Equatable {
    case idle
    case checking // 正在扫描中
    case checkDone // New status to indicate checking is done and system is ready to scan
    case scanning // 仅自动备启用scan
    case pending // 未开自动备份时，只计算文件数量 ，也不扫描文件，已完成扫描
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
    static let photobackTransferQueue: DispatchQueue = DispatchQueue.global(qos: .utility)
}

// 相册备份管理类
class LXPhotoBackupManager {

    // Singleton instance
    static let shared = LXPhotoBackupManager()
    private let imageManager = PHCachingImageManager()
    private let fileManager = FileManager.default
    private var backedUpIdentifiers = Set<String>()
    private var unbackedAssets: [MediaItem] = []
    
    // 新增：等待备份的资产列表
    private var pendingBackupAssets: [MediaItem] = []
    // Change the protection level of currentBackupStatus from private to internal/private(set) so it can be read externally
    private var _currentBackupStatus: BackupStatus = .idle
    private var _isCancelled: Bool = false // 新增的取消标识
    
    private let writeBufferSize = 1024 * 1024 // 256 KB
    
    var isCancelled: Bool {
        get {
            return PhotoBackupQueueManager.photobackTransferQueue.sync {
                return _isCancelled
            }
        }
        set {
            PhotoBackupQueueManager.photobackTransferQueue.sync {
                self._isCancelled = newValue
                print("[isCancelled--SET] Changed to \(newValue)")
            }
        }
    }
    
    // 使用DispatchQueue.global来保护 currentBackupStatus 的读写操作
    var currentBackupStatus: BackupStatus {
        get {
            let status = PhotoBackupQueueManager.photobackTransferQueue.sync {
                return _currentBackupStatus
            }
//            print("[currentBackupStatus--GET] Current Status: \(status)")
            return status
        }
        set {
            PhotoBackupQueueManager.photobackTransferQueue.sync {
                print("[currentBackupStatus--SET] Changing from \(self._currentBackupStatus) to \(newValue)")
                if newValue == .backuping {
                    print("[currentBackupStatus--SET] Backup in progress, stopping Scan and Sync.")
                    LXExternalSSDMediaAccess.shared.stopScanAndSyncMediaFiles()
                }
                self._currentBackupStatus = newValue
                
                // 发送通知，确保切换到主线程
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .currentBackupStatusChanged, object: self, userInfo: ["newStatus": newValue])
                    print("[currentBackupStatus--NOTIFICATION] Notification posted for status: \(newValue)")
                }
            }
        }
    }
    
    // 获取等待备份的资产列表（线程安全）
    func getPendingBackupAssets() -> [MediaItem] {
        return PhotoBackupQueueManager.photobackTransferQueue.sync {
            return self.pendingBackupAssets
        }
    }
    
    private var activeInputStreams: [InputStream] = []
    private var activeOutputStreams: [OutputStream] = []
    private let streamAccessQueue = DispatchQueue(label: "com.backup.streamAccessQueue", qos: .userInteractive)
            
    private init() {}
    
    /// 在外接盘目录下搜索存放备份文件的目录，如果没有就创建，如果已经有改目录则直接返回 URL
//    func createOrRetrieveBackupFolderInSSD(usbURL: URL) -> URL {
//        // 存放备份文件的根目录文件夹名称
//        let rootBackupFolderName = LXPhotoBackupManager.shared.generateBackupFolderName()
//        // 外接盘下完整的备份文件夹路径
//        let backupFolderURL = usbURL.appendingPathComponent(rootBackupFolderName)
//        // 请求问该 URL 的资源
//        if usbURL.startAccessingSecurityScopedResource() {
//            defer {
//                // 调用 stopAccessingSecurityScopedResource 释放资源
//                usbURL.stopAccessingSecurityScopedResource()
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
//            // 无法访问外接盘的目录
//            print("Failed to access the security-scoped resource.")
//            return URL(string: "-")! // Return an invalid URL on failure
//        }
//    }
    
    func createOrRetrieveBackupFolderInSSD(usbURL: URL) -> URL {
        // 获取备份文件夹路径
        let rootBackupFolderName = LXPhotoBackupManager.shared.generateAlbumBackupFolderName()
        let rootBackupFolderURL = usbURL.appendingPathComponent(rootBackupFolderName)
        
        // 请求访问安全作用域资源
        if usbURL.startAccessingSecurityScopedResource() {
            defer {
                usbURL.stopAccessingSecurityScopedResource() // 释放资源
            }
            
            do {
                // 检查主备份文件夹是否存在
                if !fileManager.fileExists(atPath: rootBackupFolderURL.path) {
                    try fileManager.createDirectory(at: rootBackupFolderURL, withIntermediateDirectories: true, attributes: nil)
                    print("[createOrRetrieveBackupFolderInSSD] Root backup folder created at \(rootBackupFolderURL)")
                } else {
                    print("[createOrRetrieveBackupFolderInSSD] Root backup folder already exists at \(rootBackupFolderURL)")
                }
                
                // 为主备份文件夹创建 .metadata_never_index 文件
                try configureBackupFolder(backupFolderURL: rootBackupFolderURL)
                return rootBackupFolderURL
            } catch {
                print("[createOrRetrieveBackupFolderInSSD] Error: \(error.localizedDescription)")
                return URL(string: "-")! // 返回无效 URL 以指示失败
            }
        } else {
            print("Failed to access the security-scoped resource.")
            return URL(string: "-")! // 返回无效 URL 以指示失败
        }
    }
    
    func configureBackupFolder(backupFolderURL: URL) throws {
        // 1. 添加 .metadata_never_index 文件
        let metadataFileURL = backupFolderURL.appendingPathComponent(".metadata_never_index")
        if !fileManager.fileExists(atPath: metadataFileURL.path) {
            fileManager.createFile(atPath: metadataFileURL.path, contents: nil, attributes: nil)
            print("[configureBackupFolder] .metadata_never_index file created at \(metadataFileURL.path)")
        } else {
            print("[configureBackupFolder] .metadata_never_index file already exists.")
        }
        
        // 2. 设置 NSURLIsExcludedFromBackupKey 属性
        var mutableBackupFolderURL = backupFolderURL // 创建可变副本
        var resourceValues = try mutableBackupFolderURL.resourceValues(forKeys: [.isExcludedFromBackupKey])
        if resourceValues.isExcludedFromBackup != true {
            resourceValues.isExcludedFromBackup = true
            try mutableBackupFolderURL.setResourceValues(resourceValues) // 修改可变副本的属性
            print("[configureBackupFolder] Backup folder excluded from Spotlight indexing.")
        } else {
            print("[configureBackupFolder] Backup folder already excluded from Spotlight indexing.")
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
                    // Configure year, month, and day folders
                    try configureBackupFolder(backupFolderURL: yearFolderURL)
                    try configureBackupFolder(backupFolderURL: monthFolderURL)
                    try configureBackupFolder(backupFolderURL: dayFolderURL)
                    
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
    
    // Method to clear unbacked assets asynchronously
    private func clearUnbackedAssets() {
        PhotoBackupQueueManager.photobackTransferQueue.sync { [weak self] in
            guard let self = self else { return }
            print(message: "[clearUnbackedAssets]-- \(self.unbackedAssets.count)")
            self.unbackedAssets.removeAll()
        }
    }
    
    func updateUnbackedAssets(with newItems: [MediaItem]) {
        PhotoBackupQueueManager.photobackTransferQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
//            self.unbackedAssets = newItems.filter { !$0.isBackupCompleted }
            self.unbackedAssets = newItems
            print("[unbackedAssets-updateUnbackedAssets] Updated \(self.unbackedAssets.count) items.  newItems:\(newItems.count)")
        }
    }
    
    // Asynchronous method to retrieve saved unbacked assets
    func getUnbackedAssets(completion: @escaping ([MediaItem]) -> Void) {
        PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
            guard let self = self else { return }
            
            print(message: "[unbackedAssets-getUnbackedAssets-before]-- \(unbackedAssets.count)")
            // Filter assets to get only unbacked ones
//            let unbackedAssets = self.unbackedAssets.filter { !$0.isBackupCompleted }
            let unbackedAssets = self.unbackedAssets.filter { $0.backupStatus != .backupCompleted }
            print(message: "[unbackedAssets-getUnbackedAssets-after]-- \(unbackedAssets.count)")
//            completion(unbackedAssets)
            DispatchQueue.main.async {
                completion(unbackedAssets)
            }
        }
    }
    
    // 添加新发现的资源到 pendingBackupAssets 列表中
    func addToPendingBackupAssets(_ newItems: [MediaItem]) {
        PhotoBackupQueueManager.photobackTransferQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }

            print("[addToPendingBackupAssets] newItems: \(newItems.count)")
            // 仅添加未存在于 pendingBackupAssets 和 unbackedAssets 的 items
            let filteredItems = newItems.filter { newItem in
                !self.pendingBackupAssets.contains(where: { $0.asset?.localIdentifier == newItem.asset?.localIdentifier }) &&
                !self.unbackedAssets.contains(where: { $0.asset?.localIdentifier == newItem.asset?.localIdentifier })
            }
            
            if !filteredItems.isEmpty {
                self.pendingBackupAssets.append(contentsOf: filteredItems)
                print("[addToPendingBackupAssets] Added \(filteredItems.count) new unique items. Total pending: \(self.pendingBackupAssets.count)")
            } else {
                print("[addToPendingBackupAssets] No new unique items to add.")
            }
        }
    }
    
    // 同步 pendingBackupAssets 到 unbackedAssets 列表中，并在完成时返回 unbackedAssets
    func syncPendingBackupAssets(completion: (([MediaItem]) -> Void)? = nil) {
        PhotoBackupQueueManager.photobackTransferQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }

            let initialUnbackedCount = self.unbackedAssets.count
            print("[syncPendingBackupAssets] Start syncing. Initial unbackedAssets count: \(initialUnbackedCount)")
            print("[syncPendingBackupAssets] Pending assets count: \(self.pendingBackupAssets.count)")

            // 打印 pendingBackupAssets 中的 localIdentifier
            for asset in self.pendingBackupAssets {
                print("[syncPendingBackupAssets] Pending asset ID: \(asset.asset?.localIdentifier ?? "unknown")")
            }

            let filteredItems = self.pendingBackupAssets.filter { pendingItem in
                !self.unbackedAssets.contains(where: { $0.asset?.localIdentifier == pendingItem.asset?.localIdentifier })
            }

            if !filteredItems.isEmpty {
                self.unbackedAssets.append(contentsOf: filteredItems)
                print("[syncPendingBackupAssets] Synced \(filteredItems.count) items. New unbackedAssets count: \(self.unbackedAssets.count)")
            } else {
                print("[syncPendingBackupAssets] No new items to sync.")
            }

            // 清空 pendingBackupAssets
            self.pendingBackupAssets.removeAll()
            print("[syncPendingBackupAssets] Cleared pendingBackupAssets.")

            // 计算最终唯一数量，确保没有重复
            let uniqueCount = Set(self.unbackedAssets.map { $0.asset?.localIdentifier ?? "" }).count
            print("[syncPendingBackupAssets] Final unique unbackedAssets count: \(uniqueCount), Expected: \(self.unbackedAssets.count)")

            DispatchQueue.main.async {
                completion?(self.unbackedAssets)
            }
        }
    }
    
    // Method to clear cache safely (clearing unbackedAssets)
    func clearCache() {
        PhotoBackupQueueManager.photobackTransferQueue.sync {
            self.clearUnbackedAssets()
            self.pendingBackupAssets.removeAll()
            self.backedUpIdentifiers.removeAll()
        }
    }
    
    // 生成存放备份文件的文件夹名称
    func generateAlbumBackupFolderName() -> String {
        let deviceModel = UIDevice.current.modelName // This will get the phone model, e.g., iPhone15
        let backupFolderName = "TempFiles.noindex/Lexar Photos Backup/" + deviceModel
        return backupFolderName
    }
        
    
    // MARK: -- 清理操作
    // Helper method to cancel file operations
//    private func cancelFileOperations() {
//        streamAccessQueue.async {
//            self.activeInputStreams.forEach { inputStream in
//                inputStream.close()
//            }
//            self.activeInputStreams.removeAll()
//            print("[cancelBackup] All InputStreams closed and cleaned up")
//            
//            self.activeOutputStreams.forEach { outputStream in
//                outputStream.close()
//            }
//            self.activeOutputStreams.removeAll()
//            print("[cancelBackup] All OutputStreams closed and cleaned up")
//        }
//    }
    
    // 同步清除
    private func cancelFileOperations() {
        print("[cancelFileOperations] Starting to cancel all streams.")
        
        // 确保所有操作在线程安全的环境中执行
        streamAccessQueue.sync {
            // 关闭所有输入流
            for inputStream in activeInputStreams {
                if inputStream.streamStatus == .open || inputStream.streamStatus == .reading {
                    inputStream.close()
                    print("[cancelFileOperations] InputStream \(inputStream) closed.")
                }
            }
            activeInputStreams.removeAll()
            print("[cancelFileOperations] All InputStreams closed and cleared.")
            
            // 关闭所有输出流
            for outputStream in activeOutputStreams {
                if outputStream.streamStatus == .open || outputStream.streamStatus == .writing {
                    outputStream.close()
                    print("[cancelFileOperations] OutputStream \(outputStream) closed.")
                }
            }
            activeOutputStreams.removeAll()
            print("[cancelFileOperations] All OutputStreams closed and cleared.")
        }
        
        print("[cancelFileOperations] Stream cleanup completed.")
    }
    
    // 取消备份并退出
    func cancel() {
        guard !self.isCancelled else {
            print("[LXPhotoBackupManager] Backup task already canceled. Skipping redundant cleanup.")
            return
        }
        
        print("[LXPhotoBackupManager] Backup task canceled and resources cleared.")
        
        self.isCancelled = true // 设置取消标识
        
        // Call the method to leave and clear all dispatch groups
        cancelFileOperations()
        
        // 清理缓存
        clearCache()
    }

    
    // 全局重置方法，清空状态和所有相关属性
    func reset() {
        // TODO:Comic 这里如果快速进退可能会出现问题
        self.isCancelled = false
        self.currentBackupStatus = .idle
        print("[currentBackupStatus--idle] reset: .idle")
        print("[reset] Backup status has been reset to idle.")
    }
    
    // MARK: --
    // MARK: -- Database ,扫描数据库，清理脏数据
    func scanDatabaseAndReset(completion: @escaping (_ needRefreshData: Bool) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            // 提前检查取消状态
            guard !self.isCancelled else {
                print("[scanDatabaseAndReset] Operation cancelled before start.")
                completion(false)
                return
            }
            
            let startTime = Date() // 记录开始时间
            var needRefreshData = false // 默认不需要刷新
            
            do {
                // 获取当前磁盘 ID
                guard let diskId = LXExternalSSDMediaAccess.shared.getCurrentDiskId() else {
                    print("[scanDatabaseAndReset] No disk ID available.")
                    DispatchQueue.main.async {
                        completion(false) // 无磁盘 ID，不需要刷新
                    }
                    return
                }
                
                // Step 1: 获取所有未删除的记录
                let records = try LXFileDAO.shared.fetchAllRecords(diskId: diskId).records
                
                // Step 2: 检查文件是否存在
                var toUpdate: [Int64] = []
                for record in records {
                    // 在循环中检查取消状态
                    guard !self.isCancelled else {
                        print("[scanDatabaseAndReset] Operation cancelled during record scanning.")
                        completion(false)
                        return
                    }
                    
                    let baseURL = URL(fileURLWithPath: record.filePath)
                    let fileName = record.fileName
                    let mediaType = MediaItemType(intValue: record.mediaItemType)
                    
                    // 根据类型构建 fileURL
                    var fileURL: URL
                    switch mediaType {
                    case .MediaItem_image:
                        fileURL = baseURL.appendingPathComponent(fileName).appendingPathExtension("jpeg")
                    case .MediaItem_livephoto:
                        fileURL = baseURL.appendingPathComponent(fileName).appendingPathExtension("jpeg")
                    case .MediaItem_video:
                        fileURL = baseURL.appendingPathComponent(fileName).appendingPathExtension("mov")
                    default:
                        fileURL = baseURL.appendingPathComponent(fileName)
                    }
                    
                    // 检查文件是否存在
                    if !FileManager.default.fileExists(atPath: fileURL.path) {
                        toUpdate.append(record.id ?? 0) // 记录需要更新的 ID
                    }
                }
                
                // Step 3: 更新数据库状态
                if !toUpdate.isEmpty {
                    try LXFileDAO.shared.softDelete(recordIDs: toUpdate)
                    needRefreshData = true // 如果有更新，标记需要刷新
                    print("[scanDatabaseAndReset] Updated \(toUpdate.count) records as deleted.")
                }
            } catch {
                print("[scanDatabaseAndReset] Error: \(error)")
            }
            
            // 记录结束时间并计算耗时
            let endTime = Date()
            let elapsedTime = endTime.timeIntervalSince(startTime)
            print("[scanDatabaseAndReset] Execution time: \(elapsedTime) seconds.")
            
            // 调用完成回调，返回是否需要刷新数据
            DispatchQueue.main.async {
                completion(needRefreshData)
            }
        }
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
        
        //[TODO:性能优化] 从系统相册和数据库中取出来的数据已经进行排序，性能更好，这里不用再排序，待验证完，删除这段逻辑
        // Step 2: Sort filtered items in descending order of creationDate
//        let sortedMediaItems = filteredItems.sorted { $0.creationDate > $1.creationDate }
        
        // Step 3: Group sorted items by the formatted date key (day, month, or year)
        var groupedItems = [String: [MediaItem]]()
        for item in filteredItems {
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
    
    // 检查Asset数据是否存在，
    func requestAssetData(_ assets: [PHAsset], completion: @escaping ([PHAsset]) -> Void) {
        let dispatchGroup = DispatchGroup()
        var availableAssets: [PHAsset] = []
        let accessQueue = DispatchQueue(label: "com.lexar.requestAssetData")
        
        for asset in assets {
            dispatchGroup.enter()
            let options = PHImageRequestOptions()
            options.isNetworkAccessAllowed = false
            options.deliveryMode = .highQualityFormat
            
            PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { _, _, _, info in
                if let isInCloud = info?[PHImageResultIsInCloudKey] as? Bool, isInCloud {
                    print("[requestAssetData]--Asset \(asset.localIdentifier) is in iCloud, skipping.")
                } else {
                    accessQueue.async {
                        availableAssets.append(asset)
                    }
                }
                dispatchGroup.leave()
            }
        }
        
        dispatchGroup.notify(queue: .main) {
            completion(availableAssets)
        }
    }
}

extension LXPhotoBackupManager {
    func backupPhotosToSSD_V2(
        _ mediaItems: [MediaItem],
        diskPath: URL,
        inputProgressManager: BackupProgressManager? = nil,
        progressHandler: @escaping (String, Double, Int, Int, Double, String) -> Void,
        completion: @escaping (Bool, Error?) -> Void,
        sizeCompletion: @escaping (Int64) -> Void  // 新增参数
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
            
            // 如果传入的 progressManager 是空的，就创建一个新的
            let progressManager = inputProgressManager ?? BackupProgressManager(totalAssets: mediaItems.count)
            
            // 计算文件大小 Start the size calculation asynchronously
            self.calculateTotalSize(for: mediaItems) { totalSize in
                // 记录总大小
                progressManager.updateTotalSize(totalSize)
                print(message: "[backupPhotosToSSD_V2] 总大小计算完成：\(totalSize) 字节")
                
                DispatchQueue.main.async {
                    sizeCompletion(totalSize)
                }
            }
            
            // 启用并发线程
            let dispatchGroup = DispatchGroup()
            
            // 开始备份
            self.backupPhotosToSSD_V2_Internal(
                mediaItems,
                diskPath: diskPath,
                progressManager: progressManager,
                dispatchGroup: dispatchGroup,
                progressHandler: { identifier, overallProgress, completedItems, remainingItems, realTimeSpeed, averageSpeed in
                    
                    let remainingTime = self.calculateRemainingTime(
                        totalSize: progressManager.getTotalSize(),
                        progress: progressManager.getOverallProgress(),
                        speed: realTimeSpeed
                    )
                    progressHandler(identifier, overallProgress, completedItems, remainingItems, realTimeSpeed, remainingTime)
                },
                completion: { success, error in
                    // Set status to backupDone once the internal process is complete
                    self.currentBackupStatus = .backupDone // 设置状态为已完成
                    // 备份完清空备份列表
                    self.clearUnbackedAssets()
                    
                    print(message: "totalAssets: \(progressManager.totalAssets) getCompletedAssets: \(progressManager.getCompletedAssets()) mediaItems :\(mediaItems.count) ")
                    
                    // 强制提交最后一批记录
                    LXFileDAO.shared.flushNow {
                        print("[backupPhotosToSSD_V2-flushNow] 备份完成，强制提交最后一批PendingRecords")
                    }
                    if success {
                        if progressManager.totalAssets == progressManager.getCompletedAssets() {
                            // 所有任务成功完成
                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": mediaItems.count])
                        } else {
                            // 部分任务失败
                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": mediaItems.count - progressManager.totalAssets, "total": mediaItems.count])
                        }
                        completion(true, nil)
                    } else {
                        // 发生错误
                        let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "Backup failed with errors."])
                        NotificationCenter.default.post(name: .backupFailed, object: nil, userInfo: ["error": error])
                        completion(false, error)
                    }
                }
            )
        }
    }
    
    private func backupPhotosToSSD_V2_Internal(
        _ mediaItems: [MediaItem],
        diskPath: URL,
        progressManager: BackupProgressManager,
        dispatchGroup: DispatchGroup,
        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
        completion: @escaping (Bool, Error?) -> Void
    ) {
        var overallCompletedItems = 0
        var failedItems = 0
        
        // 获取设备核心数
        let processorCount = ProcessInfo.processInfo.processorCount

        // 根据核心数设置并发线程数，默认设置为核心数，但最多设置为4个并发线程
        let maxConcurrentOperations = min(processorCount, 4)
        let semaphore = DispatchSemaphore(value: maxConcurrentOperations)  // 设置信号量
        
        for mediaItem in mediaItems {
            autoreleasepool { // 使用 autoreleasepool 来管理内存
                // 检查是否取消任务
                guard !self.isCancelled else {
                    print("[backupPhotosToSSD_V2_Internal] Operation cancelled. Stopping backup.")
                    completion(false, NSError(domain: "BackupError", code: 2, userInfo: [NSLocalizedDescriptionKey: "Backup was cancelled."]))
                    return
                }
                
                let identifier = mediaItem.asset?.localIdentifier ?? ""
                
//                if backedUpIdentifiers.contains(identifier) {
//                    print("[backupPhotosToSSD_V2_Internal] 如果已备份，则跳过: identifier:\(identifier).")
//                    continue // 如果已备份，则跳过
//                }
                
                // 开始进入并发任务
                dispatchGroup.enter()
                
                // 发送通知，标记开始备份此 `asset`
                NotificationCenter.default.post(name: .singleAssetBackupStarted, object: nil, userInfo: [
                    "identifier": identifier
                ])
                
                // 控制并发
                semaphore.wait()  // 等待信号量

                
                // 打印耗时开始
                let startTime = Date()
                
                // 处理不同类型的媒体项
                switch mediaItem.mediaItemType {
                case .MediaItem_image:
                    self.backupImage_V2(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
                        let averageSpeed = progressManager.getRealTimeCopySpeed()
                        let progress = progressManager.getOverallProgress()
                        progressHandler(identifier, progress, overallCompletedItems, mediaItems.count - overallCompletedItems, averageSpeed, averageSpeed)
                    }) { success in
                        self.handleBackupCompletion(
                            success: success,
                            identifier: identifier,
                            mediaItem: mediaItem,
                            progressManager: progressManager,
                            overallCompletedItems: &overallCompletedItems,
                            failedItems: &failedItems,
                            progressHandler: progressHandler
                        )
                        dispatchGroup.leave()
                        semaphore.signal()  // 完成后释放信号量
                    }
                    
                case .MediaItem_livephoto:
                    self.backupLivePhoto_V3(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
                        let averageSpeed = progressManager.getRealTimeCopySpeed()
                        let progress = progressManager.getOverallProgress()
                        progressHandler(identifier, progress, overallCompletedItems, mediaItems.count - overallCompletedItems, averageSpeed, averageSpeed)
                    }) { success in
                        self.handleBackupCompletion(
                            success: success,
                            identifier: identifier,
                            mediaItem: mediaItem,
                            progressManager: progressManager,
                            overallCompletedItems: &overallCompletedItems,
                            failedItems: &failedItems,
                            progressHandler: progressHandler
                        )
                        dispatchGroup.leave()
                        semaphore.signal()  // 完成后释放信号量
                    }
                    
                case .MediaItem_video:
                    self.backupVideo_V2(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
                        let averageSpeed = progressManager.getRealTimeCopySpeed()
                        let progress = progressManager.getOverallProgress()
                        progressHandler(identifier, progress, overallCompletedItems, mediaItems.count - overallCompletedItems, averageSpeed, averageSpeed)
                    }) { success in
                        self.handleBackupCompletion(
                            success: success,
                            identifier: identifier,
                            mediaItem: mediaItem,
                            progressManager: progressManager,
                            overallCompletedItems: &overallCompletedItems,
                            failedItems: &failedItems,
                            progressHandler: progressHandler
                        )
                        dispatchGroup.leave()
                        semaphore.signal()  // 完成后释放信号量
                    }
                    
                default:
                    dispatchGroup.leave() // 不支持的媒体类型
                    semaphore.signal()  // 完成后释放信号量
                }
            }// autoreleasepool 结束
        }
        
        // TODO:Comic[dispatchGroup]移动
        dispatchGroup.notify(queue: .main) {
            overallCompletedItems = progressManager.getCompletedAssets()
            failedItems = progressManager.getFailedAssets()
            print(message: "[dispatchGroup.notify] overallCompletedItems:\(overallCompletedItems) failedItems:\(failedItems) totalAssets:\(progressManager.totalAssets)")
            if overallCompletedItems + failedItems == progressManager.totalAssets {
                // Call the completion handler once all items are processed
                if failedItems == 0 {
                    completion(true, nil)
                } else {
                    let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "Some items failed to back up."])
                    completion(false, error)
                }
            }
        }
    }
    
    private func handleBackupCompletion(
        success: Bool,
        identifier: String,
        mediaItem: MediaItem,
        progressManager: BackupProgressManager,
        overallCompletedItems: inout Int,
        failedItems: inout Int,
        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void
    ) {
        if success {
            progressManager.assetExportCompleted()
            overallCompletedItems += 1
            
            // 备份完资源，写入到数据库中
            LXFileDAO.shared.insertRecord(with: mediaItem) {
                // 先打印日志，放到insert队列
            }
        } else {
            // Track failed items
            failedItems += 1
            progressManager.assetExportFailed()
        }
    }
    
    // Helper function for streaming resource to disk
    private func writeResourceToDisk(
        resource: PHAssetResource,
        to fileUrl: URL,
        estimatedSize: Int64,
        mediaItem: MediaItem, // 新增的参数
        progressManager: BackupProgressManager, // 新增参数
        progressHandler: @escaping (Double, Double) -> Void,
        completion: @escaping (Bool) -> Void
    ) {
        // 构建假magicNumber
        let magicNumberLength = 16
        let fakeMagicNumber = Data(repeating: 0xFF, count: magicNumberLength) // 假的 Magic Number
        var originalMagicNumber = Data()
        
        guard let outputStream = OutputStream(url: fileUrl, append: false) else {
            PhotoBackupQueueManager.photobackTransferQueue.async {
                completion(false)
            }
            return
        }
        outputStream.open()
        self.addActiveStreams(inputStream: nil, outputStream: outputStream)
        
        let bufferSize = self.writeBufferSize
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }
        
        // 记录总写入字节数
        var totalBytesCopied: Int64 = 0
        let startTime = Date()
        var writeError: NSError?
        
        PHAssetResourceManager.default().requestData(for: resource, options: nil, dataReceivedHandler: { (data) in
            var dataToWrite = data
            // Step 1: 保存原始 Magic Number 并替换为假数据
            if originalMagicNumber.isEmpty {
                originalMagicNumber = dataToWrite.prefix(magicNumberLength)
                dataToWrite.replaceSubrange(0..<magicNumberLength, with: fakeMagicNumber)
            }
                 
            // Step 2: 写入数据
            dataToWrite.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
                guard let baseAddress = bytes.baseAddress else { return }
                let bytePointer = baseAddress.assumingMemoryBound(to: UInt8.self)
                let bytesToWrite = bytes.count
                
                var bytesWritten = 0
                while bytesWritten < bytesToWrite {
                    let writeCount = outputStream.write(bytePointer.advanced(by: bytesWritten), maxLength: bytesToWrite - bytesWritten)
                    if writeCount < 0 {
                        print("[writeResourceToDisk] Error writing to output stream, status: \(outputStream.streamStatus), error: \(String(describing: outputStream.streamError))")
                        
//                        // 写入失败处理
//                        if let error = outputStream.streamError as NSError? {
//                            PhotoBackupQueueManager.photobackTransferQueue.async {
//                                self.handleErrorDuringTransfer(error: error)
//                            }
//                        }
//
//                        self.removeActiveStreams(inputStream: nil, outputStream: outputStream)
//                        outputStream.close()
//                        PhotoBackupQueueManager.photobackTransferQueue.async {
//                            completion(false)
//                        }
//                        return
                        
                        writeError = outputStream.streamError as NSError?
                                           break
                    }
                    bytesWritten += writeCount
                    totalBytesCopied += Int64(writeCount)
                    
                    let progress = Double(totalBytesCopied) / Double(estimatedSize)
                    let elapsedTime = Date().timeIntervalSince(startTime)
                    let speed = elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
                
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        // 调用 progressManager 更新复制的字节数
                        progressManager.updateCopiedBytes(bytesWritten: Int64(writeCount))
                        progressHandler(progress, speed)
                    }
                }
            }
            
            if let error = writeError {
                self.handleStreamError(outputStream: outputStream, mediaItem: mediaItem, completion: completion)
                return
            }
        }) { error in
            //            self.removeActiveStreams(inputStream: nil, outputStream: outputStream)
            //            outputStream.close()
            //            if let error = error {
            //                print("[writeResourceToDisk] Error writing resource: \(error.localizedDescription)")
            //                // 写入失败处理
            //                if let error = outputStream.streamError as NSError? {
            //                    self.handleErrorDuringTransfer(error: error)
            //                }
            //
            //                PhotoBackupQueueManager.photobackTransferQueue.async {
            //                    completion(false)
            //                }
            //
            //            }
            
            if let error = error {
                self.handleStreamError(outputStream: outputStream, mediaItem: mediaItem, completion: completion)
                return
            }
            
            self.removeActiveStreams(inputStream: nil, outputStream: outputStream)
            outputStream.close()
            
            // 恢复原始 Magic Number
            do {
                try self.restoreMagicNumber(for: fileUrl, originalMagicNumber: originalMagicNumber)
                
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    completion(true)
                }
            } catch {
                print("Failed to restore Magic Number: \(error.localizedDescription)")
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    completion(false)
                }
            }
        }
    }
    
    // livephoto备份，有两个资源文件
    private func backupLivePhoto_V3(
        _ mediaItem: MediaItem,
        to ssdUrl: URL,
        progressManager: BackupProgressManager, // 新增参数
        progressHandler: @escaping (Double, Double) -> Void,
        completion: @escaping (Bool) -> Void
    ) {
        autoreleasepool { // 添加 autoreleasepool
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
            let imageFileUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension("jpeg.tmp")
            let videoFileUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension("mov.tmp")
            let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
            
            mediaItem.updateBackupStatus(.waitingForBackup)
            
            // 使用计数器来跟踪任务完成状态backupPhotosToSSD_V2_Internal
            var completedTasks = 0
            var successImage = false
            var successVideo = false
            
            // 写入图片
            writeResourceToDisk(resource: imageResource, to: imageFileUrl, estimatedSize: estimateImageSize(asset), mediaItem: mediaItem, progressManager: progressManager) { progress, speed in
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
            writeResourceToDisk(resource: videoResource, to: videoFileUrl, estimatedSize: estimateVideoSize(asset), mediaItem: mediaItem, progressManager: progressManager) { progress, speed in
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
        }// autoreleasepool 结束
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
            // 去掉 .tmp 后缀，得到最终文件路径
            let finalImageFileUrl = imageFileUrl.deletingPathExtension() // 去掉 .tmp
            let finalVideoFileUrl = videoFileUrl.deletingPathExtension() // 去掉 .tmp
            
            var success = true
            
            // 重命名图片文件
            do {
                try self.fileManager.moveItem(at: imageFileUrl, to: finalImageFileUrl)
//                try self.fileManager.replaceItemAt(imageFileUrl, withItemAt: finalImageFileUrl)
                mediaItem.imgUrl = finalImageFileUrl
            } catch {
                print("Failed to rename image file-[LivePhoto]: \(error.localizedDescription)")
                success = false
            }
            
            // 重命名视频文件
            do {
                try self.fileManager.moveItem(at: videoFileUrl, to: finalVideoFileUrl)
//                try self.fileManager.replaceItemAt(videoFileUrl, withItemAt: finalVideoFileUrl)
                mediaItem.videoUrl = finalVideoFileUrl
            } catch {
                print("Failed to rename video file-[LivePhoto]: \(error.localizedDescription)")
                success = false
            }
            
            // 如果文件移动成功，设置文件创建日期
            if success {
                do {
                    try self.setFileCreationDate(filePath: finalImageFileUrl.path, creationDate: creationDate)
                    try self.setFileCreationDate(filePath: finalVideoFileUrl.path, creationDate: creationDate)
                } catch {
                    print(message: "[backupLivePhoto_V3] Failed to set creation date: \(error.localizedDescription)")
                }
                
                mediaItem.updateBackupStatus(.backupCompleted)
                completion(true)
            } else {
                mediaItem.updateBackupStatus(.backupFailed)
                completion(false)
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
        autoreleasepool {  // 在整个备份过程中使用 autoreleasepool 来帮助管理内存
            // Cancelling判断，不再执行新任务
            guard !self.isCancelled else {
                completion(false)
                return
            }
            
            let asset = mediaItem.asset ?? PHAsset()
            
            let options = PHImageRequestOptions()
            options.deliveryMode = .fastFormat
            options.isSynchronous = false
            options.isNetworkAccessAllowed = false
            
            let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
            let fileExtension = getImageExtension(asset: asset)
            //        let imageSaveUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension(fileExtension)
            let temporaryFileUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension("\(fileExtension).tmp") // 临时文件名加 .tmp 后缀
            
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
                
                let magicNumberLength = 16
                let fakeMagicNumber = Data(repeating: 0x00, count: magicNumberLength) // 临时无效的 Magic Number
                
                // 修改 Magic Number
                var dataToWrite = imageData
                let originalMagicNumber = dataToWrite.prefix(magicNumberLength)
                dataToWrite.replaceSubrange(0..<magicNumberLength, with: fakeMagicNumber)
                
                
                // 打开输入和输出流进行数据写入
                let fileSize = Int64(dataToWrite.count)
                let inputStream = InputStream(data: dataToWrite)
                inputStream.open()
                
                guard let outputStream = OutputStream(url: temporaryFileUrl, append: false) else {
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                        completion(false)
                    }
                    return
                }
                
                outputStream.open()
                self.addActiveStreams(inputStream: inputStream, outputStream: outputStream)
                
                let bufferSize = self.writeBufferSize // 256 KB buffer size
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
                            // 写入失败处理
                            self.handleStreamError(outputStream: outputStream, mediaItem: mediaItem, completion: completion)
                            return
                        }
                    } else if bytesRead < 0 {
                        print("Error reading image chunk from source")
                        self.handleStreamError(inputStream: inputStream, mediaItem: mediaItem, completion: completion)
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
                //            PhotoBackupQueueManager.photobackTransferQueue.async {
                //                mediaItem.imgUrl = temporaryFileUrl
                //            }
                mediaItem.imgUrl = temporaryFileUrl
                
                // 备份完修改临时文件为原文后缀名
                let finalFileUrl = temporaryFileUrl.deletingPathExtension()
                do {
                    try self.restoreMagicNumber(for: temporaryFileUrl, originalMagicNumber: originalMagicNumber)
                    
                    try self.fileManager.moveItem(at: temporaryFileUrl, to: finalFileUrl) // 重命名为正式文件名
                    mediaItem.imgUrl = finalFileUrl
                } catch {
                    print("Failed to rename file: \(error.localizedDescription)")
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                        completion(false)
                    }
                    return
                }
                
                // Set the creation date, falling back to modificationDate or current date if necessary
                do {
                    try self.setFileCreationDate(filePath: finalFileUrl.path, creationDate: creationDate)
                    //                print("Creation date set to: \(creationDate)")
                } catch {
                    print("Failed to set creation date: \(error.localizedDescription)")
                }
                
                PhotoBackupQueueManager.photobackTransferQueue.async {
                    mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
                    completion(true)
                }
                
            }
        } //autoreleasepool 结束
    }
    
    private func backupVideo_V2(_ mediaItem: MediaItem,
                                to ssdUrl: URL,
                                progressManager: BackupProgressManager, // 增加的参数
                                progressHandler: @escaping (Double, Double) -> Void,
                                completion: @escaping (Bool) -> Void) {
        autoreleasepool {
            guard !self.isCancelled else {
                completion(false)
                return
            }
            
            
            let asset = mediaItem.asset ?? PHAsset()
            
            let options = PHVideoRequestOptions()
            options.deliveryMode = .fastFormat
            options.isNetworkAccessAllowed = false
            options.version = .original
            
            
            let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
            let fileSize = estimateVideoSize(asset)
            
            // Use creationDate, fallback to modificationDate, then fallback to current date
            let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
            let temporaryFileUrl = subSSDUrl.appendingPathComponent(self.safeFileName(asset: asset)).appendingPathExtension("mov.tmp")
            
            mediaItem.updateBackupStatus(.waitingForBackup) // 更新状态为等待备份
            
            
            imageManager.requestAVAsset(forVideo: asset, options: options) { (avAsset, _, _) in
                guard let urlAsset = avAsset as? AVURLAsset else {
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                        completion(false)
                    }
                    return
                }
                
                do{
                    let fakeMagicNumber = Data(repeating: 0xFF, count: 16) // 假的 Magic Number
                    var originalMagicNumber = Data(count: 16)
                    
                    guard let inputStream = InputStream(url: urlAsset.url), let outputStream = OutputStream(url: temporaryFileUrl, append: false) else {
                        mediaItem.updateBackupStatus(.backupFailed)
                        completion(false)
                        return
                    }
                    
                    inputStream.open()
                    outputStream.open()
                    // TODO:Comic 这里想想
                    //                defer {
                    //                    inputStream.close()
                    //                    outputStream.close()
                    //                    self.removeActiveStreams(inputStream: inputStream, outputStream: outputStream)
                    //                }
                    
                    // Step 1: 写入 fakeMagicNumber
                    fakeMagicNumber.withUnsafeBytes { buffer in
                        _ = outputStream.write(buffer.bindMemory(to: UInt8.self).baseAddress!, maxLength: 16)
                    }
                    
                    // Step 2: 读取并保存 originalMagicNumber
                    let skipBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 16)
                    defer { skipBuffer.deallocate() }
                    
                    let bytesRead = inputStream.read(skipBuffer, maxLength: 16)
                    if bytesRead == 16 {
                        originalMagicNumber = Data(bytes: skipBuffer, count: 16)
                    } else {
                        throw NSError(domain: "InputStreamError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to read original Magic Number"])
                    }
                    
                    // Step 3: 正常写入数据
                    self.addActiveStreams(inputStream: inputStream, outputStream: outputStream)
                    
                    let bufferSize = self.writeBufferSize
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
                                
                            } else {
                                print("Error writing video chunk to disk")
                                // 写入失败处理
                                self.handleStreamError(outputStream: outputStream, mediaItem: mediaItem, completion: completion)
                                return
                            }
                        } else if bytesRead < 0 {
                            print("Error reading video chunk from source")
                            self.handleStreamError(inputStream: inputStream, mediaItem: mediaItem, completion: completion)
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
                        mediaItem.videoUrl = temporaryFileUrl
                    }
                    
                    
                    // 恢复 Magic Number
                    try self.restoreMagicNumber(for: temporaryFileUrl, originalMagicNumber: originalMagicNumber)
                    
                    // 重命名文件
                    let finalFileUrl = temporaryFileUrl.deletingPathExtension()
                    try self.fileManager.moveItem(at: temporaryFileUrl, to: finalFileUrl)
                    mediaItem.videoUrl = finalFileUrl
                    
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
                        completion(true)
                    }
                    
                }
                catch{
                    print("Backup failed with error: \(error.localizedDescription)")
                    self.handleStreamError(inputStream: nil, outputStream: nil, mediaItem: mediaItem, completion: completion)
                    return
                }
            }
        } // 结束 autoreleasepool
    }
    
    /// 恢复文件的 Magic Number（通常用于视频或图片文件头的修复操作）
    /// - Parameters:
    ///   - fileUrl: 要操作的文件的 URL
    ///   - originalMagicNumber: 原始 Magic Number 数据
    /// - Throws: 文件操作异常，例如文件不存在或无法写入
    func restoreMagicNumber(for fileURL: URL, originalMagicNumber: Data) throws {
        // 1. 检查文件是否存在
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            throw NSError(domain: "FileHandleError", code: NSFileNoSuchFileError, userInfo: [NSLocalizedDescriptionKey: "File not found at \(fileURL.path)"])
        }

        // 2. 打开文件句柄
        guard let fileHandle = try? FileHandle(forUpdating: fileURL) else {
            throw NSError(domain: "FileHandleError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to open file for updating"])
        }

        defer {
            try? fileHandle.close() // 确保文件句柄关闭
        }

        do {
            // 3. 验证文件句柄有效性
            _ = try fileHandle.offset()

            // 4. 将文件指针移动到文件头
            try fileHandle.seek(toOffset: 0)

            // 5. 写入 Magic Number
            try fileHandle.write(contentsOf: originalMagicNumber)
        } catch {
            throw error // 将错误抛出供上层处理
        }
    }
    
    private func restoreMagicNumber_faile(for fileUrl: URL, originalMagicNumber: Data) throws {
        // 检查文件是否存在
        guard FileManager.default.fileExists(atPath: fileUrl.path) else {
            throw NSError(domain: "FileHandleError", code: NSFileNoSuchFileError, userInfo: [NSLocalizedDescriptionKey: "File not found at \(fileUrl.path)"])
        }
        
        // 确保文件大小足够
        let fileAttributes = try FileManager.default.attributesOfItem(atPath: fileUrl.path)
        guard let fileSize = fileAttributes[.size] as? Int, fileSize >= originalMagicNumber.count else {
            throw NSError(domain: "FileHandleError", code: -1, userInfo: [NSLocalizedDescriptionKey: "File size is less than \(originalMagicNumber.count) bytes"])
        }
        
        // 使用 OutputStream 写入 Magic Number
        guard let outputStream = OutputStream(url: fileUrl, append: false) else {
            throw NSError(domain: "FileHandleError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to open OutputStream"])
        }
        
        outputStream.open()
        defer { outputStream.close() }
        
        let buffer = [UInt8](originalMagicNumber)
        let bytesWritten = outputStream.write(buffer, maxLength: buffer.count)
        
        if bytesWritten != buffer.count {
            throw NSError(domain: "FileHandleError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to restore Magic Number, only \(bytesWritten) bytes written"])
        }
    }
    
    // 处理流写入异常
    private func handleStreamError(inputStream: InputStream? = nil, outputStream: OutputStream? = nil, mediaItem: MediaItem, completion: @escaping (Bool) -> Void) {
        inputStream?.close()
        outputStream?.close()
        self.removeActiveStreams(inputStream: inputStream, outputStream: outputStream)
        
        self.cancel()  // 确保在这里停止所有流操作，避免后续错误
        
        if let error = outputStream?.streamError as NSError? {
            self.handleErrorDuringTransfer(error: error)
        } else if let error = inputStream?.streamError as NSError? {
            self.handleErrorDuringTransfer(error: error)
        }
        PhotoBackupQueueManager.photobackTransferQueue.async {
            mediaItem.updateBackupStatus(.backupFailed)
            completion(false)
        }
        
    }
    
    // 处理备份异常
    private func handleErrorDuringTransfer(error: NSError) {
        DispatchQueue.main.async {
            print("[Photobackup--handleErrorDuringTransfer] Error Code: \(error.code), Description: \(error.localizedDescription)")
            
            // 发送错误通知
            NotificationCenter.default.post(name: .handleBackingupWriteOrReadStreamError, object: nil, userInfo: [
                "errorCode": error.code,
                "errorDescription": error.localizedDescription
            ])
            
            switch error.code {
            case NSFileNoSuchFileError, NSFileReadNoSuchFileError:
                print("[Photobackup--handleErrorDuringTransfer] File or device was removed. Please check the connection and try again.")
                // Optional: Show an alert to the user for missing file or device
                
            case NSFileWriteOutOfSpaceError:
                print("[Photobackup--handleErrorDuringTransfer] No space left on device. Free up some space and try again.")
                // Optional: Show an alert to the user for insufficient storage
                
            case NSFileWriteVolumeReadOnlyError:
                print("[Photobackup--handleErrorDuringTransfer] Volume is read-only. Please check the drive permissions.")
                // Optional: Show an alert to the user for read-only volume
                
            case NSFileWriteNoPermissionError:
                print("[Photobackup--handleErrorDuringTransfer] No permission to write to the destination. Please check permissions.")
                // Optional: Show an alert to the user for permission issues
                
            case NSFileWriteUnknownError:
                print("[Photobackup--handleErrorDuringTransfer] Unknown write error occurred. Please try again.")
                // Optional: Log additional details or show an alert
                
            case NSFileReadCorruptFileError:
                print("[Photobackup--handleErrorDuringTransfer] The file is corrupted and cannot be read.")
                // Optional: Show an alert for file corruption
                
            default:
                print("[Photobackup--handleErrorDuringTransfer] Unhandled error occurred. Code: \(error.code), Description: \(error.localizedDescription)")
                // Optional: Log additional information or take appropriate actions
            }
        }
    }
    
    // 检查最近一次备份的磁盘能否访问 TODO:Comic 收归一下到处散落的方法
    func isBackupedSSDAccessible() -> Bool {
        guard let bookmarkData = LXAlbumBackupSetManager.shared.getAlbumBackupDriveBookmarkData() else {
            return false
        }
        return LXExternalSSDMediaAccess.shared.isSSDAccessible(bookmarkData: bookmarkData)
    }
    
    /// 将相册备份到外接盘
    func backupAlbumsToSSD_V3(
        selectedAlbumsWithAssets: [Album],
        usbURL: URL,
        progressHandler: @escaping (String, Double, Int, Int, Double, String) -> Void,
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
            
            self.currentBackupStatus = .backuping // 开始备份时将备份状态更新为备份中
            let backupFolderURL = self.createOrRetrieveBackupFolderInSSD(usbURL: usbURL)
            var totalItems = 0 // 统计所有的 items
            var overallCompletedItems = 0 // 统计已完成备份的总的 items
            var failedItems = 0 // Track failed items
            let progressManager = BackupProgressManager(totalAssets: 0) // Manage speed and progress
            self.clearUnbackedAssets()
            // Create the shared dispatchGroup here
            let dispatchGroup = DispatchGroup() // 创建共享的 dispatchGroup
            
            // Fetch albums and backup media
            LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums_V2(
                albums: selectedAlbumsWithAssets,
                backupfilterType: LXAlbumBackupSetManager.shared.getAlbumBackupFileType(),
                pageCompletion: { [weak self] mediaItems,totalMediaItems, isLastPage in
                    guard let self = self else { return }
                    
//                    self.unbackedAssets.append(contentsOf: mediaItems)
                    self.updateUnbackedAssets(with: mediaItems)
                    
                    print(message: "[fetchAlbumsWithSelectedAlbums_V2]--totalItems:\(mediaItems.count) unbackedAssets :\( self.unbackedAssets.count) totalMediaItems:\(totalMediaItems.count)")
                    
                    // Cancel the task if needed
                    if self.isCancelled {
                        print(message: "[backupAlbumsToSSD_V3]--[fetchAlbumsWithSelectedAlbums_V2]--cancelling")
                        completion(false, nil)
                        return
                    }
                    
                    if !LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup() {
                        print(message: "[backupAlbumsToSSD_V3] -- Auto backup not enabled.")
//                        completion(false, nil)
                        return
                    }
                    
                    // Directly call backupPhotosToSSD_V2_Internal without dispatchGroup
                    self.backupPhotosToSSD_V2_Internal(
                        mediaItems,
                        diskPath: backupFolderURL,
                        progressManager: progressManager,
                        dispatchGroup: dispatchGroup, // 传入共享的 dispatchGroup
                        progressHandler: { identifier, overallProgress, completedInPage, remainingInPage, realTimeSpeed, averageSpeed in
                            // Cumulative progress calculation across all pages
                            
                            let totalItems = progressManager.totalAssets
                            let overallProgress = progressManager.getOverallProgress()
                            ////                            // Use getCompletedAssets to fetch the completed items safely
                            let overallCompletedItems = progressManager.getCompletedAssets()
                            
                            let remainingTime = self.calculateRemainingTime(
                                totalSize: progressManager.getTotalSize(),
                                progress: overallProgress,
                                speed: realTimeSpeed
                            )
                            //
                            // Call the main progressHandler with cumulative stats
                            progressHandler(
                                identifier,
                                overallProgress,
                                overallCompletedItems,
                                totalItems - overallCompletedItems,
                                realTimeSpeed,
                                remainingTime
                            )
                        },
                        completion: { success, error in
                            if !success {
                                print(message: "Page backup failed: \(error?.localizedDescription ?? "Unknown error")")
                                failedItems += 1 // Track failure
                            }
                            
                            overallCompletedItems = progressManager.getCompletedAssets()
                            failedItems = progressManager.getFailedAssets()
                            totalItems = progressManager.totalAssets
                            
                            print(message: "[backupAlbumsToSSD_V3-progressHandler--after]--totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems) failedItems:\(failedItems)")
                            
                            if overallCompletedItems + failedItems == progressManager.totalAssets {
                                LXFileDAO.shared.flushNow {
                                    print("[backupAlbumsToSSD_V3-flushNow] 备份完成，强制提交最后一批PendingRecords")
                                }
                                
                                // 备份完成,设置状态
                                self.currentBackupStatus = .backupDone
                                // 备份完清空备份列表
                                self.clearUnbackedAssets()
                                
                                // Call the completion handler once all items are processed
                                if failedItems == 0 {
                                    NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": totalItems])
                                    completion(true, nil)
                                } else {
                                    let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "Some items failed to back up."])
                                    NotificationCenter.default.post(name: .backupFailed, object: nil, userInfo: ["error": error])
                                    completion(false, error)
                                }
                            }
                        }
                    )
                },
                completion: { totalAssets in
                    totalItems = totalAssets.count // Set totalItems after countCompletion
                    print("[backupAlbumsToSSD_V33] --fetchAlbumsWithSelectedAlbums_V2 -- totalItems:\(totalItems) overallCompletedItems:\(overallCompletedItems)")
                    
                    // 全部加载完再设置备份状态
                    if !LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup() {
                        print(message: "[backupAlbumsToSSD_V3] -- Auto backup not enabled.")
                        
                        // 在所有分页加载完成后才更新状态
                        self.currentBackupStatus = .pending
                        
                        NotificationCenter.default.post(name: .autoBackupNotEnabled, object: nil, userInfo: [
                            "status": "pending",
                            "totalItems": totalItems,
                            "message": "Auto backup is not enabled. Backup process is pending."
                        ])
                    }
                    
                },
                countCompletion: { totalCount in
                    progressManager.totalAssets = totalCount
                    totalItems = totalCount // Set totalItems from countCompletion
                    print(message: "[backupAlbumsToSSD_V3--countCompletion] Total asset count: \(totalCount) progressManager.totalAssets:\(progressManager.totalAssets)")
                },
                sizeCalculationCompletion: { totalSize in
                    progressManager.updateTotalSize(totalSize)
                    sizeCalculationCompletion(totalSize)
                    print(message: "[backupAlbumsToSSD_V3--sizeCalculationCompletion]--Total size: \(totalSize) bytes")
                }
            )
        }
    }
    
    /// 将相册备份到外接盘 (V4 version)
    func backupAlbumsToSSD_V4(
        unbackedAssets: [MediaItem], // Directly using unbackedAssets as input
        usbURL: URL,
        progressHandler: @escaping (String, Double, Int, Int, Double, String) -> Void,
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
            
            self.currentBackupStatus = .backuping // Set status to backup in progress
            let backupFolderURL = self.createOrRetrieveBackupFolderInSSD(usbURL: usbURL)
            var totalItems = unbackedAssets.count // Use the count of unbacked assets
            var overallCompletedItems = 0 // Track completed items
            var failedItems = 0 // Track failed items
            let progressManager = BackupProgressManager(totalAssets: totalItems) // Manage progress
            self.unbackedAssets.removeAll()
            self.unbackedAssets.append(contentsOf: unbackedAssets)
            
            print(message: "[backupAlbumsToSSD_V4-progressHandler]--unbackedAssets: \(self.unbackedAssets.count)")
            
            // 计算文件大小 Start the size calculation asynchronously
            self.calculateTotalSize(for: self.unbackedAssets) { totalSize in
                // Handle the calculated total size
                progressManager.updateTotalSize(totalSize)
                print(message: "[calculateTotalSize] -- totalSize:\(totalSize)")
                DispatchQueue.main.async
                {
                    sizeCalculationCompletion(totalSize)
                }
            }
    
            // Create the shared dispatchGroup
            let dispatchGroup = DispatchGroup() // Shared dispatch group
            
            // Directly process the unbacked assets and start backup
            self.backupPhotosToSSD_V2_Internal(
                unbackedAssets, // Use passed unbackedAssets directly
                diskPath: backupFolderURL,
                progressManager: progressManager,
                dispatchGroup: dispatchGroup, // Pass dispatch group for synchronization
                progressHandler: { identifier, overallProgress, completedInPage, remainingInPage, realTimeSpeed, averageSpeed in
                    // Cumulative progress calculation
                    let overallProgress = progressManager.getOverallProgress()
                    let overallCompletedItems = progressManager.getCompletedAssets()
                    
                    let remainingTime = self.calculateRemainingTime(
                        totalSize: progressManager.getTotalSize(),
                        progress: overallProgress,
                        speed: realTimeSpeed
                    )
                    
                    // Call the main progressHandler with cumulative stats
                    progressHandler(
                        identifier,
                        overallProgress,
                        overallCompletedItems,
                        totalItems - overallCompletedItems,
                        realTimeSpeed,
                        remainingTime
                    )
                },
                completion: { success, error in
                    if !success {
                        print(message: "Backup failed: \(error?.localizedDescription ?? "Unknown error")")
                        failedItems += 1 // Track failure
                    }
                    
                    overallCompletedItems = progressManager.getCompletedAssets()
                    failedItems = progressManager.getFailedAssets()
                    totalItems = progressManager.totalAssets
                    
                    print(message: "[backupAlbumsToSSD_V4-progressHandler]--totalItems: \(totalItems), completed: \(overallCompletedItems), failed: \(failedItems)")
                    
                    if overallCompletedItems + failedItems == totalItems {
                        LXFileDAO.shared.flushNow {
                            print("[backupAlbumsToSSD_V4-flushNow] Final pending records flushed.")
                        }
                        
                        // Backup complete, update status
                        self.currentBackupStatus = .backupDone
                        self.clearUnbackedAssets() // Clear unbacked assets after completion
                        
                        // Call completion handler
                        if failedItems == 0 {
                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": totalItems])
                            completion(true, nil)
                        } else {
                            let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "Some items failed to back up."])
                            NotificationCenter.default.post(name: .backupFailed, object: nil, userInfo: ["error": error])
                            completion(false, error)
                        }
                    }
                }
            )
        }
    }
    
    // 备份准备数据局，并异步计算totalsize
    func checkAndPrepareForBackup(ssdURL: URL, unbackedItems: [MediaItem], completion: @escaping ([MediaItem], BackupProgressManager) -> Void, sizeCompletion: @escaping (Int64) -> Void) {
        PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
            guard let self = self else { return }
            
            // Ensure we are not already in the middle of a backup or checking operation
            guard !self.isCancelled,
                  self.currentBackupStatus != .checking,
                  self.currentBackupStatus != .scanning,
                  self.currentBackupStatus != .backuping else {
                print("[checkAndPrepareForBackup] Backup operation is already in progress.")
                print("[checkAndPrepareForBackup] Current Backup Status: \(self.currentBackupStatus)")
                print("[checkAndPrepareForBackup] Is Cancelled: \(self.isCancelled)")
                return
            }
            
            // Set status to 'checking'
            self.currentBackupStatus = .checking
            self.clearUnbackedAssets()
            
            print("[currentBackupStatus--checking] checkAndPrepareForBackup .checking")
            
            // Initialize progress manager early
            let progressManager = BackupProgressManager(totalAssets: unbackedItems.count)
            
            // Proceed with the unbacked items
            self.unbackedAssets = unbackedItems // Set unbacked items
            print("[checkAndPrepareForBackup] Total unbacked items: \(self.unbackedAssets.count)")
            
            // Check if auto-backup is supported
            if LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup() {
                // Set status to idle if auto-backup is supported
                self.currentBackupStatus = .idle
                print("[currentBackupStatus--idle] isSupportAlbumAutoBackup: .idle")
                
                // Call completion after the scan sync process
                DispatchQueue.main.async {
                    completion(self.unbackedAssets, progressManager)
                }
            } else {
                // Set status to pending if auto-backup is not enabled
                self.currentBackupStatus = .pending
                print("[checkAndPrepareForBackup]--unbackedAssets: \(self.unbackedAssets.count)")
                
                // Call completion immediately without the scan sync process
                DispatchQueue.main.async {
                    completion(self.unbackedAssets, progressManager)
                }
            }
        }
    }
    
    // 计算asset文件大小
    func calculateTotalSize(for unbackedItems: [MediaItem], completion: @escaping (Int64) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let dispatchGroup = DispatchGroup() // 用于同步所有计算任务
            let processorCount = ProcessInfo.processInfo.processorCount // 获取设备核心数
            let maxConcurrentOperations = min(processorCount, 4) // 设置最大并发线程数
            let semaphore = DispatchSemaphore(value: maxConcurrentOperations) // 限制并发数
            
            var totalSize: Int64 = 0
            for mediaItem in unbackedItems {
                guard let asset = mediaItem.asset else { continue }
                
                dispatchGroup.enter() // 进入DispatchGroup
                semaphore.wait() // 等待信号量，控制并发数
                
                // Directly use the asset to estimate its size
                totalSize += LXPhotoBackupManager.shared.estimateAssetSize(asset)
                
                dispatchGroup.leave() // 完成任务，离开DispatchGroup
                semaphore.signal() // 释放信号量，允许其他线程执行
            }
            
            
            dispatchGroup.notify(queue: .main) {
                // 所有计算完成后，调用completion回调返回总大小
                completion(totalSize)
            }
            
//            // Call completion with the total size
//            DispatchQueue.main.async {
//                completion(totalSize)
//            }
        }
    }
    
    
    
    
//    // New asynchronous method to calculate total size and estimated copy time
//    private func calculateSizeAndTimeForUnbackedAssets(_ mediaItems: [MediaItem], progressManager: BackupProgressManager, sizeCompletion: @escaping (Int64, TimeInterval) -> Void) {
//        let startTime = Date() // 记录开始时间
//        DispatchQueue.global(qos: .utility).async { [weak self] in
//            guard let self = self else { return }
//            
//            var totalSize: Int64 = 0
//            var estimatedCopyTime: TimeInterval = 0
//            
//            for mediaItem in mediaItems {
//                guard let asset = mediaItem.asset else { continue }
//                
//                // Calculate size and time based on media type
//                let fileSize: Int64
//                switch asset.mediaType {
//                case .image:
//                    if asset.mediaSubtypes.contains(.photoLive) {
//                        fileSize = self.estimateLivePhotoSize(asset)
//                    } else {
//                        fileSize = self.estimateImageSize(asset)
//                    }
//                case .video:
//                    fileSize = self.estimateVideoSize(asset)
//                default:
//                    fileSize = 0 // Unsupported media type
//                }
//                
//                totalSize += fileSize
//                estimatedCopyTime += self.estimateCopyTime(fileSize: fileSize)
//            }
//            
//            progressManager.updateTotalSize(totalSize)
//            
//            // 打印耗时
//            let endTime = Date()
//            let duration = endTime.timeIntervalSince(startTime)
//            print("[calculateSizeAndTimeForUnbackedAssets] 耗时: \(duration) 秒 totalSize:\(totalSize)")
//            
//            // Update size and time asynchronously
//            DispatchQueue.main.async {
//                sizeCompletion(totalSize, estimatedCopyTime)
//            }
//        }
//    }
    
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
    
    // 计算剩余时间
    func calculateRemainingTime(totalSize: Int64, progress: Double, speed: Double) -> String {
        // Ensure valid inputs
        guard totalSize > 0, speed > 0, progress < 1 else {
            return "Calculating"
        }

        // Calculate the total bytes completed based on the progress percentage (progress should be between 0 and 1)
        let completedSize = Double(totalSize) * progress

        // Remaining size to be copied
        let remainingSize = Double(totalSize) - completedSize

        // Calculate the remaining time in seconds
        let remainingTime = remainingSize / speed

        // Convert seconds to hours, minutes, and seconds
        let hours = Int(remainingTime) / 3600
        let minutes = (Int(remainingTime) % 3600) / 60
        let seconds = Int(remainingTime) % 60

        // Prepare the time components
        var timeComponents: [String] = []
        if hours > 0 {
            timeComponents.append("\(hours) hr")
        }
        if minutes > 0 || hours > 0 {
            timeComponents.append("\(minutes) min")
        }
        timeComponents.append("\(seconds) sec")

        return timeComponents.joined(separator: " ")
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
