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
    case backupListStatusView // 展示待备份的 list view
    case backupMainPhotoListView // 展示 phone 的 view
}

class LXPhoneMediaListView: LXMediaListBaseView {
    // 标记是 Phone list view 还是待备份的 list view
    private var pageSource: PhoneMediaListPageSource
    // 无相册权限的 View
    private lazy var accessRestrictedView: LXAlbumAccessRestrictView = {
        return LXAlbumAccessRestrictView()
    }()
    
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
        print("[LXPhoneMediaListView]--deinit")
        NotificationCenter.default.removeObserver(self)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadMedia() {
        requestAuthorizationAndLoadPhotos()
    }
    
    // Method to load media from the phone's photo library
    func loadPhoneMedias(animated: Bool = false) {
        if self.mediaItems.isEmpty {
            DispatchQueue.main.async {
                self.startLoading()
            }
        }
        
        // 获取用户选择的相册
        selectedAlbums = LXAlbumBackupSetManager.shared.getUserSelectedAlbumBackupAlbums() ?? []
        let systemAlbums = LXPhotosAccess.shared.loadAlbums()
        
        // 如果用户没有选择相册或者系统相册为空，停止加载并更新 UI
        guard !selectedAlbums.isEmpty, !systemAlbums.isEmpty else {
            DispatchQueue.main.async {
                self.stopLoading()
                self.updateCollectionView(animated: animated)
            }
            return
        }
        
        loadMediaItems(animated: animated)
    }
    
    // 重新刷新 ，适用于局部刷新的场景
    func reloadPhoneMedias(animated: Bool = false, completion: (([MediaItem]) -> Void)? = nil) {
        // 清空现有数据
        self.mediaItems.removeAll()
        let needToUpdateCache = LXPhotosAccess.shared.needToUpdateCache
        loadMediaItems(animated: false, newMediaItemsCallback: completion)
    }
    
    // 通用的加载逻辑
//    private func loadMediaItems(animated: Bool) {
//        // 当前选择的备份状态
//        var withBackupStatuses: [MediaItemBackupStatus] = []
//
//        if self.pageSource == .backupListStatusView {
//            withBackupStatuses = [.unknown, .pending, .waitingForBackup, .backupFailed]
//        }
//
//        LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbumsFilteredByBackupStatus(
//            albums: selectedAlbums,
//            withBackupStatuses: withBackupStatuses
//        ) { [weak self] mediaItems in
//            guard let self = self else { return }
//            self.mediaItems = mediaItems
//            print(message: "[fetchMediaItems] mediaItems.count: \(mediaItems.count)")
//            // 根据当前视图类型对数据进行分组或过滤
//            if self.currentViewType == .grouped {
//                self.mediaSections = LXPhotoBackupManager.shared.groupMediaByViewType(
//                    self.mediaItems,
//                    viewType: self.currentFilterType,
//                    mediaType: self.currentFilterMediaType
//                )
//            } else {
//                let filterType = LXPhotoBackupManager.shared.getAlbumBackupFileType()
//                self.mediaSections = LXPhotoBackupManager.shared.groupMediaByDay(
//                    self.mediaItems,
//                    mediaType: filterType.toFilterType()
//                )
//            }
//            DispatchQueue.main.async {
//                // 移除多选模式
//                self.isInSelectMode = false
//                self.updateCollectionView(animated: animated)
//            }
//        }
//    }
    
