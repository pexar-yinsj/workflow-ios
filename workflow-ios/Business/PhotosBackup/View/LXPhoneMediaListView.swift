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

    init(frame: CGRect, viewType: MediaViewType, ssdUrl: URL, pageSource: PhoneMediaListPageSource) {
        self.pageSource = pageSource
        // Pass listType to the parent class
        super.init(frame: frame, viewType: viewType, listType: .phone, ssdUrl: ssdUrl)
        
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
    private func loadPhoneMedias(animated: Bool = false) {
        // 获取用户选择的相册
        selectedAlbums = LXPhonePhotoBackupManager.shared.retriveUserSelectedPhotosBackupAlbums() ?? []
        
        var withBackupStatuses: [MediaItemBackupStatus] = []
        
        if self.pageSource == .backupListStatusView{
            withBackupStatuses  = [.unknown,.pending, .waitingForBackup, .backupFailed]
        }
        
        // Logic to load media from the phone
        LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbumsFilteredByBackupStatus(albums: selectedAlbums, withBackupStatuses: withBackupStatuses) { [weak self] mediaItems in
            guard let self = self else { return }
            self.mediaItems = mediaItems
            
            print(message: "[fetchMediaItems] mediaItems.count:\(mediaItems.count)")
                        
            // Filter and group the media items by view type if necessary
            if self.currentViewType == .grouped {
                self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(self.mediaItems, viewType: self.currentFilterType)
            } else {
                self.mediaSections = [MediaSection(title: "Normal", items: self.mediaItems)]
                
                print(message: "[mediaSections] mediaSections.count:\(mediaSections.count)")
            }
            
            // Update the collection view on the main thread
            DispatchQueue.main.async {
                self.updateCollectionView(animated: false)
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
            LXPhonePhotoBackupManager.shared.backupPhotosToSSD_V2([mediaItemToBackup], diskPath: diskPath, progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed in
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
}
