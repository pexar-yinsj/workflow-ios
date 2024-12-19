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
            
    func loadMediaFromDisk(
        url: URL,
        preloadCompletion: @escaping ([MediaItem]) -> Void,
        completion: @escaping ([MediaItem]) -> Void
    ) {
        var loadedMediaItems: [MediaItem] = []
        var processedFileNames = Set<String>()  // Set to track processed base file names
        var preloadedTriggered = false // Flag to check if preloadCompletion has been triggered
        
        // Ensure the URL is a directory
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
            print("[loadMediaFromDisk] The path specified is not a directory: \(url)")
            completion([])
            return
        }
        
        // Dispatch the file loading to a background queue
//        let loadingQueue = DispatchQueue(label: "mediaLoadingQueue", attributes: .concurrent)
        PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
            guard let self = self else { return }
            
            do {
                // Create an enumerator to go through all files in the directory and its subdirectories
                let fileEnumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.creationDateKey], options: [.skipsHiddenFiles], errorHandler: { (url, error) -> Bool in
                    print("Error enumerating files at \(url): \(error)")
                    return true
                })
                
                while let fileURL = fileEnumerator?.nextObject() as? URL {
                    var isDir: ObjCBool = false
                    FileManager.default.fileExists(atPath: fileURL.path, isDirectory: &isDir)
                    
                    // Skip directories, we only want files
                    if isDir.boolValue { continue }
                    
                    let mediaType = self.determineMediaType(fileURL)
                    
                    // Get base file name
                    let baseFileName = fileURL.deletingPathExtension().lastPathComponent
                    
                    // De-duplication logic for Live Photos using the Set
                    if processedFileNames.contains(baseFileName) {
                        // Skip duplicate Live Photo items (based on base file name)
                        print("[loadedMediaItems] Skip duplicate-- \(baseFileName)")
                        continue
                    } else {
                        processedFileNames.insert(baseFileName)  // Mark as processed
                    }
                    
                    if mediaType != .MediaItem_unknow {
                        let creationDate = try fileURL.resourceValues(forKeys: [.creationDateKey]).creationDate ?? Date()
                        var mediaItem = MediaItem(asset: nil, imgUrl: fileURL, creationDate: creationDate, isSelected: false, videoUrl: nil, mediaItemType: mediaType)
                        
                        // Handle Live Photo pairing
                        if mediaType == .MediaItem_livephoto {
                            if let pairedURL = self.findPairedFile(for: fileURL) {
                                mediaItem.videoUrl = pairedURL
                            }
                        }
                        
                        // Handle video duration for video items
                        if mediaType == .MediaItem_video {
                            let asset = AVAsset(url: fileURL)
                            mediaItem.videoUrl = fileURL
                        }
                        
                        // Add mediaItem to loadedMediaItems
                        loadedMediaItems.append(mediaItem)
                        
                        // Trigger preloadCompletion when 50 items are loaded
                        if loadedMediaItems.count == maxPerLoadMediaItemsCount && !preloadedTriggered {
                            preloadedTriggered = true
                            DispatchQueue.main.async {
                                preloadCompletion(loadedMediaItems)
                            }
                        }
                    }
                }
                
                // After finishing all loading, return the complete list of media items
                DispatchQueue.main.async {
                    completion(loadedMediaItems)
                }
                
            } catch {
                print("Error reading directory contents: \(error)")
                DispatchQueue.main.async {
                    completion([])
                }
            }
        }
    }
    
    // Load all media files from SSD and return their file names
    func loadMediaFileNamesFromDisk(url: URL, completion: @escaping ([String]) -> Void) {
        var fileNames: Set<String> = []
        
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
            print("The path specified is not a directory.")
            completion([])
            return
        }
        
        let fileEnumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles], errorHandler: { (url, error) -> Bool in
            print("Error enumerating files at \(url): \(error)")
            return true
        })
        
        while let fileURL = fileEnumerator?.nextObject() as? URL {
            var isDir: ObjCBool = false
            FileManager.default.fileExists(atPath: fileURL.path, isDirectory: &isDir)
            
            // Skip directories, we only want files
            if isDir.boolValue { continue }
            
            // Add file name (without extension) to set
            let fileName = fileURL.deletingPathExtension().lastPathComponent
            fileNames.insert(fileName)
        }
        
        // Save the file names for future comparison
        self.allFileNames = fileNames
        completion(Array(fileNames))
    }
    
