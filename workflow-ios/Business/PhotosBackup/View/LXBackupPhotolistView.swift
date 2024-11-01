//
//  LXBackupPhotolistView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/2.
//

import UIKit
import SnapKit

class LXBackupPhotolistView: LXBaseView {
    // Closure to be called for presenting view controllers
    var presentControllerClosure: ((UIViewController) -> Void)?
    
    // Closure to notify tab switching
    var onTabSwitched: ((Bool) -> Void)? // New Closure for tab switching
    
    // Views for Phone and Backup Drive Media
    var mediaListView: LXPhoneMediaListView?
    var ssdMediaListView: LXSSDMediaListView?
    
    // Custom Tab Bar
    private let customTabBar = LXBackupTabBar()
    
    var albums: [Album] = []
    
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
        setupTabBar()
        setupMediaListViews()
        setupScrollViewAndMediaListView()
        setupGestureRecognizers()
        switchToBackupDrive() // Default to Backup Drive
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        registerForMediaUpdates()
        setupTabBar()
        setupMediaListViews()
        setupScrollViewAndMediaListView()
        setupGestureRecognizers()
        switchToBackupDrive()
    }
    
    deinit{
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

        // Handle tab switch using the custom tab bar's closure
        customTabBar.onTabSelected = { [weak self] isBackupDriveSelected in
            guard let self = self else { return }
            if isBackupDriveSelected {
                self.switchToBackupDrive()
            } else {
                self.switchToPhone()
            }
            // Notify the PhotosBackupViewController about the tab switch
            self.onTabSwitched?(isBackupDriveSelected)  // Notify the view controller about tab switch
        }
        
        customTabBar.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.height.equalTo(34)
        }
    }
    
    private func setupMediaListViews() {
        // Backup Drive (SSD) Media List View
        ssdMediaListView = LXSSDMediaListView(frame: .zero, viewType: .grouped, ssdUrl: desUrl ?? URL(string: "-")!)
        if let ssdMediaListView = ssdMediaListView {
            addSubview(ssdMediaListView)
            ssdMediaListView.snp.makeConstraints { make in
                make.top.equalTo(customTabBar.snp.bottom).offset(12)
                make.left.right.bottom.equalToSuperview()
            }
        }
        
        // Phone Media List View
        mediaListView = LXPhoneMediaListView(frame: .zero, viewType: .grouped, ssdUrl: desUrl ?? URL(string: "-")!, pageSource: .backupMainPhotoListView)
        if let mediaListView = mediaListView {
            addSubview(mediaListView)
            mediaListView.snp.makeConstraints { make in
                make.top.equalTo(customTabBar.snp.bottom).offset(12)
                make.left.right.bottom.equalToSuperview()
            }
        }
    }
    
