//
//  LXPhotosAccess+Restore.swift
//  workflow-ios
//
//  Created by Comic Zhang on 3/27/26.
//

import Foundation
import Photos

extension LXPhotosAccess {
    // Retore 主入口
    func batchRestoreMediaItemsToAlbum(
        mediaItems: [MediaItem],
        albumName: String = lexarAlbumName,
        skipAlreadyRestored: Bool = true,
        progressHandler: ((_ identifier: String,
                           _ overallProgress: Double,
                           _ completedCount: Int,
                           _ remainingCount: Int,
                           _ estimatedRemainingTime: TimeInterval?) -> Void)? = nil,
        completion: @escaping (LXBatchRestoreResult) -> Void
    ) {
        guard !mediaItems.isEmpty else {
            logError("[batchRestoreMediaItemsToAlbum]--数据异常：mediaItems 为空")
            NotificationCenter.default.post(
                name: .restoreFailed,
                object: self,
                userInfo: [
                    "failed": 0,
                    "total":0,
                    "completedCount": 0,
                    "skipped": 0,          // ✅ 新增
                    "originalCount": 0    // ✅ 建议一起带上
                ]
            )
            
            completion(
                LXBatchRestoreResult(
                    totalCount: 0,
                    successCount: 0,
                    failedCount: 0,
                    skippedCount: 0,
                    originalCount: 0
                )
            )
            
            self.currentRestoreStatus = .restoreDone
            return
        }
        
        // 获取还原设备的UniqueDeviceId，用于过滤
        guard let fromUniqueDeviceId = mediaItems.first?.uniqueDeviceId, !fromUniqueDeviceId.isEmpty else {
            logError("[batchRestoreMediaItemsToAlbum]--数据异常：fromUniqueDeviceId 为空")
           
            NotificationCenter.default.post(
                name: .restoreFailed,
                object: self,
                userInfo: [
                    "failed": 0,
                    "total":0,
                    "completedCount": 0,
                    "skipped": 0,          // ✅ 新增
                    "originalCount": 0    // ✅ 建议一起带上
                ]
            )
            
            completion(
                LXBatchRestoreResult(
                    totalCount: 0,
                    successCount: 0,
                    failedCount: 0,
                    skippedCount: 0,
                    originalCount: 0
                )
            )
            return
        }
        
        let originalCount = mediaItems.count
        
        let targetMediaItems: [MediaItem]
        if skipAlreadyRestored {
            targetMediaItems = filterAlreadyRestoredMediaItems(
                mediaItems,
                fromUniqueDeviceId: fromUniqueDeviceId
            )
        } else {
            targetMediaItems = mediaItems
        }
        
        let skippedCount = originalCount - targetMediaItems.count
        
        if skippedCount > 0 {
            logInfo("[batchRestoreMediaItemsToAlbum] skipped already restored items: \(skippedCount)")
        }
        
        guard !targetMediaItems.isEmpty else {
            logInfo("[batchRestoreMediaItemsToAlbum] all selected items were already restored, skip.")
            
            NotificationCenter.default.post(
                name: .restoreFailed,
                object: self,
                userInfo: [
                    "failed": 0,
                    "total":0,
                    "completedCount": 0,
                    "skipped": skippedCount,          // ✅ 新增
                    "originalCount": originalCount    // ✅ 建议一起带上
                ]
            )
            
            completion(
                LXBatchRestoreResult(
                    totalCount: 0,
                    successCount: 0,
                    failedCount: 0,
                    skippedCount: skippedCount,
                    originalCount: originalCount
                )
            )
            self.currentRestoreStatus = .restoreDone
            return
        }
        
        guard currentRestoreStatus != .restoring else {
            logDebug("[batchRestoreMediaItemsToAlbum] restore task is already running.")
            return
        }
        
        currentRestoreStatus = .restoring
//        NotificationCenter.default.post(
//            name: .batchRestoreStatusChanged,
//            object: nil,
//            userInfo: ["status": currentRestoreStatus]
//        )
        
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            
            guard status == .authorized else {
                self.currentRestoreStatus = .restoredWithError
                
                NotificationCenter.default.post(
                    name: .restoreFailed,
                    object: self,
                    userInfo: [
                        "failed": targetMediaItems.count,
                        "total": targetMediaItems.count,
                        "completedCount": 0,
                        "skipped": skippedCount,          // ✅ 新增
                        "originalCount": originalCount    // ✅ 建议一起带上
                    ]
                )
                
                completion(
                    LXBatchRestoreResult(
                        totalCount: targetMediaItems.count,
                        successCount: 0,
                        failedCount: targetMediaItems.count,
                        skippedCount: skippedCount,
                        originalCount: originalCount
                    )
                )
                return
            }
            
            self.createAlbumIfNeeded(albumName: albumName) { [weak self] album in
                guard let self = self else { return }
                
                guard let album = album else {
                    self.currentRestoreStatus = .restoredWithError
                    
//                    NotificationCenter.default.post(
//                        name: .batchRestoreStatusChanged,
//                        object: nil,
//                        userInfo: ["status": self.currentRestoreStatus]
//                    )
                    
                    NotificationCenter.default.post(
                        name: .restoreFailed,
                        object: self,
                        userInfo: [
                            "failed": targetMediaItems.count,
                            "total": targetMediaItems.count,
                            "completedCount": 0,
                            "skipped": skippedCount,          // ✅ 新增
                            "originalCount": originalCount    // ✅ 建议一起带上
                        ]
                    )
                    
                    completion(
                        LXBatchRestoreResult(
                            totalCount: targetMediaItems.count,
                            successCount: 0,
                            failedCount: targetMediaItems.count,
                            skippedCount: skippedCount,
                            originalCount: originalCount
                        )
                    )
                    return
                }
                
                self.restoreQueue.cancelAllOperations()
                
                let progressManager = LXRestoreProgressManager(totalItems: targetMediaItems.count)
                
                let finishOp = BlockOperation()
                finishOp.addExecutionBlock { [weak self, weak finishOp] in
                    guard let self = self, let finishOp = finishOp, !finishOp.isCancelled else { return }
                    
                    DispatchQueue.main.async {
                        let successCount = progressManager.getCompletedCount()
                        let failedCount = progressManager.getFailedCount()
                        
                        let result = LXBatchRestoreResult(
                            totalCount: targetMediaItems.count,
                            successCount: successCount,
                            failedCount: failedCount,
                            skippedCount: skippedCount,
                            originalCount: originalCount
                        )
                        
                        self.currentRestoreStatus = result.isAllSuccess ? .restoreDone : .restoredWithError
                        
//                        NotificationCenter.default.post(
//                            name: .batchRestoreStatusChanged,
//                            object: nil,
//                            userInfo: ["status": self.currentRestoreStatus]
//                        )
                        
                        if result.isAllSuccess {
//                            NotificationCenter.default.post(
//                                name: .restoreCompleted,
//                                object: nil,
//                                userInfo: [
//                                    "failed": result.failedCount,
//                                    "total": result.totalCount,
//                                    "completedCount": result.successCount
//                                ]
//                            )
//                            
                            NotificationCenter.default.post(
                                name: .restoreCompleted,
                                object: self,
                                userInfo: [
                                    "failed": result.failedCount,
                                    "total": result.totalCount,
                                    "completedCount": result.successCount,
                                    "skipped": skippedCount,          // ✅ 新增
                                    "originalCount": originalCount    // ✅ 建议一起带上
                                ]
                            )
                        } else {
//                            NotificationCenter.default.post(
//                                name: .restoreFailed,
//                                object: nil,
//                                userInfo: [
//                                    "failed": result.failedCount,
//                                    "total": result.totalCount,
//                                    "completedCount": result.successCount
//                                ]
//                            )
                            
                            NotificationCenter.default.post(
                                name: .restoreFailed,
                                object: self,
                                userInfo: [
                                    "failed": result.failedCount,
                                    "total": result.totalCount,
                                    "completedCount":result.successCount,
                                    "skipped": skippedCount,          // ✅ 新增
                                    "originalCount": originalCount    // ✅ 建议一起带上
                                ]
                            )
                        }
                        
                        LXRestoreRecordDAO.shared.flushNow {
                            logInfo("[batchRestoreMediaItemsToAlbum]--Restore record saving complete")
                        }
                        
                        completion(result)
                    }
                }
                
                for item in targetMediaItems {
                    let op = LXAsyncBlockOperation { [weak self] finish in
                        guard let self = self else {
                            finish()
                            return
                        }
                        
                        if self.isCancelled {
                            progressManager.markFailed()
                            finish()
                            return
                        }
                        
                        autoreleasepool {
                            let identifier = item.asset?.localIdentifier
                            ?? item.fileAssetIdentifier
                            ?? UUID().uuidString
                            
                            NotificationCenter.default.post(
                                name: .singleAssetRestoreStarted,
                                object: nil,
                                userInfo: ["mediaItem": item]
                            )
                            
                            self.restoreMediaItemToAlbumInternal(mediaItem: item, album: album) { success, error in
                                if success {
                                    progressManager.markSuccess()
                                    
                                    LXRestoreRecordDAO.shared.insertRecord(with: item) {
                                        logDebug("[insertRecord] insertRecord.")
                                    }
                                    
                                } else {
                                    progressManager.markFailed()
                                }
                                
                                let completed = progressManager.getFinishedCount()
                                let remaining = max(0, targetMediaItems.count - completed)
                                let overallProgress = progressManager.getOverallProgress()
                                let estimatedRemainingTime = progressManager.getEstimatedRemainingTime()
                                
                                DispatchQueue.main.async {
                                    progressHandler?(
                                        identifier,
                                        overallProgress,
                                        completed,
                                        remaining,
                                        estimatedRemainingTime
                                    )
                                }
                                
                                finish()
                            }
                        }
                    }
                    
                    finishOp.addDependency(op)
                    self.restoreQueue.addOperation(op)
                }
                
                self.restoreQueue.addOperation(finishOp)
            }
        }
    }
    
    // MARK: -- private & help
    // 还原内部统一入口
    private func restoreMediaItemToAlbumInternal(
        mediaItem: MediaItem,
        album: PHAssetCollection,
        completion: @escaping (Bool, Error?) -> Void
    ) {
        guard let mediaType = mediaItem.mediaItemType else {
            completion(false, NSError(domain: "LXPhotosAccess", code: 1, userInfo: [NSLocalizedDescriptionKey: "Media type is unknown"]))
            return
        }
        
        switch mediaType {
        case .MediaItem_image:
            guard let img = mediaItem.imgUrl else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 2, userInfo: [NSLocalizedDescriptionKey: "Image URL is missing"]))
                return
            }
            guard fileExists(img) else {
                completion(false, NSError.lx_missingFileError(img.path))
                return
            }
            restoreImageToAlbumInternal(imageUrl: img, album: album, completion: completion)
            
        case .MediaItem_livephoto:
            guard let img = mediaItem.imgUrl, let vid = mediaItem.videoUrl else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 3, userInfo: [NSLocalizedDescriptionKey: "Live photo resources are missing"]))
                return
            }
            guard fileExists(img) else {
                completion(false, NSError.lx_missingFileError(img.path))
                return
            }
            guard fileExists(vid) else {
                completion(false, NSError.lx_missingFileError(vid.path))
                return
            }
            restoreLivePhotoToAlbumInternal(imageUrl: img, videoUrl: vid, album: album, completion: completion)
            
        case .MediaItem_video:
            guard let video = mediaItem.videoUrl else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 4, userInfo: [NSLocalizedDescriptionKey: "Video URL is missing"]))
                return
            }
            guard fileExists(video) else {
                completion(false, NSError.lx_missingFileError(video.path))
                return
            }
            restoreVideoToAlbumInternal(videoUrl: video, album: album, completion: completion)
            
        default:
            completion(false, NSError(domain: "LXPhotosAccess", code: 5, userInfo: [NSLocalizedDescriptionKey: "Unsupported media type"]))
        }
    }
    
    // 保存静态图
    private func restoreImageToAlbumInternal(
        imageUrl: URL,
        album: PHAssetCollection,
        completion: @escaping (Bool, Error?) -> Void
    ) {
        PHPhotoLibrary.shared().performChanges({
            let creationRequest = PHAssetCreationRequest.forAsset()
            creationRequest.addResource(with: .photo, fileURL: imageUrl, options: nil)
            
            if let assetPlaceholder = creationRequest.placeholderForCreatedAsset,
               let albumChangeRequest = PHAssetCollectionChangeRequest(for: album) {
                albumChangeRequest.addAssets([assetPlaceholder] as NSArray)
            }
        }) { success, error in
            DispatchQueue.main.async {
                completion(success, error)
            }
        }
    }
    
    // 还原视频
    private func restoreVideoToAlbumInternal(
        videoUrl: URL,
        album: PHAssetCollection,
        completion: @escaping (Bool, Error?) -> Void
    ) {
        PHPhotoLibrary.shared().performChanges({
            let creationRequest = PHAssetCreationRequest.forAsset()
            let options = PHAssetResourceCreationOptions()
            creationRequest.addResource(with: .video, fileURL: videoUrl, options: options)
            
            if let assetPlaceholder = creationRequest.placeholderForCreatedAsset,
               let albumChangeRequest = PHAssetCollectionChangeRequest(for: album) {
                albumChangeRequest.addAssets([assetPlaceholder] as NSArray)
            }
        }) { success, error in
            DispatchQueue.main.async {
                completion(success, error)
            }
        }
    }
    
    // 还原livephoto
    private func restoreLivePhotoToAlbumInternal(
        imageUrl: URL,
        videoUrl: URL,
        album: PHAssetCollection,
        completion: @escaping (Bool, Error?) -> Void
    ) {
        PHPhotoLibrary.shared().performChanges({
            let creationRequest = PHAssetCreationRequest.forAsset()
            let options = PHAssetResourceCreationOptions()
            creationRequest.addResource(with: .photo, fileURL: imageUrl, options: options)
            creationRequest.addResource(with: .pairedVideo, fileURL: videoUrl, options: options)
            
            if let assetPlaceholder = creationRequest.placeholderForCreatedAsset,
               let albumChangeRequest = PHAssetCollectionChangeRequest(for: album) {
                albumChangeRequest.addAssets([assetPlaceholder] as NSArray)
            }
        }) { success, error in
            DispatchQueue.main.async {
                completion(success, error)
            }
        }
    }
    
    // 过滤掉已还原的照片
    private func filterAlreadyRestoredMediaItems(
        _ mediaItems: [MediaItem],
        fromUniqueDeviceId: String
    ) -> [MediaItem] {
        guard !mediaItems.isEmpty else { return [] }
        
        let diskId = LXExternalSSDMediaAccess.shared.getCurrentDiskId() ?? "unknown"
        
        let restoredSet = LXRestoreRecordDAO.shared.fetchRestoredSourceIdentifierSet(
            diskId: diskId,
            fromUniqueDeviceId: fromUniqueDeviceId
        )
        
        return mediaItems.filter {
            !restoredSet.contains($0.fileAssetIdentifier)
        }
    }
    
    // MARK: -- 过滤和查询当前MediaItem 是否还原过
    /// 异步刷新当前 restore 记录缓存
    func refreshRestoredIdentifierMap(completion: (() -> Void)? = nil) {
        let diskId = LXExternalSSDMediaAccess.shared.getCurrentDiskId() ?? "unknown"
        
        DispatchQueue.global(qos: .utility).async {
            let map = LXRestoreRecordDAO.shared.fetchRestoredIdentifierMap(diskId: diskId)
            
            DispatchQueue.main.async {
                self.restoredIdentifierMap = map
                logDebug("[LXPhotosAccess] refreshRestoredIdentifierMap done. deviceCount: \(map.count)")
                completion?()
            }
        }
    }
    
    /// 清空 restore 记录缓存
    func clearRestoredIdentifierMap() {
        self.restoredIdentifierMap = [:]
        logDebug("[LXPhotosAccess] clearRestoredIdentifierMap")
    }
    
    /// 判断单个 MediaItem 是否已经 restore 过
    func isMediaItemRestored(_ mediaItem: MediaItem) -> Bool {
        restoredIdentifierMap[mediaItem.uniqueDeviceId]?.contains(mediaItem.fileAssetIdentifier) ?? false
    }
    
    /// 过滤掉已经 restore 过的 MediaItem
    func filterAlreadyRestoredMediaItems(_ mediaItems: [MediaItem]) -> [MediaItem] {
        guard !mediaItems.isEmpty else { return [] }
        return mediaItems.filter { !isMediaItemRestored($0) }
    }
}