//    // Compare current files with already backed-up files
//    func filterBackedUpMedia(backedUpFileNames: Set<String>) -> [MediaItem] {
//        let unbackedUpItems = mediaItems.filter { mediaItem in
//            guard let fileName = mediaItem.imgUrl?.deletingPathExtension().lastPathComponent else {
//                return false
//            }
//            return !backedUpFileNames.contains(fileName)
//        }
//        
//        return unbackedUpItems
//    }
    
    // Example of how to use the filter method
//    func loadAndFilterMediaFromDisk(url: URL, backedUpFileNames: Set<String>, completion: @escaping ([MediaItem]) -> Void) {
//        loadMediaFromDisk(url: url) { [weak self] loadedItems in
//            guard let self = self else { return }
//            let unbackedUpItems = self.filterBackedUpMedia(backedUpFileNames: backedUpFileNames)
//            completion(unbackedUpItems)
//        }
//    }
//    func loadAndFilterMediaFromDisk(
//        url: URL,
//        backedUpFileNames: Set<String>,
//        preloadCompletion: @escaping ([MediaItem]) -> Void,
//        completion: @escaping ([MediaItem]) -> Void
//    ) {
//        // Call loadMediaFromDisk with both preloadCompletion and completion
//        loadMediaFromDisk(
//            url: url,
//            preloadCompletion: { [weak self] preloadedItems in
//                guard let self = self else { return }
//                // Filter preloaded items for backed-up files and pass to the preloadCompletion
//                let unbackedUpPreloadedItems = preloadedItems.filter { mediaItem in
//                    guard let fileName = mediaItem.imgUrl?.deletingPathExtension().lastPathComponent else {
//                        return false
//                    }
//                    return !backedUpFileNames.contains(fileName)
//                }
//                preloadCompletion(unbackedUpPreloadedItems)
//            },
//            completion: { [weak self] loadedItems in
//                guard let self = self else { return }
//                // Filter all loaded items for backed-up files and pass to the completion
//                let unbackedUpItems = loadedItems.filter { mediaItem in
//                    guard let fileName = mediaItem.imgUrl?.deletingPathExtension().lastPathComponent else {
//                        return false
//                    }
//                    return !backedUpFileNames.contains(fileName)
//                }
//                completion(unbackedUpItems)
//            }
//        )
//    }
    
    // Load thumbnail for media items (video or live photo)
    func loadThumbnail(from mediaItem: MediaItem, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        if let imageUrl = mediaItem.imgUrl, mediaItem.mediaItemType == .MediaItem_image || mediaItem.mediaItemType == .MediaItem_livephoto {
            // Load image thumbnail for photo or live photo
            loadImageThumbnail(from: imageUrl, targetSize: targetSize, completion: completion)
            
        } else if let videoUrl = mediaItem.videoUrl, mediaItem.mediaItemType == .MediaItem_video {
            // Load thumbnail for video
            loadVideoThumbnail(from: videoUrl, targetSize: targetSize, completion: completion)
        } else {
            DispatchQueue.main.async { completion(nil) }
        }
    }
    
    // Load image thumbnail
    private func loadImageThumbnail(from imageUrl: URL, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        let options: SDWebImageOptions = [.scaleDownLargeImages, .highPriority]
        let context: [SDWebImageContextOption: Any] = [SDWebImageContextOption.imageThumbnailPixelSize: NSValue(cgSize: targetSize)]
        
        SDWebImageManager.shared.loadImage(
            with: imageUrl,
            options: options,
            context: context,
            progress: nil
        ) { image, _, _, _, _, _ in
            DispatchQueue.main.async {
                completion(image)
            }
        }
    }
    
    // Load video thumbnail
