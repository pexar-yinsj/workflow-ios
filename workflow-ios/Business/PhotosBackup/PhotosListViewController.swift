//
//  PhotosListViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/4.
//

import UIKit
import Photos

//enum PhotosListType : Int {
//    case drive
//    case phone
//}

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
//    var phoneView : LXPhotoFilterView?
//    var collectionView: UICollectionView!
//    private var mediaListView: LXPhoneMediaListView?
//    
//    private let fileManager = FileManager.default
//    
//    private var hasLoadedData = false
//    
//    override func viewDidLoad() {
//        super.viewDidLoad()
//
//        createSubViews()
//    }
//    
//    override func viewDidAppear(_ animated: Bool) {
//        super.viewDidAppear(animated)
//        // Only load data if it hasn't been loaded yet
//        if !hasLoadedData {
//            loadData()
//            hasLoadedData = true
//        }
//        
////        refreshData()
//    }
//    
//    func refreshData() {
//        // TODO：Comic 控制刷新频率【性能】
//        loadData()  // You can add checks or additional logic here if needed
//    }
//    
//    private func createSubViews() {
//        titleView.isHidden = true
//        
//        setupScrollViewAndCollectionView()
//    }
//    
//    
//    private func setupPhoneView() {
//        
//        // Snp手势冲突，TODO
//        topPhoneView.frame = CGRectMake(0,0, self.view.width , 24)
//        view.addSubview(topPhoneView)
//        
//        // 确定视图的位置和大小
//        phoneView = LXPhotoFilterView(frame:  CGRectMake(12,topView.y + topView.height + 16, self.view.width - 24, 24))
//        if let phoneView = phoneView {
//            // 添加到视图控制器的视图中
//            topPhoneView.addSubview(phoneView)
//        }
//    }
//    
//    private func setupMediaListView() {
//        // 确定视图的位置和大小
//        mediaListView = LXPhoneMediaListView(frame: CGRectMake(0,phoneView!.y + phoneView!.height, self.view.width, self.view.height - phoneView!.y + phoneView!.height),viewType: .grouped)
//        
//        if let mediaListView = mediaListView {
//            // 添加到视图控制器的视图中
//            view.addSubview(mediaListView)
//        }
//        
//        mediaListView?.didSelectItemClosure = { [weak self] indexPath in
//            guard let self = self, let mediaSections = self.mediaListView?.mediaSections else {
//                print("Failed to retrieve media sections.")
//                return
//            }
//            
//            print("PhotosListViewController.didSelectItemClosure: \(indexPath)")
//            
//            let photoPreviewVC = LXPhotoPreviewViewController(
//                mediaSourceType: .systemAlbum,
//                mediaSections: mediaSections,
//                initialIndex: indexPath
//            )
//            
//            // Present the view controller
//            photoPreviewVC.modalPresentationStyle = .fullScreen
//            self.present(photoPreviewVC, animated: true)
//        }
//
//        // 如果需要改变过滤类型
//        mediaListView?.changeFilterType(to: .filter_view_day)
//    }
//    
//   // 内部刷新方法，不对外暴露
//   private  func loadData() {
//        mediaItems = []
//        mediaSections = []
//        
//        if listType == .drive {
//            let backupDiskURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
//            let isResourceAccessible = backupDiskURL?.startAccessingSecurityScopedResource() ?? false
//            
//            // Ensuring the resource accessibility before proceeding
//            guard isResourceAccessible else {
//                print("[loadData] Failed to access the resource.")
//                return
//            }
//            
//            loadExternalSSDMedia(ssdURL: desUrl)
//        }
//    }
//    
//    private func reloadDatasOnMainThread() {
//        if listType == .drive {
//            runOnMainThread { [self] in
//                collectionView.reloadData()
//            }
//        }
//        else if listType == .phone
//        {
//            runOnMainThread { [self] in
//                mediaListView?.changeFilterType(to: currentViewType)
//            }
//        }
//    }
//    
//    private func isSupportAutoBackup()-> Bool{
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
//    }
//    
//    private func setupScrollViewAndCollectionView() {
//        if listType == .drive {
//            view.addSubview(topView)
//            topView.snp.makeConstraints { make in
//                make.left.top.right.equalToSuperview()
//            }
//            topView.addSubview(storageView)
//            storageView.filterActionClosure = {
//                
//                let filterTypes: Array<filterRuleType> = [.filter_type_all, .filter_type_photo, .filter_type_video]
//                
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
//                        
//                        storageView.filter.filterContent.text = titleFromRuleType(type: filterRuleType.RawValue(types[1]))
//                    }
//                    
//                    collectionView.reloadData()
//                }
//                filter.modalPresentationStyle = .overFullScreen
//                
//                filter.view.alpha = 0.0
//                self.present(filter, animated: false) {
//                    UIView.animate(withDuration: 0.2, delay: 0.0, options: [], animations: {
//                        filter.view.alpha = 1.0
//                    }, completion: nil)
//                }
//            }
//            storageView.snp.makeConstraints { make in
//                make.left.right.bottom.equalToSuperview()
//                make.top.equalTo(16)
//            }
//            
//            
//            // TODO:Comic
//            let layout = UICollectionViewFlowLayout()
//            layout.sectionHeadersPinToVisibleBounds = true
//            layout.scrollDirection = .vertical
//            layout.minimumInteritemSpacing = 2
//            layout.minimumLineSpacing = 2
//            layout.headerReferenceSize = CGSize(width: kScreenWidth, height: 44)
//            //        layout.itemSize = CGSizeMake(itemSize, itemSize)
//            layout.sectionInset = UIEdgeInsets(top: 8, left: 24, bottom: 0, right: 24)
//            
//            collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
//            collectionView.backgroundColor = getLexarColor(type: .color_background0)
//            collectionView.dataSource = self
//            collectionView.delegate = self
//            collectionView.showsHorizontalScrollIndicator = false
//            collectionView.showsVerticalScrollIndicator = false
//            collectionView.alwaysBounceVertical = true
////            collectionView.register(MediaCell.self, forCellWithReuseIdentifier: "MediaCell")
//            collectionView.register(LXPhotoCollectionViewCell.self, forCellWithReuseIdentifier: "LXPhotoCollectionViewCell")
//            collectionView.register(MediaHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "MediaHeaderView")
//            
//            view.addSubview(collectionView)
//            collectionView.snp.makeConstraints { make in
//                //            make.edges.equalToSuperview()
//                make.left.right.equalToSuperview()
//                make.top.equalTo(topView.snp.bottom)
//                make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).offset(listType == .drive ? 100 : 0)
//            }
//        }
//        
//        else if listType == .phone {
//            setupPhoneView()
//            phoneView?.filterActionClosure = {
//                
//                let filterTypes: Array<filterRuleType> = [.filter_type_all, .filter_type_photo, .filter_type_video]
//                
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
//                        
//                        viewTypeChanged(viewType: Int32(types[0]))
//                    }
//                    if types.count > 1 {
//                        mmkv.set(Int32(types[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
//                        
//                        phoneView?.filterContent.text = titleFromRuleType(type: filterRuleType.RawValue(types[1]))
//                    }
//                    
//                    mediaListView?.changeFilterType(to: currentViewType)
//                }
//                filter.modalPresentationStyle = .overFullScreen
//                
//                
//                // 弹出动体验优化
//                filter.view.alpha = 0
//                self.present(filter, animated: false) {
//                    UIView.animate(withDuration: 0.2, delay: 0.0, options: [], animations: {
//                        filter.view.alpha = 1.0
//                    }, completion: nil)
//                }
//            }
//            
//            setupMediaListView()
//        }
//    }
//
//}
//
//extension PhotosListViewController: UICollectionViewDelegateFlowLayout {
//    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
//            return changeSize()
//        }
//    
//    func changeSize() -> CGSize {
//        switch currentViewType {
//        case .filter_view_day:
//            let dayWidth = floor((kScreenWidth - 2 * 2 - (24 + 24) ) / 3)
//            return CGSize(width: dayWidth, height: dayWidth)
//        case .filter_view_month:
//            let monthWidth = floor((kScreenWidth - 2 * 3 - (24 + 24) ) / 4)
//            return CGSize(width: monthWidth, height: monthWidth)
//        case .filter_view_year:
//            let yearWidth = floor((kScreenWidth - 2 * 8 - (24 + 24) ) / 9)
//            return CGSize(width: yearWidth, height: yearWidth)
//        default:
//            let dayWidth = floor((kScreenWidth - 2 * 2 - (24 + 24) ) / 3)
//            return CGSize(width: dayWidth, height: dayWidth)
//        }
//    }
//        
//    // 切换视图类型
//    func viewTypeChanged(viewType: Int32) {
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
//}
//
//extension PhotosListViewController: UICollectionViewDataSource {
//    func numberOfSections(in collectionView: UICollectionView) -> Int {
//        return mediaSections.count
//    }
//    
//    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
//        return mediaSections[section].items.count
//    }
//    
//    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
//        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "LXPhotoCollectionViewCell", for: indexPath) as! LXPhotoCollectionViewCell
//        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
//        cell.configureExternalMedia(mediaItem: mediaItem, targetSize: changeSize(), desUrl: desUrl)
////        cell.configure(listType: listType, mediaItem: mediaItem, targetSize: changeSize(), desUrl: desUrl)
//        
//        return cell
//    }
//    
//    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
//        if kind == UICollectionView.elementKindSectionHeader {
//            let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "MediaHeaderView", for: indexPath) as! MediaHeaderView
//            header.titleLabel.text = mediaSections[indexPath.section].title
//            return header
//        }
//        return UICollectionReusableView()
//    }
//    
////    private func loadExternalSSDMedia(ssdURL: URL) {
////        LXExternalSSDMediaAccess.shared.loadMediaFromDisk(url: ssdURL) { [weak self] mediaItems in
////            defer {
////                // TODO:Comic
//////                ssdURL.stopAccessingSecurityScopedResource() // Ensure we stop accessing the resource after all operations are done
////            }
////
////            guard let strongSelf = self else {
////                print("Self is nil after loading media from disk")
////                return
////            }
////
////            strongSelf.mediaItems = mediaItems
////            strongSelf.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: strongSelf.currentViewType)
////            strongSelf.reloadDatasOnMainThread()
////        }
////    }
//    
//    private func loadExternalSSDMedia(ssdURL: URL) {
//        mediaItems = [] // Clear existing mediaItems
//        
//        LXExternalSSDMediaAccess.shared.loadMediaFromDisk(url: ssdURL) { [weak self] newMediaItems in
//            guard let strongSelf = self else { return }
//            
//            // Append new items and refresh the UI
//            strongSelf.mediaItems.append(contentsOf: newMediaItems)
//            strongSelf.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(strongSelf.mediaItems, viewType: strongSelf.currentViewType)
//            strongSelf.reloadDatasOnMainThread()
//        }
//    }
//    
//}
//
//extension PhotosListViewController: UICollectionViewDelegate {
//    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
//        // 年 视图点击切换月
//        if currentViewType == .filter_view_year {
//            viewTypeChanged(viewType: 11)
//            return
//        }
//        // TODO 预览页面跳转
//        print("PhotosListViewController.didSelectItemClosure: \(indexPath)")
//        
//        let photoPreviewVC = LXPhotoPreviewViewController(
//            mediaSourceType: .externalSSD,
//            mediaSections: mediaSections,
//            initialIndex: indexPath
//        )
//        
//        // Present the view controller
//        photoPreviewVC.modalPresentationStyle = .fullScreen
//        self.present(photoPreviewVC, animated: true)
//        
//    }
//}



