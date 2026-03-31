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
            
    private var isScanAndSyncCancelled = false // 标志位：是否取消扫描
    
    /// 串行队列，保证线程安全
    private let reachabilityQueue = DispatchQueue(label: "com.lexar.ssdReachabilityQueue")

    /// 最近一次可达性快照
    private var cachedAccessible: Bool = false

    /// 是否正在刷新，避免重复请求
    private var isRefreshing: Bool = false
    
    
    // 全局的缩略图加载并发控制信号量
//    private let thumbnailSemaphore: DispatchSemaphore = {
//        let processorCount = ProcessInfo.processInfo.processorCount
//        let maxConcurrentOperations = min(processorCount, 4)
//        return DispatchSemaphore(value: maxConcurrentOperations)
//    }()
    
    // 并发缩略图队列（替代 DispatchSemaphore）
    private let thumbnailQueue: OperationQueue = {
        let q = OperationQueue()
        let cores = ProcessInfo.processInfo.processorCount
        q.maxConcurrentOperationCount = min(cores, 4)
        q.qualityOfService = .userInitiated
        return q
    }()

 
    /// 判断外接盘的权限
    public func isExternalDriveReadOnly() -> Bool {
        guard let url = LXExternalSSDMediaAccess.shared.getBackupSSDUrl() else {
            return true
        }
        do {
            let resourceValues = try url.resourceValues(forKeys: [.volumeIsReadOnlyKey])
            return resourceValues.volumeIsReadOnly ?? false
        } catch {
            print("获取存储设备信息失败: \(error)")
            return true  // 失败时假设设备是只读的
        }
    }
    
    public func showExternalDriveReadOnlyError () {
        DispatchQueue.main.async {
            let one = NSAttributedString(string: "1. ", attributes: [.foregroundColor: getLexarColor(type: .color_text0)])
            let readOnlyErrorStr = "app_album_read_only_dialog_tip".lx_localized().boldSubstring(substring: "app_album_read_only_dialog_tip_highlight".lx_localized(), normalFontSize: 15, boldFontSize: 15, color: getLexarColor(type: .color_text0))
            let lineBreak = NSAttributedString(string: "\n\n", attributes: [.foregroundColor: getLexarColor(type: .color_text0)])
            let two = NSAttributedString(string: "2. ", attributes: [.foregroundColor: getLexarColor(type: .color_text0)])
            let useErrorStr = "app_album_file_in_use_dialog_tip".lx_localized().boldSubstring(substring: "app_album_file_in_use_dialog_tip_highlight".lx_localized(), normalFontSize: 15, boldFontSize: 15, color: getLexarColor(type: .color_text0))
            let descriptionStr =  NSMutableAttributedString()
            descriptionStr.append(one)
            descriptionStr.append(readOnlyErrorStr)
            descriptionStr.append(lineBreak)
            descriptionStr.append(two)
            descriptionStr.append(useErrorStr)
            
            let topImageName = "common_error" // 写入失败 error_write // TODO
            let title = "app_album_write_error_title".lx_localized()
            let allowBtnTitle = "ok".lx_localized()
            let cancleBtnTitle = ""
            let allowCallBack = {}
            let cancleCallBack = {}
            
            // 显示自定义弹框
            LXAlertView.showLXAlertView(topImageName: topImageName,
                                        title: title,
                                        description: nil,
                                        attributedDescription: descriptionStr,
                                        allowBtnTitle: allowBtnTitle,
                                        cancleBtnTitle: cancleBtnTitle,
                                        allowCallback: allowCallBack,
                                        cancleCallBack: cancleCallBack)
            LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(backupSuccess: false, msg: "app_album_backup_fail_tip".lx_localized())
        }
    }
    
    func getCurrentDiskId() -> String? {
        // 获取 SSD URL
        guard let resolvedSSDURL = getBackupSSDUrl() else {
            print("[getCurrentDiskId]--Failed to get resolved SSD URL.")
            return nil
        }
        
        // 获取最后一段路径作为磁盘标识
        let diskId = resolvedSSDURL.lastPathComponent
//        print("[getCurrentDiskId]--Current Disk ID: \(diskId)")
        return diskId
    }
    
    /// 启动扫描任务
    func startScanAndSyncMediaFiles(from ssdURL: URL, completion: @escaping (Bool) -> Void) {
        //TODO:Comic 这里还有问题，会导致数据库插入多条一样的记录，只是from_source不一样
        return
        // 检查当前备份状态
        let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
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
    
    // 检查取消状态的方法
    private func checkCancellation() -> Bool {
        // 检查主动取消标志
        if isScanAndSyncCancelled {
            print("[checkCancellation] Scan cancelled by user.")
            return true
        }

        // 检查备份状态
        let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
        if [.backuping, .checking].contains(currentStatus) {
            print("[checkCancellation] Scan cancelled due to current backup status: \(currentStatus).")
            isScanAndSyncCancelled = true // 强制设置取消标志
            return true
        }

        return false
    }
    
    /// 停止扫描任务
     func stopScanAndSyncMediaFiles() {
         DispatchQueue.main.async {
             self.isScanAndSyncCancelled = true
             print("[stopScanAndSyncMediaFiles] Scan operation has been cancelled.")
         }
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

            let batchSize = 1000 // 每批插入记录数
            let validExtensions: Set<String> = [
                "heif", "heic", "jpeg", "jpg", "png", "raw", "gif", // 图片格式
                "hevc", "h264", "mov", "mp4" // 视频格式
            ]

            var newFileRecords: [FileRecord] = []
            let totalStartTime = Date() // 总开始时间

            do {
                let enumerationStartTime = Date() // 枚举开始时间

                // 枚举文件夹中的文件
                let fileEnumerator = FileManager.default.enumerator(
                    at: ssdURL,
                    includingPropertiesForKeys: [.creationDateKey],
                    options: [.skipsHiddenFiles],
                    errorHandler: { (url, error) -> Bool in
                        print("Error enumerating files at \(url): \(error)")
                        return true
                    })

                let enumerationEndTime = Date() // 枚举结束时间
                print("File enumeration took: \(enumerationEndTime.timeIntervalSince(enumerationStartTime)) seconds")

                let diskId = self.getCurrentDiskId() ?? "unknown"

                let processingStartTime = Date() // 处理开始时间

                while let fileURL = fileEnumerator?.nextObject() as? URL {
                    // 检查是否需要取消操作
                    if self.checkCancellation() {
                        print("[scanAndSyncMediaFiles] Task cancelled during execution.")
                        completion(false)
                        return
                    }
                    
                    // 文件扩展名过滤
                    guard validExtensions.contains(fileURL.pathExtension.lowercased()) else { continue }

                    // 过滤掉目录
                    if try fileURL.resourceValues(forKeys: [.isDirectoryKey]).isDirectory ?? false {
                        continue
                    }

                    // 获取文件创建日期
                    let creationDate = try fileURL.resourceValues(forKeys: [.creationDateKey]).creationDate ?? Date()
                    let fileName = fileURL.lastPathComponent
                    let filePath = fileURL.deletingLastPathComponent().path

                    // 构造 FileRecord
                    let fileRecord = FileRecord(
                        id: nil,
                        diskId: diskId,
                        filePath: filePath,
                        fileName: fileName,
                        fileSize: 0, // 不读取文件大小
                        fileCreationTime: Int64(creationDate.timeIntervalSince1970),
                        mediaItemType: self.determineMediaTypeByExtension(fileURL).intValue,
                        isDeleted: false,
                        fromResource: 1,
                        duration: 0,
                        fileAssetIdentifier: fileName, // TODO 从磁盘上扫进来的文件，没有AssetIdentifier
                        uniqueDeviceId: UIDevice.persistentVendorID // 新增设备唯一字段
                    )

                    newFileRecords.append(fileRecord)
                    // 每批次插入数据库
                    if newFileRecords.count >= batchSize {
                        let batchToInsert = newFileRecords
                        newFileRecords.removeAll()
                        let batchInsertStart = Date()
                        self.insertBatch(batchToInsert)
                        let batchInsertEnd = Date()
                        print("Batch insert of \(batchToInsert.count) records took: \(batchInsertEnd.timeIntervalSince(batchInsertStart)) seconds")
                    }
                }

                let processingEndTime = Date()
                print("Processing all files took: \(processingEndTime.timeIntervalSince(processingStartTime)) seconds")

                // 插入剩余的记录
                if !newFileRecords.isEmpty {
                    let remainingInsertStart = Date()
                    self.insertBatch(newFileRecords)
                    let remainingInsertEnd = Date()
                    print("Final batch insert of \(newFileRecords.count) records took: \(remainingInsertEnd.timeIntervalSince(remainingInsertStart)) seconds")
                }

                let totalEndTime = Date()
                print("Total scanAndSyncMediaFiles took: \(totalEndTime.timeIntervalSince(totalStartTime)) seconds")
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
        
    // 分页拉取
    func loadMediaFromDisk_V3(
        uniqueDeviceId: String? = nil,
        pageSize: Int,
        initialCompletion: @escaping ([FileRecord], Int64?, Int64?, Int64?, Bool) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                guard let diskId = self.getCurrentDiskId() else {
                    print("[loadMediaFromDisk_V3] Failed to get disk ID.")
                    DispatchQueue.main.async {
                        initialCompletion([], nil, nil,nil,false)
                    }
                    return
                }
                
                logDebug("[loadMediaFromDisk_V3] uniqueDeviceId: \(uniqueDeviceId)")
                // 第一次查询：拉取第一页
                let (globalMaxID, lastCreationTime,beginId,hasPrevious, initialRecords) = try LXFileDAO.shared.fetchInitialPage(diskId: diskId,uniqueDeviceId: uniqueDeviceId,pageSize: pageSize)
                
                // 主线程回调，快速展示第一页数据及最大ID
                DispatchQueue.main.async {
                    initialCompletion(initialRecords, globalMaxID, lastCreationTime, beginId, hasPrevious)
                }
            } catch {
                logError("[loadMediaFromDisk_V3] Error fetching records: \(error)")
                DispatchQueue.main.async {
                    initialCompletion([], nil, nil, nil,false) // 出错时返回空数据和 nil
                }
            }
        }
    }
    
    func loadMore(
        after maxId: Int64?,
        uniqueDeviceId: String? = nil,
        completion: @escaping ([FileRecord], Int64?) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let diskId = self.getCurrentDiskId()
                
                // 使用 fetchRecords(after:) 方法获取更多数据
                let (newMaxID, additionalFileRecords) = try LXFileDAO.shared.fetchRecords(after: maxId, diskId: diskId ?? "", uniqueDeviceId:uniqueDeviceId)
//                print("[loadMore] additionalFileRecords: \(additionalFileRecords.count), newMaxID: \(newMaxID ?? 0)")
                completion(additionalFileRecords, newMaxID) // 返回记录和新的最大 ID
            } catch {
                logError("[loadMore] Error fetching more records: \(error)")
                completion([], nil) // 返回空数组和 nil
            }
        }
    }
    
    // 【LoadPrevious】拉取之前的
    func loadPrevious(
        before beginId: Int64,
        lastCreationTime: Int64,
        pageSize: Int,
        uniqueDeviceId: String? = nil,
        completion: @escaping ([FileRecord], Int64?, Int64?) -> Void
    ) {
        // 检查 beginId 和 lastCreationTime 是否有效
        guard beginId > 0 else {
            print("[loadPrevious] Invalid beginId: \(beginId)")
            DispatchQueue.main.async {
                completion([], nil, nil)
            }
            return
        }
        
        logDebug("[loadPrevious] Called with parameters: beginId: \(beginId) lastCreationTime: \(lastCreationTime) pageSize: \(pageSize)")
        
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                guard let diskId = self.getCurrentDiskId() else {
                    logError("[loadPrevious] Failed to get disk ID.")
                    DispatchQueue.main.async {
                        completion([], nil, nil)
                    }
                    return
                }
                
                // 使用 loadPreviousPage 方法拉取数据
                let (newLastCreationTime, newBeginId, previousRecords) = try LXFileDAO.shared.loadPreviousPage(
                    diskId: diskId,
                    uniqueDeviceId: uniqueDeviceId,
                    lastCreationTime: lastCreationTime,
                    lastId: beginId,
                    pageSize: pageSize
                )
                
                DispatchQueue.main.async {
                    completion(previousRecords, newBeginId, newLastCreationTime) // 返回记录和新的分页标识
                }
            } catch {
                logError("[loadPrevious] Error fetching previous records: \(error)")
                DispatchQueue.main.async {
                    completion([], nil, nil) // 返回空数组和 nil
                }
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
//                imgUrl = baseURL.appendingPathComponent(fileName).appendingPathExtension("jpeg")
                imgUrl = baseURL.appendingPathComponent(fileName)
            case .MediaItem_livephoto:
                // **去掉 .livephoto 扩展名**
                let fileNameWithoutExtension = (fileName as NSString).deletingPathExtension
//                // **拼接 .jpeg 和 .mov**
//                imgUrl = baseURL.appendingPathComponent(fileNameWithoutExtension).appendingPathExtension("jpg")
//                videoUrl = baseURL.appendingPathComponent(fileNameWithoutExtension).appendingPathExtension("mov")
                let fileExtension = (fileName as NSString).pathExtension

                if fileExtension == "livephoto" {
                    // 转码后的文件扩展名
                    imgUrl = baseURL.appendingPathComponent(fileNameWithoutExtension).appendingPathExtension("jpg")
                    videoUrl = baseURL.appendingPathComponent(fileNameWithoutExtension).appendingPathExtension("mov")
                } else if fileExtension == "livephotoOrginal" {
                    // 原始文件扩展名
                    imgUrl = baseURL.appendingPathComponent(fileNameWithoutExtension).appendingPathExtension("heic")
                    videoUrl = baseURL.appendingPathComponent(fileNameWithoutExtension).appendingPathExtension("mov")
                } else {
                    // 默认处理(livephoto 类型)
                    imgUrl = baseURL.appendingPathComponent(fileNameWithoutExtension).appendingPathExtension("jpg")
                    videoUrl = baseURL.appendingPathComponent(fileNameWithoutExtension).appendingPathExtension("mov")
                }
                
            case .MediaItem_video:
//                videoUrl = baseURL.appendingPathComponent(fileName).appendingPathExtension("mov")
                videoUrl = baseURL.appendingPathComponent(fileName)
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
            videoDuration: fileRecord.duration, // 从 FileRecord 转换为 MediaItem 的 duration
            mediaItemType: mediaType,
            fromResource: fileRecord.fromResource,
            fileRecordID: fileRecord.id,
            fileAssetIdentifier: fileRecord.fileAssetIdentifier,
            uniqueDeviceId: fileRecord.uniqueDeviceId
        )
    }

    