//    private func loadVideoThumbnail(from videoUrl: URL, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
//        let cacheKey = "video-thumbnail-\(videoUrl.absoluteString)"
//        
//        // Check cache first
//        if let cachedImage = SDImageCache.shared.imageFromCache(forKey: cacheKey) {
//            completion(cachedImage)
//            return
//        }
//        
//        // Generate video thumbnail from first frame
//        let asset = AVAsset(url: videoUrl)
//        let imageGenerator = AVAssetImageGenerator(asset: asset)
//        imageGenerator.appliesPreferredTrackTransform = true
//        imageGenerator.maximumSize = targetSize
//        
//        let time = CMTime(seconds: 0.0, preferredTimescale: 600)
//        
//        DispatchQueue.global().async {
//            do {
//                let cgImage = try imageGenerator.copyCGImage(at: time, actualTime: nil)
//                let thumbnail = UIImage(cgImage: cgImage)
//                
//                // Cache the thumbnail
//                SDImageCache.shared.store(thumbnail, forKey: cacheKey, completion: nil)
//                
//                DispatchQueue.main.async {
//                    completion(thumbnail)
//                }
//            } catch {
//                print("Failed to generate video thumbnail: \(error)")
//                DispatchQueue.main.async {
//                    completion(nil)
//                }
//            }
//        }
//    }
    
    private func loadVideoThumbnail(from videoUrl: URL, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        let cacheKey = "video-thumbnail-\(videoUrl.absoluteString)"
        
        // Perform all operations on a background thread to avoid main thread blocking
        PhotoBackupQueueManager.photobackTransferQueue.async {
            // Check if the thumbnail is already cached
            if let cachedImage = SDImageCache.shared.imageFromCache(forKey: cacheKey) {
                DispatchQueue.main.async {
                    completion(cachedImage)
                }
                return
            }
            
            // Generate video thumbnail if not cached
            let asset = AVAsset(url: videoUrl)
            let imageGenerator = AVAssetImageGenerator(asset: asset)
            imageGenerator.appliesPreferredTrackTransform = true
            imageGenerator.maximumSize = targetSize
            
            let time = CMTime(seconds: 0.0, preferredTimescale: 600)
            
            do {
                let cgImage = try imageGenerator.copyCGImage(at: time, actualTime: nil)
                let thumbnail = UIImage(cgImage: cgImage)
                
                // Cache the thumbnail
                SDImageCache.shared.store(thumbnail, forKey: cacheKey, completion: nil)
                
                // Pass the generated image back to the main thread for UI update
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
            return ssdURL
        }
        
        // Check if the SSD is accessible
        var isStale = true
        
        
        do {
            ssdURL = try URL(resolvingBookmarkData: bookmarkData, options: [.withoutImplicitStartAccessing], relativeTo: nil, bookmarkDataIsStale: &isStale)
            
            
        } catch {
            print("Failed to resolve bookmark data: \(error.localizedDescription)")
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
            
            print("Disk info: Total: \(totalSize), Available: \(availableSize)")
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
    
//    func isRootDirectory(url: URL) -> Bool {
//        // Set a maximum depth to prevent infinite traversal in case of unexpected issues
//        let maxDepth = 50
//        var currentURL = url
//        var depth = 0
//        
//        while depth < maxDepth {
//            do {
//                // Retrieve the relevant resource values for the URL
//                let resourceValues = try currentURL.resourceValues(forKeys: [
//                    .volumeNameKey,
//                    .localizedNameKey,
//                    .isVolumeKey,
//                    .volumeIsRemovableKey
//                ])
//                
//                // Check if the URL points to a removable, root-level volume
//                if let volumeName = resourceValues.volumeName,
//                   let localizedName = resourceValues.localizedName,
//                   (resourceValues.isVolume == true || resourceValues.volumeIsRemovable == true),
//                   volumeName == localizedName {
//                    print("Confirmed as root directory: \(url)")
//                    return true
//                }
//            } catch {
//                print("Error retrieving resource values for \(currentURL): \(error)")
//                return false  // If there's an error accessing resource values, assume not root
//            }
//            
//            // If reached the top of the file system hierarchy, break out
//            if currentURL.pathComponents.count <= 1 {
//                break
//            }
//            
//            // Move up one directory level and increase depth
//            currentURL = currentURL.deletingLastPathComponent()
//            depth += 1
//        }
//        
//        print("Not a root directory: \(url)")
//        return false
//    }
//    
//    
//    func isRootDirectory_V2(url: URL) -> Bool {
//        var currentURL = url
//
//        while true {
//            do {
//                let resourceValues = try currentURL.resourceValues(forKeys: [.volumeIsRemovableKey, .volumeNameKey])
//
//                // 检查是否为可移除卷
//                guard let isRemovable = resourceValues.volumeIsRemovable, isRemovable else {
//                    return false
//                }
//                
//                // 如果当前目录名称与卷名相同，则认为是根目录
//                if let volumeName = resourceValues.volumeName, currentURL.lastPathComponent == volumeName {
//                    return true
//                }
//
//            } catch {
//                print("Error retrieving resource values:", error)
//                return false
//            }
//
//            // 检查是否已到最顶层目录
//            let parentURL = currentURL.deletingLastPathComponent()
//            if parentURL == currentURL { // 如果没有父级，说明已到顶层
//                break
//            }
//            currentURL = parentURL
//        }
//
//        return false
//    }
    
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
