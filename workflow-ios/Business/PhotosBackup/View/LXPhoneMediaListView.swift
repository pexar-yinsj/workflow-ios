//
//  LXPhoneMediaListView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/19.
//

import UIKit
import Photos
import ProgressHUD

// 页面来源的枚举类型
enum PhoneMediaListPageSource {
    case backupListStatusView
    case backupMainPhotoListView
}

class LXPhoneMediaListView: LXMediaListBaseView {
    
    // 定义一个页面来源属性
    private var pageSource: PhoneMediaListPageSource

    private var isAnimating = false
    
    // 动画状态回调，用于通知 `BackupListViewController`
    var onAnimationStateChanged: ((Bool) -> Void)?
    
    init(frame: CGRect, viewType: MediaViewType, ssdUrl: URL, pageSource: PhoneMediaListPageSource) {
        self.pageSource = pageSource
        // Pass listType to the parent class
        super.init(frame: frame, viewType: viewType, listType: .phone, ssdUrl: ssdUrl)
        self.configureLayout(for: self.currentViewType)
        
        NotificationCenter.default.addObserver(self, selector: #selector(refreshDataFromSSDMedia), name: .LXSSDMediaUpdated, object: nil)
    }
    
    @objc private func refreshDataFromSSDMedia() {
        // Refresh the phone media list view when SSD media is updated
        self.loadPhoneMedias(animated: false)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: .LXSSDMediaUpdated, object: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadMedia() {
        requestAuthorizationAndLoadPhotos()
    }
    
    // Method to load media from the phone's photo library
    func loadPhoneMedias(animated: Bool = false) {
        // 获取用户选择的相册
        selectedAlbums = LXPhonePhotoBackupManager.shared.retriveUserSelectedPhotosBackupAlbums() ?? []
        
        var withBackupStatuses: [MediaItemBackupStatus] = []
        
        if self.pageSource == .backupListStatusView{
            withBackupStatuses  = [.unknown,.pending, .waitingForBackup, .backupFailed]
        }
        
        // Logic to load media from the phone
        LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbumsFilteredByBackupStatus(albums: selectedAlbums, withBackupStatuses: withBackupStatuses) { [weak self] mediaItems in
            guard let self = self else { return }
            
            let oldSections = self.mediaSections // 保存当前的旧数据
            self.mediaItems = mediaItems   // 更新为新数据
            
            print(message: "[fetchMediaItems] mediaItems.count:\(mediaItems.count)")
                        
            // Filter and group the media items by view type if necessary
            if self.currentViewType == .grouped {
                self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(self.mediaItems, viewType: self.currentFilterType)
            } else {
                self.mediaSections = [MediaSection(title: "Normal", items: self.mediaItems)]
                
                print(message: "[mediaSections] mediaSections.count:\(mediaSections.count)")
            }
            
            // 计算差异变化
            let changes = self.calculateChangesBetween(oldSections: oldSections, newSections: self.mediaSections)
            
            DispatchQueue.main.async {
                self.updateCollectionView(animated: animated, changes: changes)
            }
        }
    }
        
    // Request permission to access the photo library and load photos
    private func requestAuthorizationAndLoadPhotos() {
        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
            guard let self = self else { return }
            if granted {
                self.loadPhoneMedias(animated: false) // Load photos after authorization is granted
            } else {
                print("No permission to access the photo library")
            }
        }
    }
        
    private func applyFilterForBackupList() {
        self.mediaItems = self.mediaItems.filter { mediaItem in
            return mediaItem.backupStatus == .waitingForBackup || mediaItem.backupStatus == .pending || mediaItem.backupStatus == .unknown
        }
    }

    // Configures the cell with the correct media item
    override func configureCell(_ cell: LXPhotoCollectionViewCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        // First call the parent class's implementation
        super.configureCell(cell, with: mediaItem, at: indexPath)
        
        let targetSize = changeSize() // Calculate the appropriate size
        cell.configureMedia(mediaItem: mediaItem, targetSize: targetSize, desUrl: ssdUrl)
    }
    
    // MARK:-- 选择模式数据源筛选
    // 获取选中的 PHAsset 列表
    private func getSelectedAssets() -> [PHAsset] {
        var selectedAssets: [PHAsset] = []
        
        // 遍历所有的 mediaSections
        for section in mediaSections {
            for mediaItem in section.items where mediaItem.isSelected {
                if let asset = mediaItem.asset {
                    selectedAssets.append(asset)
                }
            }
        }
        
        return selectedAssets
    }
    
    // MARK:-- Actions for the bottom bar : Override 父类方法
    override func handleDeleteAction() {
            let assetsToDelete = self.getSelectedAssets()
            guard !assetsToDelete.isEmpty else {
                print("No items selected to delete")
                return
            }
            
            // Request authorization to delete assets
            LXPhotosAccess.requestPhotoLibraryAccess { granted in
                if granted {
                    LXPhotosAccess.shared.deletePhotos(assets: assetsToDelete) { success, error in
                        self.isProcessing = false // Reset the processing flag after completion
                        if success {
                            print("Successfully deleted selected items.")
                            self.clearSelectedItems()
                            
                            ProgressHUD.succeed("[TODO] Successfully deleted selected items")
                            
                            // TODO:Comic 移除悬浮条
                            self.removeBottomBar()
                            
                        } else if let error = error {
                            print("Error deleting photos: \(error.localizedDescription)")
                            
                            ProgressHUD.error("[TODO] Error deleting photos")
                        }
                    }
                } else {
                    self.isProcessing = false
                    print("No permission to delete from the photo library.")
                    
                    ProgressHUD.error("[TODO] No permission to delete from the photo library")
                }
            }
    }
    
    override func handleBackupAction() {
            let selectedMediaItems = self.getSelectedItems()
            guard selectedMediaItems.count == 1 else {
                print("Only one item can be backed up at a time.")
                self.isProcessing = false
                return
            }
            
            let mediaItemToBackup = selectedMediaItems.first!
            let diskPath = self.ssdUrl
            
            // Perform the backup process
            LXPhonePhotoBackupManager.shared.backupPhotosToSSD_V2([mediaItemToBackup], diskPath: diskPath, progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed, averageSpeed in
                // Update UI during backup progress
            }, completion: { success, error in
                self.isProcessing = false // Reset the processing flag after completion
                if success {
                    print("Backup completed successfully!")
                    ProgressHUD.succeed("[TODO] Backup completed successfully!")
                    self.clearSelectedItems()
                    
                    // Notify the SSD media list view to update its data source
                    NotificationCenter.default.post(name: .LXSSDMediaUpdated, object: nil)
                    
                    // TODO:Comic 移除悬浮条
                    self.removeBottomBar()
                } else {
                    print("Backup failed: \(error?.localizedDescription ?? "Unknown error")")
                    ProgressHUD.error("[TODO] Backup failed")
                }
            })
    }
    
