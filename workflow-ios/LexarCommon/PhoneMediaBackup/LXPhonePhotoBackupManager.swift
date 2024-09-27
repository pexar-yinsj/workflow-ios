//
//  LXPhonePhotoBackupManager.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/23.
//


import Photos
import Foundation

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

class LXPhonePhotoBackupManager {

    // Singleton instance
    static let shared = LXPhonePhotoBackupManager()
    
    private let imageManager = PHCachingImageManager()
    private let fileManager = FileManager.default
    
    private var backedUpIdentifiers = Set<String>()
    
    private var isScanning = false
    private var unbackedAssets: [PHAsset] = []
    
    private init() {}
    
    // Create a backup folder in the SSD root directory
    func createBackupFolderInSSD(usbURL: URL) -> URL? {
        let rootBackupFolerName = LXPhonePhotoBackupManager.shared.generateBackupFolderName()
        let backupFolderURL = usbURL.appendingPathComponent(rootBackupFolerName)
        
        // Check if the folder exists
        if !fileManager.fileExists(atPath: backupFolderURL.path) {
            do {
                // Create the folder
                try fileManager.createDirectory(at: backupFolderURL, withIntermediateDirectories: true, attributes: nil)
                print("Backup folder created at \(backupFolderURL)")
            } catch {
                print("Failed to create backup folder: \(error.localizedDescription)")
                return nil
            }
        }
        
        return backupFolderURL
    }
    
