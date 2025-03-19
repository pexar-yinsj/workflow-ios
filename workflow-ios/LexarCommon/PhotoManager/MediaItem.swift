//
//  MediaItem.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/11.
//

import Photos

class MediaItem: Hashable {
    let asset: PHAsset?
    var imgUrl: URL?
    let creationDate: Date
    var isSelected: Bool
    var videoUrl: URL?
    var videoDuration: Double
    var mediaItemType: MediaItemType?
    var fileAssetIdentifier: String
    
    // 新增字段，用于标识来源
    var fromResource: Int // 0: 来自 App 备份，1: 来自外部磁盘
    
    // 新增变量，用于存储媒体项的备份状态
    var backupStatus: MediaItemBackupStatus
    
    var fileSize: Int64 = 0 // 新增字段，用来缓存文件大小
    
    var fileRecordID: Int64? // 新增字段，对应 FileRecord 中的 id
    
    // 初始化方法
    init(asset: PHAsset?,
         imgUrl: URL?,
         creationDate: Date,
         isSelected: Bool = false,
         videoUrl: URL? = nil,
         videoDuration: Double = 0.0,
         mediaItemType: MediaItemType? = nil,
         fromResource: Int = 0, // 默认来自 App 备份
         backupStatus: MediaItemBackupStatus = .unknown,
         fileSize: Int64 = 0,
         fileRecordID: Int64? = nil,
         fileAssetIdentifier: String = "") {
        self.asset = asset
        self.imgUrl = imgUrl
        self.creationDate = creationDate
        self.isSelected = isSelected
        self.videoUrl = videoUrl
        self.videoDuration = videoDuration
        self.mediaItemType = mediaItemType
        self.fromResource = fromResource
        self.backupStatus = backupStatus
        self.fileSize = fileSize  // 初始化 fileSize
        self.fileRecordID = fileRecordID
        self.fileAssetIdentifier = fileAssetIdentifier
    }
    
    // Computed property to check if backup is completed
    var isBackupCompleted: Bool {
        return PhotoBackupQueueManager.photobackTransferQueue.sync {
            backupStatus == .backupCompleted
        }
    }
    
    // 同步获取备份状态（可能会阻塞调用线程，不推荐在主线程中使用）
    func getBackupStatusSync() -> MediaItemBackupStatus {
        return PhotoBackupQueueManager.photobackTransferQueue.sync {
            return self.backupStatus
        }
    }
    
    // 异步获取备份状态，避免阻塞 UI 线程，适合在 UI 线程中调用
    func getBackupStatusAsync(completion: @escaping (MediaItemBackupStatus) -> Void) {
        PhotoBackupQueueManager.photobackTransferQueue.async { [weak self] in
            guard let self = self else {
                DispatchQueue.main.async {
                    completion(.unknown) // 对象释放后，返回未知状态
                }
                return
            }
            let status = self.backupStatus
            DispatchQueue.main.async {
                completion(status)
            }
        }
    }
    
    // 更新备份状态
    func updateBackupStatus(_ newStatus: MediaItemBackupStatus, completion: (() -> Void)? = nil) {
        PhotoBackupQueueManager.photobackTransferQueue.async(flags: .barrier) {
            self.backupStatus = newStatus
            DispatchQueue.main.async {
                print("[updateBackupStatus] Finished.")
                completion?()
            }
        }
    }
    
    // MARK: - Hashable 协议实现

    func hash(into hasher: inout Hasher) {
        if let asset = asset {
            // 使用 `PHAsset` 的 `localIdentifier` 作为哈希值的基础
            hasher.combine(asset.localIdentifier)
        } else {
            // 如果没有 `asset`，则使用 `creationDate` 和 `imgUrl` 作为哈希值基础
            hasher.combine(creationDate)
            hasher.combine(imgUrl)
        }
    }

    static func == (lhs: MediaItem, rhs: MediaItem) -> Bool {
        // 如果两者都有 `PHAsset`，则比较 `localIdentifier`
        if let lhsAsset = lhs.asset, let rhsAsset = rhs.asset {
            return lhsAsset.localIdentifier == rhsAsset.localIdentifier
        }
        
        // 如果没有 `PHAsset`，比较 `imgUrl` 和 `videoUrl`
        let imgUrlEqual = lhs.imgUrl == rhs.imgUrl // imgUrl 可能为 nil
        let videoUrlEqual = lhs.videoUrl == rhs.videoUrl // videoUrl 可能为 nil
        
        return imgUrlEqual && videoUrlEqual
    }
    
    /// 获取文件名，根据 `fromResource` 判断是否需要文件扩展名
    func getFileName() -> String {
        guard let path = (mediaItemType == .MediaItem_image || mediaItemType == .MediaItem_livephoto) ? imgUrl?.path : videoUrl?.path else {
            return "default_filename"
        }
        
        let fileName: String
        if fromResource == 0 {
            // 来自 App 备份，不需要扩展名
//            fileName = (path as NSString).deletingPathExtension.lastPathComponent
            // App 备份，也带上扩展名
            fileName = (path as NSString).lastPathComponent
        } else {
            // 保留扩展名
            fileName = (path as NSString).lastPathComponent
        }
        return fileName
    }
    
    func getSafename() -> String {
        return fileAssetIdentifier.replacingOccurrences(of: "/", with: "_")
    }
}