enum PhotosListType: Int {
    case drive
    case phone
}

class PhotosListViewController: LexarViewController {
    
    public var listType: PhotosListType = .drive
    
    var currentViewType: filterRuleType = .filter_view_day
    
    var desUrl: URL = URL(string: "-")!
    var albums: [Album] = []
    
    var mediaItems: [MediaItem] = []
    var mediaSections: [MediaSection] = []
    
    let topView = UIView()
    let topPhoneView = UIView()
    var storageView = StorageSummaryReusableView()
    var phoneView: LXPhotoFilterView?
    
    private var mediaListView: LXPhoneMediaListView?
    private var ssdMediaListView: LXSSDMediaListView?
    
    private let fileManager = FileManager.default
    private var hasLoadedData = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        createSubViews()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !hasLoadedData {
            loadData()
            hasLoadedData = true
        }
    }
    
    func refreshData() {
        loadData()
    }
    
    private func createSubViews() {
        titleView.isHidden = true
        setupScrollViewAndMediaListView()
    }
    
    private func setupPhoneView() {
        topPhoneView.frame = CGRect(x: 0, y: 0, width: self.view.frame.width, height: 24)
        view.addSubview(topPhoneView)
        
        phoneView = LXPhotoFilterView(frame: CGRect(x: 12, y: topView.frame.origin.y + topView.frame.size.height + 16, width: self.view.frame.width - 24, height: 24))
        if let phoneView = phoneView {
            topPhoneView.addSubview(phoneView)
        }
    }
    
    private func setupPhoneMediaListView() {
        mediaListView = LXPhoneMediaListView(frame: CGRect(x: 0, y: phoneView?.frame.maxY ?? 0, width: self.view.frame.width, height: self.view.frame.height - (phoneView?.frame.maxY ?? 0)), viewType: .grouped)
        
        if let mediaListView = mediaListView {
            view.addSubview(mediaListView)
        }
        
        mediaListView?.didSelectItemClosure = { [weak self] indexPath in
            guard let self = self, let mediaSections = self.mediaListView?.mediaSections else {
                print("Failed to retrieve media sections.")
                return
            }
            
            let photoPreviewVC = LXPhotoPreviewViewController(
                mediaSourceType: .systemAlbum,
                mediaSections: mediaSections,
                initialIndex: indexPath
            )
            
            photoPreviewVC.modalPresentationStyle = .fullScreen
            self.present(photoPreviewVC, animated: true)
        }

        mediaListView?.changeFilterType(to: .filter_view_day)
    }
    
    private func setupSSDMediaListView() {
        ssdMediaListView = LXSSDMediaListView(frame: CGRect(x: 0, y: topView.frame.maxY, width: self.view.frame.width, height: self.view.frame.height - topView.frame.maxY), viewType: .grouped,ssdUrl: desUrl)
        
        if let ssdMediaListView = ssdMediaListView {
            view.addSubview(ssdMediaListView)
        }
        
        ssdMediaListView?.didSelectItemClosure = { [weak self] indexPath in
            guard let self = self, let mediaSections = self.ssdMediaListView?.mediaSections else {
                print("Failed to retrieve media sections.")
                return
            }
            
            let photoPreviewVC = LXPhotoPreviewViewController(
                mediaSourceType: .externalSSD,
                mediaSections: mediaSections,
                initialIndex: indexPath
            )
            
            photoPreviewVC.modalPresentationStyle = .fullScreen
            self.present(photoPreviewVC, animated: true)
        }
        
        ssdMediaListView?.snp.makeConstraints { make in
            make.left.right.equalToSuperview()
            make.top.equalTo(topView.snp.bottom)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).offset(listType == .drive ? 100 : 0)
        }
    }
    
    private func loadData() {
        mediaItems = []
        mediaSections = []
        
        if listType == .drive {
            let backupDiskURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
            let isResourceAccessible = backupDiskURL?.startAccessingSecurityScopedResource() ?? false
            
            guard isResourceAccessible else {
                print("[loadData] Failed to access the resource.")
                return
            }
            
            loadExternalSSDMedia(ssdURL: desUrl)
        } else if listType == .phone {
            loadPhoneMedia()
        }
    }
    
    private func loadPhoneMedia() {
        mediaItems = [] // Reset the media items
        mediaListView?.loadMedia()
    }
    
    private func loadExternalSSDMedia(ssdURL: URL) {
        mediaItems = [] // Reset the media items
        ssdMediaListView?.loadMedia()
    }
