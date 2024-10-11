//
//  MediaItem.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/11.
//

import Photos

class MediaItem {
    let asset: PHAsset?
    let imgUrl: URL?
    let creationDate: Date
    var isSelected: Bool
    var videoUrl: URL?
    var videoDuration: Double
    var mediaItemType: MediaItemType?
    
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
         backupStatus: MediaItemBackupStatus = .unknown) {
        self.asset = asset
        self.imgUrl = imgUrl
        self.creationDate = creationDate
        self.isSelected = isSelected
        self.videoUrl = videoUrl
        self.videoDuration = videoDuration
        self.mediaItemType = mediaItemType
        self.backupStatus = backupStatus
    }
    
    // 更新备份状态
    func updateBackupStatus(_ newStatus: MediaItemBackupStatus) {
        self.backupStatus = newStatus
    }
}
