//
//  LXExternalSSDMediaAccess.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/23.
//

import UIKit
import AVFoundation
import Photos
import SDWebImage

class FileAccessQueueManager {
    static let shared = FileAccessQueueManager()
    
    // TODO:Comic
    // 定义一个共享的串行队列
//    let fileAccessQueue = DispatchQueue(label: "com.lxmedia.fileAccessQueue", qos: .userInitiated)
    let fileAccessQueue = DispatchQueue.global(qos: .userInitiated)
    
    private init() {}  // 私有化初始化，确保只会有一个实例
}


class LXExternalSSDMediaAccess {
    
    static let shared = LXExternalSSDMediaAccess()
    
    // Cache for file counts based on URL (as String)
    private var fileCountCache: [String: Int] = [:]
    
    // This is where you would store the media items loaded from SSD
    var mediaItems: [MediaItem] = []
    
    // Store all file names from SSD for comparison with already backed-up data
    var allFileNames: Set<String> = []
    
    // 创建全局变量来保存监听器
    var fileSystemSource: DispatchSourceFileSystemObject?
    
    let maxPerLoadMediaItemsCount = 50
    
    private var isScanAndSyncCancelled = false // 标志位：是否取消扫描
    
    func getCurrentDiskId() -> String? {
        // 获取 SSD URL
        guard let resolvedSSDURL = getBackupSSDUrl() else {
            print("[getCurrentDiskId]--Failed to get resolved SSD URL.")
            return nil
        }
        
        // 获取最后一段路径作为磁盘标识
        let diskId = resolvedSSDURL.lastPathComponent
        print("[getCurrentDiskId]--Current Disk ID: \(diskId)")
        return diskId
    }
    
    /// 启动扫描任务
    func startScanAndSyncMediaFiles(from ssdURL: URL, completion: @escaping (Bool) -> Void) {
        // 检查当前备份状态
        let currentStatus = LXPhotoBackupManager.shared.currentBackupStatus
        if [.backuping].contains(currentStatus) {
            print("[startScanAndSyncMediaFiles] Cannot start scan. Current status: \(currentStatus)")
            completion(false) // 提前返回
            return
        }
        
        // 重置取消标志位
        isScanAndSyncCancelled = false
        
        print("[startScanAndSyncMediaFiles] Scan operation is starting.")
        
        // 调用实际扫描方法
        scanAndSyncMediaFiles(from: ssdURL, completion: completion)
    }
    
    /// 停止扫描任务
    func stopScanAndSyncMediaFiles() {
        isScanAndSyncCancelled = true
        print("[cancelScan] Scan operation has been cancelled.")
    }

