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
        progressHandler: ((_ progress: LXRestoreProgress) -> Void)? = nil,
        completion: @escaping (LXBatchRestoreResult) -> Void
    ) {        
        let emptyResult = LXBatchRestoreResult(
            totalCount: 0,
            successCount: 0,
            failedCount: 0,
            skippedCount: 0,
            originalCount: 0
        )
        
        guard !mediaItems.isEmpty else {
            logError("[batchRestoreMediaItemsToAlbum] mediaItems is empty")
            currentRestoreStatus = .restoredWithError
            NotificationCenter.default.post(
                name: .restoreFailed,
                object: self,
                userInfo: [
                    "failed": 0,
                    "total": 0,
                    "completedCount": 0,
                    "skipped": 0,
                    "originalCount": 0,
                    "cancelledCount": 0,
                    "wasCancelled": false,
                    "reason": LXRestoreStopReason.photoLibraryError
                ]
            )
            completion(emptyResult)
            return
        }
        
        guard currentRestoreStatus != .restoring else {
            logDebug("[batchRestoreMediaItemsToAlbum] restore task is already running.")
            return
        }
        
        guard let fromUniqueDeviceId = mediaItems.first?.uniqueDeviceId,
              !fromUniqueDeviceId.isEmpty else {
            logError("[batchRestoreMediaItemsToAlbum] fromUniqueDeviceId is empty")
            currentRestoreStatus = .restoredWithError
            NotificationCenter.default.post(
                name: .restoreFailed,
                object: self,
                userInfo: [
                    "failed": 0,
                    "total": 0,
                    "completedCount": 0,
                    "skipped": 0,
                    "originalCount": mediaItems.count,
                    "cancelledCount": 0,
                    "wasCancelled": false,
                    "reason": LXRestoreStopReason.unknownError
                ]
            )
            completion(
                LXBatchRestoreResult(
                    totalCount: 0,
                    successCount: 0,
                    failedCount: 0,
                    skippedCount: 0,
                    originalCount: mediaItems.count
                )
            )
            return
        }
        
        let originalCount = mediaItems.count
        
        let targetMediaItems: [MediaItem] = skipAlreadyRestored
            ? filterAlreadyRestoredMediaItems(mediaItems, fromUniqueDeviceId: fromUniqueDeviceId)
            : mediaItems
        
        let skippedCount = originalCount - targetMediaItems.count
        
        if skippedCount > 0 {
            logInfo("[batchRestoreMediaItemsToAlbum] skipped already restored items: \(skippedCount)")
        }
        
        guard !targetMediaItems.isEmpty else {
            logInfo("[batchRestoreMediaItemsToAlbum] all selected items were already restored.")
            
            let result = LXBatchRestoreResult(
                totalCount: 0,
                successCount: 0,
                failedCount: 0,
                skippedCount: skippedCount,
                originalCount: originalCount
            )
            
            currentRestoreStatus = .restoreDone
            
            NotificationCenter.default.post(
                name: .restoreCompleted,
                object: self,
                userInfo: [
                    "failed": 0,
                    "total": 0,
                    "completedCount": 0,
                    "skipped": skippedCount,
                    "originalCount": originalCount,
                    "cancelledCount": 0,
                    "wasCancelled": false
                ]
            )
            
            completion(result)
            return
        }
        
        // 开始任务时重置
        self.restoreTerminalError = nil
        self.restoreStopReason = .none
        isRestoreCancelled = false
        currentRestoreStatus = .restoring
 
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            
            guard status == .authorized else {
                self.currentRestoreStatus = .restoredWithError
                
                let result = LXBatchRestoreResult(
                    totalCount: targetMediaItems.count,
                    successCount: 0,
                    failedCount: targetMediaItems.count,
                    skippedCount: skippedCount,
                    originalCount: originalCount
                )
                
                NotificationCenter.default.post(
                    name: .restoreFailed,
                    object: self,
                    userInfo: [
                        "failed": result.failedCount,
                        "total": result.totalCount,
                        "completedCount": result.successCount,
                        "skipped": result.skippedCount,
                        "originalCount": result.originalCount,
                        "cancelledCount": 0,
                        "wasCancelled": false,
                        "reason": LXRestoreStopReason.photoLibraryError
                    ]
                )
                
                completion(result)
                return
            }
            
            self.createAlbumIfNeeded(albumName: albumName) { [weak self] album in
                guard let self = self else { return }
                
                guard let album = album else {
                    self.currentRestoreStatus = .restoredWithError
                    
                    let result = LXBatchRestoreResult(
                        totalCount: targetMediaItems.count,
                        successCount: 0,
                        failedCount: targetMediaItems.count,
                        skippedCount: skippedCount,
                        originalCount: originalCount
                    )
                    
                    NotificationCenter.default.post(
                        name: .restoreFailed,
                        object: self,
                        userInfo: [
                            "failed": result.failedCount,
                            "total": result.totalCount,
                            "completedCount": result.successCount,
                            "skipped": result.skippedCount,
                            "originalCount": result.originalCount,
                            "cancelledCount": 0,
                            "wasCancelled": false,
                            "reason": LXRestoreStopReason.photoLibraryError
                        ]
                    )
                    
                    completion(result)
                    return
                }
                
                self.currentRestoreItemOperations.removeAll()
                
                let progressManager = LXRestoreProgressManager(totalItems: targetMediaItems.count)
                
                let finishOp = BlockOperation()
                finishOp.addExecutionBlock { [weak self, weak finishOp] in
                    guard let self = self,
                          let finishOp = finishOp,
                          !finishOp.isCancelled else {
                        logInfo("[batchRestoreMediaItemsToAlbum] call by stopRestore finishOp.isCancelled")
                        return
                    }
                    
                    let successCount = progressManager.getCompletedCount()
                    let failedCount = progressManager.getFailedCount()
                    
                    let wasCancelled = self.isRestoreCancelled
                    let terminalError = self.restoreTerminalError
                    let stopReason = self.restoreStopReason
                    
                    let cancelledCount = wasCancelled
                        ? max(0, targetMediaItems.count - successCount - failedCount)
                        : 0
                    
                    let result = LXBatchRestoreResult(
                        totalCount: targetMediaItems.count,
                        successCount: successCount,
                        failedCount: failedCount,
                        skippedCount: skippedCount,
                        originalCount: originalCount
                    )
                    
                    logInfo("[batchRestoreMediaItemsToAlbum]-finishOp-wasCancelled:\(wasCancelled)")
                    
                    DispatchQueue.main.async {
                        if wasCancelled {
                            if terminalError != nil {
                                self.currentRestoreStatus = .restoredWithError
                            } else {
                                self.currentRestoreStatus = .restoreCancelled
                            }
                        } else {
                            self.currentRestoreStatus = result.isAllSuccess ? .restoreDone : .restoredWithError
                        }
                        
                        let userInfo: [String: Any] = [
                            "failed": result.failedCount,
                            "total": result.totalCount,
                            "completedCount": result.successCount,
                            "skipped": result.skippedCount,
                            "originalCount": result.originalCount,
                            "cancelledCount": cancelledCount,
                            "wasCancelled": wasCancelled,
                            "reason": stopReason,
                            "terminalError": terminalError as Any
                        ]
                        
                        if wasCancelled, terminalError == nil {
                            NotificationCenter.default.post(
                                name: .restoreCancelled,
                                object: self,
                                userInfo: userInfo
                            )
                        } else if result.isAllSuccess {
                            NotificationCenter.default.post(
                                name: .restoreCompleted,
                                object: self,
                                userInfo: userInfo
                            )
                        } else {
                            NotificationCenter.default.post(
                                name: .restoreFailed,
                                object: self,
                                userInfo: userInfo
                            )
                        }
                        
                        LXRestoreRecordDAO.shared.flushNow {
                            logInfo("[batchRestoreMediaItemsToAlbum] restore record saving complete")
                        }
                        
                        completion(result)
                        
                        // 完全调用完后，清理一下
                        self.currentRestoreItemOperations.removeAll()
                        self.isRestoreCancelled = false
                        self.restoreTerminalError = nil
                        self.restoreStopReason = .none
                    }
                }
                
                for item in targetMediaItems {
                    let op = LXAsyncBlockOperation { [weak self] finish in
                        guard let self = self else {
                            finish()
                            return
                        }
                        
                        if self.isRestoreCancelled {
                            progressManager.markFinishedWithoutResult()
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
                                        logDebug("[insertRecord] restore record inserted.")
                                    }
                                } else {
                                    progressManager.markFailed()
                                    
                                    if self.isTerminalRestoreError(error) {
                                        
                                        let reason: LXRestoreStopReason
                                        
                                        if self.isPhotoLibraryNotEnoughSpaceError(error) {
                                            reason = .notEnoughSpace
                                        } else if self.isExternalDriveDisconnectedError(error) {
                                            reason = .externalDriveDisconnected
                                        } else {
                                            reason = .photoLibraryError
                                        }
                                        
                                        logError("[batchRestoreMediaItemsToAlbum] terminal restore error, reason:\(reason), error:\(String(describing: error))")
                                        
                                        self.stopRestore(
                                            reason: reason,
                                            terminalError: error
                                        )
                                    }
                                    
                                }
                                
                                let completed = progressManager.getFinishedCount()
                                let remaining = max(0, targetMediaItems.count - completed)
                                let overallProgress = progressManager.getOverallProgress()
                                let estimatedRemainingTime = progressManager.getEstimatedRemainingTime()
                                
                                DispatchQueue.main.async {
                                    progressHandler?(
                                        LXRestoreProgress(
                                            identifier: identifier,
                                            overallProgress: overallProgress,
                                            completedCount: completed,
                                            remainingCount: remaining,
                                            estimatedRemainingTime: estimatedRemainingTime,
                                            skippedCount: skippedCount,
                                            totalCount: targetMediaItems.count
                                        )
                                    )
                                }
                                
                                finish()
                            }
                        }
                    }
                    
                    self.currentRestoreItemOperations.append(op)
                    finishOp.addDependency(op)
                    self.restoreQueue.addOperation(op)
                }
                
                self.restoreQueue.addOperation(finishOp)
            }
        }
    }

    // 停止还原统一入口
    func stopRestore(
        reason: LXRestoreStopReason = .userCancelled,
        terminalError: Error? = nil
    ) {
        guard currentRestoreStatus == .restoring else {
            logDebug("[stopRestore] no active restore task.")
            return
        }

        logInfo("[stopRestore] stopping restore. reason:\(reason), error:\(String(describing: terminalError))")

        restoreStopReason = reason
        restoreTerminalError = terminalError
        isRestoreCancelled = true

        currentRestoreItemOperations.forEach { $0.cancel() }

        LXRestoreRecordDAO.shared.flushNow {
            logInfo("[stopRestore] flush last pending restore records.")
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
                completion(false, restoreSourceFileError(path: img.path))
                return
            }
            restoreImageToAlbumInternal(imageUrl: img, album: album, completion: completion)
            
        case .MediaItem_livephoto:
            guard let img = mediaItem.imgUrl, let vid = mediaItem.videoUrl else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 3, userInfo: [NSLocalizedDescriptionKey: "Live photo resources are missing"]))
                return
            }
            guard fileExists(img) else {
                completion(false, restoreSourceFileError(path: img.path))
                return
            }
            guard fileExists(vid) else {
                completion(false, restoreSourceFileError(path: vid.path))
                return
            }
            restoreLivePhotoToAlbumInternal(imageUrl: img, videoUrl: vid, album: album, completion: completion)
            
        case .MediaItem_video:
            guard let video = mediaItem.videoUrl else {
                completion(false, NSError(domain: "LXPhotosAccess", code: 4, userInfo: [NSLocalizedDescriptionKey: "Video URL is missing"]))
                return
            }
            guard fileExists(video) else {
                completion(false, restoreSourceFileError(path: video.path))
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
    
    // MARK: -- Hanlde Retore Error
    private func isTerminalRestoreError(_ error: Error?) -> Bool {
        return isPhotoLibraryNotEnoughSpaceError(error)
            || isExternalDriveDisconnectedError(error)
    }

    private func isPhotoLibraryNotEnoughSpaceError(_ error: Error?) -> Bool {
        guard let nsError = error as NSError? else { return false }
        
        if nsError.domain == PHPhotosErrorDomain,
           nsError.code == PHPhotosError.notEnoughSpace.rawValue {
            return true
        }
        
        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? NSError,
           underlying.domain == PHPhotosErrorDomain,
           underlying.code == PHPhotosError.notEnoughSpace.rawValue {
            return true
        }
        
        return false
    }
    
    private func isExternalDriveDisconnectedError(_ error: Error?) -> Bool {
        guard let nsError = error as NSError? else { return false }

        return nsError.domain == "com.lexar.restore"
            && nsError.code == LXRestoreError.externalDriveDisconnected.rawValue
    }

    private func isMissingFileError(_ error: Error?) -> Bool {
        guard let nsError = error as NSError? else { return false }

        return nsError.domain == "com.lexar.restore"
            && nsError.code == LXRestoreError.missingFileOnExternalDrive.rawValue
    }
    
    private func restoreSourceFileError(path: String) -> NSError {
        if LXPhotoBackupManager.shared?.isBackupedSSDAccessible() == false {
            return NSError.lx_externalDriveDisconnectedError()
        }

        return NSError.lx_missingFileError(path)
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