    // Create year and month subfolders based on a given date
    func createSubfolders(in backupFolderURL: URL, for date: Date?) -> URL? {
        let calendar = Calendar.current
        
        // If the date is available, extract the year and month
        if let date = date {
            let year = calendar.component(.year, from: date)
            let month = calendar.component(.month, from: date)
            
            let yearFolderURL = backupFolderURL.appendingPathComponent("\(year)")
            let monthFolderURL = yearFolderURL.appendingPathComponent(String(format: "%02d", month))
            
            // Check if the folder exists, if not create the folder
            if !fileManager.fileExists(atPath: monthFolderURL.path) {
                do {
                    try fileManager.createDirectory(at: monthFolderURL, withIntermediateDirectories: true, attributes: nil)
                    print("Year and month folder created: \(monthFolderURL.path)")
                } catch {
                    print("Failed to create folder: \(error.localizedDescription)")
                    return nil
                }
            } else {
                print("Year and month folder already exists: \(monthFolderURL.path)")
            }
            
            return monthFolderURL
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

    // Backup all photos from the system album
    func backupAllPhotos(to ssdUrl: URL, completion: @escaping (Bool) -> Void) {
        let fetchOptions = PHFetchOptions()
        let allPhotos = PHAsset.fetchAssets(with: fetchOptions)
        self.backupAssets(allPhotos, to: ssdUrl, completion: completion)
    }
    
    // Backup a single album
    func backupAlbum(_ album: PHAssetCollection, to ssdUrl: URL, completion: @escaping (Bool) -> Void) {
        let fetchOptions = PHFetchOptions()
        let assets = PHAsset.fetchAssets(in: album, options: fetchOptions)
        self.backupAssets(assets, to: ssdUrl, completion: completion)
    }
    
    // Backup Live Photos (including photo and video components)
    func backupLivePhoto(_ asset: PHAsset, to ssdUrl: URL, completion: @escaping (Bool) -> Void) {
        let assetResources = PHAssetResource.assetResources(for: asset)
        
        let imageResource = assetResources.first { $0.type == .photo }
        let videoResource = assetResources.first { $0.type == .pairedVideo }
        
        guard let imageResource = imageResource, let videoResource = videoResource else {
            completion(false)
            return
        }
        
        let subSSDUrl =  generateSubFolderURL(asset, ssdUrl)

        
        // Use localIdentifier as the file name, replacing invalid characters with an underscore
        let safeFileName = self.safeFileName(asset: asset)
        
        // Append correct file extensions to the base filename
        let imagePath = subSSDUrl.appendingPathComponent("\(safeFileName).jpeg")
        let videoPath = subSSDUrl.appendingPathComponent("\(safeFileName).mov")
        
        // Check if the file already exists
        if self.fileManager.fileExists(atPath: imagePath.path) {
            print("File already exists at: \(imagePath)")
            completion(false)
            return
        }
        
        let manager = PHAssetResourceManager.default()
        // Backup image component
        manager.writeData(for: imageResource, toFile: imagePath, options: nil) { error in
            if let error = error {
                print("Failed to backup image: \(error)")
                completion(false)
                return
            }
            
            // Backup video component
            manager.writeData(for: videoResource, toFile: videoPath, options: nil) { error in
                if let error = error {
                    print("Failed to backup video: \(error)")
                    completion(false)
                    return
                }
                
                completion(true)
            }
        }
    }
    
    // MARK: - Helper Functions
    private func backupAssets(_ assets: PHFetchResult<PHAsset>, to ssdUrl: URL, completion: @escaping (Bool) -> Void) {
        var completed = 0
        for i in 0..<assets.count {
            let asset = assets.object(at: i)
            if asset.mediaType == .image {
                self.backupImage(asset, to: ssdUrl) { success in
                    completed += 1
                    if completed == assets.count {
                        completion(true)
                    }
                }
            } else if asset.mediaType == .video {
                self.backupVideo(asset, to: ssdUrl) { success in
                    completed += 1
                    if completed == assets.count {
                        completion(true)
                    }
                }
            } else if asset.mediaType == .unknown {
                print("Unknown asset type")
            }
        }
    }
    
    // generateSubFolderURL for Backup of media to SSD
    private func generateSubFolderURL(_ asset: PHAsset, _ ssdUrl: URL) -> URL {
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
    
    private func backupImage(_ asset: PHAsset, to ssdUrl: URL, completion: @escaping (Bool) -> Void) {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isSynchronous = true
        
        let subSSDUrl =  generateSubFolderURL(asset, ssdUrl)
        let creationDate = asset.creationDate
        
        imageManager.requestImageDataAndOrientation(for: asset, options: options) { data, _, _, _ in
            guard let imageData = data else {
                completion(false)
                return
            }
      
            // Use localIdentifier as the file name, replacing invalid characters with an underscore
            let safeFileName = self.safeFileName(asset: asset)
            let fileExtension = self.getImageExtension(asset: asset)
            let saveUrl = subSSDUrl.appendingPathComponent("\(safeFileName).\(fileExtension)")
            
            // Check if the file already exists
            if self.fileManager.fileExists(atPath: saveUrl.path) {
                print("File already exists at: \(saveUrl)")
                completion(false)
                return
            }
            
            do {
                try imageData.write(to: saveUrl)
                
                // Now, manually set the creation date on the file
                if let creationDate = creationDate {
                    var attributes = try self.fileManager.attributesOfItem(atPath: saveUrl.path)
                    attributes[FileAttributeKey.creationDate] = creationDate
                    try self.fileManager.setAttributes(attributes, ofItemAtPath: saveUrl.path)
                    print("Creation date set to: \(creationDate)")
                }
                completion(true)
            } catch {
                completion(false)
            }
        }
    }

    // Backup a video to SSD
    private func backupVideo(_ asset: PHAsset, to ssdUrl: URL, completion: @escaping (Bool) -> Void) {
        let options = PHVideoRequestOptions()
        options.deliveryMode = .automatic
        
        let subSSDUrl =  generateSubFolderURL(asset, ssdUrl)
        
        imageManager.requestAVAsset(forVideo: asset, options: options) { (avAsset, _, _) in
            guard let urlAsset = avAsset as? AVURLAsset else {
                completion(false)
                return
            }
       
            // Use localIdentifier as the file name, replacing invalid characters with an underscore
            let safeFileName = self.safeFileName(asset: asset)
            let fileExtension = self.getVideoExtension(asset: asset)
            let saveUrl = subSSDUrl.appendingPathComponent("\(safeFileName).\(fileExtension)")
            
            // Check if the file already exists
            if self.fileManager.fileExists(atPath: saveUrl.path) {
                print("File already exists at: \(saveUrl)")
                completion(false)
                return
            }
            
            do {
                try self.fileManager.copyItem(at: urlAsset.url, to: saveUrl)
                completion(true)
            } catch {
                completion(false)
            }
        }
    }
    
    // Helper to get image file extension
    private func getImageExtension(asset: PHAsset) -> String {
        return PhotoFormat.jpeg.rawValue // Defaulting to jpeg, you can customize as needed
    }
    
    // Helper to get video file extension
    private func getVideoExtension(asset: PHAsset) -> String {
        return VideoFormat.mov.rawValue // Defaulting to mov, you can customize as needed
    }
    
    // 获取备份文件名
    private func safeFileName(asset: PHAsset) -> String {
        return asset.localIdentifier.replacingOccurrences(of: "/", with: "_")
    }
    
    // Backup an album to a specified SSD path
//    func backupAlbumToSSD(album: PHAssetCollection, usbURL: URL, progressHandler: @escaping (String, Double, Double) -> Void, completion: @escaping (Bool, Error?) -> Void) {
//        let fetchOptions = PHFetchOptions()
//        let assets = PHAsset.fetchAssets(in: album, options: fetchOptions)
//        let backupFolderURL = createBackupFolderInSSD(usbURL: usbURL)
//        
//        guard let folderURL = backupFolderURL else {
//            completion(false, NSError(domain: "BackupError", code: 0, userInfo: [NSLocalizedDescriptionKey: "Could not create backup folder"]))
//            return
//        }
//        
//        let totalAssets = assets.count
//        var completedAssets = 0
//        
//        for i in 0..<assets.count {
//            let asset = assets.object(at: i)
//            let progress = Double(completedAssets) / Double(totalAssets)
//            
//            switch asset.mediaType {
//            case .image:
//                if asset.mediaSubtypes.contains(.photoLive) {
//                    // Backup Live Photo
//                    backupLivePhoto(asset, to: folderURL) { success in
//                        completedAssets += 1
//                        progressHandler(asset.localIdentifier, Double(i), progress)
//                        
//                        if completedAssets == totalAssets {
//                            completion(true, nil)
//                        }
//                    }
//                } else {
//                    // Backup normal image
//                    backupImage(asset, to: folderURL) { success in
//                        completedAssets += 1
//                        progressHandler(asset.localIdentifier, Double(i), progress)
//                        
//                        if completedAssets == totalAssets {
//                            completion(true, nil)
//                        }
//                    }
//                }
//            case .video:
//                // Backup video
//                backupVideo(asset, to: folderURL) { success in
//                    completedAssets += 1
//                    progressHandler(asset.localIdentifier, Double(i), progress)
//                    
//                    if completedAssets == totalAssets {
//                        completion(true, nil)
//                    }
//                }
//            default:
//                print("Unknown asset type")
//            }
//        }
//    }
    
//    func backupAlbumToSSD(album: PHAssetCollection, usbURL: URL, progressHandler: @escaping (String, Double, Double) -> Void, completion: @escaping (Bool, Error?) -> Void) {
//        let fetchOptions = PHFetchOptions()
//        let assets = PHAsset.fetchAssets(in: album, options: fetchOptions)
//        let backupFolderURL = createBackupFolderInSSD(usbURL: usbURL)
//        
//        guard let folderURL = backupFolderURL else {
//            completion(false, NSError(domain: "BackupError", code: 0, userInfo: [NSLocalizedDescriptionKey: "Could not create backup folder"]))
//            return
//        }
//        
//        let totalAssets = assets.count
//        var completedAssets = 0
//        
//        for i in 0..<assets.count {
//            let asset = assets.object(at: i)
//            let identifier = asset.localIdentifier // You can also use other identifiers such as filenames or creation dates
//            let progress = Double(completedAssets) / Double(totalAssets)
//            
//            // Check if the asset is already backed up
//            if backedUpIdentifiers.contains(identifier) {
//                print("Skipping duplicate asset with identifier: \(identifier)")
//                continue
//            }
//            
//            switch asset.mediaType {
//            case .image:
//                if asset.mediaSubtypes.contains(.photoLive) {
//                    // Backup Live Photo
//                    backupLivePhoto(asset, to: folderURL) { success in
//                        if success {
//                            // Mark as backed up
//                            self.backedUpIdentifiers.insert(identifier)
//                        }
//                        completedAssets += 1
//                        progressHandler(asset.localIdentifier, Double(i), progress)
//                        
//                        if completedAssets == totalAssets {
//                            completion(true, nil)
//                        }
//                    }
//                } else {
//                    // Backup normal image
//                    backupImage(asset, to: folderURL) { success in
//                        if success {
//                            // Mark as backed up
//                            self.backedUpIdentifiers.insert(identifier)
//                        }
//                        completedAssets += 1
//                        progressHandler(asset.localIdentifier, Double(i), progress)
//                        
//                        if completedAssets == totalAssets {
//                            completion(true, nil)
//                        }
//                    }
//                }
//            case .video:
//                // Backup video
//                backupVideo(asset, to: folderURL) { success in
//                    if success {
//                        // Mark as backed up
//                        self.backedUpIdentifiers.insert(identifier)
//                    }
//                    completedAssets += 1
//                    progressHandler(asset.localIdentifier, Double(i), progress)
//                    
//                    if completedAssets == totalAssets {
//                        completion(true, nil)
//                    }
//                }
//            default:
//                print("Unknown asset type")
//            }
//        }
//    }
    
    // Backup individual album to SSD
    func backupAlbumToSSD(album: PHAssetCollection, usbURL: URL, progressHandler: @escaping (String, Double, Double) -> Void, completion: @escaping (Bool, Error?) -> Void) {
        let fetchOptions = PHFetchOptions()
        let assets = PHAsset.fetchAssets(in: album, options: fetchOptions)
        let backupFolderURL = createBackupFolderInSSD(usbURL: usbURL)
        
        guard let folderURL = backupFolderURL else {
            completion(false, NSError(domain: "BackupError", code: 0, userInfo: [NSLocalizedDescriptionKey: "Could not create backup folder"]))
            return
        }
        
        let totalAssets = assets.count
        var completedAssets = 0
        
        for i in 0..<assets.count {
            let asset = assets.object(at: i)
            let identifier = asset.localIdentifier
            let progress = Double(completedAssets) / Double(totalAssets)
            
            // Check if the asset is already backed up using thread-safe access
            if backedUpIdentifiers.contains(identifier) {
                print("Skipping duplicate asset with identifier: \(identifier)")
                return
            }
            self.backedUpIdentifiers.insert(identifier)
            switch asset.mediaType {
            case .image:
                if asset.mediaSubtypes.contains(.photoLive) {
                    
                    // Backup Live Photo
                    backupLivePhoto(asset, to: folderURL) { success in
                        if !success {
                            // Mark as backed up using thread-safe access
                            self.backedUpIdentifiers.remove(identifier)
                            // TODO:Comic
                            // 打印错误日志
                        }
                        completedAssets += 1
                        progressHandler(asset.localIdentifier, Double(i), progress)
                        
                        if completedAssets == totalAssets {
                            completion(true, nil)
                        }
                    }
                } else {
                    // Backup normal image
                    backupImage(asset, to: folderURL) { success in
                        if !success {
                            self.backedUpIdentifiers.remove(identifier)
                            // TODO:Comic
                            // 打印错误日志
                        }
                        completedAssets += 1
                        progressHandler(asset.localIdentifier, Double(i), progress)
                        
                        if completedAssets == totalAssets {
                            completion(true, nil)
                        }
                    }
                }
            case .video:
                // Backup video
                backupVideo(asset, to: folderURL) { success in
                    if !success {
                        self.backedUpIdentifiers.remove(identifier)
                        // TODO:Comic
                        // 打印错误日志
                    }
                    completedAssets += 1
                    progressHandler(asset.localIdentifier, Double(i), progress)
                    
                    if completedAssets == totalAssets {
                        completion(true, nil)
                    }
                }
            default:
                print("Unknown asset type")
            }
        }
    }
    
    // Backup photos to a specific SSD path
    func backupPhotosToSSD(_ photos: [PHAsset], forAlbum album: PHAssetCollection, diskPath: URL, progressHandler: @escaping (String, Double, Double) -> Void, completion: @escaping (Bool) -> Void) {
        let totalPhotos = photos.count
        var completedPhotos = 0
        
        for i in 0..<photos.count {
            let asset = photos[i]
            let progress = Double(completedPhotos) / Double(totalPhotos)
            
            switch asset.mediaType {
            case .image:
                if asset.mediaSubtypes.contains(.photoLive) {
                    // Backup Live Photo
                    backupLivePhoto(asset, to: diskPath) { success in
                        completedPhotos += 1
                        progressHandler(asset.localIdentifier, Double(i), progress)
                        
                        if completedPhotos == totalPhotos {
                            completion(true)
                        }
                    }
                } else {
                    // Backup normal image
                    backupImage(asset, to: diskPath) { success in
                        completedPhotos += 1
                        progressHandler(asset.localIdentifier, Double(i), progress)
                        
                        if completedPhotos == totalPhotos {
                            completion(true)
                        }
                    }
                }
            case .video:
                // Backup video
                backupVideo(asset, to: diskPath) { success in
                    completedPhotos += 1
                    progressHandler(asset.localIdentifier, Double(i), progress)
                    
                    if completedPhotos == totalPhotos {
                        completion(true)
                    }
                }
            default:
                print("Unknown asset type")
            }
        }
    }
    
        
    func backupAlbumsToSSD(selectedAlbumsWithAssets: [Album], usbURL: URL, progressHandler: @escaping (String, Double, Double) -> Void, completion: @escaping (Bool, Error?) -> Void) {
        var overallSuccess = false
        var encounteredError: Error?
        
        let totalAlbums = selectedAlbumsWithAssets.count
        var completedAlbums = 0
        
        for albumData in selectedAlbumsWithAssets {
            guard let album = LXPhotosAccess.shared.fetchAlbum(with: albumData.localIdentifier) else {
                print("Failed to fetch album with identifier: \(albumData.localIdentifier)")
                completion(false, NSError(domain: "BackupError", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to fetch album."]))
                return
            }
            
            backupAlbumToSSD(album: album, usbURL: usbURL, progressHandler: { assetId, completedAssets, progress in
                // Update the progress for each asset within the current album
                let albumProgress = Double(completedAlbums) / Double(totalAlbums)
                let overallProgress = albumProgress + (progress / Double(totalAlbums))
                progressHandler(assetId, completedAssets, overallProgress)
            }, completion: { success, error in
                if !success {
                    overallSuccess = false
                    encounteredError = error
                }
                
                completedAlbums += 1
            })
        }
        
  
        // TODO:Comic 这里备份 overallSuccess 变量的判断需要异步分组处理，晚点再处理
        // 完全备份完需要通知出去
        
        // When all albums are processed, complete the overall operation
        if overallSuccess {
            // TODO:Comic 清空过滤组
            self.backedUpIdentifiers.removeAll()
            // TODO:Comic 增加通知外面备份结果及状态
            
            completion(true, nil)
        } else {
            // TODO:Comic 清空过滤组
            // TODO:Comic 增加通知外面备份结果及状态
            
            self.backedUpIdentifiers.removeAll()
            completion(false, encounteredError)
        }
    
    }
    
    
    // Method to scan and compare system assets with SSD files
    func scanForUnbackedAssets(ssdURL: URL, completion: @escaping ([PHAsset]) -> Void) {
        // If already scanning, avoid re-triggering the process
        guard !isScanning else {
            print("Already scanning.")
            return
        }
        
        // TODO:Comic
        clearUnbackedAssets()
        
        // Set scanning flag to true
        isScanning = true
        
        DispatchQueue.global(qos: .background).async { [weak self] in
            guard let self = self else { return }
            
            // Load all file names from SSD asynchronously
            LXExternalSSDMediaAccess.shared.loadMediaFileNamesFromDisk(url: ssdURL) { [weak self] ssdFileNames in
                guard let self = self else { return }
                
                // Fetch all system assets from the Photos library asynchronously
                LXPhotosAccess.shared.fetchAndStoreAllAssets { [weak self] systemAssets in
                    guard let self = self else { return }
                    
                    var unbackedAssets: [PHAsset] = []
                    
                    // Compare each asset from the system album with SSD file names
                    for asset in systemAssets {
//                        let assetIdentifier = asset.localIdentifier.components(separatedBy: "/").first ?? ""
                        let safeAssetFileName = self.safeFileName(asset: asset)
                        
                        // Check if the asset's identifier is not in SSD file names
                        if !ssdFileNames.contains(safeAssetFileName) {
                            unbackedAssets.append(asset)
                        }
                    }
                    
                    // Store the unbacked assets
                    self.unbackedAssets = unbackedAssets
                    
                    // Return the list of unbacked system assets
                    DispatchQueue.main.async {
                        completion(unbackedAssets)
                    }
                    
                    // Set scanning flag to false after the operation completes
                    self.isScanning = false
                }
            }
        }
    }
    
    // Method to retrieve saved unbacked assets
    func getUnbackedAssets() -> [PHAsset] {
        return unbackedAssets
    }
    
    func clearUnbackedAssets() {
        unbackedAssets.removeAll()
    }
    
    func generateBackupFolderName() -> String {
        let deviceModel = UIDevice.current.modelName // This will get the phone model, e.g., iPhone15
        let backupFolderName = "Lexar Photos Backup" + "/" + deviceModel
        return backupFolderName
    }
    
    func generateBackupRootFolderURL(usbURL: URL) -> URL{
        // Generate the backup folder name using your LXPhonePhotoBackupManager
        let rootBackupFolderName = LXPhonePhotoBackupManager.shared.generateBackupFolderName()
        
        // Append the generated backup folder name to the USB URL
        let backupFolderURL = usbURL.appendingPathComponent(rootBackupFolderName)
        
        return backupFolderURL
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

}

extension UIDevice {
    var modelName: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let machineMirror = Mirror(reflecting: systemInfo.machine)
        let identifier = machineMirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
        
        return mapToDevice(identifier: identifier)
    }
    
    private func mapToDevice(identifier: String) -> String {
        let deviceMap: [String: String] = [
            // iPhone 15 series
            "iPhone16,1": "iPhone 15",
            "iPhone16,2": "iPhone 15 Plus",
            "iPhone16,3": "iPhone 15 Pro",
            "iPhone16,4": "iPhone 15 Pro Max",
            // iPhone 14 series
            "iPhone15,2": "iPhone 14 Pro",
            "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone15,4": "iPhone 15",
            "iPhone15,5": "iPhone 15 Plus",
            "iPhone14,7": "iPhone 14",
            "iPhone14,8": "iPhone 14 Plus",
            // Add mappings for other models as needed
            "iPhone14,2": "iPhone 13 Pro",
            "iPhone14,3": "iPhone 13 Pro Max",
            "iPhone13,4": "iPhone 12 Pro Max",
            "iPhone13,3": "iPhone 12 Pro",
            "iPhone13,2": "iPhone 12",
            "iPhone13,1": "iPhone 12 Mini",
            // Add other models below
            // ...
            "i386": "Simulator",
            "x86_64": "Simulator",
            "arm64": "Simulator"
        ]
        
        return deviceMap[identifier] ?? identifier // Return identifier if not found
    }
}
