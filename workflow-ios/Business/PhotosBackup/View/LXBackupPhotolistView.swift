//
//  LXBackupPhotolistView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/2.
//

import UIKit
import SnapKit

class LXBackupPhotolistView: UIView {
    // Closure to be called for presenting view controllers
    var presentControllerClosure: ((UIViewController) -> Void)?
    
    // Views for Phone and Backup Drive Media
    var mediaListView: LXPhoneMediaListView?
    var ssdMediaListView: LXSSDMediaListView?
    
    // Custom Tab Bar
    private let tabBar = UIView()
    private let backupDriveButton = UIButton()
    private let phoneButton = UIButton()
    private let underlineView = UIView()
    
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
                // TODO:Comic
//                refreshDiskData() // Load new media data when the URL changes
            } else {
                print("URL is nil, clearing data")
                // TODO:Comic
//                clearDiskData() // Optional: clear media data when URL is nil
            }
        }
    }
    
    
    // Top Views for filtering and displaying information
//    let topView = UIView()
//    var storageView = LXStorageSummaryView() // For the Backup Drive
//    var filterView: LXPhotoFilterView?        // Used for both Backup Drive and Phone
    
    var currentViewType: filterRuleType = .filter_view_day
    var isDriveSelected = true  // Boolean to keep track of whether Drive or Phone is selected
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupTabBar()
        setupMediaListViews()
        setupScrollViewAndMediaListView()
        switchToBackupDrive() // Default to Backup Drive
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupTabBar()
        setupMediaListViews()
        setupScrollViewAndMediaListView()
        switchToBackupDrive()
    }
    
    private func setupTabBar() {
        addSubview(tabBar)
        
        // Tab Bar UI Setup
        backupDriveButton.setTitle("Backup Drive", for: .normal)
        backupDriveButton.setTitleColor(.gray, for: .normal)
        backupDriveButton.addTarget(self, action: #selector(switchToBackupDrive), for: .touchUpInside)
        
        phoneButton.setTitle("Phone", for: .normal)
        phoneButton.setTitleColor(.black, for: .normal)
        phoneButton.addTarget(self, action: #selector(switchToPhone), for: .touchUpInside)
        
        underlineView.backgroundColor = .red
        
        tabBar.addSubview(backupDriveButton)
        tabBar.addSubview(phoneButton)
        tabBar.addSubview(underlineView)
        
        tabBar.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.height.equalTo(40)
        }
        
        backupDriveButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.centerY.equalToSuperview()
        }
        
        phoneButton.snp.makeConstraints { make in
            make.left.equalTo(backupDriveButton.snp.right).offset(32)
            make.centerY.equalToSuperview()
        }
        
        underlineView.snp.makeConstraints { make in
            make.left.equalTo(backupDriveButton)
            make.top.equalTo(backupDriveButton.snp.bottom).offset(2)
            make.width.equalTo(backupDriveButton)
            make.height.equalTo(2)
        }
    }
    
    private func setupMediaListViews() {
        // Backup Drive (SSD) Media List View
        ssdMediaListView = LXSSDMediaListView(frame: .zero, viewType: .grouped, ssdUrl: desUrl ?? URL(string: "-")!)
        if let ssdMediaListView = ssdMediaListView {
            addSubview(ssdMediaListView)
            ssdMediaListView.snp.makeConstraints { make in
                make.top.equalTo(tabBar.snp.bottom).offset(8)
                make.left.right.bottom.equalToSuperview()
            }
        }
        
        // Phone Media List View
        mediaListView = LXPhoneMediaListView(frame: .zero, viewType: .grouped)
        if let mediaListView = mediaListView {
            addSubview(mediaListView)
            mediaListView.snp.makeConstraints { make in
                make.top.equalTo(tabBar.snp.bottom).offset(8)
                make.left.right.bottom.equalToSuperview()
            }
        }
    }
    
    // Switch to Backup Drive
    @objc private func switchToBackupDrive() {
        mediaListView?.isHidden = true
        ssdMediaListView?.isHidden = false
        isDriveSelected = true
        updateTabBar(for: backupDriveButton)
        setupScrollViewAndMediaListView() // Setup the top view and list
    }
    
    // Switch to Phone
    @objc private func switchToPhone() {
        mediaListView?.isHidden = false
        ssdMediaListView?.isHidden = true
        isDriveSelected = false
        updateTabBar(for: phoneButton)
        setupScrollViewAndMediaListView() // Setup the top view and list
    }
    
    // Update Tab Bar Underline
    private func updateTabBar(for selectedButton: UIButton) {
        UIView.animate(withDuration: 0.3) {
            self.underlineView.snp.remakeConstraints { make in
                make.left.equalTo(selectedButton)
                make.top.equalTo(selectedButton.snp.bottom).offset(2)
                make.width.equalTo(selectedButton)
                make.height.equalTo(2)
            }
            self.layoutIfNeeded()
        }
    }
    
    // This method sets up the views for filtering and lists based on whether Backup Drive or Phone is selected