//    private func loadExternalSSDMedia(ssdURL: URL) {
//        mediaItems = [] // Clear existing mediaItems
//        
//        LXExternalSSDMediaAccess.shared.loadMediaFromDisk(url: ssdURL) { [weak self] newMediaItems in
//            guard let strongSelf = self else { return }
//            
//            // Append new items and refresh the UI
//            strongSelf.mediaItems.append(contentsOf: newMediaItems)
//            strongSelf.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(strongSelf.mediaItems, viewType: strongSelf.currentViewType)
//            strongSelf.reloadDatasOnMainThread()
//        }
//    }
    
    private func setupScrollViewAndMediaListView() {
        if listType == .drive {
            // Setup top view for the drive (SSD)
            view.addSubview(topView)
            topView.snp.makeConstraints { make in
                make.left.top.right.equalToSuperview()
            }
            topView.addSubview(storageView)
            storageView.filterActionClosure = {
                // Setup filter action for the drive (SSD)
                let filterTypes: Array<filterRuleType> = [.filter_type_all, .filter_type_photo, .filter_type_video]
                let views = ContentItem(sectionTitle: "View", itemTitles: ["Day", "Month", "Year"], itemTypes: [.filter_view_day, .filter_view_month, .filter_view_year])
                let types = ContentItem(sectionTitle: "Type", itemTitles: ["All Photos & Videos", "Photos Only", "Videos Only"], itemTypes: filterTypes)
                
                let filter = LexarActionSheetViewController()
                filter.filterData = [views, types]
                filter.actionSheetType = .filterTypes
                filter.ruleSelectedClosure = {[self] types in
                    let mmkv = LexarMMKVManager().MMKV_Module_Files()
                    if types.count > 0 {
                        mmkv.set(Int32(types[0]), forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
                        viewTypeChanged(viewType: Int32(types[0]))
                    }
                    if types.count > 1 {
                        mmkv.set(Int32(types[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
                        storageView.filter.filterContent.text = titleFromRuleType(type: filterRuleType.RawValue(types[1]))
                    }
                    
                    ssdMediaListView?.changeFilterType(to: currentViewType)
                }
                filter.modalPresentationStyle = .overFullScreen
                filter.view.alpha = 0.0
                self.present(filter, animated: false) {
                    UIView.animate(withDuration: 0.2, delay: 0.0, options: [], animations: {
                        filter.view.alpha = 1.0
                    }, completion: nil)
                }
            }
            storageView.snp.makeConstraints { make in
                make.left.right.bottom.equalToSuperview()
                make.top.equalTo(16)
            }
            
            // Setup SSD Media List View
            setupSSDMediaListView()
            
        } else if listType == .phone {
            // Setup view for the phone media
            setupPhoneView()
            phoneView?.filterActionClosure = {
                // Setup filter action for phone media
                let filterTypes: Array<filterRuleType> = [.filter_type_all, .filter_type_photo, .filter_type_video]
                let views = ContentItem(sectionTitle: "View", itemTitles: ["Day", "Month", "Year"], itemTypes: [.filter_view_day, .filter_view_month, .filter_view_year])
                let types = ContentItem(sectionTitle: "Type", itemTitles: ["All Photos & Videos", "Photos Only", "Videos Only"], itemTypes: filterTypes)
                
                let filter = LexarActionSheetViewController()
                filter.filterData = [views, types]
                filter.actionSheetType = .filterTypes
                filter.ruleSelectedClosure = {[self] types in
                    let mmkv = LexarMMKVManager().MMKV_Module_Files()
                    if types.count > 0 {
                        mmkv.set(Int32(types[0]), forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
                        viewTypeChanged(viewType: Int32(types[0]))
                    }
                    if types.count > 1 {
                        mmkv.set(Int32(types[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
                        phoneView?.filterContent.text = titleFromRuleType(type: filterRuleType.RawValue(types[1]))
                    }
                    
                    mediaListView?.changeFilterType(to: currentViewType)
                }
                filter.modalPresentationStyle = .overFullScreen
                filter.view.alpha = 0
                self.present(filter, animated: false) {
                    UIView.animate(withDuration: 0.2, delay: 0.0, options: [], animations: {
                        filter.view.alpha = 1.0
                    }, completion: nil)
                }
            }
            
            // Setup Phone Media List View
            setupPhoneMediaListView()
        }
    }
    
    private func reloadDatasOnMainThread() {
        runOnMainThread { [self] in
            if listType == .drive {
                ssdMediaListView?.changeFilterType(to: currentViewType)
            } else {
                mediaListView?.changeFilterType(to: currentViewType)
            }
        }
    }
    
    private func isSupportAutoBackup() -> Bool {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
    }
    
    // 切换视图类型
    private  func viewTypeChanged(viewType: Int32) {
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
        mediaSections = []
        mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: currentViewType)
        reloadDatasOnMainThread()
    }
}
