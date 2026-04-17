//
//  LXAlbumBackupContainerView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/2.
//

import UIKit
import SnapKit

class LXAlbumBackupContainerView: LXBaseView {
    // Closure to be called for presenting view controllers
    var presentControllerClosure: ((UIViewController) -> Void)?
    
    // Closure to notify tab switching
    var onTabSwitched: ((Bool) -> Void)? // New Closure for tab switching
    var restoreMediaItemsClosure: ((_ mediaItems: [MediaItem]) -> Void)?
    
    // Views for Phone and Backup Drive Media
    var mediaListView: LXPhoneMediaListView?
    var ssdMediaListView: LXSSDMediaListView?
    
    private var mediaListRefreshTimer: Timer?
    
    // Custom Tab Bar
    private let customTabBar = LXSourcceSwitchTabBar()
    
    var albums: [Album] = []
    
    private var isTabSwitching = false // Add a flag to check if a switch is already in progress
    
    private var _desUrl: URL?
    // Custom getter and setter for desUrl
    var desUrl: URL? {
        get {
            return _desUrl
        }
        set(newUrl) {
            _desUrl = newUrl
            if let validUrl = newUrl {
                // Perform additional logic here when desUrl is set
                print("New URL set: \(validUrl)")
                ssdMediaListView?.ssdUrl = validUrl
                mediaListView?.ssdUrl = validUrl
                // TODO:Comic
//                refreshDiskData() // Load new media data when the URL changes
            } else {
                print("URL is nil, clearing data")
                // TODO:Comic
//                clearDiskData() // Optional: clear media data when URL is nil
            }
        }
    }
    
