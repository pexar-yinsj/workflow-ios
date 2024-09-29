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

class LXExternalSSDMediaAccess {
    
    static let shared = LXExternalSSDMediaAccess()
    
    // This is where you would store the media items loaded from SSD
    var mediaItems: [MediaItem] = []
    
    // Store all file names from SSD for comparison with already backed-up data
    var allFileNames: Set<String> = []
    
    // Load media files from a directory on SSD
//    func loadMediaFromDisk(url: URL, completion: @escaping ([MediaItem]) -> Void) {
//        var loadedMediaItems: [MediaItem] = []
//        
//        // Ensuring the URL is a directory
//        var isDir: ObjCBool = false
//        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
//            print("The path specified is not a directory.")
//            completion([])
//            return
//        }
//        
//        do {
//            // Create an enumerator to go through all files in the directory and its subdirectories
//            let fileEnumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.creationDateKey], options: [.skipsHiddenFiles], errorHandler: { (url, error) -> Bool in
//                print("Error enumerating files at \(url): \(error)")
//                return true
//            })
//            
//            while let fileURL = fileEnumerator?.nextObject() as? URL {
//                var isDir: ObjCBool = false
//                FileManager.default.fileExists(atPath: fileURL.path, isDirectory: &isDir)
//                
//                // Skip directories, we only want files
//                if isDir.boolValue { continue }
//                
//                let mediaType = determineMediaType(fileURL)
//                
//                // Check if the file has already been processed (de-duplication logic)
//                let baseFileName = fileURL.deletingPathExtension().lastPathComponent
//                if loadedMediaItems.contains(where: { $0.imgUrl?.deletingPathExtension().lastPathComponent == baseFileName }) {
//                    // Skip if the base file name is already in the list
//                    print("Skip if the base file name is already in the list")
//                    continue
//                }
//                
//                // Process only recognized media types
//                if mediaType != .MediaItem_unknow {
//                    let creationDate = try fileURL.resourceValues(forKeys: [.creationDateKey]).creationDate ?? Date()
//                    var mediaItem = MediaItem(asset: nil, imgUrl: fileURL, creationDate: creationDate, isSelected: false, videoUrl: nil, mediaItemType: mediaType)
//                    
//                    // If it's a Live Photo, ensure to set both photo and video URLs appropriately
//                    if mediaType == .MediaItem_livephoto {
//                        if let pairedURL = findPairedFile(for: fileURL) {
//                            mediaItem.videoUrl = pairedURL
//                        }
//                    }
//                    
//                    if mediaType == .MediaItem_video {
//                        let asset = AVAsset(url: fileURL)
//                        // TODO:Comic API同步变异步
//                        let duration = CMTimeGetSeconds(asset.duration)
//                        mediaItem.videoDuration = duration
//                        mediaItem.videoUrl = fileURL
//                        print("Video duration: \(duration) seconds")
//                    }
//                    
//                    loadedMediaItems.append(mediaItem)
//                }
//            }
//            
//            self.mediaItems = loadedMediaItems
//            completion(loadedMediaItems)
//        } catch {
//            print("Error reading directory contents: \(error)")
//            completion([])
//        }
//    }
    
//    func loadMediaFromDisk(url: URL, completion: @escaping ([MediaItem]) -> Void) {
//        var loadedMediaItems: [MediaItem] = []
//        
//        // Ensure the URL is a directory
//        var isDir: ObjCBool = false
//        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
//            print("[loadMediaFromDisk] The path specified is not a directory.\(url)")
//            completion([])
//            return
//        }
//        
//        // Dispatch the file loading to a background queue
//        let loadingQueue = DispatchQueue(label: "mediaLoadingQueue", attributes: .concurrent)
//        
//        loadingQueue.async { [weak self] in
//            guard let self = self else { return }
//            
//            do {
//                // Create an enumerator to go through all files in the directory and its subdirectories
//                let fileEnumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.creationDateKey], options: [.skipsHiddenFiles], errorHandler: { (url, error) -> Bool in
//                    print("Error enumerating files at \(url): \(error)")
//                    return true
//                })
//                
//                var batch: [MediaItem] = []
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
//                    // De-duplication logic for Live Photos
//                    let baseFileName = fileURL.deletingPathExtension().lastPathComponent
//                    if loadedMediaItems.contains(where: { $0.imgUrl?.deletingPathExtension().lastPathComponent == baseFileName }) {
//                        // Skip duplicate Live Photo items (based on base file name)
//                        continue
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
////                        if mediaType == .MediaItem_video {
////                            let asset = AVAsset(url: fileURL)
////                            asset.load(.duration) { time, error in
////                                if error == nil {
////                                    let duration = CMTimeGetSeconds(time)
////                                    mediaItem.videoDuration = duration
////                                    mediaItem.videoUrl = fileURL
////                                    print("Video duration: \(duration) seconds")
////                                }
////                            }
////                        }
//                        
//                        if mediaType == .MediaItem_video {
//                            let asset = AVAsset(url: fileURL)
//                            // TODO:Comic API同步变异步
//                            let duration = CMTimeGetSeconds(asset.duration)
//                            mediaItem.videoDuration = duration
//                            mediaItem.videoUrl = fileURL
//                            print("Video duration: \(duration) seconds")
//                        }
//                        
//                        
//                        // Add mediaItem to batch
//                        batch.append(mediaItem)
//                        
//                        // If batch size is reached, call the completion handler with current batch
//                        if batch.count >= 100 {
//                            DispatchQueue.main.async {
//                                completion(batch)
//                            }
//                            loadedMediaItems.append(contentsOf: batch)
//                            batch.removeAll()
//                        }
//                    }
//                }
//                
//                // Handle the remaining batch
//                if !batch.isEmpty {
//                    DispatchQueue.main.async {
//                        completion(batch)
//                    }
//                    loadedMediaItems.append(contentsOf: batch)
//                }
//            } catch {
//                print("Error reading directory contents: \(error)")
//                DispatchQueue.main.async {
//                    completion([])
//                }
//            }
//        }
//    }
    
//    func loadMediaFromDisk(url: URL, completion: @escaping ([MediaItem]) -> Void) {
//        var loadedMediaItems: [MediaItem] = []
//        
//        // Ensure the URL is a directory
//        var isDir: ObjCBool = false
//        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
//            print("[loadMediaFromDisk] The path specified is not a directory.\(url)")
//            completion([])
//            return
//        }
//        
//        // Dispatch the file loading to a background queue
//        let loadingQueue = DispatchQueue(label: "mediaLoadingQueue", attributes: .concurrent)
//        
//        loadingQueue.async { [weak self] in
//            guard let self = self else { return }
//            
//            do {
//                // Create an enumerator to go through all files in the directory and its subdirectories
//                let fileEnumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.creationDateKey], options: [.skipsHiddenFiles], errorHandler: { (url, error) -> Bool in
//                    print("Error enumerating files at \(url): \(error)")
//                    return true
//                })
//                
//                var batch: [MediaItem] = []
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
//                    // De-duplication logic for Live Photos
//                    let baseFileName = fileURL.deletingPathExtension().lastPathComponent
//                    if loadedMediaItems.contains(where: { $0.imgUrl?.deletingPathExtension().lastPathComponent == baseFileName }) {
//                        // Skip duplicate Live Photo items (based on base file name)
//                        continue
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
////                        if mediaType == .MediaItem_video {
////                            let asset = AVAsset(url: fileURL)
////                            asset.load(.duration) { time, error in
////                                if error == nil {
////                                    let duration = CMTimeGetSeconds(time)
////                                    mediaItem.videoDuration = duration
////                                    mediaItem.videoUrl = fileURL
////                                    print("Video duration: \(duration) seconds")
////                                }
////                            }
////                        }
//                        
//                        if mediaType == .MediaItem_video {
//                            let asset = AVAsset(url: fileURL)
//                            // TODO:Comic API同步变异步
//                            let duration = CMTimeGetSeconds(asset.duration)
//                            mediaItem.videoDuration = duration
//                            mediaItem.videoUrl = fileURL
//                            print("Video duration: \(duration) seconds")
//                        }
//                        
//                        // Add mediaItem to batch
//                        batch.append(mediaItem)
//                        
//                        // If batch size is reached, call the completion handler with current batch
//                        if batch.count >= 100 {
//                            DispatchQueue.main.async {
//                                completion(batch)
//                            }
//                            loadedMediaItems.append(contentsOf: batch)
//                            batch.removeAll()
//                        }
//                    }
//                }
//                
//                // Handle the remaining batch
//                if !batch.isEmpty {
//                    DispatchQueue.main.async {
//                        completion(batch)
//                    }
//                    loadedMediaItems.append(contentsOf: batch)
//                }
//            } catch {
//                print("Error reading directory contents: \(error)")
//                DispatchQueue.main.async {
//                    completion([])
//                }
//            }
//        }
//    }
    
