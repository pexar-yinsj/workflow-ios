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

class LXPhonePhotoBackupManager {

    // Singleton instance
    static let shared = LXPhonePhotoBackupManager()
    
    private let imageManager = PHCachingImageManager()
    private let fileManager = FileManager.default
    
    private var backedUpIdentifiers = Set<String>()
    
    private var unbackedAssets: [MediaItem] = []
    
    // Change the protection level of currentBackupStatus from private to internal/private(set) so it can be read externally
    private(set) var currentBackupStatus: BackupStatus = .idle
        
    // Method to expose the current backup status
    public func getCurrentBackupStatus() -> BackupStatus {
        return currentBackupStatus
    }
    
    private init() {}
        
    func createOrRetrieveBackupFolderInSSD(usbURL: URL) -> URL {
        // Generate the backup folder name using LXPhonePhotoBackupManager
        let rootBackupFolderName = LXPhonePhotoBackupManager.shared.generateBackupFolderName()
        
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
    
//    // Create year and month subfolders based on a given date
//    func createSubfolders(in backupFolderURL: URL, for date: Date?) -> URL? {
//        let calendar = Calendar.current
//        
//        // If the date is available, extract the year and month
//        if let date = date {
//            let year = calendar.component(.year, from: date)
//            let month = calendar.component(.month, from: date)
//            
//            let yearFolderURL = backupFolderURL.appendingPathComponent("\(year)")
//            let monthFolderURL = yearFolderURL.appendingPathComponent(String(format: "%02d", month))
//            if !fileManager.fileExists(atPath: monthFolderURL.path) {
//                do {
//                    try fileManager.createDirectory(at: monthFolderURL, withIntermediateDirectories: true, attributes: nil)
//                    print("Year and month folder created: \(monthFolderURL.path)")
//                } catch {
//                    print("Failed to create folder: \(error.localizedDescription)")
//                    return nil
//                }
//            } else {
//                print("Year and month folder already exists: \(monthFolderURL.path)")
//            }
//            
//            return monthFolderURL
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
                    print("Year, month, and day folder created: \(dayFolderURL.path)")
                } catch {
                    print("Failed to create folder: \(error.localizedDescription)")
                    return nil
                }
            } else {
                print("Year, month, and day folder already exists: \(dayFolderURL.path)")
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
     
    private func isSupportAutoBackup()-> Bool{
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
    }
    
    // Helper method to check if the photos backup setup is complete
    func isBackupSetupFinished() -> Bool {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
    }
    
    // Method to check and scan for unbacked assets and calculate the size & copy time
//    func checkAndScanForUnbackedAssets(ssdURL: URL, completion: @escaping ([PHAsset], Int64, TimeInterval) -> Void) {
//        // Ensure we are not already in checking, scanning, or backuping states
//        guard currentBackupStatus != .checking, currentBackupStatus != .scanning, currentBackupStatus != .backuping else {
//            print("[checkAndScanForUnbackedAssets] Already performing a backup operation.")
//            return
//        }
//        
//        // Set status to 'checking' for counting unbacked assets
//        currentBackupStatus = .checking
//
//        // Clear any previous unbacked assets
//        clearUnbackedAssets()
//
//        // Perform the checking operation asynchronously
//        DispatchQueue.global(qos: .background).async { [weak self] in
//            guard let self = self else { return }
//
//            // Load all file names from the SSD
//            LXExternalSSDMediaAccess.shared.loadMediaFileNamesFromDisk(url: ssdURL) { [weak self] ssdFileNames in
//                guard let self = self else { return }
//
//                // Fetch all system assets from the Photos library
//                LXPhotosAccess.shared.fetchAndStoreAllAssets { [weak self] systemAssets in
//                    guard let self = self else { return }
//
//                    // Initialize an array to hold the unbacked assets
//                    var unbackedAssets: [PHAsset] = []
//
//                    // Compare each system asset with SSD file names
//                    for asset in systemAssets {
//                        let safeAssetFileName = self.safeFileName(asset: asset)
//
//                        // If the asset's filename is not in SSD file names, mark it as unbacked
//                        if !ssdFileNames.contains(safeAssetFileName) {
//                            unbackedAssets.append(asset)
//                        }
//                    }
//
//                    // After checking, move to the scanning stage if auto-backup is enabled
//                    DispatchQueue.main.async {
//                        // Once checking is done, transition to `checkDone` status
//                        self.currentBackupStatus = .checkDone
//                        
//                        if self.isSupportAutoBackup() {
//                            self.currentBackupStatus = .scanning
//                            self.scanAssetsForSizeAndTime(unbackedAssets, completion: completion)
//                        } else {
//                            self.currentBackupStatus = .pending
//                            completion([], 0, 0) // Auto-backup is disabled, set status to pending
//                        }
//                    }
//                }
//            }
//        }
//    }
   
    func checkAndScanForUnbackedAssets(ssdURL: URL, completion: @escaping ([MediaItem], Int64, TimeInterval) -> Void) {
        // 确保我们不处于 checking、scanning 或 backuping 状态
        guard currentBackupStatus != .checking, currentBackupStatus != .scanning, currentBackupStatus != .backuping else {
            print("[checkAndScanForUnbackedAssets] 已经在执行备份操作。")
            return
        }
        
        // 设置状态为 'checking'，以便计算未备份的资产
        currentBackupStatus = .checking

        // 清除之前的未备份资产
        clearUnbackedAssets()

        // 获取用户选择的相册
        guard let selectedAlbumsWithAssets = self.retriveUserSelectedPhotosBackupAlbums() else {
            print("[checkAndScanForUnbackedAssets] 无选中的相册。")
            completion([], 0, 0)
            return
        }

        // 异步执行检查操作
        DispatchQueue.global(qos: .background).async { [weak self] in
            guard let self = self else { return }

            // 从 SSD 中加载所有文件名
            LXExternalSSDMediaAccess.shared.loadMediaFileNamesFromDisk(url: ssdURL) { [weak self] ssdFileNames in
                guard let self = self else { return }

                // 从用户选择的相册中获取媒体项目
                LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums(albums: selectedAlbumsWithAssets) { [weak self] selectedMediaItems in
                    guard let self = self else { return }

                    // 初始化一个数组来保存未备份的媒体项
//                    var unbackedMediaItems: [MediaItem] = []

                    // 对比每个选中的媒体项目与 SSD 文件名
                    for mediaItem in selectedMediaItems {
                        let safeAssetFileName = self.safeFileName(asset: mediaItem.asset!)

                        // 如果资产的文件名不在 SSD 文件名中，标记为未备份
                        if !ssdFileNames.contains(safeAssetFileName) {
                            unbackedAssets.append(mediaItem)
                            mediaItem.updateBackupStatus(.unknown)  // 更新为未备份状态
                            print(message: "[selectedMediaItems] unbackedAssets --\(String(describing: mediaItem.asset))")
                        } else {
                            mediaItem.updateBackupStatus(.backupCompleted)  // 更新为已备份状态
                        }
                        print(message: "[selectedMediaItems] --\(String(describing: mediaItem.asset))")
                    }
 
                    // 检查完成后，如果启用了自动备份，则移动到扫描阶段
                    DispatchQueue.main.async {
                        self.currentBackupStatus = .checkDone // 完成检查

                        if self.isSupportAutoBackup() {
                            self.currentBackupStatus = .scanning
                            self.scanAssetsForSizeAndTime(self.unbackedAssets, completion: completion)
                        } else {
                            self.currentBackupStatus = .pending
                            completion([], 0, 0) // 如果未启用自动备份，则状态设置为待处理
                        }
                    }
                }
            }
        }
    }

    // Method to scan the unbacked assets and calculate size & time
//    private func scanAssetsForSizeAndTime(_ assets: [PHAsset], completion: @escaping ([PHAsset], Int64, TimeInterval) -> Void) {
//        // Ensure scanning is not interrupted by other operations and checkDone state exists
//        guard currentBackupStatus == .checkDone || currentBackupStatus == .scanning else {
//            print("[scanAssetsForSizeAndTime] Invalid operation. Current status: \(currentBackupStatus)")
//            return
//        }
//        
//        // Transition from checkDone to scanning
//        currentBackupStatus = .scanning
//        
//        // Calculate the total size and estimated time to backup these assets
//        DispatchQueue.global(qos: .background).async {
//            var totalSize: Int64 = 0 // in bytes
//            var estimatedCopyTime: TimeInterval = 0
//            
//            for asset in assets {
//                // Estimate the size and copy time of each asset (you'll need logic to calculate based on media type)
//                if asset.mediaType == .image {
//                    totalSize += self.estimateImageSize(asset)
//                    estimatedCopyTime += self.estimateCopyTime(asset)
//                } else if asset.mediaType == .video {
//                    totalSize += self.estimateVideoSize(asset)
//                    estimatedCopyTime += self.estimateCopyTime(asset)
//                }
//            }
//
//            // Return the list of unbacked assets, total size, and estimated copy time
//            DispatchQueue.main.async {
//                self.currentBackupStatus = .idle // Scanning complete
//                completion(assets, totalSize, estimatedCopyTime)
//            }
//        }
//    }
    
    private func scanAssetsForSizeAndTime(_ mediaItems: [MediaItem], completion: @escaping ([MediaItem], Int64, TimeInterval) -> Void) {
        // 确保扫描不会被其他操作中断，并且当前状态为 checkDone 或 scanning
        guard currentBackupStatus == .checkDone || currentBackupStatus == .scanning else {
            print("[scanAssetsForSizeAndTime] 无效操作。当前状态: \(currentBackupStatus)")
            return
        }
        
        // 从 checkDone 状态转换为 scanning 状态
        currentBackupStatus = .scanning
        
        // 计算这些媒体项目的总大小和预估的复制时间
        DispatchQueue.global(qos: .background).async {
            var totalSize: Int64 = 0 // 单位: 字节
            var estimatedCopyTime: TimeInterval = 0
            
            for mediaItem in mediaItems {
                guard let asset = mediaItem.asset else { continue } // 确保每个 mediaItem 都有一个有效的 PHAsset
                
                // 根据媒体类型估算大小和复制时间
                if asset.mediaType == .image {
                    totalSize += self.estimateImageSize(asset)
                    estimatedCopyTime += self.estimateCopyTime(asset)
                } else if asset.mediaType == .video {
                    totalSize += self.estimateVideoSize(asset)
                    estimatedCopyTime += self.estimateCopyTime(asset)
                }
            }
            
            // 返回未备份的媒体项列表、总大小和预估复制时间
            DispatchQueue.main.async {
                self.currentBackupStatus = .idle // 扫描完成
                completion(mediaItems, totalSize, estimatedCopyTime)
            }
        }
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
    private func clearUnbackedAssets() {
        unbackedAssets.removeAll()
        currentBackupStatus = .idle // Reset the backup status
    }

    // Method to retrieve saved unbacked assets
    func getUnbackedAssets() -> [MediaItem] {
        return unbackedAssets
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
    func cancelBackup() {
        // Set the status to canceled or idle
        currentBackupStatus = .idle
        
        // Cancel any file operations
        cancelFileOperations()
        
        // Clear unbacked assets or progress if needed
        clearUnbackedAssets()
        
        print("[LXPhonePhotoBackupManager] Backup task canceled and resources cleared.")
    }
    
    // Helper method to cancel file operations
    private func cancelFileOperations() {
        // TODO:Comic
        // Check and close any open input or output streams
//        if let inputStream = activeInputStream {
//            inputStream.close()
//            print("[cancelFileOperations] Input stream closed.")
//        }
//        
//        if let outputStream = activeOutputStream {
//            outputStream.close()
//            print("[cancelFileOperations] Output stream closed.")
//        }
//        
//        // Optionally, delete any partially written files if necessary
//        if let partiallyWrittenFileUrl = currentFileUrl {
//            do {
//                try FileManager.default.removeItem(at: partiallyWrittenFileUrl)
//                print("[cancelFileOperations] Partially written file removed at \(partiallyWrittenFileUrl).")
//            } catch {
//                print("[cancelFileOperations] Failed to remove partially written file: \(error.localizedDescription).")
//            }
//        }
//        
//        // Reset file operation-related properties
//        activeInputStream = nil
//        activeOutputStream = nil
//        currentFileUrl = nil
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
            // iPhone Simulator
            "i386": "iPhone Simulator",
            "x86_64": "iPhone Simulator",
            "arm64": "iPhone Simulator",
            
            // iPhone models
            "iPhone10,6": "iPhone X GSM",
            "iPhone11,2": "iPhone XS",
            "iPhone11,4": "iPhone XS Max",
            "iPhone11,6": "iPhone XS Max Global",
            "iPhone11,8": "iPhone XR",
            "iPhone12,1": "iPhone 11",
            "iPhone12,3": "iPhone 11 Pro",
            "iPhone12,5": "iPhone 11 Pro Max",
            "iPhone12,8": "iPhone SE 2nd Gen",
            "iPhone13,1": "iPhone 12 Mini",
            "iPhone13,2": "iPhone 12",
            "iPhone13,3": "iPhone 12 Pro",
            "iPhone13,4": "iPhone 12 Pro Max",
            "iPhone14,2": "iPhone 13 Pro",
            "iPhone14,3": "iPhone 13 Pro Max",
            "iPhone14,4": "iPhone 13 Mini",
            "iPhone14,5": "iPhone 13",
            "iPhone14,6": "iPhone SE 3rd Gen",
            "iPhone14,7": "iPhone 14",
            "iPhone14,8": "iPhone 14 Plus",
            "iPhone15,2": "iPhone 14 Pro",
            "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone15,4": "iPhone 15",
            "iPhone15,5": "iPhone 15 Plus",
            "iPhone16,1": "iPhone 15 Pro",
            "iPhone16,2": "iPhone 15 Pro Max",
            "iPhone17,1": "iPhone 16 Pro",
            "iPhone17,2": "iPhone 16 Pro Max",
            "iPhone17,3": "iPhone 16",
            "iPhone17,4": "iPhone 16 Plus",

            // iPad models
            "iPad7,1": "iPad Pro 2nd Gen (WiFi)",
            "iPad7,2": "iPad Pro 2nd Gen (WiFi+Cellular)",
            "iPad7,3": "iPad Pro 10.5-inch 2nd Gen",
            "iPad7,4": "iPad Pro 10.5-inch 2nd Gen",
            "iPad7,5": "iPad 6th Gen (WiFi)",
            "iPad7,6": "iPad 6th Gen (WiFi+Cellular)",
            "iPad7,11": "iPad 7th Gen 10.2-inch (WiFi)",
            "iPad7,12": "iPad 7th Gen 10.2-inch (WiFi+Cellular)",
            "iPad8,1": "iPad Pro 11 inch 3rd Gen (WiFi)",
            "iPad8,2": "iPad Pro 11 inch 3rd Gen (1TB, WiFi)",
            "iPad8,3": "iPad Pro 11 inch 3rd Gen (WiFi+Cellular)",
            "iPad8,4": "iPad Pro 11 inch 3rd Gen (1TB, WiFi+Cellular)",
            "iPad8,5": "iPad Pro 12.9 inch 3rd Gen (WiFi)",
            "iPad8,6": "iPad Pro 12.9 inch 3rd Gen (1TB, WiFi)",
            "iPad8,7": "iPad Pro 12.9 inch 3rd Gen (WiFi+Cellular)",
            "iPad8,8": "iPad Pro 12.9 inch 3rd Gen (1TB, WiFi+Cellular)",
            "iPad8,9": "iPad Pro 11 inch 4th Gen (WiFi)",
            "iPad8,10": "iPad Pro 11 inch 4th Gen (WiFi+Cellular)",
            "iPad8,11": "iPad Pro 12.9 inch 4th Gen (WiFi)",
            "iPad8,12": "iPad Pro 12.9 inch 4th Gen (WiFi+Cellular)",
            "iPad11,1": "iPad mini 5th Gen (WiFi)",
            "iPad11,2": "iPad mini 5th Gen",
            "iPad11,3": "iPad Air 3rd Gen (WiFi)",
            "iPad11,4": "iPad Air 3rd Gen",
            "iPad11,6": "iPad 8th Gen (WiFi)",
            "iPad11,7": "iPad 8th Gen (WiFi+Cellular)",
            "iPad12,1": "iPad 9th Gen (WiFi)",
            "iPad12,2": "iPad 9th Gen (WiFi+Cellular)",
            "iPad14,1": "iPad mini 6th Gen (WiFi)",
            "iPad14,2": "iPad mini 6th Gen (WiFi+Cellular)",
            "iPad13,1": "iPad Air 4th Gen (WiFi)",
            "iPad13,2": "iPad Air 4th Gen (WiFi+Cellular)",
            "iPad13,4": "iPad Pro 11 inch 5th Gen",
            "iPad13,5": "iPad Pro 11 inch 5th Gen",
            "iPad13,6": "iPad Pro 11 inch 5th Gen",
            "iPad13,7": "iPad Pro 11 inch 5th Gen",
            "iPad13,8": "iPad Pro 12.9 inch 5th Gen",
            "iPad13,9": "iPad Pro 12.9 inch 5th Gen",
            "iPad13,10": "iPad Pro 12.9 inch 5th Gen",
            "iPad13,11": "iPad Pro 12.9 inch 5th Gen",
            "iPad13,16": "iPad Air 5th Gen (WiFi)",
            "iPad13,17": "iPad Air 5th Gen (WiFi+Cellular)",
            "iPad13,18": "iPad 10th Gen",
            "iPad13,19": "iPad 10th Gen",
            "iPad14,3": "iPad Pro 11 inch 4th Gen",
            "iPad14,4": "iPad Pro 11 inch 4th Gen",
            "iPad14,5": "iPad Pro 12.9 inch 6th Gen",
            "iPad14,6": "iPad Pro 12.9 inch 6th Gen",
            "iPad14,8": "iPad Air 6th Gen",
            "iPad14,9": "iPad Air 6th Gen",
            "iPad14,10": "iPad Air 7th Gen",
            "iPad14,11": "iPad Air 7th Gen",
            "iPad16,3": "iPad Pro 11 inch 5th Gen",
            "iPad16,4": "iPad Pro 11 inch 5th Gen",
            "iPad16,5": "iPad Pro 12.9 inch 7th Gen",
            "iPad16,6": "iPad Pro 12.9 inch 7th Gen",
        ]
        
        return deviceMap[identifier] ?? identifier // Return identifier if not found
    }
}


extension LXPhonePhotoBackupManager {
//    func getCreationDate(from fileURL: URL) -> Date {
//        let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
//        return attributes?[.creationDate] as? Date ?? Date()
//    }
//    /// fix create time
//    func updateFileCreationDate(fileURL: URL, newDate: Date) {
//        let fileManager = FileManager.default
//
//        do {
//            // 获取文件的当前属性
//            var attributes = try fileManager.attributesOfItem(atPath: fileURL.path)
//
//            // 修改创建时间
//            attributes[FileAttributeKey.creationDate] = newDate
//
//            // 更新文件的属性
//            try fileManager.setAttributes(attributes, ofItemAtPath: fileURL.path)
//            print("File creation date updated to: \(newDate)")
//        } catch {
//            print("Failed to update file attributes: \(error)")
//        }
//    }
//
//    func isMediaFile(_ fileURL: URL) -> Bool {
//        return isFileSupported(fileName: fileURL.lastPathComponent)
//    }
    
    func groupMediaByDay(_ mediaItems: [MediaItem]) -> [MediaSection] {
        let groupedDict = Dictionary(grouping: mediaItems) { (item) -> String in
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            return formatter.string(from: item.creationDate)
        }
        return groupedDict.map { MediaSection(title: $0.key, items: $0.value) }.sorted { $0.title > $1.title }
    }
        
    func groupMediaByViewType(_ mediaItems: [MediaItem], viewType: filterRuleType) -> [MediaSection] {
        let formatter = DateFormatter()
        
        // Set format based on the view type
        switch viewType {
        case .filter_view_day:
            // Format for day: "Tue, May 6, 2024"
            formatter.dateFormat = "E, MMM d, yyyy"
        case .filter_view_month:
            // Format for month: "May 2024"
            formatter.dateFormat = "MMMM yyyy"
        case .filter_view_year:
            // Format for year: "2024"
            formatter.dateFormat = "yyyy"
        default:
            // Default format (e.g., day)
            formatter.dateFormat = "E, MMM d, yyyy"
        }
        
        var groupedItems = [String: [MediaItem]]()
        
        // Group each MediaItem by the appropriate format (day, month, or year)
        for item in mediaItems {
            let formattedDate = formatter.string(from: item.creationDate)
            if groupedItems[formattedDate] != nil {
                groupedItems[formattedDate]?.append(item)
            } else {
                groupedItems[formattedDate] = [item]
            }
        }
        
        // Create MediaSection with the formatted date as the title
        let sections: [MediaSection] = groupedItems.map { (key, value) in
            let sortedItems = value.sorted { $0.creationDate < $1.creationDate }
            return MediaSection(title: key, items: sortedItems)
        }
        
        // Sort sections by the title (which is the formatted date)
        return sections.sorted { $0.title > $1.title }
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

extension LXPhonePhotoBackupManager
{
    func backupPhotosToSSD_V2(_ mediaItems: [MediaItem], diskPath: URL, progressHandler: @escaping (String, Double, Int, Int, Double) -> Void, completion: @escaping (Bool, Error?) -> Void) {
        // 确保备份操作在异步线程中执行
        DispatchQueue.global(qos: .background).async {
            guard self.currentBackupStatus != .checking, self.currentBackupStatus != .scanning, self.currentBackupStatus != .backuping else {
                print("[backupPhotosToSSD_V2] 已经在执行备份操作.")
                completion(false, NSError(domain: "BackupError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Backup is already in progress."]))
                return
            }
            
            // Set status to backuping
            self.currentBackupStatus = .backuping
            
            let totalItems = mediaItems.count
            var overallCompletedItems = 0
            var failedItems = 0
            
            var backedUpIdentifiers = Set<String>()
            let progressManager = BackupProgressManager(totalAssets: totalItems)
            
            var remainingItems = mediaItems
            var itemsToRemove = [String]() // Track items for removal after iteration
            
            let dispatchGroup = DispatchGroup() // 用来追踪所有异步操作
            
            print(message: "[LXPhonePhotoBackupManager-backupPhotosToSSD_V2] totalItems:\(totalItems)")
            
            // Iterate through each media item
            for i in 0..<totalItems {
                let mediaItem = mediaItems[i]
                let identifier = mediaItem.asset?.localIdentifier ?? ""
                
                // Skip if the item is already backed up
                if backedUpIdentifiers.contains(identifier) {
                    print("Skipping duplicate asset with identifier: \(identifier)")
                    continue
                }
                
                let startTime = Date()
                let fileSize: Int64
                
                dispatchGroup.enter() // Enter group before异步任务
                
                switch mediaItem.mediaItemType {
                case .MediaItem_image:
                    fileSize = self.estimateImageSize(mediaItem.asset!)
                    // Backup normal image
                    self.backupImage_V2(mediaItem, to: diskPath, progressHandler: { progress, speed in
                        progressHandler(identifier, progress, overallCompletedItems, totalItems - overallCompletedItems, speed)
                    }) { success in
                        self.handleBackupCompletion(
                            success: success,
                            identifier: identifier,
                            mediaItem: mediaItem,
                            totalItems: totalItems,
                            progressManager: progressManager,
                            startTime: startTime,
                            overallCompletedItems: &overallCompletedItems,
                            failedItems: &failedItems, // track failed items
                            progressHandler: progressHandler
                        )
                        dispatchGroup.leave() // 离开group
                    }
                    
                case .MediaItem_livephoto:
                    fileSize = self.estimateLivePhotoSize(mediaItem.asset!)
                    // Backup Live Photo
                    if mediaItem.asset?.mediaSubtypes.contains(.photoLive) ?? false
                    {
                        print(message: "Backup Live Photo --[estimateLivePhotoSize]")
                    }
                    
                    self.backupLivePhoto_V2(mediaItem, to: diskPath, progressHandler: { progress, speed in
                        progressHandler(identifier, progress, overallCompletedItems, totalItems - overallCompletedItems, speed)
                    }) { success in
                        self.handleBackupCompletion(
                            success: success,
                            identifier: identifier,
                            mediaItem: mediaItem,
                            totalItems: totalItems,
                            progressManager: progressManager,
                            startTime: startTime,
                            overallCompletedItems: &overallCompletedItems,
                            failedItems: &failedItems, // track failed items
                            progressHandler: progressHandler
                        )
                        dispatchGroup.leave() // 离开group
                    }
                case .MediaItem_video:
                    fileSize = self.estimateVideoSize(mediaItem.asset!)
                    self.backupVideo_V2(mediaItem, to: diskPath, progressHandler: { progress, speed in
                        progressHandler(identifier, progress, overallCompletedItems, totalItems - overallCompletedItems, speed)
                    }) { success in
                        self.handleBackupCompletion(
                                                success: success,
                                                identifier: identifier,
                                                mediaItem: mediaItem,
                                                totalItems: totalItems,
                                                progressManager: progressManager,
                                                startTime: startTime,
                                                overallCompletedItems: &overallCompletedItems,
                                                failedItems: &failedItems, // track failed items
                                                progressHandler: progressHandler
                                            )
                        dispatchGroup.leave() // 离开group
                    }
                    
                default:
                    print("Unknown media item type mediaItemType: \(String(describing: mediaItem.mediaItemType))")
                    dispatchGroup.leave() // 确保即使发生异常也调用leave
                }
            }
            
            // Ensure all tasks are finished, then post completion or failure notifications
            dispatchGroup.notify(queue: .main) {
                self.currentBackupStatus = .backupDone
                
                print(message: "[LXPhonePhotoBackupManager-backupPhotosToSSD_V2] after totalItems:\(totalItems) , overallCompletedItems:\(overallCompletedItems) ,failedItems:\(failedItems)")
                
                
                if overallCompletedItems == totalItems {
                    // 所有项目都备份完成
                    NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": totalItems])
                    completion(true, nil)
                } else if overallCompletedItems == 0 {
                    // 没有任何项目成功备份, 说明磁盘或其他系统问题
                    let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "No items were backed up."])
                    NotificationCenter.default.post(name: .backupFailed, object: nil,userInfo: ["error": error])
                    completion(false, error)
                } else {
                    // 部分项目备份成功，部分失败
                    NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": failedItems, "total": totalItems])
                    completion(true, nil)
                }
            }
        }
    }
    
//    private func handleBackupCompletion(success: Bool, identifier: String, mediaItem: MediaItem, totalItems: Int, progressManager: BackupProgressManager, startTime: Date, overallCompletedItems: inout Int, remainingItems: inout [MediaItem], completion: @escaping (Bool, Error?) -> Void, progressHandler: @escaping (String, Double, Int, Int, Double) -> Void) {
//        if success {
//            let endTime = Date()
//            let copyTime = endTime.timeIntervalSince(startTime)
//            
//            // 更新进度管理器
//            progressManager.assetExportCompleted(fileSize: Int64(0), copyDuration: copyTime)
//            overallCompletedItems += 1
//            
//            let overallProgress = Double(overallCompletedItems) / Double(totalItems)
//            let realTimeSpeed = progressManager.getRealTimeCopySpeed()
//            progressHandler(identifier, overallProgress, overallCompletedItems, totalItems - overallCompletedItems, realTimeSpeed)
//            
//            // 如果所有项目都备份完成，调用完成回调
//            if overallCompletedItems == totalItems {
//                self.currentBackupStatus = .backupDone
//                completion(true, nil)
//            }
//        } else {
//            completion(false, NSError(domain: "BackupError", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to back up asset with identifier \(identifier)."]))
//        }
//    }
    
    private func handleBackupCompletion(
        success: Bool,
        identifier: String,
        mediaItem: MediaItem,
        totalItems: Int,
        progressManager: BackupProgressManager,
        startTime: Date,
        overallCompletedItems: inout Int,
        failedItems: inout Int, // new to track failures
        progressHandler: @escaping (String, Double, Int, Int, Double) -> Void
    ) {
        if success {
            let endTime = Date()
            let copyTime = endTime.timeIntervalSince(startTime)
            
            // 更新进度管理器
            progressManager.assetExportCompleted(fileSize: Int64(0), copyDuration: copyTime)
            overallCompletedItems += 1
            
            let overallProgress = Double(overallCompletedItems) / Double(totalItems)
            let realTimeSpeed = progressManager.getRealTimeCopySpeed()
            
            // Post progress update notification
            NotificationCenter.default.post(name: .backupProgressUpdated, object: nil, userInfo: [
                "overallProgress": overallProgress,
                "backedUp": overallCompletedItems,
                "remaining": totalItems - overallCompletedItems,
                "speed": realTimeSpeed
            ])
            
            // Call the passed-in progress handler
            progressHandler(identifier, overallProgress, overallCompletedItems, totalItems - overallCompletedItems, realTimeSpeed)
            
        } else {
            // Track failure
            failedItems += 1
        }
    }
    
    // --end
    
//    func backupAlbumToSSD_V2(album: PHAssetCollection, usbURL: URL, progressHandler: @escaping (String, Double, Int, Int, Double) -> Void, completion: @escaping (Bool, Error?) -> Void) {
//        let fetchOptions = PHFetchOptions()
//        let assets = PHAsset.fetchAssets(in: album, options: fetchOptions)
//        let backupFolderURL = createOrRetrieveBackupFolderInSSD(usbURL: usbURL)
//
//        let folderURL = backupFolderURL
//        let progressManager = BackupProgressManager(totalAssets: assets.count)
//
//        var completedAssets = 0
//        let totalAssets = assets.count
//
//        for i in 0..<assets.count {
//            let asset = assets.object(at: i)
//            let identifier = asset.localIdentifier
//            let progress = Double(completedAssets) / Double(totalAssets)
//
//            if backedUpIdentifiers.contains(identifier) {
//                print("Skipping duplicate asset with identifier: \(identifier)")
//                continue
//            }
//
//            self.backedUpIdentifiers.insert(identifier)
//
//            let startTime = Date() // Start tracking time for this asset
//            let fileSize: Int64
//
//            switch asset.mediaType {
//            case .image:
//                fileSize = estimateImageSize(asset)
//                if asset.mediaSubtypes.contains(.photoLive) {
//                    // Backup Live Photo
//                    backupLivePhoto_V2(asset, to: folderURL, progressHandler: { progress, speed in
//                        // Update real-time progress and speed
//                        progressHandler(asset.localIdentifier, progress, completedAssets, totalAssets, speed)
//                    }) { success in
//                        if success {
//                            let endTime = Date() // End tracking time
//                            let copyTime = endTime.timeIntervalSince(startTime)
//
//                            progressManager.assetExportCompleted(fileSize: fileSize, copyDuration: copyTime)
//                            completedAssets += 1
//
//                            if completedAssets == totalAssets {
//                                completion(true, nil)
//                            }
//                        } else {
//                            self.backedUpIdentifiers.remove(identifier)
//                        }
//                    }
//                } else {
//                    // Backup normal image
//                    backupImage_V2(asset, to: folderURL, progressHandler: { progress, speed in
//                        // Update real-time progress and speed
//                        progressHandler(asset.localIdentifier, progress, completedAssets, totalAssets, speed)
//                    }) { success in
//                        if success {
//                            let endTime = Date() // End tracking time
//                            let copyTime = endTime.timeIntervalSince(startTime)
//
//                            progressManager.assetExportCompleted(fileSize: fileSize, copyDuration: copyTime)
//                            completedAssets += 1
//
//                            if completedAssets == totalAssets {
//                                completion(true, nil)
//                            }
//                        } else {
//                            self.backedUpIdentifiers.remove(identifier)
//                        }
//                    }
//                }
//
//            case .video:
//                fileSize = estimateVideoSize(asset)
//                backupVideo_V2(asset, to: folderURL, progressHandler: { progress, speed in
//                    // Update real-time progress and speed
//                    progressHandler(asset.localIdentifier, progress, completedAssets, totalAssets, speed)
//                }) { success in
//                    if success {
//                        let endTime = Date()
//                        let copyTime = endTime.timeIntervalSince(startTime)
//
//                        progressManager.assetExportCompleted(fileSize: fileSize, copyDuration: copyTime)
//                        completedAssets += 1
//
//                        if completedAssets == totalAssets {
//                            completion(true, nil)
//                        }
//                    } else {
//                        self.backedUpIdentifiers.remove(identifier)
//                    }
//                }
//
//            default:
//                print("Unknown asset type")
//            }
//        }
//    }
    

    func backupAlbumsToSSD_V2(selectedAlbumsWithAssets: [Album], usbURL: URL, progressHandler: @escaping (String, Double, Int, Int, Double) -> Void, completion: @escaping (Bool, Error?) -> Void) {
        
        // 确保备份操作在异步线程中执行
        DispatchQueue.global(qos: .background).async {
            let backupFolderURL = self.createOrRetrieveBackupFolderInSSD(usbURL: usbURL)
            // 获取所有媒体项
            LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums(albums: selectedAlbumsWithAssets) { [weak self] mediaItems in
                guard let self = self else { return }
                
                // 直接调用 backupPhotosToSSD_V2 来备份所有媒体项
                self.backupPhotosToSSD_V2(mediaItems, diskPath: backupFolderURL, progressHandler: progressHandler, completion: completion)
            }
        }
    }
    
    private func backupLivePhoto_V2(_ mediaItem: MediaItem, to ssdUrl: URL, progressHandler: @escaping (Double, Double) -> Void, completion: @escaping (Bool) -> Void) {
        let asset = mediaItem.asset ?? PHAsset()
        
        let assetResources = PHAssetResource.assetResources(for: asset)

        // Get the image and video resources for the live photo
        guard let imageResource = assetResources.first(where: { $0.type == .photo }),
              let videoResource = assetResources.first(where: { $0.type == .pairedVideo }) else {
            mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
            completion(false)
            return
        }

        let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
        let imageFileUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension("jpeg")
        let videoFileUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension("mov")
        
        // Use creationDate, fallback to modificationDate, then fallback to current date
        let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()

        let manager = PHAssetResourceManager.default()

        var totalBytesCopied: Int64 = 0
        let totalSize: Int64 = estimateImageSize(asset) + estimateVideoSize(asset)
        let startTime = Date()
        
        // 标记媒体项的状态为等待备份
        mediaItem.updateBackupStatus(.waitingForBackup)

        // Backup the image part of the Live Photo
        manager.writeData(for: imageResource, toFile: imageFileUrl, options: nil) { error in
            if let error = error as NSError? {
                // Check for iCloud or account-related errors
                if error.domain == "com.apple.accounts" && error.code == 7 {
                    print("[backupLivePhoto_V2] iCloud access issue: \(error.localizedDescription)")
                    completion(false)
                    return
                } else if error.domain == "PHPhotosErrorDomain" && error.code == 3164 {
                    print("[backupLivePhoto_V2] The asset is stored in iCloud and not available locally.")
                    completion(false)
                    return
                }
                print("[backupLivePhoto_V2] Failed to backup image: \(error.localizedDescription)")
                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                completion(false)
                return
            }

            // Update total bytes copied
            totalBytesCopied += self.estimateImageSize(asset)

            // Calculate progress and speed after image backup
            let progress = Double(totalBytesCopied) / Double(totalSize)
            let elapsedTime = Date().timeIntervalSince(startTime)
            let speed = elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
            progressHandler(progress, speed)

            // Backup the video part of the Live Photo
            manager.writeData(for: videoResource, toFile: videoFileUrl, options: nil) { error in
                if let error = error as NSError? {
                    // Check for iCloud or account-related errors
                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                    if error.domain == "com.apple.accounts" && error.code == 7 {
                        print("[backupLivePhoto_V2] iCloud access issue: \(error.localizedDescription)")
                        completion(false)
                        return
                    } else if error.domain == "PHPhotosErrorDomain" && error.code == 3164 {
                        print("[backupLivePhoto_V2] The asset is stored in iCloud and not available locally.")
                        completion(false)
                        return
                    }
                    print("[backupLivePhoto_V2] Failed to backup image: \(error.localizedDescription)")
                    completion(false)
                    return
                }
                

                // Update total bytes copied after video backup
                totalBytesCopied += self.estimateVideoSize(asset)

                // Calculate final progress and speed after both image and video backups
                let finalProgress = Double(totalBytesCopied) / Double(totalSize)
                let finalElapsedTime = Date().timeIntervalSince(startTime)
                let finalSpeed = finalElapsedTime > 0 ? Double(totalBytesCopied) / finalElapsedTime : 0.0
                progressHandler(finalProgress, finalSpeed)

                mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
                
                // Set the creation date for both image and video files
                do {
                    // Set the creation date for the image file
                    var imageAttributes = try self.fileManager.attributesOfItem(atPath: imageFileUrl.path)
                    imageAttributes[FileAttributeKey.creationDate] = creationDate
                    try self.fileManager.setAttributes(imageAttributes, ofItemAtPath: imageFileUrl.path)
                    print("Image creation date set to: \(creationDate)")

                    // Set the creation date for the video file
                    var videoAttributes = try self.fileManager.attributesOfItem(atPath: videoFileUrl.path)
                    videoAttributes[FileAttributeKey.creationDate] = creationDate
                    try self.fileManager.setAttributes(videoAttributes, ofItemAtPath: videoFileUrl.path)
                    print("Video creation date set to: \(creationDate)")

                    // Completion handler called when backup is done for both image and video
                    completion(true)
                } catch {
                    print("Failed to set creation date: \(error.localizedDescription)")
                    completion(true)
                }
            }
        }
    }
    
    private func backupImage_V2(_ mediaItem: MediaItem, to ssdUrl: URL, progressHandler: @escaping (Double, Double) -> Void, completion: @escaping (Bool) -> Void) {
        let asset = mediaItem.asset ?? PHAsset()
        
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isSynchronous = true

        let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
        let fileExtension = getImageExtension(asset: asset)
        let imageSaveUrl = subSSDUrl.appendingPathComponent(safeFileName(asset: asset)).appendingPathExtension(fileExtension)
        
        // Use creationDate, fallback to modificationDate, then fallback to current date
        let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
        
        mediaItem.updateBackupStatus(.waitingForBackup) // 更新状态为等待备份

        imageManager.requestImageDataAndOrientation(for: asset, options: options) { data, _, _, info in
            guard let imageData = data else {
                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                completion(false)
                return
            }
            
            if let isInCloud = info?[PHImageResultIsInCloudKey] as? Bool, isInCloud {
                print("[backupImage_V2] Photo is in iCloud. Downloading it locally...")
                // You can handle iCloud download here
            }

            let fileSize = Int64(imageData.count)
            let inputStream = InputStream(data: imageData)
            inputStream.open()

            guard let outputStream = OutputStream(url: imageSaveUrl, append: false) else {
                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                completion(false)
                return
            }

            outputStream.open()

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
                        progressHandler(progress, speedInBytesPerSecond)
                    } else {
                        print("Error writing image chunk to disk")
                        mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                        completion(false)
                        return
                    }
                } else if bytesRead < 0 {
                    print("Error reading image chunk from source")
                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                    completion(false)
                    return
                } else {
                    break
                }
            }

            inputStream.close()
            outputStream.close()

            // Set the creation date, falling back to modificationDate or current date if necessary
            do {
                var attributes = try self.fileManager.attributesOfItem(atPath: imageSaveUrl.path)
                attributes[FileAttributeKey.creationDate] = creationDate
                try self.fileManager.setAttributes(attributes, ofItemAtPath: imageSaveUrl.path)
                print("Creation date set to: \(creationDate)")
            } catch {
                print("Failed to set creation date: \(error.localizedDescription)")
                completion(false)
            }
            
            mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
            completion(true)
        }
    }
    
    private func backupVideo_V2(_ mediaItem: MediaItem, to ssdUrl: URL, progressHandler: @escaping (Double, Double) -> Void, completion: @escaping (Bool) -> Void) {
        let asset = mediaItem.asset ?? PHAsset()
        
        let options = PHVideoRequestOptions()
        options.deliveryMode = .automatic

        let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
        let fileSize = estimateVideoSize(asset)
        
        // Use creationDate, fallback to modificationDate, then fallback to current date
        let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
        
        mediaItem.updateBackupStatus(.waitingForBackup) // 更新状态为等待备份

        imageManager.requestAVAsset(forVideo: asset, options: options) { (avAsset, _, _) in
            guard let urlAsset = avAsset as? AVURLAsset else {
                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                completion(false)
                return
            }

            let videoSaveUrl = subSSDUrl.appendingPathComponent(self.safeFileName(asset: asset)).appendingPathExtension("mov")

            guard let inputStream = InputStream(url: urlAsset.url), inputStream.streamStatus == .notOpen else {
                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                completion(false)
                return
            }

            inputStream.open()

            guard let outputStream = OutputStream(url: videoSaveUrl, append: false) else {
                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                completion(false)
                return
            }

            outputStream.open()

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

                        progressHandler(progress, speedInBytesPerSecond)
                    } else {
                        print("Error writing video chunk to disk")
                        mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                        completion(false)
                        return
                    }
                } else if bytesRead < 0 {
                    print("Error reading video chunk from source")
                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                    completion(false)
                    return
                } else {
                    break
                }
            }

            inputStream.close()
            outputStream.close()

            // Set the creation date, falling back to modificationDate or current date if necessary
            do {
                var attributes = try self.fileManager.attributesOfItem(atPath: videoSaveUrl.path)
                attributes[FileAttributeKey.creationDate] = creationDate
                try self.fileManager.setAttributes(attributes, ofItemAtPath: videoSaveUrl.path)
                print("Creation date set to: \(creationDate)")
            } catch {
                print("Failed to set creation date: \(error.localizedDescription)")
                completion(false)
            }
            mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
            completion(true)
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
    

    
}