    // MARK:-- new-1
    // 计算变化
//    private func calculateChangesBetween(oldSections: [MediaSection], newSections: [MediaSection]) -> (insertions: [IndexPath], deletions: [IndexPath], updates: [IndexPath], sectionInsertions: IndexSet, sectionDeletions: IndexSet, sectionUpdates: IndexSet) {
//        var insertions: [IndexPath] = []
//        var deletions: [IndexPath] = []
//        var updates: [IndexPath] = []
//        var sectionInsertions = IndexSet()
//        var sectionDeletions = IndexSet()
//        var sectionUpdates = IndexSet()
//        
//        // 比较 section 的数量变化
//        let oldSectionCount = oldSections.count
//        let newSectionCount = newSections.count
//
//        // 如果有新增的 sections
//        if newSectionCount > oldSectionCount {
//            let range = oldSectionCount..<newSectionCount
//            sectionInsertions.insert(integersIn: range)
//        }
//        
//        // 如果有删除的 sections
//        if oldSectionCount > newSectionCount {
//            let range = newSectionCount..<oldSectionCount
//            sectionDeletions.insert(integersIn: range)
//        }
//        
//        // 比较每个 section 中的 items
//        for sectionIndex in 0..<min(oldSectionCount, newSectionCount) {
//            let oldItems = oldSections[sectionIndex].items
//            let newItems = newSections[sectionIndex].items
//
//            let oldSet = Set(oldItems)
//            let newSet = Set(newItems)
//
//            // 删除的 items
//            for (index, item) in oldItems.enumerated() {
//                if !newSet.contains(item) {
//                    deletions.append(IndexPath(item: index, section: sectionIndex))
//                }
//            }
//
//            // 插入的 items
//            for (index, item) in newItems.enumerated() {
//                if !oldSet.contains(item) {
//                    insertions.append(IndexPath(item: index, section: sectionIndex))
//                }
//            }
//
//            // 更新的 items
//            for (index, newItem) in newItems.enumerated() {
//                if let oldItem = oldItems[safe: index], oldItem != newItem {
//                    updates.append(IndexPath(item: index, section: sectionIndex))
//                }
//            }
//            
//            // 如果整个 section 有变化
//            if oldItems != newItems {
//                sectionUpdates.insert(sectionIndex)
//            }
//        }
//        
//        return (insertions, deletions, updates, sectionInsertions, sectionDeletions, sectionUpdates)
//    }
//    
//    // 更新 CollectionView，并处理动画逻辑
//    private func updateCollectionView(animated: Bool, changes: (insertions: [IndexPath], deletions: [IndexPath], updates: [IndexPath], sectionInsertions: IndexSet, sectionDeletions: IndexSet, sectionUpdates: IndexSet)) {
//        if animated {
//            self.isAnimating = true  // 标记为动画中
//            
//            self.collectionView.performBatchUpdates({
//                // 处理 section 插入
//                if !changes.sectionInsertions.isEmpty {
//                    self.collectionView.insertSections(changes.sectionInsertions)
//                }
//                
//                // 处理 section 删除
//                if !changes.sectionDeletions.isEmpty {
//                    self.collectionView.deleteSections(changes.sectionDeletions)
//                }
//                
//                // 处理 section 更新
//                if !changes.sectionUpdates.isEmpty {
//                    self.collectionView.reloadSections(changes.sectionUpdates)
//                }
//                
//                // 处理 item 删除
//                if !changes.deletions.isEmpty {
//                    self.collectionView.deleteItems(at: changes.deletions)
//                }
//                
//                // 处理 item 插入
//                if !changes.insertions.isEmpty {
//                    self.collectionView.insertItems(at: changes.insertions)
//                }
//                
//                // 处理 item 更新
//                let validUpdates = changes.updates.filter { !changes.deletions.contains($0) }
//                if !validUpdates.isEmpty {
//                    self.collectionView.reloadItems(at: validUpdates)
//                }
//            }, completion: { _ in
//                self.isAnimating = false  // 动画结束
//            })
//        } else {
//            UIView.performWithoutAnimation {
//                self.collectionView.reloadData()
//            }
//        }
//    }
    // MARK:-- Change Calculation
    private func calculateChangesBetween(oldSections: [MediaSection], newSections: [MediaSection]) -> (insertions: [IndexPath], deletions: [IndexPath], updates: [IndexPath], sectionInsertions: IndexSet, sectionDeletions: IndexSet, sectionUpdates: IndexSet) {
        var insertions: [IndexPath] = []
        var deletions: [IndexPath] = []
        var updates: [IndexPath] = []
        var sectionInsertions = IndexSet()
        var sectionDeletions = IndexSet()
        var sectionUpdates = IndexSet()
        
        // 比较 section 的数量变化
        let oldSectionCount = oldSections.count
        let newSectionCount = newSections.count
        
        // 如果有新增的 sections
        if newSectionCount > oldSectionCount {
            let range = oldSectionCount..<newSectionCount
            sectionInsertions.insert(integersIn: range)
        }
        
        // 如果有删除的 sections
        if oldSectionCount > newSectionCount {
            let range = newSectionCount..<oldSectionCount
            sectionDeletions.insert(integersIn: range)
        }
        
        // 比较每个 section 中的 items
        for sectionIndex in 0..<min(oldSectionCount, newSectionCount) {
            let oldItems = oldSections[sectionIndex].items
            let newItems = newSections[sectionIndex].items
            
            let oldSet = Set(oldItems)
            let newSet = Set(newItems)
            
            // 删除的 items
            for (index, item) in oldItems.enumerated() {
                if !newSet.contains(item) {
                    deletions.append(IndexPath(item: index, section: sectionIndex))
                }
            }
            
            // 插入的 items
            for (index, item) in newItems.enumerated() {
                if !oldSet.contains(item) {
                    insertions.append(IndexPath(item: index, section: sectionIndex))
                }
            }
            
            // 更新的 items
            for (index, newItem) in newItems.enumerated() {
                if let oldItem = oldItems[safe: index], oldItem != newItem {
                    updates.append(IndexPath(item: index, section: sectionIndex))
                }
            }
            
            // 如果整个 section 有变化
            if oldItems != newItems {
                sectionUpdates.insert(sectionIndex)
            }
        }
        
        return (insertions, deletions, updates, sectionInsertions, sectionDeletions, sectionUpdates)
    }
    
