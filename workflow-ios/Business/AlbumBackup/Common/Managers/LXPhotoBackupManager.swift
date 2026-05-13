//
//  LXPhotoBackupManager.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/3.
//
import Photos
import Foundation
import SDWebImageWebPCoder
import CryptoKit
import ImageIO
import MobileCoreServices

// 照片文件类型
enum PhotoFormat: String {
    case heif = "heif"
    case heic = "heic"
    case jpeg = "jpeg"
    case jpg = "jpg"
    case png = "png"
    case gif = "gif"
    case livePhotos = "livephoto"
    case webp = "webp"

    // ✅ 统一 RAW 格式为 `dng`，并兼容其他 RAW 格式
    case dng = "dng"  // Apple ProRAW & Adobe DNG
    case cr2 = "cr2"  // Canon RAW
    case cr3 = "cr3"  // Canon RAW 新版
    case arw = "arw"  // Sony RAW
    case nef = "nef"  // Nikon RAW
    case rw2 = "rw2"  // Panasonic RAW
    case raf = "raf"  // Fujifilm RAW
}

// 视频文件类型（iPhone 可导出格式）
enum VideoFormat: String {
    case mov = "mov"    // 苹果 MOV 格式（可能封装 HEVC/H.264）
    case mp4 = "mp4"    // MP4（最兼容的格式）
    case m4v = "m4v"    // iTunes 购买的视频格式
}

// 备份状态
enum BackupStatus: Equatable {
    case idle // 初始状态，未扫描也未在备份中
    case checking // 自动备份或非自动备份时，正在扫描中
    case checkDone // 扫描完成的通知
    case pending // 未开自动备份时已完成扫描，用户未点击备份的状态
    case backuping // 备份中
    case backupDone // 备份完成的通知
    case backupedWithError // 备份失败的通知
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
    static var shared: LXPhotoBackupManager?

    private let imageManager = PHCachingImageManager()
    private let fileManager = FileManager.default
    private var backedUpIdentifiers = Set<String>()
    private var unbackedAssets: [MediaItem] = []
    
    // 新增：等待备份的资产列表
    private var pendingBackupAssets: [MediaItem] = []
    // Change the protection level of currentBackupStatus from private to internal/private(set) so it can be read externally
    private var _currentBackupStatus: BackupStatus = .idle
    private var _isCancelled: Bool = false // 新增的取消标识
    
    var isInitialSetupInProgress: Bool = false // 是否处于首次设置中
    
    var isBackupedSSDAccessibleTemp : Bool = false
    
    private let writeBufferSize = 1024 * 1024 // 256 KB
    
    var ignorePhotoLibraryChanges = false
    private var resetIgnoreWorkItem: DispatchWorkItem?
    private var isNotificationAccessGranted = false // 是否允许发送本地通知
    
    private var _needFormatConversion: Bool = true
    
    private let sizeCalcQueue: OperationQueue = {
        let q = OperationQueue()
        q.name = "com.lexar.sizeCalcQueue"
        q.maxConcurrentOperationCount = min(ProcessInfo.processInfo.processorCount, 4)
        q.qualityOfService = .userInitiated
        return q
    }()
    
    private let backupQueue: OperationQueue = {
        let q = OperationQueue()
        q.name = "com.lexar.photoBackupQueue"
        q.maxConcurrentOperationCount = min(ProcessInfo.processInfo.processorCount, 4)
        q.qualityOfService = .userInitiated
        return q
    }()

    //  文件格式转码开关
    var needFormatConversion: Bool {
        get {
            return PhotoBackupQueueManager.photobackTransferQueue.sync {
                print("[needFormatConversion--GET] Changed from \(_needFormatConversion)")
                return _needFormatConversion
            }
        }
        set {
            PhotoBackupQueueManager.photobackTransferQueue.sync {
                print("[needFormatConversion--SET] Changed from \(_needFormatConversion) to \(newValue)")
                _needFormatConversion = newValue
            }
        }
    }

