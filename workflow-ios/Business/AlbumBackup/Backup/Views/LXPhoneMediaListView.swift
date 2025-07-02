//
//  LXPhoneMediaListView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/19.
//

import UIKit
import Photos

// 页面来源的枚举类型
enum PhoneMediaListPageSource {
    case backupListStatusView // 展示待备份的 list view
    case backupMainPhotoListView // 展示 phone 的 view
}

class LXPhoneMediaListView: LXMediaListBaseView {
    var backupSelectedMultipleItemsClosure: (([MediaItem]) -> Void)?
    // 标记是 Phone list view 还是待备份的 list view
    private var pageSource: PhoneMediaListPageSource
    // 定时器间隔
    private let loadMoreInterval: TimeInterval = 0.5 // 每隔2秒调用一次
    // 无相册权限的 View
    private lazy var accessRestrictedView: LXAlbumAccessRestrictView = {
        return LXAlbumAccessRestrictView()
    }()
    
    // 全局变量，初次访问时初始化
    private var isBackupedSSDAccessible: Bool = {
        return LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false
    }()
    
    init(frame: CGRect, viewType: MediaViewType, ssdUrl: URL, pageSource: PhoneMediaListPageSource) {
        self.pageSource = pageSource
        // Pass listType to the parent class
        super.init(frame: frame, viewType: viewType, listType: .phone, ssdUrl: ssdUrl)
        if pageSource == .backupListStatusView {
            // 待备份列表不能进行多选
            collectionView.removeGestureRecognizer(longPressRecognizer)
            self.filterView.isHidden = true
            self.startLoading()
        }
        self.configureLayout(for: self.currentViewType)
        
        NotificationCenter.default.addObserver(self, selector: #selector(refreshDataFromSSDMedia), name: .LXSSDMediaUpdated, object: nil)
        
        // Add observer for UIApplication.didBecomeActiveNotification to detect when app comes to foreground
        NotificationCenter.default.addObserver(self, selector: #selector(checkSystemAlbumAccess), name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleCurrentBackupStatusChanged(_:)), name: .currentBackupStatusChanged, object: nil)
        checkSystemAlbumAccess()
    }
    
    @objc private func refreshDataFromSSDMedia() {
        // Refresh the phone media list view when SSD media is updated
        self.loadPhoneMedias(animated: false)
    }
    
    // 备份状态变化
    @objc private func handleCurrentBackupStatusChanged(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let newStatus = userInfo["newStatus"] as? BackupStatus else {
            return
        }
        // 根据不同状态处理逻辑
        switch newStatus {
        case .backuping:
            refreshListViewAfterBackupStatusChanged()
        default:
            print("[handleCurrentBackupStatusChanged] Status is now idle. Perform cleanup.")
        }
    }
    
    deinit {
        print("[LXPhoneMediaListView]--deinit")
        NotificationCenter.default.removeObserver(self)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func loadMedia() {
        checkSystemAlbumAccess()
    }
    
    // Method to load media from the phone's photo library
    private func loadPhoneMedias(animated: Bool = false) {
        print(message:"[Bug-Test]--[loadPhoneMedias] loadPhoneMedias is being called")
        if self.mediaItems.isEmpty {
            DispatchQueue.main.async {
                self.startLoading()
            }
        }
        
        // 获取用户选择的相册
        selectedAlbums = LXAlbumBackupSetManager.shared.getUserSelectedAlbumBackupAlbums() ?? []
        let systemAlbums = LXPhotosAccess.shared?.loadAlbums() ?? []
        
        // 如果用户没有选择相册或者系统相册为空，停止加载并更新 UI
        guard !selectedAlbums.isEmpty, !systemAlbums.isEmpty else {
            DispatchQueue.main.async {
                self.updateCollectionView(animated: animated)
            }
            return
        }
        
        loadMediaItems(animated: animated)
    }
    
    // 重新刷新 ，适用于局部刷新的场景
    func reloadPhoneMedias(animated: Bool = false, completion: (([MediaItem]) -> Void)? = nil) {
        if self.pageSource == .backupMainPhotoListView {
            print(message:"[Bug-Test]--[reloadPhoneMedias] reloadPhoneMedias is being called")
            // 清空现有数据
            self.mediaItems.removeAll()
            refreshFilterViewStatus()
            let needToUpdateCache = LXPhotosAccess.shared?.needToUpdateCache
            
            // 重新启动loading动画
            if self.mediaItems.isEmpty {
                DispatchQueue.main.async {
                    self.startLoading()
                }
            }
            
            loadMediaItems(animated: false, newMediaItemsCallback: completion)
        }
    }
        
    // 通用的加载逻辑
    private func loadMediaItems(animated: Bool, newMediaItemsCallback: (([MediaItem]) -> Void)? = nil) {
        // 当前选择的备份状态
        var withBackupStatuses: [MediaItemBackupStatus] = []
        
        if self.pageSource == .backupListStatusView {
            withBackupStatuses = [.unknown, .pending, .waitingForBackup, .backupFailed]
        }
        
        LXPhotosAccess.shared?.fetchAlbumsWithSelectedAlbumsFilteredByBackupStatus(
            albums: selectedAlbums,
            withBackupStatuses: withBackupStatuses
        ) { [weak self] mediaItems,newItems in
            guard let self = self else { return }
            self.mediaItems = mediaItems
            refreshFilterViewStatus()
            print(message: "[fetchMediaItems] mediaItems.count: \(mediaItems.count)")
            
            if self.currentViewType == .grouped {
                self.mediaSections = LXPhotoBackupManager.shared?.groupMediaByViewType(
                    self.mediaItems,
                    viewType: self.currentFilterType,
                    mediaType: self.currentFilterMediaType
                ) ?? []
            } else {
                let filterType = LXAlbumBackupSetManager.shared.getAlbumBackupFileType()
                self.mediaSections = LXPhotoBackupManager.shared?.groupMediaByDay(
                    self.mediaItems,
                    mediaType: filterType.toFilterType()
                ) ?? []
            }
            DispatchQueue.main.async {
                self.isInSelectMode = false
                self.updateCollectionView(animated: animated)
                // 如果有新增就返回
                newMediaItemsCallback?(newItems)
            }
        }
    }
    
    // 如果没有照片和视频就隐藏筛选的 view
    private func refreshFilterViewStatus () {
        runOnMainThread { [self] in
            self.filterView.isHidden = !(self.mediaItems.count > 0) || (self.pageSource == .backupListStatusView)
        }
    }
    
    // 备份列表详情页中
    func loadUnbackedupAssets(animated: Bool = false) {
        DispatchQueue.main.async {
            if self.mediaItems.isEmpty {
                if !self.isBackupedSSDAccessible {
                    self.stopLoading()
                } else {
                    self.startLoading()
                }
            }
        }
        
        // Fetch unbacked assets from LXPhotoBackupManager
        LXPhotoBackupManager.shared?.getUnbackedAssets { [weak self] unbackedAssets in
            guard let self = self else { return }
            
            let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
            // Set mediaItems to unbacked assets only
            self.mediaItems = unbackedAssets
            refreshFilterViewStatus()
            // Group media items by view type if necessary
            if self.mediaItems.isEmpty {
                self.mediaSections = []
            } else {
                self.mediaSections = [MediaSection(title: "Normal", displayTitle: "", items: self.mediaItems)]
            }
            print(message: "[getUnbackedAssets] unbackedAssets.count: \(unbackedAssets.count) currentStatus:\(currentStatus) mediaItems:\(self.mediaItems.count) mediaSections:\(self.mediaSections.count)")
            DispatchQueue.main.async {
                self.updateCollectionView(animated: animated)
                let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
                if currentStatus == .backupDone {
                    self.emptyView?.isHidden = !(self.mediaSections.count == 0)
                }
            }
        }
    }
    
    
    @objc private func checkSystemAlbumAccess() {
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            DispatchQueue.main.async {
                if status == .authorized {
                    // 允许完全访问
                    self.cleanupRestrictedAccessView()
                    self.collectionView.isHidden = false
                    self.loadPhoneMedias(animated: false)
                } else {
                    // 受限访问或无权限
                    print("No permission to access the photo library")
                    self.collectionView.isHidden = true
                    self.addRestrictedAccessView()
                }
            }
        }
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
        
        if self.pageSource == .backupListStatusView{
            let currentBackupStatus = LXPhotoBackupManager.shared?.currentBackupStatus // 当前整个相册备份状态
            var showBackupAnimation : Bool = false
            if  (indexPath.section == 0 && indexPath.item == 0) &&
                    [.backuping].contains(currentBackupStatus){
                showBackupAnimation = true
            }
            cell.configureMedia(mediaItem: mediaItem,
                                targetSize: targetSize,
                                desUrl: ssdUrl,
                                isYearView: isYearView
            )
            cell.updateBackupStatusBtn(isYearView: isYearView, showBackupStatusBtn: true, showBackupAnimation: showBackupAnimation)
        } else {
            cell.configureMedia(mediaItem: mediaItem,
                                targetSize: targetSize,
                                desUrl: ssdUrl,
                                isYearView: isYearView
            )
            
            // 备份变量的初始化，排除 `.backupCompleted`
//            let isBackupedSSDAccessible = LXPhotoBackupManager.shared?.isBackupedSSDAccessible()
            var canBackup = mediaItem.backupStatus != .backupCompleted
            if !isBackupedSSDAccessible {
                canBackup = true
            }
//            else if LXExternalSSDMediaAccess.shared.isAssetBackedup(asset: mediaItem.asset!, in: self.ssdUrl) {
//                // 如果已经备份到磁盘，则不备份
//                canBackup = false
//            }

            // cell 展示备份状态 Button 的条件：(当前 item 未被备份过 || 磁盘非正常连接) && 非年度筛选模式
            let showBackupStatusBtn = (canBackup && !isYearView)
            // cell 展示正在备份的动画的条件：为待备份的列表 view && 首个 cell && cell 展示备份状态 Button && 当前有备份任务正在进行
            let showBackupAnimation : Bool = false
            
            cell.updateBackupStatusBtn(isYearView: isYearView, showBackupStatusBtn: showBackupStatusBtn, showBackupAnimation: showBackupAnimation)
        }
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
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            if status == .authorized {
                // 允许完全访问
                LXPhotosAccess.shared?.deletePhotos(mediaItems: mediaItemsToDelete) { success, error in
//                    LXCustomToast.shared.show(
//                        message: "deleting".lx_localized(),
//                        icon: nil,
//                        isLoading: true,
//                        duration: 30.0,
//                        interaction: false,
//                        bottomOffset: 152
//                    )
                    self.isProcessing = false // Reset the processing flag after completion
                    if success {
                        print("Successfully deleted selected items.")
                        self.clearSelectedItems()
                        LXCustomToast.shared.show(
                            message: "deleted".lx_localized(),
                            icon: UIImage(named: "preview_operation_done"),
                            isLoading: false,
                            duration: 3.0,
                            interaction: true,
                            bottomOffset: 152
                        )
                        self.removeBottomBar()
                        // TODO:Comic 这里需要重新刷新列表，缓存cache已经列新
                        self.loadMediaItems(animated: false)
                        
                    } else if let error = error {
                        print("Error deleting photos: \(error.localizedDescription)")
                        var msg = "Failed".lx_localized()
                        let nsError = error as NSError?
                        if nsError?.code == 3072 {
                            msg = "cancel".lx_localized()
                        }
                        self.showSucceedToast(message: msg)
                    }
                }
            } else {
                // 受限访问或无权限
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
        if LXExternalSSDMediaAccess.shared.isExternalDriveReadOnly() {
            LXExternalSSDMediaAccess.shared.showExternalDriveReadOnlyError()
            return
        }
        
        let isBackupedSSDAccessible = LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false
        // 连接异常
        if !isBackupedSSDAccessible {
            // 提前弹框
            LXAlertView.showLXAlertView(topImageName: "connection_error",
                                        title: "app_album_connection_error_title".lx_localized(),
                                        description: "app_album_connection_error_dialog_tip".lx_localized(),
                                        attributedDescription: nil,
                                        allowBtnTitle: "ok".lx_localized(),
                                        cancleBtnTitle: "",
                                        allowCallback: nil,
                                        cancleCallBack: nil)
            return
        }
        
        let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
        if [.backuping, .checking].contains(currentStatus) {
            // 备份中、扫描中时不能点击
            return
        }
        
        let selectedMediaItems = self.getToBackupItems()
        guard !selectedMediaItems.isEmpty else {
            print("Only one item can be backed up at a time.")
            self.isProcessing = false
            return
        }
        
        if let selectAlbums = backupSelectedMultipleItemsClosure {
            selectAlbums(selectedMediaItems)
        }
    }
    
    // 更新 CollectionView，并处理动画逻辑
    override func updateCollectionView(animated: Bool) {
        guard !self.isAnimating else {
            print("Animation in progress, skipping updates.")
            return // Prevent overlapping animations
        }
        UIView.transition(with: self.collectionView,
                          duration: 0.3,  // The duration of the animation
                          options: .transitionCrossDissolve,  // Type of transition animation
                          animations: { [weak self] in
            self?.collectionView.reloadData()  // This is where the reload happens with animation
        }) { [weak self] finished in
            self?.isAnimating = false
        }
        
        // 关闭loading动画,不再判断
        DispatchQueue.main.async {
            self.stopLoading()
        }
    }
    
    // 更新外接盘的连接状态
    func updateBackupedSSDAccessible() {
        isBackupedSSDAccessible = LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false
    }
}
