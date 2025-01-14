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
    
    // 新增字段，用于标识来源
    var fromResource: Int // 0: 来自 App 备份，1: 来自外部磁盘
    
    // 新增变量，用于存储媒体项的备份状态
    var backupStatus: MediaItemBackupStatus
    
    // 初始化方法
    init(asset: PHAsset?,
         imgUrl: URL?,
         creationDate: Date,
         isSelected: Bool = false,
         videoUrl: URL? = nil,
         videoDuration: Double = 0.0,
         mediaItemType: MediaItemType? = nil,
         fromResource: Int = 0, // 默认来自 App 备份
         backupStatus: MediaItemBackupStatus = .unknown) {
        self.asset = asset
        self.imgUrl = imgUrl
        self.creationDate = creationDate
        self.isSelected = isSelected
        self.videoUrl = videoUrl
        self.videoDuration = videoDuration
        self.mediaItemType = mediaItemType
        self.fromResource = fromResource
        self.backupStatus = backupStatus
    }
    
    // Computed property to check if backup is completed
     var isBackupCompleted: Bool {
         return ![.unknown, .pending, .waitingForBackup, .backupFailed].contains(backupStatus)
     }
    
    // 更新备份状态
    func updateBackupStatus(_ newStatus: MediaItemBackupStatus) {
        self.backupStatus = newStatus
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
        // 确定文件路径
        let filePath: String?
        switch mediaItemType {
        case .MediaItem_image, .MediaItem_livephoto:
            filePath = imgUrl?.path
        case .MediaItem_video:
            filePath = videoUrl?.path
        default:
            filePath = nil
        }
        
        guard let path = filePath else {
            return "default_filename" // 如果路径不存在，返回默认文件名
        }
        
        if fromResource == 0 {
            // 来自 App 备份，不需要扩展名
            return URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
        } else if fromResource == 1 {
            // 来自外部磁盘，保留扩展名
            return URL(fileURLWithPath: path).lastPathComponent
        } else {
            // 其他情况，返回完整文件名
            return URL(fileURLWithPath: path).lastPathComponent
        }
    }
}