    var currentViewType: FilterRuleType = .filter_view_day
    var isDriveSelected = true  // Boolean to keep track of whether Drive or Phone is selected
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        registerForMediaUpdates()
        setupMediaListViews()
        setupScrollViewAndMediaListView()
        setupTabBar()
        setupGestureRecognizers()
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            if status == .authorized {
                // 允许完全访问时选中外接盘
                DispatchQueue.main.async {
                    self.switchToBackupDrive()
                }
            } else {
                // 受限访问或无权限时选中手机
                DispatchQueue.main.async {
                    self.switchToPhone()
                    self.isDriveSelected = false
                    self.customTabBar.selectTab(isBackupDriveSelected: false)
                }
            }
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        registerForMediaUpdates()
        setupMediaListViews()
        setupScrollViewAndMediaListView()
        setupTabBar()
        setupGestureRecognizers()
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            if status == .authorized {
                // 允许完全访问时选中外接盘
                DispatchQueue.main.async {
                    self.switchToBackupDrive()
                }
            } else {
                // 受限访问或无权限时选中手机
                DispatchQueue.main.async {
                    self.switchToPhone()
                    self.isDriveSelected = false
                    self.customTabBar.selectTab(isBackupDriveSelected: false)
                }
            }
        }
    }
    
    deinit {
        stopMediaListRefreshTimer()
        mediaListView = nil
        ssdMediaListView = nil
        unregisterForMediaUpdates()
    }
    
    private func setupGestureRecognizers() {
        // Left swipe gesture for switching to Phone view
        let swipeLeft = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipeGesture(_:)))
        swipeLeft.direction = .left
        addGestureRecognizer(swipeLeft)
        
        // Right swipe gesture for switching to Backup Drive view
        let swipeRight = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipeGesture(_:)))
        swipeRight.direction = .right
        addGestureRecognizer(swipeRight)
    }
    
    private func setupTabBar() {
        addSubview(customTabBar)
        customTabBar.onTabSelected = { [weak self] isBackupDriveSelected in
            guard let self = self else { return }
            
            // Prevent switching while a tab switch is in progress
            if self.isTabSwitching { return }
            
            if isBackupDriveSelected {
                self.switchToBackupDrive()
            } else {
                self.switchToPhone()
            }
            self.onTabSwitched?(isBackupDriveSelected)  // Notify the view controller about tab switch
        }
        
        customTabBar.snp.makeConstraints { make in
            make.left.equalTo(self.snp.left).offset(16)
            make.right.equalTo(self.snp.right).offset(-16)
            make.bottom.equalTo(self.snp.bottom).offset(-34)
            make.height.equalTo(60)
        }
    }

    private func setupMediaListViews() {
        // 外接盘的展示的 view
        ssdMediaListView = LXSSDMediaListView(frame: .zero, viewType: .grouped, ssdUrl: desUrl ?? URL(string: "-")!)
        if let ssdMediaListView = ssdMediaListView {
            addSubview(ssdMediaListView)
            ssdMediaListView.previewBottomBarStatusChangeClosure = { [weak self] isShow in
                guard let self = self else { return }
                // 底部备份/删除 的 previewBar 展示后隐藏切换的 tabBar
                self.customTabBar.isHidden = isShow
            }
            
            // 【Restore】透传
            ssdMediaListView.restoreMediaItemsClosure = { [weak self] items in
                guard let self = self else { return }
                self.restoreMediaItemsClosure?(items)
            }
            
            ssdMediaListView.snp.makeConstraints { make in
                make.top.equalTo(self.snp.top).offset(0)
                make.left.right.bottom.equalToSuperview()
            }
        }
        
        // 手机相册展示的 View
        mediaListView = LXPhoneMediaListView(frame: .zero, viewType: .grouped, ssdUrl: desUrl ?? URL(string: "-")!, pageSource: .backupMainPhotoListView)
        if let mediaListView = mediaListView {
            addSubview(mediaListView)
            mediaListView.previewBottomBarStatusChangeClosure = { [weak self] isShow in
                guard let self = self, !self.isDriveSelected else { return }
                // 底部备份/删除 的 previewBar 展示后隐藏切换的 tabBar
                self.customTabBar.isHidden = isShow
            }
            mediaListView.snp.makeConstraints { make in
                make.top.equalTo(self.snp.top).offset(0)
                make.left.right.bottom.equalToSuperview()
            }
        }
    }
        
    private func switchToBackupDrive() {
        guard let mediaListView = mediaListView, let ssdMediaListView = ssdMediaListView else { return }
        
        // Prevent switching while a tab switch is in progress
        if self.isTabSwitching { return }
        
        // Set flag to indicate a tab switch is in progress
        self.isTabSwitching = true
        
        // Make sure ssdMediaListView starts off-screen to the left
        ssdMediaListView.frame.origin.x = -self.bounds.width
        ssdMediaListView.isHidden = false
        mediaListView.isHidden = false // Ensure both views are visible during animation
        checkDriveConnectingStatus()
        UIView.animate(withDuration: 0.3, animations: {
            // Slide ssdMediaListView in from the left
            ssdMediaListView.frame.origin.x = 0
            // Slide mediaListView out to the right
            mediaListView.frame.origin.x = self.bounds.width
        }) { _ in
            // After the animation completes, hide mediaListView and reset its position
            mediaListView.isHidden = true
            mediaListView.frame.origin.x = 0
            self.isDriveSelected = true
            self.setupScrollViewAndMediaListView()
           
            // Reset flag after animation is complete
            self.isTabSwitching = false
        }
    }
    
    private func switchToPhone() {
        guard let mediaListView = mediaListView, let ssdMediaListView = ssdMediaListView else { return }
        
        // Prevent switching while a tab switch is in progress
        if self.isTabSwitching { return }
        
        // Set flag to indicate a tab switch is in progress
        self.isTabSwitching = true
        
        // Make sure mediaListView starts off-screen to the right
        mediaListView.frame.origin.x = self.bounds.width
        mediaListView.isHidden = false
        ssdMediaListView.isHidden = false // Ensure both views are visible during animation
        
        UIView.animate(withDuration: 0.3, animations: {
            // Slide mediaListView in from the right
            mediaListView.frame.origin.x = 0
            // Slide ssdMediaListView out to the left
            ssdMediaListView.frame.origin.x = -self.bounds.width
        }) { _ in
            // After the animation completes, hide ssdMediaListView and reset its position
            ssdMediaListView.isHidden = true
            ssdMediaListView.frame.origin.x = 0
            self.isDriveSelected = false
            self.setupScrollViewAndMediaListView()
            
            // Reset flag after animation is complete
            self.isTabSwitching = false
        }
    }
    
    // This method sets up the views for filtering and lists based on whether Backup Drive or Phone is selected
    private func setupScrollViewAndMediaListView() {
        if ssdMediaListView?.isHidden == false {
            ssdMediaListView?.filterView.filterActionClosure = {  [weak self] in
                guard let self = self else { return }
                self.showFilterActionSheet(for: self.ssdMediaListView)
            }
            // 点击了某张图片或视频的回调
            ssdMediaListView?.didSelectItemClosure = { [weak self] indexPath in
                guard let self = self, let mediaSections = self.ssdMediaListView?.mediaSections else {
                    print("Failed to retrieve media sections.")
                    return
                }
                
                
                // Create an instance of LXPhotoPreviewView with the selected media
                let photoPreviewView = LXPhotoPreviewView(
                    frame: UIScreen.main.bounds,
                    mediaSourceType: .externalSSD,
                    mediaSections: mediaSections,
                    initialIndex: indexPath,
                    desUrl: self.desUrl ?? URL(string: "-")!
                )

                // 【Restore】透传
                photoPreviewView.restoreMediaItemsClosure = { [weak self] items in
                    guard let self = self else { return }
                    self.restoreMediaItemsClosure?(items)
                }
                
                // Access the top-most view controller using getTopMostViewController
                if let topController = self.getTopMostViewController() {
                    ssdMediaListView?.isUserInteractionEnabled = false // 防抖
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [self] in // 延迟恢复
                        self.ssdMediaListView?.isUserInteractionEnabled = true
                    }
                    
                    topController.view.addSubview(photoPreviewView)
                    
                    // Set the initial small scale
                    photoPreviewView.transform = CGAffineTransform(scaleX: 0.1, y: 0.1)
                    photoPreviewView.alpha = 0
                    
                    // Animate to full size
                    UIView.animate(withDuration: 0.3, animations: {
                        photoPreviewView.transform = .identity
                        photoPreviewView.alpha = 1
                    })
                }
            }
            
            // TODO:Comic
            ssdMediaListView?.filterView.clearSelectionClosure = { [weak self] in
                guard let self = self else { return }
//                self.customTabBar.isHidden = false
            }
            
        } else if mediaListView?.isHidden == false {
            mediaListView?.filterView.filterActionClosure = { [weak self] in
                guard let self = self else { return }
                showFilterActionSheet(for: mediaListView)
            }            
            // 点击了某张图片或视频的回调
            mediaListView?.didSelectItemClosure = { [weak self] indexPath in
                guard let self = self, let mediaSections = self.mediaListView?.mediaSections else {
                    print("Failed to retrieve media sections.")
                    return
                }
                
                print(message: "[mediaListView?.didSelectItemClosure] -indexPath:\(indexPath)")
                // Create an instance of LXPhotoPreviewView with the selected media
                let photoPreviewView = LXPhotoPreviewView(
                    frame: UIScreen.main.bounds,
                    mediaSourceType: .systemAlbum,
                    mediaSections: mediaSections,
                    initialIndex: indexPath,
                    desUrl: self.desUrl ?? URL(string: "-")!
                )
                
                // Access the top-most view controller using getTopMostViewController
                if let topController = self.getTopMostViewController() {
                    mediaListView?.isUserInteractionEnabled = false // 防抖
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [self] in // 延迟恢复
                        self.mediaListView?.isUserInteractionEnabled = true
                    }
                    
                    topController.view.addSubview(photoPreviewView)
                    
                    // Set the initial small scale
                    photoPreviewView.transform = CGAffineTransform(scaleX: 0.1, y: 0.1)
                    photoPreviewView.alpha = 0
                    
                    // Animate to full size
                    UIView.animate(withDuration: 0.3, animations: {
                        photoPreviewView.transform = .identity
                        photoPreviewView.alpha = 1
                    })
                }
            }
            
            
            // TODO:Comic
            mediaListView?.filterView.clearSelectionClosure = { [weak self] in
//                guard let self = self else { return }
//                self.clearSelectionInView(mediaListView)
            }
        }
    }
    
    // Helper method to show the filter action sheet
    private func showFilterActionSheet(for listView: LXMediaListBaseView?) {
        let filterTypes: [FilterRuleType] = [.filter_type_all, .filter_type_photo, .filter_type_video]
        let views = ContentItem(sectionTitle: "group_type".lx_localized(), itemTitles: ["day".lx_localized(), "month".lx_localized(), "year".lx_localized()], itemTypes: [.filter_view_day, .filter_view_month, .filter_view_year])
        let types = ContentItem(sectionTitle: "type".lx_localized(), itemTitles: ["app_album_photos_and_videos".lx_localized(), "app_album_photos".lx_localized(), "app_album_videos".lx_localized()], itemTypes: filterTypes)
        
        // Pass current filter view and type to initialize the selected state
        let selectedView = listView?.currentFilterType ?? .filter_view_day
        let selectedType = listView?.currentFilterMediaType ?? .filter_type_all
        
        let filter = LXBackupActionSheetVC()
        filter.listType = isDriveSelected ? .drive : .phone
        filter.filterData = [views, types]
        filter.selectedFilterData = [selectedView,selectedType]
        filter.actionSheetType = .filterTypes
        
        filter.ruleSelectedClosure = { [weak self] selectedTypes in
            guard let self = self else { return }
            // Ensure safe conversion from Int to FilterRuleType
            if let viewType = FilterRuleType(rawValue: Int32(selectedTypes[0])),
               let mediaType = FilterRuleType(rawValue: Int32(selectedTypes[1])) {
                // Update the filter view's content text with the media type
                listView?.filterView.updateFilterContentText(with: mediaType.rawValue)
                
                // Change filter type with the selected view type and media type
                listView?.changeFilterType(to: viewType, mediaType: mediaType)
            } else {
                print("Invalid filter type selected")
            }
        }
        
        filter.modalPresentationStyle = .overFullScreen
        filter.view.alpha = 0.0
        presentControllerClosure?(filter) // Trigger the closure for presentation
    }
              
    // Toggle selection mode in both views
    private func toggleSelectionMode() {
        if ssdMediaListView?.isHidden == false {
            ssdMediaListView?.toggleSelectionMode() // Toggle selection for the backup drive (SSD)
            
            // Update the selected item count in the filter view for SSD
            ssdMediaListView?.filterView.selectedCount = ssdMediaListView?.mediaItems.filter { $0.isSelected }.count ?? 0
            
        } else if mediaListView?.isHidden == false {
            mediaListView?.toggleSelectionMode() // Toggle selection for the phone media
            
            // Update the selected item count in the filter view for Phone
            mediaListView?.filterView.selectedCount = mediaListView?.mediaItems.filter { $0.isSelected }.count ?? 0
        }
    }
    

    // MARK: - Data Refresh
    private func loadDiskData() {
        let backupDiskURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
        let isResourceAccessible = backupDiskURL?.startAccessingSecurityScopedResource() ?? false
        
        guard isResourceAccessible else {
            print("[loadDiskData] Failed to access the resource.")
            return
        }
        
        ssdMediaListView?.loadMedia()
    }
    
    private func loadPhoneData() {
        mediaListView?.loadMedia()
    }
    
    // TODO:Comic 待优化加载时机
    func loadAllData(){
        loadDiskData()
//        loadPhoneData()
    }
    
    // TODO:Comic 刷新Disk文件
    func refreshDiskData() {
        // 备份完，不需要再调用全量刷新了，
        // TODO:Comic 如果拔除磁盘，也需要刷新清空页面
         ssdMediaListView?.loadMedia()
    }
    
    func forcerRefreshPhoneData(completion: (([MediaItem]) -> Void)? = nil) {
        // 强制更新系统相册数据
        LXPhotosAccess.shared?.forceUpdateCache()
        mediaListView?.reloadPhoneMedias(animated: false,completion: completion)
    }
    
    // MARK: - Notification
    // Register for notifications related to data updates
    func registerForMediaUpdates() {
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupListUpdate(notification:)), name: NSNotification.Name.backupPhotolistViewDidUpdate(for: .systemAlbum), object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupListUpdate(notification:)), name: NSNotification.Name.backupPhotolistViewDidUpdate(for: .externalSSD), object: nil)
        
        // 添加观察者
        NotificationCenter.default.addObserver(self, selector: #selector(handleCurrentBackupStatusChanged(_:)), name: .currentBackupStatusChanged, object: nil)
        
        NotificationCenter.default.addObserver(self, selector: #selector(handleCachedMediaItemsIntoCachedSourceUpdated(_:)), name: .mergeMediaItemsIntoCachedSourceUpdated, object: nil)
    }
    
    // Unregister from notifications
    func unregisterForMediaUpdates() {
        NotificationCenter.default.removeObserver(self)
    }
    
    // Handle data updates from notifications without reloading media
    @objc private func handleBackupListUpdate(notification: Notification) {
        guard let mediaSourceType = notification.userInfo?["mediaSourceType"] as? MediaSourceType else {
            print("Invalid data in notification.")
            return
        }

        switch mediaSourceType {
        case .systemAlbum:
            print("System Album: Data updated.")
            // 更新系统相册的数据源
            updateDataSourceForSystemAlbum()
            
        case .externalSSD:
            print("External SSD: Data updated.")
            // 更新外接SSD的数据源
            updateDataSourceForSSD()
        }

        // 根据视图状态刷新相应的列表视图
        if ssdMediaListView?.isHidden == false {
//            ssdMediaListView?.updateCollectionView(animated: false)
        } else if mediaListView?.isHidden == false {
            mediaListView?.updateCollectionView(animated: false)
        }
    }
    
    func updateDataSourceForSystemAlbum() {
        mediaListView?.reloadPhoneMedias()
    }

    private func updateDataSourceForSSD() {
    // 这里不用了，SSD有自动刷新逻辑
//        ssdMediaListView?.mediaSections = updatedMediaSections
    }
    
    //MARK:-- Check Detecting status of the drive
    func checkDriveConnectingStatus() {
        ssdMediaListView?.checkExternalSSDDetectedStatus()
        // TODO:Comic 重新设置一下手机列表磁盘的状态
        mediaListView?.updateBackupedSSDAccessible()
        
    }
    
    //MARK:-- Handle SwipeGesture 左滑右滑手势事件
    @objc private func handleSwipeGesture(_ gesture: UISwipeGestureRecognizer) {
        if gesture.direction == .left {
            // Switch to Phone if not already selected
            if isDriveSelected {
                switchToPhone()
                isDriveSelected = false
                customTabBar.selectTab(isBackupDriveSelected: false)
            }
        } else if gesture.direction == .right {
            // Switch to Backup Drive if not already selected
            if !isDriveSelected {
                switchToBackupDrive()
                isDriveSelected = true
                customTabBar.selectTab(isBackupDriveSelected: true)
            }
        }
    }
    
    // 处理状态变化
    @objc private func handleCurrentBackupStatusChanged(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let newStatus = userInfo["newStatus"] as? BackupStatus else {
            print("[handleCurrentBackupStatusChanged] No valid status found in notification.")
            return
        }
        print("[handleCurrentBackupStatusChanged] New backup status received: \(newStatus)")
        
        // 根据不同状态处理逻辑
        switch newStatus {
            
        case .checking, .checkDone, .backuping:
            startMediaListRefreshTimer()
            print("[handleCurrentBackupStatusChanged] UpdateUI due to .checking status")
        default:
            stopMediaListRefreshTimer()
            print("[handleCurrentBackupStatusChanged] Status is now idle. Perform cleanup.")
        }
    }
    
    // 数据源合并通知，分页刷新
    @objc private func handleCachedMediaItemsIntoCachedSourceUpdated(_ notification: Notification){
        // 相册列表中的数据源更新，生新刷新列表
        updateDataSourceForSystemAlbum()
    }
    
    // MARK: -- MediaListRefreshTimer
    private func startMediaListRefreshTimer() {
        stopMediaListRefreshTimer() // 确保不会有多个定时器
        mediaListRefreshTimer = Timer.scheduledTimer(timeInterval: 1.0, target: self, selector: #selector(refreshMediaListView), userInfo: nil, repeats: true)
        print("Refresh timer started.")
    }

    private func stopMediaListRefreshTimer() {
        mediaListRefreshTimer?.invalidate()
        mediaListRefreshTimer = nil
        print("Refresh timer stopped.")
    }

    @objc private func refreshMediaListView() {
        
        // 只有最上层展示的是 LXAlbumBackupVC 且 phoneTab 选中时才刷新
        guard let topController = getTopMostViewController(), topController.isKind(of: LXAlbumBackupVC.self), self.isDriveSelected == false else {
            return
        }
        
        DispatchQueue.main.async {
            self.mediaListView?.updateCollectionView(animated: false)
        }
    }
}