//    func loadThumbnail(from mediaItem: MediaItem, targetSize: CGSize,useCacheOnly: Bool = false, completion: @escaping (UIImage?) -> Void) {
//        let cacheKey = "\(mediaItem.getSafename())-thumbnail"
//
//        // ✅ 优先从内存缓存中获取
//        if let cachedImage = SDImageCache.shared.imageFromMemoryCache(forKey: cacheKey) {
//            DispatchQueue.main.async {
//                completion(cachedImage)
//            }
//            return
//        }
//        
//        // ✅ 滚动中：只读缓存，不做磁盘读取或解码
//        if useCacheOnly {
//            DispatchQueue.main.async {
//                completion(nil) // 或者直接返回 placeholder
//            }
//            return
//        }
//        
//        // 计算目标尺寸放大1.5倍
//        let enhancedTargetSize = CGSize(width: targetSize.width * 1.5, height: targetSize.height * 1.5)
//
//        DispatchQueue.global(qos: .utility).async {
//            self.thumbnailSemaphore.wait()
//            defer { self.thumbnailSemaphore.signal() }
//
//            if let imageUrl = mediaItem.imgUrl,
//               mediaItem.mediaItemType == .MediaItem_image || mediaItem.mediaItemType == .MediaItem_livephoto {
//                self.loadImageThumbnail(from: imageUrl, targetSize: enhancedTargetSize, cacheKey: cacheKey, completion: completion)
//            } else if let videoUrl = mediaItem.videoUrl,
//                      mediaItem.mediaItemType == .MediaItem_video {
//                self.loadVideoThumbnail(from: videoUrl, targetSize: enhancedTargetSize, cacheKey: cacheKey, completion: completion)
//            } else {
//                DispatchQueue.main.async {
//                    completion(nil)
//                }
//            }
//        }
//    }
    
    func loadThumbnail(from mediaItem: MediaItem,
                       targetSize: CGSize,
                       useCacheOnly: Bool = false,
                       completion: @escaping (UIImage?) -> Void) {
//        let cacheKey = "\(mediaItem.getSafename())-thumbnail"
        
        let cacheKey = thumbnailKey(safeBaseName: mediaItem.getSafename(), uniqueDeviceId: mediaItem.uniqueDeviceId)

        // 1) 先读内存缓存
        if let cachedImage = SDImageCache.shared.imageFromMemoryCache(forKey: cacheKey) {
            DispatchQueue.main.async { completion(cachedImage) }
            return
        }

        // 2) 滚动中：只读缓存
        if useCacheOnly {
            DispatchQueue.main.async { completion(nil) }
            return
        }

        // 3) 入队异步生成
        let op = BlockOperation()
        op.addExecutionBlock { [weak self, weak op] in
            guard let self = self, let op = op else { return }
            
            // ✅ 只在开始时检查一次
            guard !op.isCancelled else { return }

            let enhancedTargetSize = CGSize(width: targetSize.width * 1.5,
                                            height: targetSize.height * 1.5)

            // 4) 按类型加载缩略图
            if let imageUrl = mediaItem.imgUrl,
               mediaItem.mediaItemType == .MediaItem_image
               || mediaItem.mediaItemType == .MediaItem_livephoto {

                // 内部做磁盘读/解码，结束后回主线程回调
                self.loadImageThumbnail(from: imageUrl,
                                        targetSize: enhancedTargetSize,
                                        cacheKey: cacheKey) { image in
                    if op.isCancelled { return }
                    DispatchQueue.main.async { completion(image) }
                }

            } else if let videoUrl = mediaItem.videoUrl,
                      mediaItem.mediaItemType == .MediaItem_video {

                self.loadVideoThumbnail(from: videoUrl,
                                        targetSize: enhancedTargetSize,
                                        cacheKey: cacheKey) { image in
                    if op.isCancelled { return }
                    DispatchQueue.main.async { completion(image) }
                }

            } else {
                if op.isCancelled { return }
                DispatchQueue.main.async { completion(nil) }
            }
        }

        thumbnailQueue.addOperation(op)
    }
    
    private func loadImageThumbnail(from imageUrl: URL, targetSize: CGSize, cacheKey: String, completion: @escaping (UIImage?) -> Void) {
        
        let fileExtension = imageUrl.pathExtension

        // ✅ 判断是否需要 decodeFirstFrameOnly（只用于动图）
        let isAnimatedFormat = fileExtension == "gif" || fileExtension == "webp"
        
        var options: SDWebImageOptions = [.scaleDownLargeImages, .highPriority]
        if isAnimatedFormat {
            options.insert(.decodeFirstFrameOnly)
        }
        
        let context: [SDWebImageContextOption: Any] = [
            // ✅ 提供缩略尺寸（ImageIO 会自动裁剪）
            .imageThumbnailPixelSize: NSValue(cgSize: targetSize),
            .imageScaleFactor: UIScreen.main.scale,
            
            // ✅ 明确使用系统 ImageIO coder 解码 HEIC
            .imageCoder: SDImageIOCoder.shared
        ]
        
        SDWebImageManager.shared.loadImage(
            with: imageUrl,
            options: options,
            context: context,
            progress: nil
        ) { image, _, error, _, _, _ in
            if let image = image {
                // ✅ 缓存图像
                DispatchQueue.global(qos: .background).async {
                    SDImageCache.shared.store(image, forKey: cacheKey, toDisk: false, completion: nil)
                }
                DispatchQueue.main.async {
                    completion(image)
                }
            } else {
                logError("[loadImageThumbnail]-Failed to load HEIC thumbnail: \(error?.localizedDescription ?? "Unknown error")")
                DispatchQueue.main.async {
                    completion(nil)
                }
            }
        }
    }
    
    private func loadVideoThumbnail(from videoUrl: URL, targetSize: CGSize, cacheKey: String, completion: @escaping (UIImage?) -> Void) {
        // 防止磁盘被拔掉导致文件不存在
        guard FileManager.default.fileExists(atPath: videoUrl.path) else {
            logError("[loadVideoThumbnail]--视频文件不存在，可能是磁盘已拔出: \(videoUrl.path)")
            DispatchQueue.main.async {
                completion(nil)
            }
            return
        }
        
        let asset = AVAsset(url: videoUrl)
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.appliesPreferredTrackTransform = true
        imageGenerator.maximumSize = targetSize
        imageGenerator.requestedTimeToleranceAfter = .zero
        imageGenerator.requestedTimeToleranceBefore = .zero

        // 定义有限的时间点，重试次数有限
        let timesToTry = [
            CMTime(seconds: 0.0, preferredTimescale: 600),
            CMTime(seconds: 0.1, preferredTimescale: 600),
            CMTime(seconds: 0.2, preferredTimescale: 600)
        ]
        
        generateThumbnail(with: imageGenerator, times: timesToTry) { image in
            if let image = image {
                // 缓存缩略图（注意：缓存操作在后台线程中执行）
                DispatchQueue.global(qos: .background).async {
                    SDImageCache.shared.store(image, forKey: cacheKey, toDisk: false, completion: nil)
                }
            }
            DispatchQueue.main.async {
                completion(image)
            }
        }
    }

    private func generateThumbnail(with imageGenerator: AVAssetImageGenerator, times: [CMTime], completion: @escaping (UIImage?) -> Void) {
        guard !times.isEmpty else {
            DispatchQueue.main.async {
                completion(nil)
            }
            return
        }
        
        // 尝试第一个时间点
        let firstTime = times[0]
        imageGenerator.generateCGImagesAsynchronously(forTimes: [NSValue(time: firstTime)]) { requestedTime, cgImage, actualTime, result, error in
            if result == .succeeded, let cgImage = cgImage {
                let image = UIImage(cgImage: cgImage)
                DispatchQueue.main.async {
                    completion(image)
                }
            } else {
                // 当前时间点获取失败，直接尝试下一个时间点
                let remainingTimes = Array(times.dropFirst())
                self.generateThumbnail(with: imageGenerator, times: remainingTimes, completion: completion)
            }
        }
    }
    
    // 生成thumbimage key
    private func thumbnailKey(
        safeBaseName: String,
        uniqueDeviceId: String? = nil
    ) -> String {
        let deviceId = (uniqueDeviceId?.isEmpty == false)
        ? uniqueDeviceId!
        : UIDevice.persistentVendorID
        
        return "\(deviceId)_\(safeBaseName)-thumbnail"
    }
    
    // 通过文件后缀名判断 mediaType
    private func determineMediaTypeByExtension(_ fileURL: URL) -> MediaItemType {
        let fileExtension = fileURL.pathExtension.lowercased()
        
        switch fileExtension {
        case "jpg", "jpeg", "png", "gif", "heic", "bmp", "tiff":
            return .MediaItem_image
        case "mov", "mp4", "m4v", "avi", "wmv", "mkv":
            return .MediaItem_video
        case "heif", "livephoto","livephotoorginal":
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
                logError("Bookmark data is stale, SSD access may be unreliable.")
                return false
            }
            return FileManager.default.fileExists(atPath: ssdURL.path)
        } catch {
            return false
        }
    }
    
    /// SSD 可达性（带缓存 & 异步刷新）
    func isSSDAccessible_new(bookmarkData: Data) -> Bool {
        // 1. 先快速读取 snapshot
        let snapshot = reachabilityQueue.sync { cachedAccessible }
        
        // 2. 异步刷新，避免阻塞
        reachabilityQueue.async { [weak self] in
            guard let self = self else { return }
            guard !self.isRefreshing else { return }
            self.isRefreshing = true
            defer { self.isRefreshing = false }   // ✅ 确保无论成功失败都能重置
            
            self.refreshAccessibility(bookmarkData: bookmarkData)
        }
        
        return snapshot
    }
    
    /// 真正执行解析 & 刷新缓存的方法（串行队列中调用）
    private func refreshAccessibility(bookmarkData: Data) {
        var isStale = false
        do {
            let ssdURL = try URL(
                resolvingBookmarkData: bookmarkData,
                options: [.withoutImplicitStartAccessing],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            
            if isStale {
                logDebug("[refreshAccessibility] Bookmark is stale.")
                cachedAccessible = false
                return
            }
            
            let exists = FileManager.default.fileExists(atPath: ssdURL.path)
            cachedAccessible = exists
            logDebug("[refreshAccessibility] Updated cachedAccessible = \(exists)")
            
        } catch {
            logDebug("[refreshAccessibility] Failed to resolve bookmark: \(error)")
            cachedAccessible = false
        }
    }
    
    
    // Method to Check SSD URL:
    func getBackupSSDUrl() -> URL? {
        var ssdURL = URL(string: "-")
        guard let bookmarkData = LXAlbumBackupSetManager.shared.getAlbumBackupDriveBookmarkData() else {
            print("[getBackupSSDUrl]--No bookmark data found.")
            return ssdURL
        }
        
        // Check if the SSD is accessible
        var isStale = true
        
        do {
            ssdURL = try URL(resolvingBookmarkData: bookmarkData, options: [.withoutImplicitStartAccessing], relativeTo: nil, bookmarkDataIsStale: &isStale)
        } catch {
            print("[getBackupSSDUrl]--Failed to resolve bookmark data: \(error.localizedDescription)")
        }
        return ssdURL
    }
    
    
    // MARK: - LXDiskInfo
    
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
    func getSSDDiskInfo(from url: URL) -> LXDiskInfo? {
        do {
            let resourceValues = try url.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityKey, .volumeNameKey, .volumeTypeNameKey, .volumeIdentifierKey,.localizedNameKey])
            
            guard let totalSize = resourceValues.volumeTotalCapacity,
                  let availableSize = resourceValues.volumeAvailableCapacity else {
                print("Failed to retrieve SSD disk info")
                return nil
            }
            
            let diskInfo = LXDiskInfo(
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
    
    func deleteMediaItems(_ medias: [MediaItem], completion: @escaping (Bool, Error?) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            // 获取待删除的 FileRecord ID
            let deletedRecordIds = medias.compactMap { $0.fileRecordID }
            
            do {
                // 调用批量删除方法
                try LXFileDAO.shared.deleteRecordsByIDs(deletedRecordIds)
                print("[deleteMediaItems] Successfully deleted records from the database.")
                
                // 删除文件逻辑
                for media in medias {
                    if let imgUrl = media.imgUrl {
                        do {
                            if FileManager.default.fileExists(atPath: imgUrl.path) {
                                try FileManager.default.removeItem(at: imgUrl)
                                print("[deleteMediaItems] Deleted file at imgUrl: \(imgUrl)")
                            }
                        } catch {
                            print("[deleteMediaItems] Failed to delete imgUrl: \(imgUrl). Error: \(error)")
                        }
                    }
                    
                    if let videoUrl = media.videoUrl {
                        do {
                            if FileManager.default.fileExists(atPath: videoUrl.path) {
                                try FileManager.default.removeItem(at: videoUrl)
                                print("[deleteMediaItems] Deleted file at videoUrl: \(videoUrl)")
                            }
                        } catch {
                            print("[deleteMediaItems] Failed to delete videoUrl: \(videoUrl). Error: \(error)")
                        }
                    }
                }
                
                DispatchQueue.main.async {
                    // 删除成功后，调用完成回调
                    completion(true, nil)
                }
            } catch {
                print("[deleteMediaItems] Delete failed: \(error)")
                
                DispatchQueue.main.async {
                    // 删除失败，返回错误
                    completion(false, error)
                }
            }
        }
    }
 
    /// 仅删除数据库记录，不操作外部磁盘文件。
    /// - Parameters:
    ///   - medias: 需要删除的 MediaItem（会从中取出 fileRecordID）
    ///   - completion: 完成回调
    func deleteMediaRecordsOnly(_ medias: [MediaItem],
                                completion: @escaping (Bool, Error?) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let recordIDs = medias.compactMap { $0.fileRecordID }
            guard !recordIDs.isEmpty else {
                DispatchQueue.main.async { completion(true, nil) }
                return
            }
            
            do {
                try LXFileDAO.shared.deleteRecordsByIDs(recordIDs)
                print("[deleteMediaRecordsOnly] Successfully deleted records: \(recordIDs.count)")
                DispatchQueue.main.async { completion(true, nil) }
            } catch {
                print("[deleteMediaRecordsOnly] DB delete failed: \(error)")
                DispatchQueue.main.async { completion(false, error) }
            }
        }
    }
    
    func isAssetBackedup(asset: PHAsset, in ssdUrl: URL) -> Bool {
        // 获取 LXPhotoBackupManager 实例
        guard let backupManager = LXPhotoBackupManager.shared else {
            return false
        }
        
        // 生成子文件夹 URL
        let subFolderURL = backupManager.generateSubFolderURL(asset, ssdUrl)
        
        // 尝试先获取原始文件名；如果为空，则使用 safeFileName，若还是 nil，则给个默认值
        let safeFileName: String = backupManager.generateUniqueFilename(for: asset) ??
        backupManager.safeFileName(asset: asset)
        
        // Determine the file extension based on media type
        let fileURL: URL
        if asset.mediaType == .image {
            if asset.mediaSubtypes.contains(.photoLive) {
                // Check only the image component of Live Photos with .jpeg extension
//                fileURL = subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension("jpg")
                // Live Photo，可能是 .jpg 或 .heic
                let jpgURL = subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension("jpg")
                let heicURL = subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension("heic")
                
                return FileManager.default.fileExists(atPath: jpgURL.path) || FileManager.default.fileExists(atPath: heicURL.path)
                
            } else {
                // Use the default image extension for regular photos
                let imageExtension = LXPhotoBackupManager.shared?.getImageExtension(asset: asset) ?? PhotoFormat.jpeg.rawValue
                fileURL = subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension(imageExtension)
                
//                let imageExtension = LXPhotoBackupManager.shared?.getImageExtension(asset: asset) ?? PhotoFormat.jpeg.rawValue
//                let primaryURL = subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension(imageExtension)

                // 容错：如果原始是 heic，但被转码为 jpg 了，也检查一遍
                if imageExtension == "heic" {
                    let jpgURL = subFolderURL.appendingPathComponent(safeFileName).appendingPathExtension("jpg")
                    if FileManager.default.fileExists(atPath: fileURL.path) || FileManager.default.fileExists(atPath: jpgURL.path) {
                        return true
                    }
                } else {
                    if FileManager.default.fileExists(atPath: fileURL.path) {
                        return true
                    }
                }
                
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
        isScanAndSyncCancelled = false
        self.thumbnailQueue.cancelAllOperations()
        
//        reachabilityQueue.sync {
//            cachedAccessible = false
//            isRefreshing = false
//            logInfo("[clearSSDMediaAccess] Reset cachedAccessible & isRefreshing (sync)")
//        }
    }
}