    /// 扫描磁盘并同步用户手动添加的文件到数据库
    /// - Parameters:
    ///   - ssdURL: SSD的根路径
    ///   - completion: 同步完成后的回调
    private func scanAndSyncMediaFiles(from ssdURL: URL, completion: @escaping (Bool) -> Void) {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else {
                completion(false)
                return
            }

            let batchSize = 500 // 每批次的大小
            var newFileRecords: [FileRecord] = []
            let startTime = Date() // 记录开始时间
            
            do {
                let fileEnumeratorStart = Date()
                let fileEnumerator = FileManager.default.enumerator(
                    at: ssdURL,
                    includingPropertiesForKeys: [.creationDateKey],
                    options: [.skipsHiddenFiles],
                    errorHandler: { (url, error) -> Bool in
                        print("Error enumerating files at \(url): \(error)")
                        return true
                    })
                let fileEnumeratorEnd = Date()
                print("File enumeration took: \(fileEnumeratorEnd.timeIntervalSince(fileEnumeratorStart)) seconds")
                
                let diskId = self.getCurrentDiskId() ?? "unknown"
                
                while let fileURL = fileEnumerator?.nextObject() as? URL {
                    var isDir: ObjCBool = false
                    if FileManager.default.fileExists(atPath: fileURL.path, isDirectory: &isDir), isDir.boolValue {
                        continue
                    }
                    
                    let mediaType = self.self.determineMediaTypeByExtension(fileURL)
                    if mediaType == .MediaItem_unknow {
                        continue
                    }
                    
                    let creationDate = try fileURL.resourceValues(forKeys: [.creationDateKey]).creationDate ?? Date()
                    let fileName = fileURL.lastPathComponent
                    let filePath = fileURL.deletingLastPathComponent().path
                    
                    let fileRecord = FileRecord(
                        id: nil,
                        diskId: diskId,
                        filePath: filePath,
                        fileName: fileName,
                        fileSize: 0,
                        fileCreationTime: Int64(creationDate.timeIntervalSince1970),
                        mediaItemType: mediaType.intValue,
                        isDeleted: false,
                        fromResource: 1 // 0: 来自app备份 1: 来自外部磁盘扫描
                    )
                    
                    newFileRecords.append(fileRecord)
                    
                    // 每达到一个批次大小就插入数据库
                    if newFileRecords.count >= batchSize {
                        let batchToInsert = newFileRecords
                        newFileRecords.removeAll() // 清空以备下一个批次
                        self.insertBatch(batchToInsert)
                    }
                }
                
                // 处理剩余的记录
                if !newFileRecords.isEmpty {
                    self.insertBatch(newFileRecords)
                }
                
                let endTime = Date()
                print("Total scanAndSyncMediaFiles took: \(endTime.timeIntervalSince(startTime)) seconds")
                DispatchQueue.main.async {
                    completion(true)
                }
                
            } catch {
                print("[scanAndSyncMediaFiles] Error scanning disk: \(error)")
                DispatchQueue.main.async {
                    completion(false)
                }
            }
        }
    }

    private func insertBatch(_ batch: [FileRecord]) {
        let dbInsertStart = Date()
        LXFileDAO.shared.bulkInsertRecords(batch) {
            let dbInsertEnd = Date()
            print("[insertBatch] Inserted \(batch.count) records. Took: \(dbInsertEnd.timeIntervalSince(dbInsertStart)) seconds")
        }
    }
    
            