    // 通用的加载逻辑
    private func loadMediaItems(animated: Bool, newMediaItemsCallback: (([MediaItem]) -> Void)? = nil) {
        // 当前选择的备份状态
        var withBackupStatuses: [MediaItemBackupStatus] = []
        
        if self.pageSource == .backupListStatusView {
            withBackupStatuses = [.unknown, .pending, .waitingForBackup, .backupFailed]
        }
        
        LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbumsFilteredByBackupStatus(
            albums: selectedAlbums,
            withBackupStatuses: withBackupStatuses
        ) { [weak self] mediaItems,newItems in
            guard let self = self else { return }
            self.mediaItems = mediaItems
            print(message: "[fetchMediaItems] mediaItems.count: \(mediaItems.count)")
            
            if self.currentViewType == .grouped {
                self.mediaSections = LXPhotoBackupManager.shared.groupMediaByViewType(
                    self.mediaItems,
                    viewType: self.currentFilterType,
                    mediaType: self.currentFilterMediaType
                )
            } else {
                let filterType = LXAlbumBackupSetManager.shared.getAlbumBackupFileType()
                self.mediaSections = LXPhotoBackupManager.shared.groupMediaByDay(
                    self.mediaItems,
                    mediaType: filterType.toFilterType()
                )
            }
            DispatchQueue.main.async {
                self.isInSelectMode = false
                self.updateCollectionView(animated: animated)
                // 如果有新增就返回
                newMediaItemsCallback?(newItems)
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
             // Set mediaItems to unbacked assets only
             self.mediaItems = unbackedAssets
             // Group media items by view type if necessary
             self.mediaSections = [MediaSection(title: "Normal",displayTitle: "", items: self.mediaItems)]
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
    
    // 更新 Cell
    override func configureCell(_ cell: LXMediaCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        super.configureCell(cell, with: mediaItem, at: indexPath)
        let targetSize = changeSize()
        let isYearView = (currentFilterType == .filter_view_year)
        
        
        // 2. 先使用同步方法获取当前状态，避免延迟
        let currentItemBackupStatus = mediaItem.getBackupStatusSync()
      
//        let currentItemBackupStatus = mediaItem.backupStatus // 当前选中的 item 对应的照片的备份状态
        let isBackupedSSDAccessible = LXPhotoBackupManager.shared.isBackupedSSDAccessible()
        // cell 展示备份状态 Button 的条件：当前 item 未被备份过 && 非多选模式 && 非年度筛选模式 && 磁盘正常连接
        let showBackupStatusBtn = (((currentItemBackupStatus == MediaItemBackupStatus.unknown) ||
                                   (currentItemBackupStatus == MediaItemBackupStatus.waitingForBackup) ||
                                   (currentItemBackupStatus == MediaItemBackupStatus.pending)) &&
                                    !isInSelectMode &&
                                    !isYearView &&
                                   isBackupedSSDAccessible)
        let currentBackupStatus = LXPhotoBackupManager.shared.currentBackupStatus // 当前整个相册备份状态
        // cell 展示正在备份的动画的条件：为待备份的列表 view && 首个 cell && cell 展示备份状态 Button && 当前有备份任务正在进行
//        let showBackupAnimation = (self.pageSource == .backupListStatusView &&
//                                   (indexPath.section == 0 && indexPath.item == 0) &&
//                                   showBackupStatusBtn &&
//                                   [.backuping].contains(currentBackupStatus))
        var showBackupAnimation : Bool = false
        
        if self.pageSource == .backupListStatusView{
            if  (indexPath.section == 0 && indexPath.item == 0) &&
                    showBackupStatusBtn &&
                    [.backuping].contains(currentBackupStatus){
                showBackupAnimation = true
            }
        }
        else
        {
            if  showBackupStatusBtn 
                    && [.backuping].contains(currentBackupStatus)
                    && [.waitingForBackup].contains(currentItemBackupStatus)
            {
                showBackupAnimation = true
            }
        }
        
        
        cell.configureMedia(mediaItem: mediaItem,
                            targetSize: targetSize,
                            desUrl: ssdUrl,
                            isYearView: isYearView,
                            showBackupStatusBtn: showBackupStatusBtn,
                            showBackupAnimation: showBackupAnimation
        )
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
    
    // 获取选中的 MediaItem 列表
    private func getSelectedMediaItems() -> [MediaItem] {
        // 遍历所有的 mediaSections 并筛选出被选中的 mediaItems
        return mediaSections.flatMap { $0.items.filter { $0.isSelected } }
    }
    
    // MARK:-- Actions for the bottom bar : Override 父类方法
    override func handleDeleteAction() {
        let mediaItemsToDelete = self.getSelectedMediaItems()
        guard !mediaItemsToDelete.isEmpty else {
            print("No items selected to delete")
            return
        }
        
        // Request authorization to delete assets
        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
            guard let self = self else { return }
            
            if granted {
                LXPhotosAccess.shared.deletePhotos(mediaItems: mediaItemsToDelete) { success, error in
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
                        // TODO:Comic 这里需要重新刷新列表，缓存cache已经列新
                        self.loadMediaItems(animated: false)
                        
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
        let selectedMediaItems = self.getToBackupItems()
        guard !selectedMediaItems.isEmpty else {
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
        
        let diskPath = self.ssdUrl
        LXPhotoBackupManager.shared.backupPhotosToSSD_V2(
            selectedMediaItems,
            diskPath: diskPath,
            progressHandler: {[weak self]  assetId, progress, completedPhotos, remainingAssets, speed, remainingTime in
                guard let self = self else { return }
                
                // Calculate the total number of items
                let totalItems = completedPhotos + remainingAssets
                print("Backing up asset \(assetId) - Progress: \(progress * 100)%")
                print("Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(speed) bytes/sec, remainingTime: \(remainingTime)")
            },
            completion: {[weak self] success, error in
                guard let self = self else { return }
                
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
                        bottomOffset: 152
                    )
                }
            }, 
            sizeCompletion: { totalSize in
                // Handle the total size of the unbacked items
                print("[handleBackupAction]--Total size of unbacked items: \(totalSize) bytes")
//                DispatchQueue.main.async {
//                    self.pendingProgressManager?.updateTotalSize(totalSize)
//                    self.statusView.updateTotalSize(totalSize)
//                    self.backListVC?.statusView?.updateTotalSize(totalSize)
//                }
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
            }
        }
        
        UIView.transition(with: self.collectionView,
                          duration: 0.3,  // The duration of the animation
                          options: .transitionCrossDissolve,  // Type of transition animation
                          animations: { [weak self] in
            self?.collectionView.reloadData()  // This is where the reload happens with animation
        }) { [weak self] finished in
            self?.isAnimating = false
        }
    }
}