    func setIgnorePhotoLibraryChanges(_ value: Bool) {
        if value {
            ignorePhotoLibraryChanges = true

            // 取消之前的 workItem
            resetIgnoreWorkItem?.cancel()

            // 创建新的延迟任务
            let workItem = DispatchWorkItem { [weak self] in
                self?.ignorePhotoLibraryChanges = false
                logInfo("[AutoReset] ignorePhotoLibraryChanges -> false")
            }
            resetIgnoreWorkItem = workItem

            // 2 秒后执行
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0, execute: workItem)
        } else {
            // 主动取消时，立即设为 false，并取消任何 pending 的 workItem
            ignorePhotoLibraryChanges = false
            resetIgnoreWorkItem?.cancel()
            resetIgnoreWorkItem = nil
        }
    }
    
    // 记录上次的连接状态 默认先设置为true
    var isExternalDriveConnected: Bool = true
    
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
            
    private init() {
        NotificationCenter.default.addObserver(self, selector: #selector(handleEnterBackground), name: UIApplication.didEnterBackgroundNotification, object: nil)
    }
    
    deinit {
        print("[LXPhotoBackupManager]--deinit")
        clearCache()
        NotificationCenter.default.removeObserver(self, name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.removeObserver(self)
    }
    
    // 创建实例
    static func createInstance() {
        if shared == nil {
            shared = LXPhotoBackupManager()
            print("[LXPhotoBackupManager] Instance created.")
        }
    }
    
    // 释放单例
    static func releaseInstance() {
        shared?.cancel() // 先取消所有任务
        shared = nil // 彻底释放实例
        print("[LXPhotoBackupManager] Instance released.")
    }
    
    static func isFormatConversionNeeded() -> Bool {
        return LXPhotoBackupManager.shared?.shouldConvertFormat() ?? true
    }

    /// 在外接盘目录下搜索存放备份文件的目录，如果没有就创建，如果已经有改目录则直接返回 URL
    func createOrRetrieveBackupFolderInSSD(usbURL: URL) -> URL {
        // 获取备份文件夹路径
        let rootBackupFolderName = LXPhotoBackupManager.generateAlbumBackupFolderName()
        let rootBackupFolderURL = usbURL.appendingPathComponent(rootBackupFolderName)
        
        logInfo("[createOrRetrieveBackupFolderInSSD] begin at usbURL: \(usbURL)")
        // 请求访问安全作用域资源
        if usbURL.startAccessingSecurityScopedResource() {
            logInfo("[createOrRetrieveBackupFolderInSSD] startAccessingSecurityScopedResource: \(usbURL)")
            
            defer {
                logInfo("[stopAccessingSecurityScopedResource]--LXPhotoBackupManager")
//                usbURL.stopAccessingSecurityScopedResource() // 释放资源
            }
            
            do {
                // 检查主备份文件夹是否存在
                if !fileManager.fileExists(atPath: rootBackupFolderURL.path) {
                    try fileManager.createDirectory(at: rootBackupFolderURL, withIntermediateDirectories: true, attributes: nil)
                    logInfo("[createOrRetrieveBackupFolderInSSD] Root backup folder created at \(rootBackupFolderURL)")
                } else {
                    logInfo("[createOrRetrieveBackupFolderInSSD] Root backup folder already exists at \(rootBackupFolderURL)")
                }
                
                // 为主备份文件夹创建 .metadata_never_index 文件
                try configureBackupFolder(backupFolderURL: rootBackupFolderURL)
                return rootBackupFolderURL
            } catch {
                logError("[createOrRetrieveBackupFolderInSSD] Error: \(error.localizedDescription)")
                return URL(string: "-")! // 返回无效 URL 以指示失败
            }
        } else {
            logError("Failed to access the security-scoped resource.")
            return URL(string: "-")! // 返回无效 URL 以指示失败
        }
    }
    
    func configureBackupFolder(backupFolderURL: URL) throws {
        // 1. 添加 .metadata_never_index 文件
        let metadataFileURL = backupFolderURL.appendingPathComponent(".metadata_never_index")
        if !fileManager.fileExists(atPath: metadataFileURL.path) {
            fileManager.createFile(atPath: metadataFileURL.path, contents: nil, attributes: nil)
//            print("[configureBackupFolder] .metadata_never_index file created at \(metadataFileURL.path)")
        } else {
//            print("[configureBackupFolder] .metadata_never_index file already exists.")
        }
        
        // 2. 设置 NSURLIsExcludedFromBackupKey 属性
        var mutableBackupFolderURL = backupFolderURL // 创建可变副本
        var resourceValues = try mutableBackupFolderURL.resourceValues(forKeys: [.isExcludedFromBackupKey])
        if resourceValues.isExcludedFromBackup != true {
            resourceValues.isExcludedFromBackup = true
            try mutableBackupFolderURL.setResourceValues(resourceValues) // 修改可变副本的属性
//            print("[configureBackupFolder] Backup folder excluded from Spotlight indexing.")
        } else {
//            print("[configureBackupFolder] Backup folder already excluded from Spotlight indexing.")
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
    
//    func getImageExtension(asset: PHAsset) -> String {
//        if let uti = asset.value(forKey: "uniformTypeIdentifier") as? String {
//            if uti == "com.compuserve.gif" {
//                return PhotoFormat.gif.rawValue
//            } else if uti == "public.heic" || uti == "public.heif" {
////                return PhotoFormat.jpg.rawValue
//                if LXPhotoBackupManager.isFormatConversionNeeded() {
//                    return PhotoFormat.jpg.rawValue // ✅ 转码后的格式
//                } else {
//                    return PhotoFormat.heic.rawValue // ✅ 保留原始格式
//                }
//                
//            } else if uti == "public.png" {
//                return PhotoFormat.png.rawValue
//            } else if uti == "public.jpeg" {
//                return PhotoFormat.jpeg.rawValue
//            } else if uti == "org.webmproject.webp" {
////                return PhotoFormat.jpg.rawValue
//                if LXPhotoBackupManager.isFormatConversionNeeded() {
//                    return PhotoFormat.jpg.rawValue
//                } else {
//                    return PhotoFormat.webp.rawValue
//                }
//            } else if uti == "public.camera-raw-image" {
//                return PhotoFormat.dng.rawValue  // ✅ 统一 RAW 格式
//            }
//        }
//
//        // 兜底方案：检查文件扩展名
//        if let fileName = asset.value(forKey: "filename") as? String {
//            let lowercasedFileName = fileName.lowercased()
//            if lowercasedFileName.hasSuffix(".gif") {
//                return PhotoFormat.gif.rawValue
//            } else if lowercasedFileName.hasSuffix(".heic") || lowercasedFileName.hasSuffix(".heif") {
//                return PhotoFormat.jpeg.rawValue
//            } else if lowercasedFileName.hasSuffix(".png") {
//                return PhotoFormat.png.rawValue
//            } else if lowercasedFileName.hasSuffix(".jpg") || lowercasedFileName.hasSuffix(".jpeg") {
//                return PhotoFormat.jpeg.rawValue
//            } else if lowercasedFileName.hasSuffix(".webp") {
//                return PhotoFormat.jpeg.rawValue
//            } else if lowercasedFileName.hasSuffix(".dng") || lowercasedFileName.hasSuffix(".cr2") ||
//                      lowercasedFileName.hasSuffix(".cr3") || lowercasedFileName.hasSuffix(".arw") ||
//                      lowercasedFileName.hasSuffix(".nef") || lowercasedFileName.hasSuffix(".rw2") ||
//                      lowercasedFileName.hasSuffix(".raf") {
//                return PhotoFormat.dng.rawValue  // ✅ 统一 RAW 扩展名
//            }
//        }
//
//        return PhotoFormat.jpeg.rawValue // 默认返回 JPEG
//    }
    
    func getImageExtension(asset: PHAsset) -> String {
        if let uti = asset.value(forKey: "uniformTypeIdentifier") as? String {
            // 使用 UTType 更通用的判断逻辑
            if let type = UTType(uti) {
                switch type {
                case UTType.gif:
                    return PhotoFormat.gif.rawValue
                case UTType.heic, UTType.heif:
                    return LXPhotoBackupManager.isFormatConversionNeeded() ? PhotoFormat.jpg.rawValue : PhotoFormat.heic.rawValue
                case UTType.png:
                    return PhotoFormat.png.rawValue
                case UTType.jpeg:
                    return PhotoFormat.jpeg.rawValue
                case UTType.webP:
                    return LXPhotoBackupManager.isFormatConversionNeeded() ? PhotoFormat.jpg.rawValue : PhotoFormat.webp.rawValue
                default:
                    // ✅ 统一判断是否是 RAW 类型
                    if type.conforms(to: .rawImage) {
                        if LXPhotoBackupManager.isFormatConversionNeeded() {
                            return PhotoFormat.dng.rawValue
                        } else if let fileName = asset.value(forKey: "filename") as? String {
                            let ext = (fileName as NSString).pathExtension
                            if !ext.isEmpty {
                                return ext.lowercased()
                            }
                        }
                        return PhotoFormat.dng.rawValue
                    }
                }
            }
        }

        // fallback: filename extension
        if let fileName = asset.value(forKey: "filename") as? String {
            let ext = (fileName as NSString).pathExtension.lowercased()
            return ext.isEmpty ? PhotoFormat.jpeg.rawValue : ext
        }

        return PhotoFormat.jpeg.rawValue
    }
    
    // 是否需要转码
    func shouldConvertFormat() -> Bool {
        return needFormatConversion
    }
    
    // Helper to get video file extension
//    private func getVideoExtension(asset: PHAsset) -> String {
//        return VideoFormat.mov.rawValue // Defaulting to mov, you can customize as needed
//    }
    // Helper to get video file extension
    private func getVideoExtension(asset: PHAsset) -> String {
        // 获取 UTI（通用类型标识符）
        if let uti = asset.value(forKey: "uniformTypeIdentifier") as? String {
            switch uti {
            case "public.mpeg-4":  // MP4 格式
                return VideoFormat.mp4.rawValue
            case "com.apple.quicktime-movie": // MOV 格式
                return VideoFormat.mov.rawValue
            case "public.hevc": // HEVC（通常封装在 MOV 或 MP4）
                return VideoFormat.mov.rawValue
            case "public.h264": // H.264（通常封装在 MOV 或 MP4）
                return VideoFormat.mp4.rawValue
            case "com.apple.m4v-video": // M4V（iTunes 格式）
                return VideoFormat.m4v.rawValue
            default:
                return VideoFormat.mov.rawValue // 兜底方案，iPhone 录制默认格式
            }
        }
        
        // 默认返回 MOV（iPhone 录制的主要格式）
        return VideoFormat.mov.rawValue
    }
    
    
    // 获取备份文件名
    func safeFileName(asset: PHAsset) -> String {
        return asset.localIdentifier.replacingOccurrences(of: "/", with: "_")
    }

    /// 生成带 localIdentifierHash 的唯一文件名
    /// - Parameters:
    ///   - asset: PHAsset 对象
    /// - Returns: 形如 `xxx_hash.ext` 的文件名
//    func generateUniqueFilename(for asset: PHAsset) -> String {
//        // 1. 获取原始文件名
//        let originalFilename = getAssetOriginalFilename(from: asset) ?? "unknown"
//
//        // 2. 拆分扩展名
//        let fileURL = URL(fileURLWithPath: originalFilename)
//        let baseName = fileURL.deletingPathExtension().lastPathComponent
//        let fileExtension = fileURL.pathExtension
//
//        // 3. 获取 localIdentifier hash
//        let hash = localIdentifierHash(from: asset.localIdentifier)
//
//        // 4. 拼接
//        let uniqueName = "\(baseName)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash)_\(hash).\(fileExtension)"
//
//        return uniqueName
//    }
    
    func generateUniqueFilename(for asset: PHAsset) -> String {
        // 1. 获取原始文件名
        let originalFilename = getAssetOriginalFilename(from: asset) ?? "unknown"

        // 2. 拆分扩展名
        let fileURL = URL(fileURLWithPath: originalFilename)
        var baseName = fileURL.deletingPathExtension().lastPathComponent
        let fileExtension = fileURL.pathExtension

        // 3. 清理非法字符（仅保留数字、字母、- 和 _）
        baseName = baseName.replacingOccurrences(of: "[^a-zA-Z0-9-_]", with: "_", options: .regularExpression)

        // 4. 获取 hash（16 字符 == 8 字节）
        let hash = localIdentifierHash(from: asset.localIdentifier)

        // 5. 限制 baseName 的最大长度，确保最终文件名 <= 255 字节（预留 buffer）
        let maxFilenameByteLength = 200 // 留出 hash + `_.ext` 约 50 字节余量

        // 截断 baseName（以 UTF8 字节长度为基准）
        var truncatedBaseName = ""
        var currentByteLength = 0
        for char in baseName {
            let charByteLength = String(char).lengthOfBytes(using: .utf8)
            if currentByteLength + charByteLength > maxFilenameByteLength {
                break
            }
            truncatedBaseName.append(char)
            currentByteLength += charByteLength
        }

        // 6. 拼接最终文件名
        let uniqueName = "\(truncatedBaseName)_\(hash).\(fileExtension)"

        return uniqueName
    }
    
    // 获取asset原始文件名
    func getAssetOriginalFilename(from asset: PHAsset) -> String? {
        // 获取asset原始文件名
        let resources = PHAssetResource.assetResources(for: asset)
        if let resource = resources.first {
            return resource.originalFilename
        }
        return nil
    }
    
    /// 计算 localIdentifier 的 hash，返回16位 hex 字符串
    /// - Parameter localIdentifier: PHAsset 的 localIdentifier
    /// - Returns: 16字符的短 hash (8字节)
    func localIdentifierHash(from localIdentifier: String) -> String {
        // 1. 去除空白字符，避免意外空格或换行影响 hash
        let trimmedIdentifier = localIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // 2. 获取 SHA256 hash
        let data = Data(trimmedIdentifier.utf8)
        let fullHash = SHA256.hash(data: data)
        
        // 3. 取前8字节，转换成16个 hex 字符
        let shortHashData = fullHash.prefix(4)
        return shortHashData.map { String(format: "%02x", $0) }.joined()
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
    
    // 计算 asset的filesize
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
            
            // Filter assets to get only unbacked ones
            let unbackedAssets = self.unbackedAssets.filter {
                $0.backupStatus != .backupCompleted && $0.backupStatus != .isInCloud
            }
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
    
//    // 生成存放备份文件的文件夹名称
//    func generateAlbumBackupFolderName() -> String {
//        let deviceModel = UIDevice.current.modelName // This will get the phone model, e.g., iPhone15
//        let backupFolderName = "Lexar Photos Backup/" + deviceModel
//        return backupFolderName
//    }
        
    // 返回备份根目录名称（不包含设备型号）
    static func getBackupRootFolderName() -> String {
        return "Lexar Photos Backup"
    }

    // 生成存放备份文件的文件夹名称（包含设备型号）
    static func generateAlbumBackupFolderName() -> String {
        let deviceModel = getCurrentDeviceModelName() // e.g., iPhone15
        let backupFolderName = getBackupRootFolderName() + "/" + deviceModel
        return backupFolderName
    }
    
    /// 获取当前设备的完整相册备份路径（带唯一设备文件夹名）
    static func getCurrentDeviceModelName() -> String {
        return LXPhoneInfoDAO.shared.fetchCurrentModelFolderName()
    }

    // MARK: -- 清理操作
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
        
        // 停掉尺寸计算
        sizeCalcQueue.cancelAllOperations()
        backupQueue.cancelAllOperations()
        
        // Call the method to leave and clear all dispatch groups
        cancelFileOperations()
        
        imageManager.stopCachingImagesForAllAssets()
        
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
    // 检查磁盘中文件是否存在，如果文件不存在则删除数据库中对应的记录
    func scanDatabaseAndReset(completion: @escaping (_ needRefreshData: Bool) -> Void) {
        DispatchQueue.main.async {
            completion(false)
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
                  self.currentBackupStatus != .backuping else {
                completion(false, NSError(domain: "BackupError[backupPhotosToSSD_V2]", code: 1, userInfo: [NSLocalizedDescriptionKey: "Backup is already in progress."]))
                logInfo("[backupPhotosToSSD_V2] Backup is already in progress.  currentBackupStatus:\(self.currentBackupStatus)")
                return
            }

            self.currentBackupStatus = .backuping
            
            // 如果传入的 progressManager 是空的，就创建一个新的
            let progressManager = inputProgressManager ?? BackupProgressManager(totalAssets: mediaItems.count)
            
            // 计算文件大小 Start the size calculation asynchronously
            self.calculateTotalSize(for: mediaItems) { totalSize in
                // 记录总大小
                progressManager.updateTotalSize(totalSize)
                logInfo("[backupPhotosToSSD_V2] 总大小计算完成：\(totalSize) 字节")
                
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
                    
                    // 发生错误
                    let failedCount = progressManager.getFailedAssets()
                    let totalCount = progressManager.totalAssets
                    let completedCount = progressManager.getCompletedAssets()
                    
                    if success {
                        if progressManager.totalAssets == progressManager.getCompletedAssets() {
                            // 所有任务成功完成
                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": 0, "total": totalCount])
                        } else {
                            // 部分任务失败
                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": failedCount, "completedCount": completedCount,"total": totalCount])
                        }
                        completion(true, nil)
                    } else {
                        logError("[backupPhotosToSSD_V2_Internal] Error :\(error?.localizedDescription ?? "backupPhotosToSSD_V2_Internal_error") ")
                        
                        if !self.isCancelled{
                            let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "Backup failed with errors."])
                            NotificationCenter.default.post(name: .backupFailed, object: nil, userInfo:  ["failed": failedCount, "completedCount": completedCount,"total": totalCount])
                            completion(false, error)
                        }
                    }
                }
            )
        }
    }
        
    // App 退到后台时发送本地通知
    @objc private func handleEnterBackground () {
        // 检查备份状态
        if isNotificationAccessGranted == true {
            let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
            let currentRestoreStatus = LXPhotosAccess.shared?.currentRestoreStatus
            if [.backuping, .checking].contains(currentStatus) || [.restoring].contains(currentRestoreStatus) {
                LXLocalNotificationService.shared.pushLocalNotificationsWhenAppEnterBackground()
            }
        }
    }
        
//    private func backupPhotosToSSD_V2_Internal(
//        _ mediaItems: [MediaItem],
//        diskPath: URL,
//        progressManager: BackupProgressManager,
//        dispatchGroup: DispatchGroup,
//        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
//        completion: @escaping (Bool, Error?) -> Void
//    ) {
//        // 每次开始备份前检查本地通知权限
//        LXLocalNotificationService.shared.checkNotificationAccess { [self] granted in
//            if !granted { return }
//            isNotificationAccessGranted = true
//        }
//        
//        // 每次开始备份关设置转码开关，保证当前备份中，保持设置不变，修改设置下次生效
//        self.needFormatConversion = LXAlbumBackupSetManager.shared.isFormatConversionOpen()
//        
//        var overallCompletedItems = 0
//        var failedItems = 0
//        
//        // 获取设备核心数
//        let processorCount = ProcessInfo.processInfo.processorCount
//
//        // 根据核心数设置并发线程数，默认设置为核心数，但最多设置为4个并发线程
//        let maxConcurrentOperations = min(processorCount, 4)
//        let semaphore = DispatchSemaphore(value: maxConcurrentOperations)  // 设置信号量
//        
//        for mediaItem in mediaItems {
//            // 如果取消了，就直接 break 出循环，避免后续操作被调度
//            if self.isCancelled || !self.isExternalDriveConnected {
//                logError("[backupPhotosToSSD_V2_Internal] Detected cancellation before processing further items.")
//                break
//            }
//            
//            autoreleasepool { // 使用 autoreleasepool 来管理内存
//                // 检查是否取消任务
//                guard !self.isCancelled else {
//                    logError("[backupPhotosToSSD_V2_Internal] Operation cancelled. Stopping backup.")
//                    completion(false, NSError(domain: "BackupError", code: 2, userInfo: [NSLocalizedDescriptionKey: "Backup was cancelled."]))
//                    return
//                }
//                
//                let identifier = mediaItem.asset?.localIdentifier ?? ""
//
//                // 开始进入并发任务
//                dispatchGroup.enter()
//                
//                // 控制并发
//                semaphore.wait()  // 等待信号量
//                
//                // 处理不同类型的媒体项
//                switch mediaItem.mediaItemType {
//                case .MediaItem_image:
//                    self.backupImage_V2(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getRealTimeCopySpeed()
//                        let progress = progressManager.getOverallProgress()
//                        overallCompletedItems = progressManager.getCompletedAssets() + progressManager.getFailedAssets()
//                        progressHandler(identifier, progress, overallCompletedItems, mediaItems.count - overallCompletedItems, averageSpeed, averageSpeed)
//                    }) { success in
//                        self.handleBackupCompletion(
//                            success: success,
//                            identifier: identifier,
//                            mediaItem: mediaItem,
//                            progressManager: progressManager,
//                            overallCompletedItems: &overallCompletedItems,
//                            failedItems: &failedItems,
//                            progressHandler: progressHandler
//                        )
//                        dispatchGroup.leave()
//                        semaphore.signal()  // 完成后释放信号量
//                    }
//                    
//                case .MediaItem_livephoto:
//                    self.backupLivePhoto_V3(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getRealTimeCopySpeed()
//                        let progress = progressManager.getOverallProgress()
//                        overallCompletedItems = progressManager.getCompletedAssets() + progressManager.getFailedAssets()
//                        progressHandler(identifier, progress, overallCompletedItems, mediaItems.count - overallCompletedItems, averageSpeed, averageSpeed)
//                    }) { success in
//                        self.handleBackupCompletion(
//                            success: success,
//                            identifier: identifier,
//                            mediaItem: mediaItem,
//                            progressManager: progressManager,
//                            overallCompletedItems: &overallCompletedItems,
//                            failedItems: &failedItems,
//                            progressHandler: progressHandler
//                        )
//                        dispatchGroup.leave()
//                        semaphore.signal()  // 完成后释放信号量
//                    }
//                    
//                case .MediaItem_video:
//                    self.backupVideo_V2(mediaItem, to: diskPath, progressManager: progressManager, progressHandler: { progress, speed in
//                        let averageSpeed = progressManager.getRealTimeCopySpeed()
//                        let progress = progressManager.getOverallProgress()
//                        overallCompletedItems = progressManager.getCompletedAssets() + progressManager.getFailedAssets()
//                        progressHandler(identifier, progress, overallCompletedItems, mediaItems.count - overallCompletedItems, averageSpeed, averageSpeed)
//                    }) { success in
//                        self.handleBackupCompletion(
//                            success: success,
//                            identifier: identifier,
//                            mediaItem: mediaItem,
//                            progressManager: progressManager,
//                            overallCompletedItems: &overallCompletedItems,
//                            failedItems: &failedItems,
//                            progressHandler: progressHandler
//                        )
//                        dispatchGroup.leave()
//                        semaphore.signal()  // 完成后释放信号量
//                    }
//                    
//                default:
//                    dispatchGroup.leave() // 不支持的媒体类型
//                    semaphore.signal()  // 完成后释放信号量
//                }
//            }// autoreleasepool 结束
//        }
//        
//        // 所有任务结束，通知完成
//        dispatchGroup.notify(queue: .main) {
//            overallCompletedItems = progressManager.getCompletedAssets()
//            failedItems = progressManager.getFailedAssets()
//            print(message: "[dispatchGroup.notify] overallCompletedItems:\(overallCompletedItems) failedItems:\(failedItems) totalAssets:\(progressManager.totalAssets)")
//            if overallCompletedItems + failedItems == progressManager.totalAssets {
//                // Call the completion handler once all items are processed
//                if failedItems == 0 {
//                    LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(backupSuccess: true, msg: "app_album_backup_success_tip".lx_localized())
//                    completion(true, nil)
//                } else {
//                    if overallCompletedItems == 0 {
//                        // 全部备份失败
//                        let error = NSError(domain: "BackupError", code: 3, userInfo: [NSLocalizedDescriptionKey: "All items failed to back up."])
//                        LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(backupSuccess: false, msg: "app_album_backup_fail_tip".lx_localized())
//                        completion(false, error)
//                    }
//                    else
//                    {
//                        // 部分备份失败
//                        let error = NSError(domain: "BackupError", code: 4, userInfo: [NSLocalizedDescriptionKey: "Some items failed to back up."])
//                        LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(backupSuccess: false, msg: "app_album_backup_success_tip".lx_localized())
//                        completion(true, error)
//                    }
//                }
//            } else {
//                // 如果 overallCompletedItems + failedItems 未达到 totalAssets，
//                // 说明部分任务没有被调度（例如由于取消或断开磁盘），则也直接返回取消错误
//                let error = NSError(domain: "BackupError", code: 5, userInfo: [NSLocalizedDescriptionKey: "Backup was cancelled or incomplete due to drive disconnect."])
//                LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(backupSuccess: false, msg: "app_album_backup_fail_tip".lx_localized())
//                completion(false, error)
//            }
//        }
//    }
    
//    private func backupPhotosToSSD_V2_Internal(
//        _ mediaItems: [MediaItem],
//        diskPath: URL,
//        progressManager: BackupProgressManager,
//        dispatchGroup: DispatchGroup, // 参数保留，内部不再使用
//        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
//        completion: @escaping (Bool, Error?) -> Void
//    ) {
//        // 通知权限
//        LXLocalNotificationService.shared.checkNotificationAccess { [self] granted in
//            if !granted { return }
//            isNotificationAccessGranted = true
//        }
//
//        // 固定备份时的转码开关
//        self.needFormatConversion = LXAlbumBackupSetManager.shared.isFormatConversionOpen()
//
//        // 清掉旧任务
//        backupQueue.cancelAllOperations()
//
//        var overallCompletedItems = 0
//        var failedItems = 0
//
//        let finishOp = BlockOperation()
//        finishOp.addExecutionBlock { [weak self, weak finishOp] in
//            guard let self = self, let finishOp = finishOp, !finishOp.isCancelled else { return }
//            DispatchQueue.main.async {
//                let completed = progressManager.getCompletedAssets()
//                let failed = progressManager.getFailedAssets()
//                let total = progressManager.totalAssets
//
//                if completed + failed == total {
//                    if failed == 0 {
//                        LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(
//                            backupSuccess: true, msg: "app_album_backup_success_tip".lx_localized()
//                        )
//                        completion(true, nil)
//                    } else if completed == 0 {
//                        let err = NSError(domain: "BackupError", code: 3,
//                                          userInfo: [NSLocalizedDescriptionKey: "All items failed to back up."])
//                        LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(
//                            backupSuccess: false, msg: "app_album_backup_fail_tip".lx_localized()
//                        )
//                        completion(false, err)
//                    } else {
//                        let err = NSError(domain: "BackupError", code: 4,
//                                          userInfo: [NSLocalizedDescriptionKey: "Some items failed to back up."])
//                        LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(
//                            backupSuccess: false, msg: "app_album_backup_success_tip".lx_localized()
//                        )
//                        completion(true, err)
//                    }
//                } else {
//                    let err = NSError(domain: "BackupError", code: 5,
//                                      userInfo: [NSLocalizedDescriptionKey:
//                                                 "Backup was cancelled or incomplete due to drive disconnect."])
//                    LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(
//                        backupSuccess: false, msg: "app_album_backup_fail_tip".lx_localized()
//                    )
//                    completion(false, err)
//                }
//            }
//        }
//
//        for item in mediaItems {
//            let op = BlockOperation()
//            op.addExecutionBlock { [weak self, weak op] in
//                guard let self = self, let op = op, !op.isCancelled, !self.isCancelled, self.isExternalDriveConnected else { return }
//
//                autoreleasepool {
//                    let identifier = item.asset?.localIdentifier ?? ""
//
//                    let tick: (_ p: Double, _ s: Double) -> Void = { _, _ in
//                        let avg = progressManager.getRealTimeCopySpeed()
//                        let total = progressManager.getOverallProgress()
//                        overallCompletedItems = progressManager.getCompletedAssets() + progressManager.getFailedAssets()
//                        progressHandler(identifier, total,
//                                        overallCompletedItems,
//                                        mediaItems.count - overallCompletedItems,
//                                        avg, avg)
//                    }
//
//                    let done: (_ success: Bool) -> Void = { success in
//                        self.handleBackupCompletion(
//                            success: success,
//                            identifier: identifier,
//                            mediaItem: item,
//                            progressManager: progressManager,
//                            overallCompletedItems: &overallCompletedItems,
//                            failedItems: &failedItems,
//                            progressHandler: progressHandler
//                        )
//                    }
//
//                    switch item.mediaItemType {
//                    case .MediaItem_image:
//                        self.backupImage_V2(item, to: diskPath, progressManager: progressManager,
//                                            progressHandler: tick, completion: done)
//                    case .MediaItem_livephoto:
//                        self.backupLivePhoto_V3(item, to: diskPath, progressManager: progressManager,
//                                                progressHandler: tick, completion: done)
//                    case .MediaItem_video:
//                        self.backupVideo_V2(item, to: diskPath, progressManager: progressManager,
//                                            progressHandler: tick, completion: done)
//                    default:
//                        break
//                    }
//                }
//            }
//
//            finishOp.addDependency(op)
//            backupQueue.addOperation(op)
//        }
//
//        backupQueue.addOperation(finishOp)
//    }
    
    private func backupPhotosToSSD_V2_Internal(
        _ mediaItems: [MediaItem],
        diskPath: URL,
        progressManager: BackupProgressManager,
        dispatchGroup: DispatchGroup, // 参数保留但不使用
        progressHandler: @escaping (String, Double, Int, Int, Double, Double) -> Void,
        completion: @escaping (Bool, Error?) -> Void
    ) {
        // 1) 通知权限（异步检查，结果仅用于通知）
        LXLocalNotificationService.shared.checkNotificationAccess { [weak self] granted in
            guard let self = self else { return }
            if granted { self.isNotificationAccessGranted = true }
        }
        
        // 2) 固定转码开关（备份期间不变）
        self.needFormatConversion = LXAlbumBackupSetManager.shared.isFormatConversionOpen()
        
        // 3) 清掉旧任务，避免“旧回调插队”
        backupQueue.cancelAllOperations()
        
        // 空任务快速返回
        guard !mediaItems.isEmpty else {
            DispatchQueue.main.async {
                LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(
                    backupSuccess: true,
                    msg: "app_album_backup_success_tip".lx_localized()
                )
                completion(true, nil)
            }
            return
        }
        
        // 4) 这两个只是用于 UI 展示的统计值（非强一致，允许轻微竞态）
        var overallCompletedItems = 0
        var failedItems = 0
        
        // 5) 收尾 op：等所有备份任务都“真正完成（finish）”后统一收尾
        let finishOp = BlockOperation()
        finishOp.addExecutionBlock { [weak self, weak finishOp] in
            guard let self = self, let finishOp = finishOp, !finishOp.isCancelled else { return }
            
            DispatchQueue.main.async {
                let completed = progressManager.getCompletedAssets()
                let failed = progressManager.getFailedAssets()
                let total = progressManager.totalAssets
                
                if completed + failed == total {
                    if failed == 0 {
                        LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(
                            backupSuccess: true,
                            msg: "app_album_backup_success_tip".lx_localized()
                        )
                        completion(true, nil)
                    } else if completed == 0 {
                        let err = NSError(
                            domain: "BackupError",
                            code: 3,
                            userInfo: [NSLocalizedDescriptionKey: "All items failed to back up."]
                        )
                        LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(
                            backupSuccess: false,
                            msg: "app_album_backup_fail_tip".lx_localized()
                        )
                        completion(false, err)
                    } else {
                        let err = NSError(
                            domain: "BackupError",
                            code: 4,
                            userInfo: [NSLocalizedDescriptionKey: "Some items failed to back up."]
                        )
                        // 文案历史保持一致（成功+部分失败时给成功提示）
                        LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(
                            backupSuccess: false,
                            msg: "app_album_backup_success_tip".lx_localized()
                        )
                        completion(true, err)
                    }
                } else {
                    // 没跑齐（取消/掉盘）
                    let err = NSError(
                        domain: "BackupError",
                        code: 5,
                        userInfo: [NSLocalizedDescriptionKey: "Backup was cancelled or incomplete due to drive disconnect."]
                    )
                    LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(
                        backupSuccess: false,
                        msg: "app_album_backup_fail_tip".lx_localized()
                    )
                    completion(false, err)
                }
            }
        }
        
        // 6) 为每个 item 构建一个异步 Operation（关键：每个异步分支的 completion 都必须调用 finish()）
        for item in mediaItems {
            let op = LXAsyncBlockOperation { [weak self] finish in
                guard let self = self else { finish(); return }
                
                // 统一的“提前退出”路径 —— 也必须 finish
                guard !self.isCancelled, self.isExternalDriveConnected else {
                    finish()
                    return
                }
                
                autoreleasepool {
                    let identifier = item.asset?.localIdentifier ?? ""
                    
                    // 进度回调（UI 统计允许微小竞态）
                    let tick: (_ p: Double, _ s: Double) -> Void = { _, _ in
                        // 实时速度 & 总进度
                        let avg = progressManager.getRealTimeCopySpeed()
                        let totalProgress = progressManager.getOverallProgress()
                        overallCompletedItems = progressManager.getCompletedAssets() + progressManager.getFailedAssets()
                        
                        progressHandler(
                            identifier,
                            totalProgress,
                            overallCompletedItems,
                            mediaItems.count - overallCompletedItems,
                            avg, avg
                        )
                    }
                    
                    // 完结回调：统一统计 + 一定调用 finish()
                    let done: (_ success: Bool) -> Void = { success in
                        self.handleBackupCompletion(
                            success: success,
                            identifier: identifier,
                            mediaItem: item,
                            progressManager: progressManager,
                            overallCompletedItems: &overallCompletedItems,
                            failedItems: &failedItems,
                            progressHandler: progressHandler
                        )
                        finish()
                    }
                    
                    // 分支调用（任何分支都必须 eventually 调到 done()）
                    switch item.mediaItemType {
                    case .MediaItem_image:
                        self.backupImage_V2(
                            item, to: diskPath,
                            progressManager: progressManager,
                            progressHandler: tick,
                            completion: done
                        )
                        
                    case .MediaItem_livephoto:
                        self.backupLivePhoto_V3(
                            item, to: diskPath,
                            progressManager: progressManager,
                            progressHandler: tick,
                            completion: done
                        )
                        
                    case .MediaItem_video:
                        self.backupVideo_V2(
                            item, to: diskPath,
                            progressManager: progressManager,
                            progressHandler: tick,
                            completion: done
                        )
                        
                    default:
                        // 不支持类型：也要结束
                        finish()
                    }
                }
            }
            
            finishOp.addDependency(op)
            backupQueue.addOperation(op)
        }
        
        // 7) 把收尾 op 也丢到同一队列
        backupQueue.addOperation(finishOp)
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
        
//        let assetResources = PHAssetResource.assetResources(for: mediaItem.asset!)
//        print("[handleStreamError]-assetResources :\(assetResources)")
        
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
   
                        writeError = outputStream.streamError as NSError?
                                           break
                    }
                    bytesWritten += writeCount
                    totalBytesCopied += Int64(writeCount)
                    
//                    let progress = Double(totalBytesCopied) / Double(estimatedSize)
//                    let elapsedTime = Date().timeIntervalSince(startTime)
//                    let speed = elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
                    
                    let progress = 0.0
                    let speed = 0.0
                
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        // 调用 progressManager 更新复制的字节数
                        progressManager.updateCopiedBytes(bytesWritten: Int64(writeCount))
                        progressHandler(progress, speed)
                    }
                }
            }
            
            if let error = writeError {
                self.handleStreamError(progressManager: progressManager, outputStream: outputStream, mediaItem: mediaItem, completion: completion)
                return
            }
        }) { error in
            PhotoBackupQueueManager.photobackTransferQueue.async {
                if let error = error {
                    self.handleStreamError(progressManager: progressManager, outputStream: outputStream, mediaItem: mediaItem, completion: completion)
                    return
                }
                
                self.removeActiveStreams(inputStream: nil, outputStream: outputStream)
                outputStream.close()
                
                // 恢复原始 Magic Number
                do {
                    try self.restoreMagicNumber(for: fileUrl, originalMagicNumber: originalMagicNumber)
                    
//                    // Step 0: 如果是 HEIC/HEIF 且开启了转码开关，则转码为 JPEG
//                    if LXAlbumBackupSetManager.shared.isFormatConversionOpen(),
//                       resource.uniformTypeIdentifier == "public.heic" || resource.uniformTypeIdentifier == "public.heif" {
//                        
//                        if let heicData = try? Data(contentsOf: fileUrl),
//                           let jpegData = self.convertHEICToJPEG(heicData, compressionQuality: 1.0) {
//                            
//                            let jpegURL = fileUrl.deletingPathExtension().appendingPathExtension("jpg")
//                            
//                            do {
//                                try jpegData.write(to: jpegURL)
//                                try FileManager.default.removeItem(at: fileUrl)
//                                try FileManager.default.moveItem(at: jpegURL, to: fileUrl)
//                                print("✅ HEIC 转 JPEG 成功: \(fileUrl.lastPathComponent)")
//                            } catch {
//                                print("⚠️ 写入或替换文件失败，但保留原 HEIC: \(error.localizedDescription)")
//                            }
//                        } else {
//                            print("⚠️ HEIC 转 JPEG 失败，保留原始文件: \(fileUrl.lastPathComponent)")
//                        }
//                    }
                    
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        completion(true)
                    }
                } catch {
                    logError("[backupLivePhoto_V3]--Failed to restore Magic Number: \(error.localizedDescription)")
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        completion(false)
                    }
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
            
            if isAssetOnlyInCloud(asset: asset){
                progressHandler(0.0, 0.0)
                mediaItem.updateBackupStatus(.isInCloud)
                completion(false)
                return
            }
            
            // 开始备份发送缩略图
            NotificationCenter.default.post(name: .singleAssetBackupStarted, object: nil, userInfo: [
                "identifier": asset.localIdentifier
            ])
            
            // 获取asset原始文件名
            let assetResources = PHAssetResource.assetResources(for: asset)
            let originalFilename = generateUniqueFilename(for: asset) ?? safeFileName(asset: asset)
            
            let imageResource: PHAssetResource
            let videoResource: PHAssetResource
            
            // 获取图片和视频资源 先去获取livephoto的分辨率比例的用户设定(如4:3,square,1:1)，如果没有使用默认4:3
            if let fullImage = assetResources.first(where: { $0.type == .fullSizePhoto }),
               let fullVideo = assetResources.first(where: { $0.type == .fullSizePairedVideo }) {
                imageResource = fullImage
                videoResource = fullVideo

            } else if let stdImage = assetResources.first(where: { $0.type == .photo }),
                      let stdVideo = assetResources.first(where: { $0.type == .pairedVideo }) {
                imageResource = stdImage
                videoResource = stdVideo

            } else {
                mediaItem.updateBackupStatus(.backupFailed)
                completion(false)
                return
            }
            
            // **3️⃣ 直接替换 `.heic` 为 `.jpg`**
            let imgExtension = LXPhotoBackupManager.isFormatConversionNeeded() ? ".jpg" : ".heic"
            let imageFilename = (originalFilename as NSString).deletingPathExtension + imgExtension
            let videoFilename = (originalFilename as NSString).deletingPathExtension + ".mov"
            
            let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
            let imageFileUrl = subSSDUrl.appendingPathComponent(imageFilename).appendingPathExtension("tmp")
            let videoFileUrl = subSSDUrl.appendingPathComponent(videoFilename).appendingPathExtension("tmp")
            let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
            
            // 1. 检查图片文件和视频文件是否存在，如果存在直接返回备份成功
            let finalImageFileUrl = imageFileUrl.deletingPathExtension() // 去掉 .tmp 后缀
            let finalVideoFileUrl = videoFileUrl.deletingPathExtension() // 去掉 .tmp 后缀
            
            if self.fileManager.fileExists(atPath: finalImageFileUrl.path) && self.fileManager.fileExists(atPath: finalVideoFileUrl.path) {
                // 获取文件大小并更新进度
                do {
                    let imageFileAttributes = try self.fileManager.attributesOfItem(atPath: finalImageFileUrl.path)
                    let videoFileAttributes = try self.fileManager.attributesOfItem(atPath: finalVideoFileUrl.path)
                    
                    if let imageFileSize = imageFileAttributes[.size] as? Int64,
                       let videoFileSize = videoFileAttributes[.size] as? Int64 {
                        // 更新进度，两个文件总大小
                        let totalSize = imageFileSize + videoFileSize
                        progressManager.updateCopiedBytes(bytesWritten: totalSize)
                    }
                    
                    progressHandler(0.0, 0.0)  // 进度 100%，速度为 0
                    
                    // 文件已存在，更新媒体项和状态为备份完成
                    mediaItem.imgUrl = finalImageFileUrl
                    mediaItem.videoUrl = finalVideoFileUrl
                    mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
                    completion(true) // 直接返回成功
                } catch {
                    logError("[backupLivePhoto_V3]--Error getting file attributes: \(error.localizedDescription)")
                    completion(false)
                }
                return
            }
            
            mediaItem.updateBackupStatus(.waitingForBackup)
            
            // 使用计数器来跟踪任务完成状态backupPhotosToSSD_V2_Internal
            var completedTasks = 0
            var successImage = false
            var successVideo = false
            
            // 写入图片--estimateImageSize(asset)
            writeResourceToDisk(resource: imageResource, to: imageFileUrl, estimatedSize: 0, mediaItem: mediaItem, progressManager: progressManager) { progress, speed in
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
            
            // 写入视频--estimateVideoSize(asset)
            writeResourceToDisk(resource: videoResource, to: videoFileUrl, estimatedSize: 0, mediaItem: mediaItem, progressManager: progressManager) { progress, speed in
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
                mediaItem.imgUrl = finalImageFileUrl
            } catch let error as NSError {
                if error.code == NSFileWriteFileExistsError {
                    // 如果文件已存在，使用 replaceItemAt 进行替换
                    do {
                        try self.fileManager.replaceItemAt(finalImageFileUrl, withItemAt: imageFileUrl)
                        mediaItem.imgUrl = finalImageFileUrl
                    } catch {
                        print("Failed to replace image file: \(error.localizedDescription)")
                        success = false
                    }
                } else {
                    print("Failed to rename image file-[LivePhoto]: \(error.localizedDescription)")
                    success = false
                }
            }
            
            // 重命名视频文件
            do {
                try self.fileManager.moveItem(at: videoFileUrl, to: finalVideoFileUrl)
                mediaItem.videoUrl = finalVideoFileUrl
            } catch let error as NSError {
                if error.code == NSFileWriteFileExistsError {
                    // 如果文件已存在，使用 replaceItemAt 进行替换
                    do {
                        try self.fileManager.replaceItemAt(finalVideoFileUrl, withItemAt: videoFileUrl)
                        mediaItem.videoUrl = finalVideoFileUrl
                    } catch {
                        print("Failed to replace video file: \(error.localizedDescription)")
                        success = false
                    }
                } else {
                    print("Failed to rename video file-[LivePhoto]: \(error.localizedDescription)")
                    success = false
                }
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
    
    // 备份照片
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
            
            if isAssetOnlyInCloud(asset: asset){
                progressHandler(0.0, 0.0)  // 进度 100%，速度为 0
                mediaItem.updateBackupStatus(.isInCloud)
                completion(false)
                return
            }
            
            // 开始备份发送缩略图
            NotificationCenter.default.post(name: .singleAssetBackupStarted, object: nil, userInfo: [
                "identifier": asset.localIdentifier
            ])
            
            // 获取原始文件名（优先使用 originalFilename，如果获取不到，则使用 safeFileName）
            let originalFilename = generateUniqueFilename(for: asset) ?? safeFileName(asset: asset)
            // 获取转换后的目标扩展名
            let expectedExtension = getImageExtension(asset: asset)
            
            // **去掉原文件名的后缀，拼接上正确的扩展名**
            let sanitizedFilename = (originalFilename as NSString).deletingPathExtension + ".\(expectedExtension)"
            
            let options = PHImageRequestOptions()
            options.deliveryMode = .fastFormat
            options.isSynchronous = false
            options.isNetworkAccessAllowed = false
            // raw格式需要取原始数据
            if !LXPhotoBackupManager.isFormatConversionNeeded() && asset.isRawPhoto() {
                options.version = .original
            }
            
            let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
            let temporaryFileUrl = subSSDUrl.appendingPathComponent("\(sanitizedFilename).tmp") // 临时文件名加 .tmp 后缀
            
            // Use creationDate, fallback to modificationDate, then fallback to current date
            let creationDate = asset.creationDate ?? asset.modificationDate ?? Date()
            
            // Check if the file already exists --检查文件是否已经存在,存在就直接返回成功，并写入数据库
            let finalFileUrl = temporaryFileUrl.deletingPathExtension() // 去掉 .tmp 后缀
            if self.fileManager.fileExists(atPath: finalFileUrl.path) {
                // 如果文件已存在，获取文件大小并返回
                do {
                    let fileAttributes = try self.fileManager.attributesOfItem(atPath: finalFileUrl.path)
                    if let fileSize = fileAttributes[.size] as? Int64 {
                        // 更新进度
                        progressManager.updateCopiedBytes(bytesWritten: fileSize)
                    }
                    progressHandler(0.0, 0.0)  // 进度 100%，速度为 0
                    mediaItem.imgUrl = finalFileUrl
                    mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
                    completion(true)
                } catch {
                    logError("[backupImage_V2]--Error getting file attributes: \(error.localizedDescription)")
                    completion(false)
                }
                return
            }
            
            mediaItem.updateBackupStatus(.waitingForBackup) // 更新状态为等待备份
  
            imageManager.requestImageDataAndOrientation(for: asset, options: options) { data, dataUTI, _, info in
                
                guard let imgData = data else {
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        print("[backupImage_V2-error]-imageData is nil.")
                        mediaItem.updateBackupStatus(.backupFailed)
                        completion(false)
                    }
                    return
                }

                print("[requestImageDataAndOrientation]--Returned dataUTI: \(dataUTI)")

                var imageData = imgData
                
//                // 处理一下是否转码
//                if LXAlbumBackupSetManager.shared.isFormatConversionOpen() {
//                    // 转码 heic -> jpg
//                    if dataUTI == "public.heic" || dataUTI == "public.heif" {
//                        if let jpegImageData = self.convertHEICToJPEG(imgData, compressionQuality: 1.0) {
//                            // 使用转码后的 JPEG 数据
//                            imageData = jpegImageData
//                        } else {
//                            // 转码失败：继续使用原始 HEIC 数据
//                            print("[backupImage_V2-warning] HEIC to JPEG conversion failed, fallback to original data.")
//                        }
//                    }
//                } else {
//                    // 不转码，保持原始 HEIC 数据
//                }
                
                PhotoBackupQueueManager.photobackTransferQueue.async{
                    
                    if let isInCloud = info?[PHImageResultIsInCloudKey] as? Bool, isInCloud {
                        print("[backupImage_V2] Photo is in iCloud. Downloading it locally...")
                        // You can handle iCloud download here
                    }
                    
                    let magicNumberLength = 16
                    
                    // 修改 Magic Number
                    var dataToWrite = imageData
                    var originalMagicNumber = Data() // 默认空 Data（占位）
                    
                    if dataToWrite.count >= magicNumberLength {
                        originalMagicNumber = dataToWrite.prefix(magicNumberLength)
                        dataToWrite.replaceSubrange(0..<magicNumberLength, with: Data(repeating: 0, count: magicNumberLength))
                    }
                    
                    // 打开输入和输出流进行数据写入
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
                                //                            let progress = Double(totalBytesCopied) / Double(fileSize)
                                //                            let elapsedTime = Date().timeIntervalSince(startTime)
                                //                            let speedInBytesPerSecond = elapsedTime > 0 ? Double(totalBytesCopied) / elapsedTime : 0.0
                                
                                let progress = 0.0
                                let speedInBytesPerSecond = 0.0
                                
                                PhotoBackupQueueManager.photobackTransferQueue.async {
                                    progressManager.updateCopiedBytes(bytesWritten:Int64(bytesWritten))
                                    progressHandler(progress, speedInBytesPerSecond)
                                }
                                
                            } else {
                                // 写入失败处理
                                self.handleStreamError(progressManager: progressManager, outputStream: outputStream, mediaItem: mediaItem, completion: completion)
                                return
                            }
                        } else if bytesRead < 0 {
                            print("Error reading image chunk from source")
                            self.handleStreamError(progressManager: progressManager, inputStream: inputStream, mediaItem: mediaItem, completion: completion)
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
                        // 恢复 Magic Number
                        try self.restoreMagicNumber(for: temporaryFileUrl, originalMagicNumber: originalMagicNumber)
                        
                        // 尝试重命名文件
                        try self.fileManager.moveItem(at: temporaryFileUrl, to: finalFileUrl)
                        mediaItem.imgUrl = finalFileUrl
                        
                    } catch let error as NSError {
                        // 如果文件已存在，进行替换操作
                        if error.code == NSFileWriteFileExistsError {
                            do {
                                // 如果目标文件已经存在，尝试使用 replaceItemAt 进行替换
                                try self.fileManager.replaceItemAt(finalFileUrl, withItemAt: temporaryFileUrl)
                                mediaItem.imgUrl = finalFileUrl
                                print("File already exists, replaced successfully.")
                            } catch {
                                logError("[backupImage_V2]--Failed to replace existing file: \(error.localizedDescription)")
                                PhotoBackupQueueManager.photobackTransferQueue.async {
                                    mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                                    completion(false)
                                }
                                return
                            }
                        } else {
                            // 其他错误，直接报错
                            logError("[backupImage_V2]--Failed to rename file: \(error.localizedDescription)")
                            PhotoBackupQueueManager.photobackTransferQueue.async {
                                mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                                completion(false)
                            }
                            return
                        }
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
            }
        
        } //autoreleasepool 结束
    }
    
    // 备份视频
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
            
            // 判断当前asset是在icloud上，并且本地没有原文件
            if isAssetOnlyInCloud(asset: asset){
                progressHandler(0.0, 0.0)
                mediaItem.updateBackupStatus(.isInCloud)
                completion(false)
                return
            }
            
            // 开始备份发送缩略图
            NotificationCenter.default.post(name: .singleAssetBackupStarted, object: nil, userInfo: [
                "identifier": asset.localIdentifier
            ])
            
            // 获取原始文件名（优先使用 originalFilename，如果获取不到，则使用 safeFileName）
            let originalFilename = generateUniqueFilename(for: asset) ?? safeFileName(asset: asset)
            
            let options = PHVideoRequestOptions()
