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
    
    // Access Restricted View
    private lazy var accessRestrictedView: LXAccessRestrictedView = {
        return LXAccessRestrictedView()
    }()
    
    // 动画状态回调，用于通知 `BackupListViewController`
    var onAnimationStateChanged: ((Bool) -> Void)?
    
    init(frame: CGRect, viewType: MediaViewType, ssdUrl: URL, pageSource: PhoneMediaListPageSource) {
        self.pageSource = pageSource
        // Pass listType to the parent class
        super.init(frame: frame, viewType: viewType, listType: .phone, ssdUrl: ssdUrl)
        self.configureLayout(for: self.currentViewType)
        
        NotificationCenter.default.addObserver(self, selector: #selector(refreshDataFromSSDMedia), name: .LXSSDMediaUpdated, object: nil)
        
        // Add observer for UIApplication.didBecomeActiveNotification to detect when app comes to foreground
        NotificationCenter.default.addObserver(self, selector: #selector(checkAuthorizationStatus), name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    
    @objc private func refreshDataFromSSDMedia() {
        // Refresh the phone media list view when SSD media is updated
        self.loadPhoneMedias(animated: false)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: .LXSSDMediaUpdated, object: nil)
        NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadMedia() {
        requestAuthorizationAndLoadPhotos()
    }
    
    // Method to load media from the phone's photo library
    func loadPhoneMedias(animated: Bool = false) {
        // TODO:Comic
        if self.mediaItems.count == 0 {
            DispatchQueue.main.async {
                // Place UI-related code here
                self.startLoading() // example call
            }
        }
        
        // 获取用户选择的相册
        selectedAlbums = LXPhotoBackupManager.shared.retriveUserSelectedPhotosBackupAlbums() ?? []
        let systemAlbums = LXPhotosAccess.shared.loadAlbums()
        if selectedAlbums.isEmpty || systemAlbums.isEmpty {
            // 如果用户没有选择相册或者系统相册设置有限制的权限，导致取得的systemAlbums为空，也要处理成空白页
            DispatchQueue.main.async {
                self.stopLoading()
                self.updateCollectionView(animated: animated)
            }
            // 如果用户没有选择备份相册，则展示为空，不然会一直loading
            return
        }
        
        
        var withBackupStatuses: [MediaItemBackupStatus] = []
        
        if self.pageSource == .backupListStatusView{
            withBackupStatuses  = [.unknown, .pending, .waitingForBackup, .backupFailed]
        }
        
        // Logic to load media from the phone
        LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbumsFilteredByBackupStatus(albums: selectedAlbums, withBackupStatuses: withBackupStatuses) { [weak self] mediaItems in
            guard let self = self else { return }
        
            self.mediaItems = mediaItems   // 更新为新数据
            
            print(message: "[fetchMediaItems] mediaItems.count:\(mediaItems.count)")
            
            // Filter and group the media items by view type if necessary
            if self.currentViewType == .grouped {
                self.mediaSections = LXPhotoBackupManager.shared.groupMediaByViewType(self.mediaItems, viewType: self.currentFilterType, mediaType: self.currentFilterMediaType)
            } else {
                let filterType = LXPhotoBackupManager.shared.getAlbumBackupFileType()
                self.mediaSections = LXPhotoBackupManager.shared.groupMediaByDay(self.mediaItems, mediaType: filterType.toFilterType())
                
//                self.mediaSections = [MediaSection(title: "Normal",displayTitle: "Grouped by day", items: self.mediaItems)]
            }
            
            DispatchQueue.main.async {
                self.updateCollectionView(animated: animated)
            }
        }
    }
    
    // 备份列表详情页中
    func loadUnbackedupAssets(animated: Bool = false) {
         // Start loading UI, if applicable
        if self.mediaItems.count == 0 {
            DispatchQueue.main.async {
                self.startLoading()
            }
        }
         
         // Fetch unbacked assets from LXPhotoBackupManager
         LXPhotoBackupManager.shared.getUnbackedAssets { [weak self] unbackedAssets in
             guard let self = self else { return }
             // Stop loading UI and update collection view
             // TODO:Comic 数据源的更新放到主线程，保持同步，待验证线程问题
             // Set mediaItems to unbacked assets only
             self.mediaItems = unbackedAssets
             // Group media items by view type if necessary
             self.mediaSections = [MediaSection(title: "Normal",displayTitle: "Grouped by day", items: self.mediaItems)]
            
             DispatchQueue.main.async {
                 self.stopLoading()
                 self.updateCollectionView(animated: animated)
             }
         }
     }
    

    private func handlePhotoLibraryAccess() {
        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
            guard let self = self else { return }
            
            // Ensure UI updates are performed on the main thread
            DispatchQueue.main.async {
                if granted {
                    // Remove restricted access view and reload the media
                    self.cleanupRestrictedAccessView()
                    self.loadPhoneMedias(animated: false)
                } else {
                    // Show restricted access view if permission is denied
                    print("No permission to access the photo library")
                    self.addRestrictedAccessView()
                }
            }
        }
    }
    
    // Call this method in place of both checkAuthorizationStatus and requestAuthorizationAndLoadPhotos
    @objc private func checkAuthorizationStatus() {
        handlePhotoLibraryAccess()
    }

    private func requestAuthorizationAndLoadPhotos() {
        handlePhotoLibraryAccess()
    }
    
    private func addRestrictedAccessView() {
        self.addSubview(accessRestrictedView)
        accessRestrictedView.snp.makeConstraints { make in
            make.top.bottom.equalToSuperview()
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
    }
    
    // Cleanup method to remove the restricted access view when access is granted
    private func cleanupRestrictedAccessView() {
        accessRestrictedView.cleanup()  // Call the cleanup method
        accessRestrictedView.removeFromSuperview()  // Remove from parent view
    }
    
    // Configures the cell with the correct media item
    override func configureCell(_ cell: LXPhotoCollectionViewCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        // First call the parent class's implementation
        super.configureCell(cell, with: mediaItem, at: indexPath)
        
        let targetSize = changeSize() // Calculate the appropriate size
        // Determine if the current filter type is `filter_view_year`
        let isYearView = (currentFilterType == .filter_view_year)
        cell.configureMedia(mediaItem: mediaItem, targetSize: targetSize, desUrl: ssdUrl,isYearView: isYearView)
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
                    LXCustomToast.shared.show(
                        message: "deleting".lx_localized(),
                        icon: nil,
                        isLoading: true,
                        duration: 30.0,
                        interaction: false,
                        bottomOffset: 152
                    )
                    self.isProcessing = false // Reset the processing flag after completion
                    if success {
                        print("Successfully deleted selected items.")
                        self.clearSelectedItems()
                        LXCustomToast.shared.show(
                            message: "deleted".lx_localized(),
                            icon: UIImage(named: "preview_operation_done"),
                            isLoading: false,
                            duration: 3.0,
                            interaction: false,
                            bottomOffset: 152
                        )
                        self.removeBottomBar()
                        
                    } else if let error = error {
                        print("Error deleting photos: \(error.localizedDescription)")
                        LXCustomToast.shared.show(
                            message: "Error deleting photos: \(error.localizedDescription)",
                            icon: nil,
                            isLoading: false,
                            duration: 1.0,
                            interaction: false,
                            bottomOffset: 152
                        )
                    }
                }
            } else {
                self.isProcessing = false
                print("No permission to delete from the photo library.")
                LXCustomToast.shared.show(
                    message: "No permission to delete from the photo library",
                    icon: nil,
                    isLoading: false,
                    duration: 1.0,
                    interaction: false,
                    bottomOffset: 152
                )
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
        
        LXCustomToast.shared.show(
            message: "backing_up".lx_localized(),
            icon: nil,
            isLoading: true,
            duration: 30.0,
            interaction: false,
            bottomOffset: 152
        )
        
        let mediaItemToBackup = selectedMediaItems.first!
        let diskPath = self.ssdUrl
        LXPhotoBackupManager.shared.backupPhotosToSSD_V2(
            [mediaItemToBackup],
            diskPath: diskPath,
            progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed, remainingTime in
                // Calculate the total number of items
                let totalItems = completedPhotos + remainingAssets
                print("Backing up asset \(assetId) - Progress: \(progress * 100)%")
                print("Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(speed) bytes/sec, remainingTime: \(remainingTime)")
            },
            completion: { success, error in
                // Reset the processing flag after backup completion
                self.isProcessing = false
                if success {
                    print("Backup completed successfully!")
                    LXCustomToast.shared.show(
                        message: "backed_up".lx_localized(),
                        icon: UIImage(named: "preview_operation_done"),
                        isLoading: false,
                        duration: 3.0,
                        interaction: false,
                        bottomOffset: 152
                    )
                    self.clearSelectedItems() // Clear selected items after backup
                    NotificationCenter.default.post(name: .LXSSDMediaUpdated, object: nil)
                    self.removeBottomBar()
                } else {
                    // Handle backup failure
                    print("Backup failed: \(error?.localizedDescription ?? "Unknown error")")
                    LXCustomToast.shared.show(
                        message: "Backup failed",
                        icon: nil,
                        isLoading: false,
                        duration: 1.0,
                        interaction: false,
                        bottomOffset: 152                    )
                }
            }
        )
    }
    
    // 更新 CollectionView，并处理动画逻辑
    override func updateCollectionView(animated: Bool) {
        guard !self.isAnimating else {
            print("Animation in progress, skipping updates.")
            return // Prevent overlapping animations
        }
        
        if self.mediaItems.count > 0{
            DispatchQueue.main.async {
                self.stopLoading()
                // Continue with other UI code if needed
            }
        }
        
        UIView.transition(with: self.collectionView,
                          duration: 0.3,  // The duration of the animation
                          options: .transitionCrossDissolve,  // Type of transition animation
                          animations: {
            self.collectionView.reloadData()  // This is where the reload happens with animation
        }) { finished in
            self.isAnimating = false
        }
    }
}
