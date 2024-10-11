//
//  PhotosListViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/4.
//

//import UIKit
//import Photos
//
////enum PhotosListType: Int {
////    case drive
////    case phone
////}
//
//class PhotosListViewController: LexarViewController {
//    
//    public var listType: PhotosListType = .drive
//    
//    var currentViewType: filterRuleType = .filter_view_day
//    
//    var desUrl: URL = URL(string: "-")!
//    var albums: [Album] = []
//    
//    var mediaItems: [MediaItem] = []
//    var mediaSections: [MediaSection] = []
//    
//    let topView = UIView()
//    let topPhoneView = UIView()
//    var storageView = StorageSummaryReusableView()
//    var phoneView: LXPhotoFilterView?
//    
//    private var mediaListView: LXPhoneMediaListView?
//    private var ssdMediaListView: LXSSDMediaListView?
//    
//    private let fileManager = FileManager.default
//    private var hasLoadedData = false
//    
//    override func viewDidLoad() {
//        super.viewDidLoad()
//        createSubViews()
//    }
//    
//    override func viewDidAppear(_ animated: Bool) {
//        super.viewDidAppear(animated)
//        if !hasLoadedData {
//            loadData()
//            hasLoadedData = true
//        }
//    }
//    
//    func refreshData() {
//        loadData()
//    }
//    
//    private func createSubViews() {
//        titleView.isHidden = true
//        setupScrollViewAndMediaListView()
//    }
//    
//    private func setupPhoneView() {
//        topPhoneView.frame = CGRect(x: 0, y: 0, width: self.view.frame.width, height: 24)
//        view.addSubview(topPhoneView)
//        
//        phoneView = LXPhotoFilterView(frame: CGRect(x: 12, y: topView.frame.origin.y + topView.frame.size.height + 16, width: self.view.frame.width - 24, height: 24))
//        if let phoneView = phoneView {
//            topPhoneView.addSubview(phoneView)
//        }
//    }
//    
//    private func setupPhoneMediaListView() {
//        mediaListView = LXPhoneMediaListView(frame: CGRect(x: 0, y: phoneView?.frame.maxY ?? 0, width: self.view.frame.width, height: self.view.frame.height - (phoneView?.frame.maxY ?? 0)), viewType: .grouped,ssdUrl: desUrl)
//        
//        if let mediaListView = mediaListView {
//            view.addSubview(mediaListView)
//        }
//        
//        mediaListView?.didSelectItemClosure = { [weak self] indexPath in
//            guard let self = self, let mediaSections = self.mediaListView?.mediaSections else {
//                print("Failed to retrieve media sections.")
//                return
//            }
//            
//            let photoPreviewVC = LXPhotoPreviewViewController(
//                mediaSourceType: .systemAlbum,
//                mediaSections: mediaSections,
//                initialIndex: indexPath
//            )
//            
//            photoPreviewVC.modalPresentationStyle = .fullScreen
//            self.present(photoPreviewVC, animated: true)
//        }
//
//        mediaListView?.changeFilterType(to: .filter_view_day)
//    }
//    
//    private func setupSSDMediaListView() {
//        ssdMediaListView = LXSSDMediaListView(frame: CGRect(x: 0, y: topView.frame.maxY, width: self.view.frame.width, height: self.view.frame.height - topView.frame.maxY), viewType: .grouped,ssdUrl: desUrl)
//        
//        if let ssdMediaListView = ssdMediaListView {
//            view.addSubview(ssdMediaListView)
//        }
//        
//        ssdMediaListView?.didSelectItemClosure = { [weak self] indexPath in
//            guard let self = self, let mediaSections = self.ssdMediaListView?.mediaSections else {
//                print("Failed to retrieve media sections.")
//                return
//            }
//            
//            let photoPreviewVC = LXPhotoPreviewViewController(
//                mediaSourceType: .externalSSD,
//                mediaSections: mediaSections,
//                initialIndex: indexPath
//            )
//            
//            photoPreviewVC.modalPresentationStyle = .fullScreen
//            self.present(photoPreviewVC, animated: true)
//        }
//        
//        ssdMediaListView?.snp.makeConstraints { make in
//            make.left.right.equalToSuperview()
//            make.top.equalTo(topView.snp.bottom)
//            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).offset(listType == .drive ? 100 : 0)
//        }
//    }
//    
//    private func loadData() {
//        mediaItems = []
//        mediaSections = []
//        
//        if listType == .drive {
//            let backupDiskURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
//            let isResourceAccessible = backupDiskURL?.startAccessingSecurityScopedResource() ?? false
//            
//            guard isResourceAccessible else {
//                print("[loadData] Failed to access the resource.")
//                return
//            }
//            
//            loadExternalSSDMedia(ssdURL: desUrl)
//        } else if listType == .phone {
//            loadPhoneMedia()
//        }
//    }
//    
//    private func loadPhoneMedia() {
//        mediaItems = [] // Reset the media items
//        mediaListView?.loadMedia()
//    }
//    
//    private func loadExternalSSDMedia(ssdURL: URL) {
//        mediaItems = [] // Reset the media items
//        ssdMediaListView?.ssdUrl = ssdURL
//        ssdMediaListView?.loadMedia()
//    }
//    
//    private func setupScrollViewAndMediaListView() {
//        if listType == .drive {
//            // Setup top view for the drive (SSD)
//            view.addSubview(topView)
//            topView.snp.makeConstraints { make in
//                make.left.top.right.equalToSuperview()
//            }
//            topView.addSubview(storageView)
//            storageView.filterActionClosure = {
//                // Setup filter action for the drive (SSD)
//                let filterTypes: Array<filterRuleType> = [.filter_type_all, .filter_type_photo, .filter_type_video]
//                let views = ContentItem(sectionTitle: "View", itemTitles: ["Day", "Month", "Year"], itemTypes: [.filter_view_day, .filter_view_month, .filter_view_year])
//                let types = ContentItem(sectionTitle: "Type", itemTitles: ["All Photos & Videos", "Photos Only", "Videos Only"], itemTypes: filterTypes)
//                
//                let filter = LexarActionSheetViewController()
//                filter.filterData = [views, types]
//                filter.actionSheetType = .filterTypes
//                filter.ruleSelectedClosure = {[self] types in
//                    let mmkv = LexarMMKVManager().MMKV_Module_Files()
//                    if types.count > 0 {
//                        mmkv.set(Int32(types[0]), forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
//                        viewTypeChanged(viewType: Int32(types[0]))
//                    }
//                    if types.count > 1 {
//                        mmkv.set(Int32(types[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
//                        storageView.filter.filterContent.text = titleFromRuleType(type: filterRuleType.RawValue(types[1]))
//                    }
//                    
//                    ssdMediaListView?.changeFilterType(to: currentViewType)
//                }
//                filter.modalPresentationStyle = .overFullScreen
//                filter.view.alpha = 0.0
//                self.present(filter, animated: false) {
//                    UIView.animate(withDuration: 0.2, delay: 0.0, options: [], animations: {
//                        filter.view.alpha = 1.0
//                    }, completion: nil)
//                }
//            }
//            
//            storageView.selectActionClosure = { [weak self] in
//                guard let self = self else { return }
//                self.toggleSelectionMode()
//            }
//            
//            storageView.snp.makeConstraints { make in
//                make.left.right.bottom.equalToSuperview()
//                make.top.equalTo(16)
//            }
//            
//            // Setup SSD Media List View
//            setupSSDMediaListView()
//            
//        } else if listType == .phone {
//            // Setup view for the phone media
//            setupPhoneView()
//            phoneView?.filterActionClosure = {
//                // Setup filter action for phone media
//                let filterTypes: Array<filterRuleType> = [.filter_type_all, .filter_type_photo, .filter_type_video]
//                let views = ContentItem(sectionTitle: "View", itemTitles: ["Day", "Month", "Year"], itemTypes: [.filter_view_day, .filter_view_month, .filter_view_year])
//                let types = ContentItem(sectionTitle: "Type", itemTitles: ["All Photos & Videos", "Photos Only", "Videos Only"], itemTypes: filterTypes)
//                
//                let filter = LexarActionSheetViewController()
//                filter.filterData = [views, types]
//                filter.actionSheetType = .filterTypes
//                filter.ruleSelectedClosure = {[self] types in
//                    let mmkv = LexarMMKVManager().MMKV_Module_Files()
//                    if types.count > 0 {
//                        mmkv.set(Int32(types[0]), forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
//                        viewTypeChanged(viewType: Int32(types[0]))
//                    }
//                    if types.count > 1 {
//                        mmkv.set(Int32(types[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
//                        phoneView?.filterContentLabel.text = titleFromRuleType(type: filterRuleType.RawValue(types[1]))
//                    }
//                    
//                    mediaListView?.changeFilterType(to: currentViewType)
//                }
//                filter.modalPresentationStyle = .overFullScreen
//                filter.view.alpha = 0
//                self.present(filter, animated: false) {
//                    UIView.animate(withDuration: 0.2, delay: 0.0, options: [], animations: {
//                        filter.view.alpha = 1.0
//                    }, completion: nil)
//                }
//            }
//            
////            phoneView?.selectActionClosure = { [weak self] in
////                guard let self = self else { return }
////                self.toggleSelectionMode()
////            }
//            
//            // Setup Phone Media List View
//            setupPhoneMediaListView()
//        }
//    }
//    
//    private func reloadDatasOnMainThread() {
//        runOnMainThread { [self] in
//            if listType == .drive {
//                ssdMediaListView?.changeFilterType(to: currentViewType)
//            } else {
//                mediaListView?.changeFilterType(to: currentViewType)
//            }
//        }
//    }
//    
//    private func isSupportAutoBackup() -> Bool {
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
//    }
//    
//    // 切换视图类型
//    private  func viewTypeChanged(viewType: Int32) {
//        switch viewType {
//        case 10:
//            currentViewType = .filter_view_day
//        case 11:
//            currentViewType = .filter_view_month
//        case 12:
//            currentViewType = .filter_view_year
//        default:
//            break
//        }
//        mediaSections = []
//        mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: currentViewType)
//        reloadDatasOnMainThread()
//    }
//    
//    private func toggleSelectionMode() {
//        if listType == .drive {
//            ssdMediaListView?.toggleSelectionMode()
//            storageView.filter.selectedCount = ssdMediaListView?.mediaItems.filter { $0.isSelected }.count ?? 0
//        } else {
//            mediaListView?.toggleSelectionMode()
//            phoneView?.selectedCount = mediaListView?.mediaItems.filter { $0.isSelected }.count ?? 0
//        }
//    }
//}