//            options.deliveryMode = .fastFormat
            options.isNetworkAccessAllowed = false
            options.version = .original
            
            let subSSDUrl = generateSubFolderURL(asset, ssdUrl)
            let temporaryFileUrl = subSSDUrl.appendingPathComponent(originalFilename + ".tmp")
            
            let finalFileUrl = subSSDUrl.appendingPathComponent(originalFilename)
            // 1. 检查文件是否已存在，如果存在直接返回备份成功
            if self.fileManager.fileExists(atPath: finalFileUrl.path) {
                // 如果文件已存在，获取文件大小并返回
                do {
                    let fileAttributes = try self.fileManager.attributesOfItem(atPath: finalFileUrl.path)
                    if let fileSize = fileAttributes[.size] as? Int64 {
                        // 更新进度
                        progressManager.updateCopiedBytes(bytesWritten: fileSize)
                    }
                    progressHandler(0.0, 0.0)  // 进度 100%，速度为 0
                    mediaItem.videoUrl = finalFileUrl
                    mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
                    completion(true)
                } catch {
                    logError("[backupVideo_V2]--Error getting file attributes: \(error.localizedDescription)")
                    completion(false)
                }
                return
            }
            
            mediaItem.updateBackupStatus(.waitingForBackup) // 更新状态为等待备份
            
            imageManager.requestAVAsset(forVideo: asset, options: options) { (avAsset, _, _) in
                guard let urlAsset = avAsset as? AVURLAsset else {
                    PhotoBackupQueueManager.photobackTransferQueue.async {
                        logError("[backupVideo_V2-error]-AVAsset is nil.")
                        mediaItem.updateBackupStatus(.backupFailed) // 更新状态为备份失败
                        completion(false)
                    }
                    return
                }
                
                PhotoBackupQueueManager.photobackTransferQueue.async{
                    do{
                        let magicNumberLength = 16
                        var originalMagicNumber = Data() // 默认空 Data（占位）
                        
                        guard let inputStream = InputStream(url: urlAsset.url), let outputStream = OutputStream(url: temporaryFileUrl, append: false) else {
                            mediaItem.updateBackupStatus(.backupFailed)
                            completion(false)
                            return
                        }
                        
                        inputStream.open()
                        outputStream.open()
               
                        // Step 1: 写入 fakeMagicNumber
//                        fakeMagicNumber.withUnsafeBytes { buffer in
//                            _ = outputStream.write(buffer.bindMemory(to: UInt8.self).baseAddress!, maxLength: 16)
//                        }
//                        
//                        // Step 2: 读取并保存 originalMagicNumber
//                        let skipBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 16)
//                        defer { skipBuffer.deallocate() }
//                        
//                        let bytesRead = inputStream.read(skipBuffer, maxLength: 16)
//                        if bytesRead == 16 {
//                            originalMagicNumber = Data(bytes: skipBuffer, count: 16)
//                        } else {
//                            throw NSError(domain: "InputStreamError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to read original Magic Number"])
//                        }
                        
                        // Step 1: 先尝试读取原始 Magic Number
                        let skipBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: magicNumberLength)
                        defer { skipBuffer.deallocate() }

                        let bytesRead = inputStream.read(skipBuffer, maxLength: magicNumberLength)
                        if bytesRead == magicNumberLength {
                            // 正常读取到 16 字节，保存并写入 fakeMagicNumber
                            originalMagicNumber = Data(bytes: skipBuffer, count: magicNumberLength)
                            let fakeMagicNumber = Data(repeating: 0xFF, count: magicNumberLength)
                            fakeMagicNumber.withUnsafeBytes { buffer in
                                _ = outputStream.write(buffer.bindMemory(to: UInt8.self).baseAddress!,
                                                       maxLength: magicNumberLength)
                            }
                        } else {
                            // 小于 16 字节，不写 fakeMagicNumber，保持 originalMagicNumber = 空 Data()
                            originalMagicNumber = Data()
                        }
                        
                        // Step 3: 正常写入数据
                        self.addActiveStreams(inputStream: inputStream, outputStream: outputStream)
                        
                        let bufferSize = self.writeBufferSize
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
                                    
                                    let progress = 0.0
                                    let speedInBytesPerSecond = 0.0
                                    
                                    PhotoBackupQueueManager.photobackTransferQueue.async {
                                        progressManager.updateCopiedBytes(bytesWritten:Int64 (bytesWritten)) // [新增] 增量更新
                                        progressHandler(progress, speedInBytesPerSecond)
                                    }
                                    
                                } else {
                                    print("Error writing video chunk to disk")
                                    // 写入失败处理
                                    self.handleStreamError(progressManager: progressManager, outputStream: outputStream, mediaItem: mediaItem, completion: completion)
                                    return
                                }
                            } else if bytesRead < 0 {
                                print("Error reading video chunk from source")
                                self.handleStreamError(progressManager: progressManager, inputStream: inputStream, mediaItem: mediaItem, completion: completion)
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
                        
                        // 重命名文件，并处理文件已存在的情况
                        let finalFileUrl = temporaryFileUrl.deletingPathExtension()
                        do {
                            try self.fileManager.moveItem(at: temporaryFileUrl, to: finalFileUrl)
                            mediaItem.videoUrl = finalFileUrl
                        } catch let error as NSError {
                            // 如果是文件已存在的错误，进行替换操作
                            if error.code == NSFileWriteFileExistsError {
                                do {
                                    try self.fileManager.replaceItemAt(finalFileUrl, withItemAt: temporaryFileUrl)
                                    mediaItem.videoUrl = finalFileUrl
                                } catch {
                                    print("Failed to replace file: \(error.localizedDescription)")
                                    self.handleStreamError(progressManager: progressManager, inputStream: nil, outputStream: nil, mediaItem: mediaItem, completion: completion)
                                    return
                                }
                            } else {
                                // 对于其他类型的错误，交给后面的 catch 处理
                                throw error // 重新抛出错误，进入下方的catch处理
                            }
                            print("Failed to moveItem:error: \(error.localizedDescription) \(error.code)")
                        }
                        
                        
                        
                        PhotoBackupQueueManager.photobackTransferQueue.async {
                            mediaItem.updateBackupStatus(.backupCompleted) // 更新状态为备份完成
                            completion(true)
                        }
                        
                    }
                    catch{
                        logError("[backupVideo_V2]--Backup failed with error: \(error.localizedDescription)")
                        self.handleStreamError(progressManager: progressManager, inputStream: nil, outputStream: nil, mediaItem: mediaItem, completion: completion)
                        return
                    }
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
    
    // 判断流写入异常是否为外接盘空间不够导致的
    private func isSSDWriteOutOfSpaceError (error: Error?) -> Bool {
        guard let nsError = error as NSError? else {
            return false
        }
        if (nsError.code == 28) {
            // 这里实际测试出来外接盘空间不够的 code 为 28 不是 NSFileWriteOutOfSpaceError
            print("============ 外接盘空间不够")
            return true
        } else {
            return false
        }
    }
            
    /// 判断资源是否仅存于 iCloud（本地不可用）
    func isAssetOnlyInCloud(asset: PHAsset) -> Bool {
        let resources = PHAssetResource.assetResources(for: asset)

        for resource in resources {
            let isLocallyAvailable = resource.value(forKey: "locallyAvailable") as? Bool ?? true
            let isInCloud = resource.value(forKey: "isInCloud") as? Bool ?? false

            // 仅当资源本地不可用且存储在 iCloud 时，才返回 true
            if !isLocallyAvailable && isInCloud {
//                print("[isAssetOnlyInCloud]-isLocallyAvailable :\(isLocallyAvailable) isInCloud :\(isInCloud)")
                return true
            }
        }
        return false
    }
    
    // 关闭当前流
    private func handleStreamError(progressManager: BackupProgressManager, inputStream: InputStream? = nil, outputStream: OutputStream? = nil, mediaItem: MediaItem, completion: @escaping (Bool) -> Void) {
        inputStream?.close()
        outputStream?.close()

        // 移除活动流
        self.removeActiveStreams(inputStream: inputStream, outputStream: outputStream)

        // 记录日志
        print("[handleStreamError] Handling stream error for mediaItem: \(mediaItem)")

        if let inputStream = inputStream {
            print("[handleStreamError] InputStream - hasBytesAvailable: \(inputStream.hasBytesAvailable), streamStatus: \(inputStream.streamStatus.rawValue)")
        } else {
            print("[handleStreamError] InputStream is nil (可能是 iCloud 照片，未下载到本地)")
        }

        if let outputStream = outputStream {
            print("[handleStreamError] OutputStream - hasSpaceAvailable: \(outputStream.hasSpaceAvailable), streamStatus: \(outputStream.streamStatus.rawValue)")
        } else {
            print("[handleStreamError] OutputStream is nil")
        }

        // 处理错误情况
        if let error = outputStream?.streamError as NSError? {
            // 输出流出错，可能影响整个备份流程，取消任务
            print("[handleStreamError] ❌ OutputStream Error: \(error.localizedDescription) (Code: \(error.code))")
            self.cancel()  // 只有 outputStream 出错时，才取消整个任务
            var sSDWriteOutOfSpaceErrorDescription = NSMutableAttributedString()
            if self.isSSDWriteOutOfSpaceError(error: outputStream?.streamError) {
                // 外接盘空间不够的报错单独处理
                let completedItemsCount = progressManager.getCompletedAssets()
                let failedItemsCount = progressManager.getFailedAssets()
                let totalItemsCount = (completedItemsCount + failedItemsCount == 0) ? 1 : (completedItemsCount + failedItemsCount)
                let originalStr = String(format:"app_album_backed_up_tip".lx_localized(), completedItemsCount, totalItemsCount)
                let boldStr = String(format:"app_album_backed_up_tip_highlight".lx_localized(), completedItemsCount, totalItemsCount)
                sSDWriteOutOfSpaceErrorDescription = originalStr.boldSubstring(substring: boldStr, normalFontSize: 15, boldFontSize: 15, color: getLexarColor(type: .color_text0))
            }
            self.handleErrorDuringTransfer(error: error, sSDWriteOutOfSpaceErrorDescription: sSDWriteOutOfSpaceErrorDescription)
        } else if let error = inputStream?.streamError as NSError? {
            // 输入流出错，可能只是 iCloud 照片问题，不取消整个任务
            print("[handleStreamError] ⚠️ InputStream Error (可能是 iCloud 照片): \(error.localizedDescription) (Code: \(error.code))")
//            self.handleErrorDuringTransfer(error: error)
        } else {
            print("[handleStreamError] ✅ No critical stream error detected.")
        }

        // 只标记当前 `mediaItem` 为失败，但不取消整个任务
        PhotoBackupQueueManager.photobackTransferQueue.async {
            mediaItem.updateBackupStatus(.backupFailed)
            print("[handleStreamError] 📌 MediaItem \(mediaItem) marked as backupFailed.")
            completion(false)
        }
    }
    
    
    // 处理备份异常
    private func handleErrorDuringTransfer(error: NSError, sSDWriteOutOfSpaceErrorDescription: NSAttributedString?) {
        DispatchQueue.main.async {
            print("[Photobackup--handleErrorDuringTransfer] Error Code: \(error.code), Description: \(error.localizedDescription)")
            
            // 发送错误通知
            NotificationCenter.default.post(name: .handleBackingupWriteOrReadStreamError, object: nil, userInfo: [
                "errorCode": error.code,
                "errorDescription": error.localizedDescription,
                "sSDWriteOutOfSpaceErrorDescription": sSDWriteOutOfSpaceErrorDescription ?? NSMutableAttributedString()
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
        // 后台不能进行磁盘扫描，只能返回前一次的值
        if LXAppStateManager.shared.getAppState() == .appInBackground {
            return isBackupedSSDAccessibleTemp
        }
        
        guard let bookmarkData = LXAlbumBackupSetManager.shared.getAlbumBackupDriveBookmarkData() else {
            isBackupedSSDAccessibleTemp = false
            return false
        }
        isBackupedSSDAccessibleTemp = LXExternalSSDMediaAccess.shared.isSSDAccessible(bookmarkData: bookmarkData)
        return isBackupedSSDAccessibleTemp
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
                  self.currentBackupStatus != .backuping else {
                completion(false, NSError(domain: "BackupError[backupAlbumsToSSD_V4]", code: 1, userInfo: [NSLocalizedDescriptionKey: "Backup is already in progress."]))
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
                    let failedItems = progressManager.getFailedAssets()
                    
                    let remainingTime = self.calculateRemainingTime(
                        totalSize: progressManager.getTotalSize(),
                        progress: overallProgress,
                        speed: realTimeSpeed
                    )
                    
                    // Call the main progressHandler with cumulative stats
                    progressHandler(
                        identifier,
                        overallProgress,
                        overallCompletedItems + failedItems,
                        totalItems - overallCompletedItems - failedItems,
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
                            NotificationCenter.default.post(name: .backupCompleted, object: nil, userInfo: ["failed": failedItems, "total": totalItems])
                            completion(true, error)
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
            
            if LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup() && !LXExternalSSDMediaAccess.shared.isExternalDriveReadOnly() {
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
//    func calculateTotalSize(for unbackedItems: [MediaItem], completion: @escaping (Int64) -> Void) {
//        DispatchQueue.global(qos: .userInitiated).async {
//            let dispatchGroup = DispatchGroup() // 用于同步所有计算任务
//            let processorCount = ProcessInfo.processInfo.processorCount // 获取设备核心数
//            let maxConcurrentOperations = min(processorCount, 4) // 设置最大并发线程数
//            let semaphore = DispatchSemaphore(value: maxConcurrentOperations) // 限制并发数
//            
//            var totalSize: Int64 = 0
//            for mediaItem in unbackedItems {
//                guard let asset = mediaItem.asset else { continue }
//                
//                dispatchGroup.enter() // 进入DispatchGroup
//                semaphore.wait() // 等待信号量，控制并发数
//                
//                mediaItem.fileSize = LXPhotoBackupManager.shared?.estimateAssetSize(asset) ?? 0
//                // Directly use the asset to estimate its size
//                totalSize += mediaItem.fileSize
//                
//                dispatchGroup.leave() // 完成任务，离开DispatchGroup
//                semaphore.signal() // 释放信号量，允许其他线程执行
//            }
//            
//            
//            dispatchGroup.notify(queue: .main) {
//                // 所有计算完成后，调用completion回调返回总大小
//                completion(totalSize)
//            }
//        }
//    }
   
    private final class SizeCalcOperation: Operation, @unchecked Sendable {
        let item: MediaItem
        var result: Int64 = 0

        init(item: MediaItem) { self.item = item }

        override func main() {
            if isCancelled { return }
            guard let asset = item.asset else { return }

            let s = LXPhotoBackupManager.shared?.estimateAssetSize(asset) ?? 0
            if isCancelled { return }

            item.fileSize = s       // 仅写回自身
            result = s
        }
    }

    func calculateTotalSize(for items: [MediaItem], completion: @escaping (Int64) -> Void) {
        // 取消上一轮，防止旧回调插队
        sizeCalcQueue.cancelAllOperations()

        guard !items.isEmpty else {
            DispatchQueue.main.async { completion(0) }
            return
        }

        // 生成一批独立的计算 op
        let ops = items.map { SizeCalcOperation(item: $0) }

        // 收尾 op：聚合并回调
        let finishOp = BlockOperation { [weak self] in
            guard let self = self, !self.isCancelled else { return }
            let total = ops.reduce(Int64(0)) { $0 + $1.result }
            DispatchQueue.main.async { completion(total) }
        }
        ops.forEach { finishOp.addDependency($0) }

        sizeCalcQueue.addOperations(ops + [finishOp], waitUntilFinished: false)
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
            return "calculating".lx_localized()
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
            timeComponents.append(String(format:"\(hours) %@", "hour".lx_localized()))
        }
        if minutes > 0 || hours > 0 {
            timeComponents.append(String(format:"\(minutes) %@", "minute".lx_localized()))
        }
        timeComponents.append(String(format:"\(seconds) %@", "second".lx_localized()))

        return timeComponents.joined(separator: " ")
    }
    
//    func convertHEICToJPEG(_ heicData: Data, compressionQuality: CGFloat = 0.9) -> Data? {
//        guard let source = CGImageSourceCreateWithData(heicData as CFData, nil),
//              let uti = CGImageSourceGetType(source),
//              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
//            print("❌ Failed to create CGImage from HEIC data")
//            return nil
//        }
//
//        // 读取原图 metadata（包括 EXIF、GPS、TIFF 等）
//        let metadata = CGImageSourceCopyPropertiesAtIndex(source, 0, nil)
//
//        let jpegData = NSMutableData()
//        guard let destination = CGImageDestinationCreateWithData(jpegData, kUTTypeJPEG, 1, nil) else {
//            print("❌ Failed to create JPEG destination")
//            return nil
//        }
//
//        let options: [CFString: Any] = [
//            kCGImageDestinationLossyCompressionQuality: compressionQuality,
//            kCGImagePropertyExifDictionary: metadata ?? [:]
//        ]
//
//        CGImageDestinationAddImage(destination, cgImage, options as CFDictionary)
//
//        guard CGImageDestinationFinalize(destination) else {
//            print("❌ Finalizing JPEG conversion failed")
//            return nil
//        }
//
//        return jpegData as Data
//    }
    
    func convertHEICToJPEG(_ heicData: Data, compressionQuality: CGFloat = 0.9) -> Data? {
        guard let source = CGImageSourceCreateWithData(heicData as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            print("❌ Failed to create CGImage from HEIC data")
            return nil
        }

        // 读取完整 metadata，包括 EXIF、GPS、TIFF、Orientation 等
        guard let metadata = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
            print("⚠️ No metadata found, proceeding without metadata")
            return nil
        }

        let jpegData = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(jpegData, kUTTypeJPEG, 1, nil) else {
            print("❌ Failed to create JPEG destination")
            return nil
        }

        // 添加压缩选项（这里你可以手动 override metadata 中的字段）
        var mutableMetadata = metadata
        mutableMetadata[kCGImageDestinationLossyCompressionQuality] = compressionQuality

        CGImageDestinationAddImage(destination, cgImage, mutableMetadata as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            print("❌ Finalizing JPEG conversion failed")
            return nil
        }

        return jpegData as Data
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

extension PHAsset {
    func isRawPhoto() -> Bool {
           guard let uti = self.value(forKey: "uniformTypeIdentifier") as? String,
                 let type = UTType(uti) else {
               return false
           }
           return type.conforms(to: .rawImage)
       }
}