    func loadMediaFromDisk(url: URL, completion: @escaping ([MediaItem]) -> Void) {
        var loadedMediaItems: [MediaItem] = []
        var processedFileNames = Set<String>()  // Set to track processed base file names
        
        // Ensure the URL is a directory
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
            print("[loadMediaFromDisk] The path specified is not a directory.\(url)")
            completion([])
            return
        }
        
        // Dispatch the file loading to a background queue
        let loadingQueue = DispatchQueue(label: "mediaLoadingQueue", attributes: .concurrent)
        
        loadingQueue.async { [weak self] in
            guard let self = self else { return }
            
            do {
                // Create an enumerator to go through all files in the directory and its subdirectories
                let fileEnumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.creationDateKey], options: [.skipsHiddenFiles], errorHandler: { (url, error) -> Bool in
                    print("Error enumerating files at \(url): \(error)")
                    return true
                })
                
                var batch: [MediaItem] = []
                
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
                        print("[loadedMediaItems] Processing-- \(baseFileName)")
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
                            // TODO:Comic API同步变异步
//                            let duration = CMTimeGetSeconds(asset.duration)
//                            mediaItem.videoDuration = duration
                            mediaItem.videoUrl = fileURL
                        }
                        
                        // Add mediaItem to batch
                        batch.append(mediaItem)
                        
                        // If batch size is reached, call the completion handler with current batch
                        if batch.count >= 100 {
                            DispatchQueue.main.async {
                                completion(batch)
                            }
                            loadedMediaItems.append(contentsOf: batch)
                            batch.removeAll()
                        }
                    }
                }
                
                // Handle the remaining batch
                if !batch.isEmpty {
                    DispatchQueue.main.async {
                        completion(batch)
                    }
                    loadedMediaItems.append(contentsOf: batch)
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
    
    // Compare current files with already backed-up files
    func filterBackedUpMedia(backedUpFileNames: Set<String>) -> [MediaItem] {
        let unbackedUpItems = mediaItems.filter { mediaItem in
            guard let fileName = mediaItem.imgUrl?.deletingPathExtension().lastPathComponent else {
                return false
            }
            return !backedUpFileNames.contains(fileName)
        }
        
        return unbackedUpItems
    }
    
    // Example of how to use the filter method
    func loadAndFilterMediaFromDisk(url: URL, backedUpFileNames: Set<String>, completion: @escaping ([MediaItem]) -> Void) {
        loadMediaFromDisk(url: url) { [weak self] loadedItems in
            guard let self = self else { return }
            let unbackedUpItems = self.filterBackedUpMedia(backedUpFileNames: backedUpFileNames)
            completion(unbackedUpItems)
        }
    }
    

    func loadThumbnail(from mediaItem: MediaItem, targetSize: CGSize, completion: @escaping (UIImage?) -> Void) {
        if let imageUrl = mediaItem.imgUrl, mediaItem.mediaItemType == .MediaItem_image || mediaItem.mediaItemType == .MediaItem_livephoto {
            // Load image thumbnail using SDWebImage for photos
            let options = SDWebImageOptions.scaleDownLargeImages.union(.highPriority)
            let context = [SDWebImageContextOption.imageThumbnailPixelSize: NSValue(cgSize: targetSize)]
            
            SDWebImageManager.shared.loadImage(
                with: imageUrl,
                options: options,
                context: context,
                progress: nil
            ) { image, _, _, _, _, _ in
                completion(image)
            }
            
        } else if let videoUrl = mediaItem.videoUrl, mediaItem.mediaItemType == .MediaItem_video {
            // Generate a unique cache key for the video URL
            let cacheKey = "video-thumbnail-\(videoUrl.absoluteString)"
            
            // Check if the thumbnail is already cached
            if let cachedImage = SDImageCache.shared.imageFromCache(forKey: cacheKey) {
                completion(cachedImage)
            } else {
                // Generate the first frame of the video as a thumbnail
                let asset = AVAsset(url: videoUrl)
                let imageGenerator = AVAssetImageGenerator(asset: asset)
                imageGenerator.appliesPreferredTrackTransform = true
                imageGenerator.maximumSize = targetSize
                
                // Capture the first frame (0 seconds)
                let time = CMTime(seconds: 0.0, preferredTimescale: 600)
                
                DispatchQueue.global().async {
                    do {
                        let cgImage = try imageGenerator.copyCGImage(at: time, actualTime: nil)
                        let thumbnail = UIImage(cgImage: cgImage)
                        
                        // Cache the generated thumbnail
                        SDImageCache.shared.store(thumbnail, forKey: cacheKey, completion: nil)
                        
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
        } else {
            completion(nil) // Unsupported media type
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
}