//    func loadMediaFromDisk(
//        url: URL,
//        preloadCompletion: @escaping ([MediaItem]) -> Void,
//        completion: @escaping ([MediaItem]) -> Void
//    ) {
//        var loadedMediaItems: [MediaItem] = []
//        var processedFileNames = Set<String>()  // Set to track processed base file names
//        var preloadedTriggered = false // Flag to check if preloadCompletion has been triggered
//        
//        // Ensure the URL is a directory
//        var isDir: ObjCBool = false
//        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
//            print("[loadMediaFromDisk] The path specified is not a directory: \(url)")
//            completion([])
//            return
//        }
//        
//        // Dispatch the file loading to a background queue
////        let loadingQueue = DispatchQueue(label: "mediaLoadingQueue", attributes: .concurrent)
//        PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
//            guard let self = self else { return }
//            
//            do {
//                // Create an enumerator to go through all files in the directory and its subdirectories
//                let fileEnumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.creationDateKey], options: [.skipsHiddenFiles], errorHandler: { (url, error) -> Bool in
//                    print("Error enumerating files at \(url): \(error)")
//                    return true
//                })
//                
//                while let fileURL = fileEnumerator?.nextObject() as? URL {
//                    var isDir: ObjCBool = false
//                    FileManager.default.fileExists(atPath: fileURL.path, isDirectory: &isDir)
//                    
//                    // Skip directories, we only want files
//                    if isDir.boolValue { continue }
//                    
//                    let mediaType = self.determineMediaType(fileURL)
//                    
//                    // Get base file name
//                    let baseFileName = fileURL.deletingPathExtension().lastPathComponent
//                    
//                    // De-duplication logic for Live Photos using the Set
//                    if processedFileNames.contains(baseFileName) {
//                        // Skip duplicate Live Photo items (based on base file name)
//                        print("[loadedMediaItems] Skip duplicate-- \(baseFileName)")
//                        continue
//                    } else {
//                        processedFileNames.insert(baseFileName)  // Mark as processed
//                    }
//                    
//                    if mediaType != .MediaItem_unknow {
//                        let creationDate = try fileURL.resourceValues(forKeys: [.creationDateKey]).creationDate ?? Date()
//                        var mediaItem = MediaItem(asset: nil, imgUrl: fileURL, creationDate: creationDate, isSelected: false, videoUrl: nil, mediaItemType: mediaType)
//                        
//                        // Handle Live Photo pairing
//                        if mediaType == .MediaItem_livephoto {
//                            if let pairedURL = self.findPairedFile(for: fileURL) {
//                                mediaItem.videoUrl = pairedURL
//                            }
//                        }
//                        
//                        // Handle video duration for video items
//                        if mediaType == .MediaItem_video {
//                            let asset = AVAsset(url: fileURL)
//                            mediaItem.videoUrl = fileURL
//                        }
//                        
//                        // Add mediaItem to loadedMediaItems
//                        loadedMediaItems.append(mediaItem)
//                        
//                        // Trigger preloadCompletion when 50 items are loaded
//                        if loadedMediaItems.count == maxPerLoadMediaItemsCount && !preloadedTriggered {
//                            preloadedTriggered = true
//                            DispatchQueue.main.async {
//                                preloadCompletion(loadedMediaItems)
//                            }
//                        }
//                    }
//                }
//                
//                // After finishing all loading, return the complete list of media items
//                DispatchQueue.main.async {
//                    completion(loadedMediaItems)
//                }
//                
//            } catch {
//                print("Error reading directory contents: \(error)")
//                DispatchQueue.main.async {
//                    completion([])
//                }
//            }
//        }
//    }
    
    // 加载所有记录的 ID
    func loadMediaFromDisk_V2(
        completion: @escaping ([FileRecord], Int64?) -> Void
    ) {
        DispatchQueue.global(qos: .utility).async {
            do {
                let diskId = self.getCurrentDiskId()
                
                // 使用 fetchAllRecords 方法获取数据
                let (maxID, allFileRecords) = try LXFileDAO.shared.fetchAllRecords(diskId: diskId ?? "")
                print("[loadMediaFromDisk_V2] allFileRecords: \(allFileRecords.count), maxID: \(maxID ?? 0)")
                completion(allFileRecords, maxID) // 返回记录和最大 ID
            } catch {
                print("[loadMediaFromDisk] Error fetching IDs: \(error)")
                completion([], nil) // 返回空数组和 nil
            }
        }
    }
    
    func loadMore(
        after maxId: Int64?,
        completion: @escaping ([FileRecord], Int64?) -> Void
    ) {
        DispatchQueue.global(qos: .utility).async {
            do {
                let diskId = self.getCurrentDiskId()
                
                // 使用 fetchRecords(after:) 方法获取更多数据
                let (newMaxID, additionalFileRecords) = try LXFileDAO.shared.fetchRecords(after: maxId, diskId: diskId ?? "")
                print("[loadMore] additionalFileRecords: \(additionalFileRecords.count), newMaxID: \(newMaxID ?? 0)")
                completion(additionalFileRecords, newMaxID) // 返回记录和新的最大 ID
            } catch {
                print("[loadMore] Error fetching more records: \(error)")
                completion([], nil) // 返回空数组和 nil
            }
        }
    }
    
    func convertFileRecordToMediaItem(fileRecord: FileRecord) -> MediaItem? {
        guard !fileRecord.isDeleted else {
            return nil // 忽略已删除的文件
        }
        
        let fileCreationDate = Date(timeIntervalSince1970: TimeInterval(fileRecord.fileCreationTime))
        let baseURL = URL(fileURLWithPath: fileRecord.filePath)
        let fileName = fileRecord.fileName
        let mediaType = MediaItemType(intValue: fileRecord.mediaItemType) ?? .MediaItem_unknow
        
        var imgUrl: URL? = nil
        var videoUrl: URL? = nil
        
        if fileRecord.fromResource == 0 {
            // 来自 App 备份，拼接后缀名
            switch mediaType {
            case .MediaItem_image:
                imgUrl = baseURL.appendingPathComponent(fileName).appendingPathExtension("jpeg")
            case .MediaItem_livephoto:
                imgUrl = baseURL.appendingPathComponent(fileName).appendingPathExtension("jpeg")
                videoUrl = baseURL.appendingPathComponent(fileName).appendingPathExtension("mov")
            case .MediaItem_video:
                videoUrl = baseURL.appendingPathComponent(fileName).appendingPathExtension("mov")
            default:
                break // 其他类型忽略
            }
        } else if fileRecord.fromResource == 1 {
            // 来自外部磁盘，文件名已包含后缀名
            switch mediaType {
            case .MediaItem_image, .MediaItem_livephoto:
                // 将 .MediaItem_livephoto 当作普通图片处理
                imgUrl = baseURL.appendingPathComponent(fileName)
            case .MediaItem_video:
                videoUrl = baseURL.appendingPathComponent(fileName)
            default:
                break // 其他类型忽略
            }
        }
        
        return MediaItem(
            asset: nil,
            imgUrl: imgUrl,
            creationDate: fileCreationDate, // 确保是正确的 Date 类型
            videoUrl: videoUrl,
            mediaItemType: mediaType,
            fromResource: fileRecord.fromResource
        )
    }
    
    func loadThumbnail(from mediaItem: MediaItem, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        let cacheKey: String
        let filePath: String?
        
        // 根据媒体类型确定路径
        switch mediaItem.mediaItemType {
        case .MediaItem_image, .MediaItem_livephoto:
            filePath = mediaItem.imgUrl?.path
        case .MediaItem_video:
            filePath = mediaItem.videoUrl?.path
        default:
            filePath = nil
        }
        
        // 计算缓存键
        if let filePath = filePath {
            cacheKey = "\(URL(fileURLWithPath: filePath).deletingPathExtension().lastPathComponent)-thumbnail"
        } else {
            DispatchQueue.main.async { completion(nil) }
            return
        }
        
        // 异步加载缩略图
        DispatchQueue.global(qos: .userInitiated).async {
            // 优先从缓存获取
            if let cachedImage = SDImageCache.shared.imageFromCache(forKey: cacheKey) {
                DispatchQueue.main.async {
                    completion(cachedImage)
                }
                return
            }
            
            // 加载图片或视频缩略图
            if let imageUrl = mediaItem.imgUrl, mediaItem.mediaItemType == .MediaItem_image || mediaItem.mediaItemType == .MediaItem_livephoto {
                self.loadImageThumbnail(from: imageUrl, targetSize: targetSize, cacheKey: cacheKey, completion: completion)
            } else if let videoUrl = mediaItem.videoUrl, mediaItem.mediaItemType == .MediaItem_video {
                self.loadVideoThumbnail(from: videoUrl, targetSize: targetSize, cacheKey: cacheKey, completion: completion)
            } else {
                DispatchQueue.main.async { completion(nil) }
            }
        }
    }
    
    // 加载图片缩略图
    private func loadImageThumbnail(from imageUrl: URL, targetSize: CGSize, cacheKey: String, completion: @escaping (UIImage?) -> Void) {
        let options: SDWebImageOptions = [.scaleDownLargeImages, .highPriority]
        let context: [SDWebImageContextOption: Any] = [SDWebImageContextOption.imageThumbnailPixelSize: NSValue(cgSize: targetSize)]
        
        SDWebImageManager.shared.loadImage(
            with: imageUrl,
            options: options,
            context: context,
            progress: nil
        ) { image, _, _, _, _, _ in
            if let image = image {
                // 缓存图像
                SDImageCache.shared.store(image, forKey: cacheKey, completion: nil)
            }
            DispatchQueue.main.async {
                completion(image)
            }
        }
    }
    
    // 加载视频缩略图
    private func loadVideoThumbnail(from videoUrl: URL, targetSize: CGSize, cacheKey: String, completion: @escaping (UIImage?) -> Void) {
        // 异步生成视频缩略图
        let asset = AVAsset(url: videoUrl)
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.appliesPreferredTrackTransform = true
        imageGenerator.maximumSize = targetSize
        
        let time = CMTime(seconds: 0.0, preferredTimescale: 600)
        
        do {
            let cgImage = try imageGenerator.copyCGImage(at: time, actualTime: nil)
            let thumbnail = UIImage(cgImage: cgImage)
            
            // 缓存缩略图
            SDImageCache.shared.store(thumbnail, forKey: cacheKey, completion: nil)
            
            // 回到主线程更新 UI
            DispatchQueue.main.async {
                completion(thumbnail)
            }
        } catch {
            print("Failed to generate video thumbnail: \(error)")
            DispatchQueue.main.async {
                completion(nil)
            }
        }
    }
    
    // 通过文件后缀名判断 mediaType
    private func determineMediaTypeByExtension(_ fileURL: URL) -> MediaItemType {
        let fileExtension = fileURL.pathExtension.lowercased()
        
        switch fileExtension {
        case "jpg", "jpeg", "png", "gif", "heic", "bmp", "tiff":
            return .MediaItem_image
        case "mov", "mp4", "m4v", "avi", "wmv", "mkv":
            return .MediaItem_video
        case "heif", "livephoto":
            return .MediaItem_livephoto
        default:
            return .MediaItem_unknow
        }
    }
    
    // Generate preview image for media loading
    func generatePreviewImage(for mediaItem: MediaItem, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        loadThumbnail(from: mediaItem, targetSize: targetSize) { thumbnailImage in
            if let image = thumbnailImage {
                completion(image)
            } else {
                // If unable to generate a preview, return a default placeholder image
                completion(UIImage(named: "placeholder_image"))
            }
        }
    }
    
    // Load high-quality image for detailed viewing
    func getHighQualityImage(from mediaURL: URL, completion: @escaping (UIImage?) -> Void) {
        SDWebImageManager.shared.loadImage(
            with: mediaURL,
            options: [.highPriority, .avoidAutoSetImage],
            progress: nil
        ) { image, _, _, _, _, _ in
            completion(image)
        }
    }
    
    // Load video content from SSD, returning AVPlayerItem for playback
    func loadVideo(from mediaURL: URL, completion: @escaping (AVPlayerItem?) -> Void) {
        let playerItem = AVPlayerItem(url: mediaURL)
        completion(playerItem)
    }
    
    // Load live photo content from SSD, this is a placeholder implementation
    func loadLivePhoto(from mediaURL: URL, completion: @escaping (PHLivePhoto?) -> Void) {
        // Placeholder for the actual Live Photo loading
        completion(nil) // Actual implementation needed based on your specific setup
    }
        
    func determineMediaType(_ fileURL: URL) -> MediaItemType {
        let fileExtension = fileURL.pathExtension.lowercased()
        switch fileExtension {
        case "jpg", "jpeg", "png", "gif":
            let pairedVideoURL = fileURL.deletingPathExtension().appendingPathExtension("mov")
            return FileManager.default.fileExists(atPath: pairedVideoURL.path) ? .MediaItem_livephoto : .MediaItem_image
        case "mov", "mp4", "m4v":
            let pairedImageURL = fileURL.deletingPathExtension().appendingPathExtension("jpeg")
            return FileManager.default.fileExists(atPath: pairedImageURL.path) ? .MediaItem_livephoto : .MediaItem_video
        default:
            return .MediaItem_unknow
        }
    }
    
    func findPairedFile(for mediaURL: URL) -> URL? {
        let potentialPairedFile = mediaURL.deletingPathExtension().appendingPathExtension(mediaURL.pathExtension == "jpeg" ? "mov" : "jpeg")
        return FileManager.default.fileExists(atPath: potentialPairedFile.path) ? potentialPairedFile : nil
    }
    
    // Method to Check SSD Accessibility:
    func isSSDAccessible(bookmarkData: Data) -> Bool {
        var isStale = false
        do {
            let ssdURL = try URL(resolvingBookmarkData: bookmarkData, options: [.withoutImplicitStartAccessing], relativeTo: nil, bookmarkDataIsStale: &isStale)
            
            if isStale {
                // If the bookmark data is stale, it may need to be updated
                print("Bookmark data is stale, SSD access may be unreliable.")
                return false
            }
            
            // Check if the SSD's root directory exists and is accessible
            return FileManager.default.fileExists(atPath: ssdURL.path)
        } catch {
            print("Failed to resolve bookmark data: \(error.localizedDescription)")
            return false
        }
    }
    
    // Method to Check SSD URL:
    func getBackupSSDUrl() -> URL? {
        var ssdURL = URL(string: "-")
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        
        guard let bookmarkData = kv.data(forKey: Module_FilesManager_keys.k_photos_backup_disk_url) else {
            print("[getBackupSSDUrl]--No bookmark data found.")
            return ssdURL
        }
        
        // Check if the SSD is accessible
        var isStale = true
        
        do {
            ssdURL = try URL(resolvingBookmarkData: bookmarkData, options: [.withoutImplicitStartAccessing], relativeTo: nil, bookmarkDataIsStale: &isStale)
            
//            if let resolvedSSDURL = ssdURL {
//                print("[getBackupSSDUrl]--Resolved SSD URL: \(resolvedSSDURL.absoluteString)")
//                
//                // Get the last path component
//                let lastPathComponent = resolvedSSDURL.lastPathComponent
//                print("[getBackupSSDUrl]--Last Path Component: \(lastPathComponent)")
//                
//                // Use the lastPathComponent as a unique identifier
//                print("[getBackupSSDUrl]--Can this be used as a unique identifier? Check: \(lastPathComponent)")
//            }
        } catch {
            print("[getBackupSSDUrl]--Failed to resolve bookmark data: \(error.localizedDescription)")
        }
        return ssdURL
    }
    
    
    // MARK: - LexarDiskInfo
    
    // Fetch total file count from the SSD (in a background task to prevent blocking the UI), with caching.
    func getFileCount(from url: URL, completion: @escaping (Int) -> Void) {
        let urlString = url.absoluteString
        
        // Check if the file count is already cached
        if let cachedCount = fileCountCache[urlString] {
            print("Returning cached file count for \(urlString)")
            completion(cachedCount)
        }
        
        // If not cached, calculate the file count
        PhotoBackupQueueManager.photobackTransferQueue.async {
            let fileCount = self.enumerateFiles(at: url)
            
            // Cache the result for future use
            self.fileCountCache[urlString] = fileCount
            
            DispatchQueue.main.async {
                completion(fileCount)
            }
        }
    }
    
    // Generalized method for file enumeration that can be reused for various purposes.
    private func enumerateFiles(at url: URL) -> Int {
        var fileCount = 0
        
        // Create an enumerator to go through all files in the directory and its subdirectories
        let fileEnumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles], errorHandler: { (url, error) -> Bool in
            print("Error enumerating files at \(url): \(error)")
            return true // Continue enumeration in case of error
        })
        
        // Loop through the file enumerator
        while let fileURL = fileEnumerator?.nextObject() as? URL {
            var isDir: ObjCBool = false
            FileManager.default.fileExists(atPath: fileURL.path, isDirectory: &isDir)
            
            // Count only files (ignore directories)
            if !isDir.boolValue {
                fileCount += 1
            }
        }
        
        return fileCount
    }
    
    // Invalidate the cache for a specific URL
    func invalidateCache(for url: URL) {
        let urlString = url.absoluteString
        fileCountCache[urlString] = nil
    }
    
    // Invalidate all cached file counts
    func invalidateAllCache() {
        fileCountCache.removeAll()
    }
        
    // Fetch disk info including total, used, and available sizes.
    func getSSDDiskInfo(from url: URL) -> LexarDiskInfo? {
        do {
            let resourceValues = try url.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityKey, .volumeNameKey, .volumeTypeNameKey, .volumeIdentifierKey,.localizedNameKey])
            
            guard let totalSize = resourceValues.volumeTotalCapacity,
                  let availableSize = resourceValues.volumeAvailableCapacity else {
                print("Failed to retrieve SSD disk info")
                return nil
            }
            
            let diskInfo = LexarDiskInfo(
                diskId: resourceValues.volumeIdentifier as! NSObject,
                diskName: resourceValues.volumeName ?? "Unknown",
                name: resourceValues.localizedName ?? "Unknown",
                path: url,
                format: resourceValues.volumeTypeName ?? "Unknown",
                total: Int64(totalSize),
                available: Int64(availableSize),
                isSourceUrl: false
            )
            
            print("Disk info: Total: \(totalSize), Available: \(availableSize) diskId:\(diskInfo.diskId)")
            return diskInfo
            
        } catch {
            print("Error retrieving SSD disk info: \(error.localizedDescription)")
            return nil
        }
    }
    
    // Method to delete media items from SSD
    func deleteMediaItems(_ medias: [MediaItem], completion: @escaping (Bool, Error?) -> Void) {
        FileAccessQueueManager.shared.fileAccessQueue.async {
            var allDeletionsSuccessful = true
            var lastError: Error?
            
            for media in medias {
                do {
                    // Delete based on media type
                    if media.mediaItemType == .MediaItem_image {
                        // Delete image
                        if let imgUrl = media.imgUrl {
                            try FileManager.default.removeItem(at: imgUrl)
                            print("Deleted image at \(imgUrl.path)")
                        }
                    } else if media.mediaItemType == .MediaItem_video {
                        // Delete video
                        if let videoUrl = media.videoUrl {
                            try FileManager.default.removeItem(at: videoUrl)
                            print("Deleted video at \(videoUrl.path)")
                        }
                    } else if media.mediaItemType == .MediaItem_livephoto {
                        // Delete both image and video for Live Photo
                        if let imgUrl = media.imgUrl {
                            try FileManager.default.removeItem(at: imgUrl)
                            print("Deleted Live Photo image at \(imgUrl.path)")
                        }
                        if let videoUrl = media.videoUrl {
                            try FileManager.default.removeItem(at: videoUrl)
                            print("Deleted Live Photo video at \(videoUrl.path)")
                        }
                    } else {
                        print("Unsupported media type for deletion.")
                    }
                } catch let error {
                    allDeletionsSuccessful = false
                    lastError = error
                    print("Error deleting media item: \(error.localizedDescription)")
                }
            }
            
            DispatchQueue.main.async {
                completion(allDeletionsSuccessful, lastError)
            }
        }
        
    }
 
    func isAssetBackedup(asset: PHAsset, in ssdUrl: URL) -> Bool {
        // Generate the subfolder path using asset's creation date or a fallback
        let subFolderURL = LXPhotoBackupManager.shared.generateSubFolderURL(asset, ssdUrl)
        let safeFileName = LXPhotoBackupManager.shared.safeFileName(asset: asset)

        // Determine the file extension based on media type
        let fileURL: URL
        if asset.mediaType == .image {
            if asset.mediaSubtypes.contains(.photoLive) {
                // Check only the image component of Live Photos with .jpeg extension
                fileURL = subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension("jpeg")
            } else {
                // Use the default image extension for regular photos
                let imageExtension = LXPhotoBackupManager.shared.getImageExtension(asset: asset)
                fileURL = subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension(imageExtension)
            }
        } else if asset.mediaType == .video {
            // Use the default video extension (.mov) for video files
            fileURL = subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension("mov")
        } else {
            // Unsupported media type
            return false
        }

        // Check if the file exists in SSD storage
        return FileManager.default.fileExists(atPath: fileURL.path)
    }
    
    func clearSSDMediaAccess()
    {
       
    }
}