    // MARK: -- Validate Changes
    private func validateChanges(_ changes: (insertions: [IndexPath], deletions: [IndexPath], updates: [IndexPath], sectionInsertions: IndexSet, sectionDeletions: IndexSet, sectionUpdates: IndexSet)) -> Bool {
        for indexPath in changes.deletions {
            if indexPath.section >= mediaSections.count || indexPath.item >= mediaSections[indexPath.section].items.count {
                print("Invalid deletion: \(indexPath)")
                return false
            }
        }
        for indexPath in changes.insertions {
            if indexPath.section >= mediaSections.count || indexPath.item >= mediaSections[indexPath.section].items.count {
                print("Invalid insertion: \(indexPath)")
                return false
            }
        }
        for indexPath in changes.updates {
            if indexPath.section >= mediaSections.count || indexPath.item >= mediaSections[indexPath.section].items.count {
                print("Invalid update: \(indexPath)")
                return false
            }
        }
        return true
    }
    
    // 更新 CollectionView，并处理动画逻辑
    private func updateCollectionView(animated: Bool, changes: (insertions: [IndexPath], deletions: [IndexPath], updates: [IndexPath], sectionInsertions: IndexSet, sectionDeletions: IndexSet, sectionUpdates: IndexSet)) {
        if !validateChanges(changes) {
            print("Changes validation failed, skipping updates.")
            return
        }
        
        if animated {
            self.isAnimating = true  // 标记为动画中
            
            self.collectionView.performBatchUpdates({
                // 处理 section 插入
                if !changes.sectionInsertions.isEmpty {
                    self.collectionView.insertSections(changes.sectionInsertions)
                }
                
                // 处理 section 删除
                if !changes.sectionDeletions.isEmpty {
                    self.collectionView.deleteSections(changes.sectionDeletions)
                }
                
                // 处理 section 更新
                if !changes.sectionUpdates.isEmpty {
                    self.collectionView.reloadSections(changes.sectionUpdates)
                }
                
                // 处理 item 删除
                if !changes.deletions.isEmpty {
                    self.collectionView.deleteItems(at: changes.deletions)
                }
                
                // 处理 item 插入
                if !changes.insertions.isEmpty {
                    self.collectionView.insertItems(at: changes.insertions)
                }
                
                // 处理 item 更新
                let validUpdates = changes.updates.filter { !changes.deletions.contains($0) }
                if !validUpdates.isEmpty {
                    self.collectionView.reloadItems(at: validUpdates)
                }
            }, completion: { _ in
                self.isAnimating = false  // 动画结束
            })
        } else {
            UIView.performWithoutAnimation {
                self.collectionView.reloadData()
            }
        }
    }

}