class BackupProgressManager {
    private var totalAssets: Int
    private var completedAssets: Int = 0
    private var currentAssetProgress: Double = 0.0
    private var totalCopyTime: TimeInterval = 0.0 // Track total copy time
    private var totalBytesCopied: Int64 = 0 // Track total bytes copied
    
    init(totalAssets: Int) {
        self.totalAssets = totalAssets
    }

    // Update single asset progress
    func updateAssetProgress(_ progress: Double) {
        currentAssetProgress = progress
    }

    // Call this method when a single asset copy completes
    func assetExportCompleted(fileSize: Int64, copyDuration: TimeInterval) {
        completedAssets += 1
        totalBytesCopied += fileSize
        totalCopyTime += copyDuration
        currentAssetProgress = 0.0
    }

    // Get single asset progress
    func getSingleAssetProgress() -> Double {
        return currentAssetProgress
    }

    // Get overall progress (completed assets + current asset's progress)
    func getOverallProgress() -> Double {
        let totalProgress = Double(completedAssets) + currentAssetProgress
        return totalProgress / Double(totalAssets)
    }

    // Get remaining files
    func getRemainingAssets() -> Int {
        return totalAssets - completedAssets
    }

    // Get real-time copy speed (in bytes per second)
    func getRealTimeCopySpeed() -> Double {
        return totalBytesCopied > 0 && totalCopyTime > 0 ? Double(totalBytesCopied) / totalCopyTime : 0.0
    }
}