//    // Switch to Backup Drive
//    private func switchToBackupDrive() {
//        mediaListView?.isHidden = true
//        ssdMediaListView?.isHidden = false
//        setupScrollViewAndMediaListView() // Setup the top view and list
//        checkDriveConnectingStatus()
//    }
//    
//    // Switch to Phone
//    private func switchToPhone() {
//        mediaListView?.isHidden = false
//        ssdMediaListView?.isHidden = true
//        setupScrollViewAndMediaListView() // Setup the top view and list
//    }
    
    private func switchToBackupDrive() {
        guard let mediaListView = mediaListView, let ssdMediaListView = ssdMediaListView else { return }
        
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
        }
    }
    
    private func switchToPhone() {
        guard let mediaListView = mediaListView, let ssdMediaListView = ssdMediaListView else { return }
        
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
        }
    }
    
    // This method sets up the views for filtering and lists based on whether Backup Drive or Phone is selected
    private func setupScrollViewAndMediaListView() {
        if ssdMediaListView?.isHidden == false {
            ssdMediaListView?.filterView.filterActionClosure = { [self] in
                showFilterActionSheet(for: ssdMediaListView)
            }
            
//            ssdMediaListView?.filterView.selectActionClosure = { [weak self] in
//                guard let self = self else { return }
//                self.toggleSelectionMode()
//            }
            
            ssdMediaListView?.didSelectItemClosure = { [weak self] indexPath in
                guard let self = self, let mediaSections = self.ssdMediaListView?.mediaSections else {
                    print("Failed to retrieve media sections.")
                    return
                }
                
//                let photoPreviewVC = LXPhotoPreviewViewController(
//                    mediaSourceType: .externalSSD,
//                    mediaSections: mediaSections,
//                    initialIndex: indexPath
//                )
//                
//                photoPreviewVC.modalPresentationStyle = .fullScreen
//                presentControllerClosure?(photoPreviewVC) // Trigger the closure for presentation
                
                // Create an instance of LXPhotoPreviewView with the selected media
                let photoPreviewView = LXPhotoPreviewView(
                    frame: UIScreen.main.bounds,
                    mediaSourceType: .externalSSD,
                    mediaSections: mediaSections,
                    initialIndex: indexPath
                )
                photoPreviewView.desUrl = self.desUrl
                
                // Access the top-most view controller using getTopMostViewController
                if let topController = self.getTopMostViewController() {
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
//                guard let self = self else { return }
//                self.clearSelectionInView(ssdMediaListView)
            }
            
        } else if mediaListView?.isHidden == false {
            mediaListView?.filterView.filterActionClosure = { [self] in
                showFilterActionSheet(for: mediaListView)
            }
            
//            mediaListView?.filterView.selectActionClosure = { [weak self] in
//                guard let self = self else { return }
//                self.toggleSelectionMode()
//            }
            
            mediaListView?.didSelectItemClosure = { [weak self] indexPath in
                guard let self = self, let mediaSections = self.mediaListView?.mediaSections else {
                    print("Failed to retrieve media sections.")
                    return
                }
                
                print(message: "[mediaListView?.didSelectItemClosure] -indexPath:\(indexPath)")
//                let photoPreviewVC = LXPhotoPreviewViewController(
//                    mediaSourceType: .systemAlbum,
//                    mediaSections: mediaSections,
//                    initialIndex: indexPath
//                )
//                
//                photoPreviewVC.modalPresentationStyle = .fullScreen
//                presentControllerClosure?(photoPreviewVC)
                
                // Create an instance of LXPhotoPreviewView with the selected media
                let photoPreviewView = LXPhotoPreviewView(
                    frame: UIScreen.main.bounds,
                    mediaSourceType: .systemAlbum,
                    mediaSections: mediaSections,
                    initialIndex: indexPath
                )
                photoPreviewView.desUrl = self.desUrl
                
                // Access the top-most view controller using getTopMostViewController
                if let topController = self.getTopMostViewController() {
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
        let views = ContentItem(sectionTitle: "View", itemTitles: ["Day", "Month", "Year"], itemTypes: [.filter_view_day, .filter_view_month, .filter_view_year])
        let types = ContentItem(sectionTitle: "Type", itemTitles: ["All Photos & Videos", "Photos Only", "Videos Only"], itemTypes: filterTypes)
        
        let filter = LexarActionSheetViewController()
        filter.listType = isDriveSelected ? .drive : .phone
        filter.filterData = [views, types]
        filter.actionSheetType = .filterTypes
        filter.ruleSelectedClosure = { [self] selectedTypes in
            let mmkv = LexarMMKVManager().MMKV_Module_Files()
            if selectedTypes.count > 0 {
                mmkv.set(Int32(selectedTypes[0]), forKey: getFilterViewKey()) // Use the helper function here for view
                viewTypeChanged(viewType: Int32(selectedTypes[0]))
            }
            if selectedTypes.count > 1 {
                mmkv.set(Int32(selectedTypes[1]), forKey: getFilterTypeKey()) // Use the helper function here for type
                listView?.filterView.updateFilterContentText(with: FilterRuleType.RawValue(selectedTypes[1]))
            }
 
            listView?.changeFilterType(to: currentViewType, mediaType: getFilterTypeByUser())
        }
        
        filter.modalPresentationStyle = .overFullScreen
        filter.view.alpha = 0.0
        presentControllerClosure?(filter) // Trigger the closure for presentation
    }
                                                                                   
    // Switch view type (e.g., Day, Month, Year)
    private func viewTypeChanged(viewType: Int32) {
        switch viewType {
        case 10:
            currentViewType = .filter_view_day
        case 11:
            currentViewType = .filter_view_month
        case 12:
            currentViewType = .filter_view_year
        default:
            break
        }
        
        // Update filter type based on the selected media view (Drive or Phone)
        if ssdMediaListView?.isHidden == false {
            ssdMediaListView?.changeFilterType(to: currentViewType,mediaType: getFilterTypeByUser())  // For backup drive (SSD)
            ssdMediaListView?.filterView.updateFilterContentText(with: currentViewType.rawValue)
        } else if mediaListView?.isHidden == false {
            mediaListView?.changeFilterType(to: currentViewType, mediaType: getFilterTypeByUser())     // For phone media
            mediaListView?.filterView.updateFilterContentText(with: currentViewType.rawValue)
        }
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
        loadPhoneData()
    }
    
    // TODO:Comic 刷新Disk文件
    func refreshDiskData() {
        ssdMediaListView?.loadMedia()
        // TODO:Comic 如果拔除磁盘，也需要刷新清空页面
    }
    
    
    func forcerRefreshPhoneData() {
        // 强制更新系统相册数据
        LXPhotosAccess.shared.forceUpdateCache()
        mediaListView?.loadMedia()
    }
    

    func updateSSDMediaListWithExternalPrebackupedMediaItems(_ externalMediaItems: [MediaItem])
    {
        ssdMediaListView?.updateWithExternalMediaItems(externalMediaItems)
    }
    
    // MARK: - Notification
    // Register for notifications related to data updates
    func registerForMediaUpdates() {
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupListUpdate(notification:)), name: NSNotification.Name.backupPhotolistViewDidUpdate(for: .systemAlbum), object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupListUpdate(notification:)), name: NSNotification.Name.backupPhotolistViewDidUpdate(for: .externalSSD), object: nil)
    }
    
    // Unregister from notifications
    func unregisterForMediaUpdates() {
        NotificationCenter.default.removeObserver(self, name: NSNotification.Name.backupPhotolistViewDidUpdate(for: .systemAlbum), object: nil)
        NotificationCenter.default.removeObserver(self, name: NSNotification.Name.backupPhotolistViewDidUpdate(for: .externalSSD), object: nil)
    }
    
    // Handle data updates from notifications without reloading media
    @objc private func handleBackupListUpdate(notification: Notification) {
        guard let mediaSourceType = notification.userInfo?["mediaSourceType"] as? MediaSourceType,
              let updatedMediaSections = notification.userInfo?["updatedMediaSections"] as? [MediaSection],
              let deletedItem = notification.userInfo?["deletedItem"] as? MediaItem else {
            print("Invalid data in notification.")
            return
        }

        switch mediaSourceType {
        case .systemAlbum:
            print("System Album: Data updated.")
            // Update media data source for system album
            updateDataSourceForSystemAlbum(with: updatedMediaSections, deletedItem: deletedItem)
            
        case .externalSSD:
            print("External SSD: Data updated.")
            // Update media data source for SSD
            updateDataSourceForSSD(with: updatedMediaSections, deletedItem: deletedItem)
        }

        // Reload the respective collection view to reflect changes
        if ssdMediaListView?.isHidden == false {
//            ssdMediaListView?.collectionView.reloadData()
            ssdMediaListView?.updateCollectionView(animated: false)
        } else if mediaListView?.isHidden == false {
//            mediaListView?.collectionView.reloadData()
            mediaListView?.updateCollectionView(animated: false)
        }
    }
    
    private func updateDataSourceForSystemAlbum(with updatedMediaSections: [MediaSection], deletedItem: MediaItem) {
        mediaListView?.mediaSections = updatedMediaSections
        // Optionally, update any other UI components related to the deleted item
        // TODO:Comic
    }

    private func updateDataSourceForSSD(with updatedMediaSections: [MediaSection], deletedItem: MediaItem) {
        ssdMediaListView?.mediaSections = updatedMediaSections
        // Optionally, update any other UI components related to the deleted item
        // TODO:Comic
    }
    
    //MARK:-- Check Detecting status of the drive
    func checkDriveConnectingStatus() {
        ssdMediaListView?.checkExternalSSDDetectedStatus()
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
    
    private func getFilterViewKey() -> String {
        return isDriveSelected ? Module_FilesManager_keys.k_photos_backup_filter_view_drive : Module_FilesManager_keys.k_photos_backup_filter_view_phone
    }
    
    private func getFilterTypeKey() -> String {
        return isDriveSelected ? Module_FilesManager_keys.k_photos_backup_filter_type_drive : Module_FilesManager_keys.k_photos_backup_filter_type_phone
    }
    
    // Retrieve the saved filter view type by user
    func getFilterViewByUser() -> FilterRuleType {
        let mmkv = LexarMMKVManager().MMKV_Module_Files()
        let savedView = mmkv.int32(forKey: getFilterViewKey(), defaultValue: FilterRuleType.filter_view_day.rawValue)
        return FilterRuleType(rawValue: savedView) ?? .filter_view_day
    }
    
    // Retrieve the saved filter media type by user
    func getFilterTypeByUser() -> FilterRuleType {
        let mmkv = LexarMMKVManager().MMKV_Module_Files()
        let savedType = mmkv.int32(forKey: getFilterTypeKey(), defaultValue: FilterRuleType.filter_type_all.rawValue)
        return FilterRuleType(rawValue: savedType) ?? .filter_type_all
    }
}