//    private func setupScrollViewAndMediaListView() {
//            // If the backup drive is visible, configure filterView for the SSD
//            if ssdMediaListView?.isHidden == false {
////                topView.addSubview(storageView)
//                ssdMediaListView?.filterView.filterActionClosure = { [self] in
//                    let filterTypes: [filterRuleType] = [.filter_type_all, .filter_type_photo, .filter_type_video]
//                    let views = ContentItem(sectionTitle: "View", itemTitles: ["Day", "Month", "Year"], itemTypes: [.filter_view_day, .filter_view_month, .filter_view_year])
//                    let types = ContentItem(sectionTitle: "Type", itemTitles: ["All Photos & Videos", "Photos Only", "Videos Only"], itemTypes: filterTypes)
//
//                    let filter = LexarActionSheetViewController()
//                    filter.filterData = [views, types]
//                    filter.actionSheetType = .filterTypes
//                    filter.ruleSelectedClosure = { [self] selectedTypes in
//                        let mmkv = LexarMMKVManager().MMKV_Module_Files()
//                        if selectedTypes.count > 0 {
//                            mmkv.set(Int32(selectedTypes[0]), forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
//                            viewTypeChanged(viewType: Int32(selectedTypes[0]))
//                        }
//                        if selectedTypes.count > 1 {
//                            mmkv.set(Int32(selectedTypes[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
//                            ssdMediaListView?.filterView.filterContent.text = titleFromRuleType(type: filterRuleType.RawValue(selectedTypes[1]))
//                        }
//                        ssdMediaListView?.changeFilterType(to: currentViewType)
//                    }
//
//                    filter.modalPresentationStyle = .overFullScreen
//                    filter.view.alpha = 0.0
//                    presentControllerClosure?(filter) // Trigger the closure instead of directly presenting
//                }
//            } else if mediaListView?.isHidden == false {
//                // Configure for phone view
//                mediaListView?.filterView.filterActionClosure = { [self] in
//                    let filterTypes: [filterRuleType] = [.filter_type_all, .filter_type_photo, .filter_type_video]
//                    let views = ContentItem(sectionTitle: "View", itemTitles: ["Day", "Month", "Year"], itemTypes: [.filter_view_day, .filter_view_month, .filter_view_year])
//                    let types = ContentItem(sectionTitle: "Type", itemTitles: ["All Photos & Videos", "Photos Only", "Videos Only"], itemTypes: filterTypes)
//
//                    let filter = LexarActionSheetViewController()
//                    filter.filterData = [views, types]
//                    filter.actionSheetType = .filterTypes
//                    filter.ruleSelectedClosure = { [self] selectedTypes in
//                        let mmkv = LexarMMKVManager().MMKV_Module_Files()
//                        if selectedTypes.count > 0 {
//                            mmkv.set(Int32(selectedTypes[0]), forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
//                            viewTypeChanged(viewType: Int32(selectedTypes[0]))
//                        }
//                        if selectedTypes.count > 1 {
//                            mmkv.set(Int32(selectedTypes[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
//                            mediaListView?.filterView.filterContent.text = titleFromRuleType(type: filterRuleType.RawValue(selectedTypes[1]))
//                        }
//                        mediaListView?.changeFilterType(to: currentViewType)
//                    }
//
//                    filter.modalPresentationStyle = .overFullScreen
//                    filter.view.alpha = 0.0
//                    presentControllerClosure?(filter) // Trigger the closure for presentation
//                }
//            }
//        }
    
    // This method sets up the views for filtering and lists based on whether Backup Drive or Phone is selected
    private func setupScrollViewAndMediaListView() {
        if ssdMediaListView?.isHidden == false {
            ssdMediaListView?.filterView.filterActionClosure = { [self] in
                showFilterActionSheet(for: ssdMediaListView)
            }
            
            ssdMediaListView?.filterView.selectActionClosure = { [weak self] in
                guard let self = self else { return }
                self.toggleSelectionMode()
            }
            
            // TODO:Comic
            ssdMediaListView?.filterView.clearSelectionClosure = { [weak self] in
                guard let self = self else { return }
                self.clearSelectionInView(ssdMediaListView)
            }
            
        } else if mediaListView?.isHidden == false {
            mediaListView?.filterView.filterActionClosure = { [self] in
                showFilterActionSheet(for: mediaListView)
            }
            
            mediaListView?.filterView.selectActionClosure = { [weak self] in
                guard let self = self else { return }
                self.toggleSelectionMode()
            }
            
            // TODO:Comic
            mediaListView?.filterView.clearSelectionClosure = { [weak self] in
                guard let self = self else { return }
                self.clearSelectionInView(mediaListView)
            }
        }
    }
    
    // Helper method to show the filter action sheet
    private func showFilterActionSheet(for listView: LXMediaListBaseView?) {
        let filterTypes: [filterRuleType] = [.filter_type_all, .filter_type_photo, .filter_type_video]
        let views = ContentItem(sectionTitle: "View", itemTitles: ["Day", "Month", "Year"], itemTypes: [.filter_view_day, .filter_view_month, .filter_view_year])
        let types = ContentItem(sectionTitle: "Type", itemTitles: ["All Photos & Videos", "Photos Only", "Videos Only"], itemTypes: filterTypes)
        
        let filter = LexarActionSheetViewController()
        filter.filterData = [views, types]
        filter.actionSheetType = .filterTypes
        filter.ruleSelectedClosure = { [self] selectedTypes in
            let mmkv = LexarMMKVManager().MMKV_Module_Files()
            if selectedTypes.count > 0 {
                mmkv.set(Int32(selectedTypes[0]), forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
                viewTypeChanged(viewType: Int32(selectedTypes[0]))
            }
            if selectedTypes.count > 1 {
                mmkv.set(Int32(selectedTypes[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
                listView?.filterView.updateFilterContentText(with: titleFromRuleType(type: filterRuleType.RawValue(selectedTypes[1])))
            }
            listView?.changeFilterType(to: currentViewType)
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
            ssdMediaListView?.changeFilterType(to: currentViewType)  // For backup drive (SSD)
            ssdMediaListView?.filterView.updateFilterContentText(with: titleFromRuleType(type: currentViewType.rawValue))
        } else if mediaListView?.isHidden == false {
            mediaListView?.changeFilterType(to: currentViewType)     // For phone media
            mediaListView?.filterView.updateFilterContentText(with: titleFromRuleType(type: currentViewType.rawValue))
        }
    }

    // Clear selection and update the UI for the given media list view
    private func clearSelectionInView(_ mediaListView: LXMediaListBaseView?) {
        mediaListView?.clearSelectedItems() // Clear all selected items in the media list view
        mediaListView?.filterView.selectedCount = 0 // Reset selected count
        mediaListView?.toggleSelectionMode() // Exit selection mode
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
}
