//
//  PhotosListViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/4.
//

import UIKit
import Photos

enum PhotosListType : Int {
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
    var phoneView : LXPhotoFilterView?
    var collectionView: UICollectionView!
    private var mediaListView: LXPhoneMediaListView?
    
    private let fileManager = FileManager.default
    
    override func viewDidLoad() {
        super.viewDidLoad()

        createSubViews()
        
        print(message: "generateBackupFolderName - \(LXPhonePhotoBackupManager.shared.generateBackupFolderName())")
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
       
        // 加载数据
        loadData()
        
//        // Call checkAndScanForUnbackedAssets to scan for unbacked assets
//        LXPhonePhotoBackupManager.shared.checkAndScanForUnbackedAssets(ssdURL: desUrl) { (unbackedAssets, totalSize, estimatedTime) in
//            // Check if there are any unbacked assets
//            if unbackedAssets.isEmpty {
//                print("[checkAndScanForUnbackedAssets]-- No unbacked assets found.")
//                return
//            }
//            
//            // If scanning is complete, print the results
//            print("[checkAndScanForUnbackedAssets]-- Found \(unbackedAssets.count) unbacked assets.")
//            print("[checkAndScanForUnbackedAssets]-- Total size of unbacked assets: \(totalSize) bytes.")
//            print("[checkAndScanForUnbackedAssets]-- Estimated time to backup: \(estimatedTime) seconds.")
//            
//            // Now that we have the unbacked assets, we can start the backup process
//            print("[checkAndScanForUnbackedAssets]-- Starting backup of unbacked assets...")
//            
//            if self.isSupportAutoBackup() {
//                print("[checkAndScanForUnbackedAssets]-- 自动备份")
//                
//                // Start the backup process using backupPhotosToSSD
//                LXPhonePhotoBackupManager.shared.backupPhotosToSSD_V2(unbackedAssets, forAlbum: PHAssetCollection(), diskPath: self.desUrl, progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed in
//                    // This is the progress handler that will get called as assets are being backed up
//                    print("[checkAndScanForUnbackedAssets]-- Backing up asset \(assetId) - Progress: \(progress * 100)%")
//                    print("[checkAndScanForUnbackedAssets]-- Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(speed) bytes/sec")
//                    
//                }, completion: { success, error in
//                    // Completion handler called when backup is done
//                    if success {
//                        print("[checkAndScanForUnbackedAssets]-- Backup completed successfully!")
//                        // Reload the data after the backup process is completed
//                        self.loadData()
//                    } else {
//                        if let error = error {
//                            print("[checkAndScanForUnbackedAssets]-- Backup failed with error: \(error.localizedDescription)")
//                        } else {
//                            print("[checkAndScanForUnbackedAssets]-- Backup failed.")
//                        }
//                        // Optionally, you can still refresh the data even if the backup fails
//                        self.loadData()
//                    }
//                })
//            } else {
//                print("[checkAndScanForUnbackedAssets]-- 非自动备份")
//            }
//        
//        }
    }
    
    private func createSubViews() {
        titleView.isHidden = true
        
        setupScrollViewAndCollectionView()
    }
    
    
    private func setupPhoneView() {
        
        // Snp手势冲突，TODO
        topPhoneView.frame = CGRectMake(0,0, self.view.width , 24)
        view.addSubview(topPhoneView)
        
        // 确定视图的位置和大小
        phoneView = LXPhotoFilterView(frame:  CGRectMake(12,topView.y + topView.height + 16, self.view.width - 24, 24))
        if let phoneView = phoneView {
            // 添加到视图控制器的视图中
            topPhoneView.addSubview(phoneView)
        }
    }
    
    private func setupMediaListView() {
        // 确定视图的位置和大小
        mediaListView = LXPhoneMediaListView(frame: CGRectMake(0,phoneView!.y + phoneView!.height, self.view.width, self.view.height - phoneView!.y + phoneView!.height),viewType: .grouped)
        
        if let mediaListView = mediaListView {
            // 添加到视图控制器的视图中
            view.addSubview(mediaListView)
        }
        
        mediaListView?.didSelectItemClosure = { [weak self] indexPath in
            guard let self = self, let mediaSections = self.mediaListView?.mediaSections else {
                print("Failed to retrieve media sections.")
                return
            }
            
            print("PhotosListViewController.didSelectItemClosure: \(indexPath)")
            
            let photoPreviewVC = LXPhotoPreviewViewController(
                mediaSourceType: .systemAlbum,
                mediaSections: mediaSections,
                initialIndex: indexPath
            )
            
            // Present the view controller
            photoPreviewVC.modalPresentationStyle = .fullScreen
            self.present(photoPreviewVC, animated: true)
        }

        // 如果需要改变过滤类型
        mediaListView?.changeFilterType(to: .filter_view_day)
    }
    
    func loadData() {
        mediaItems = []
        mediaSections = []
        
        if listType == .drive {
            let backupDiskURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
            let isResourceAccessible = backupDiskURL?.startAccessingSecurityScopedResource() ?? false
            
            // Ensuring the resource accessibility before proceeding
            guard isResourceAccessible else {
                print("Failed to access the resource.")
                return
            }
            
            loadExternalSSDMedia(ssdURL: desUrl)
        }
    }
    
    private func reloadDatasOnMainThread() {
        if listType == .drive {
            runOnMainThread { [self] in
                collectionView.reloadData()
            }
        }
        else if listType == .phone
        {
            runOnMainThread { [self] in
                mediaListView?.changeFilterType(to: currentViewType)
            }
        }
    }
    
    private func isSupportAutoBackup()-> Bool{
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
    }
    
    private func setupScrollViewAndCollectionView() {
        if listType == .drive {
            view.addSubview(topView)
            topView.snp.makeConstraints { make in
                make.left.top.right.equalToSuperview()
            }
            topView.addSubview(storageView)
            storageView.filterActionClosure = {
                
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
                    
                    collectionView.reloadData()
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
            
            
            // TODO:Comic
            let layout = UICollectionViewFlowLayout()
            layout.sectionHeadersPinToVisibleBounds = true
            layout.scrollDirection = .vertical
            layout.minimumInteritemSpacing = 2
            layout.minimumLineSpacing = 2
            layout.headerReferenceSize = CGSize(width: kScreenWidth, height: 44)
            //        layout.itemSize = CGSizeMake(itemSize, itemSize)
            layout.sectionInset = UIEdgeInsets(top: 8, left: 24, bottom: 0, right: 24)
            
            collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
            collectionView.backgroundColor = getLexarColor(type: .color_background0)
            collectionView.dataSource = self
            collectionView.delegate = self
            collectionView.showsHorizontalScrollIndicator = false
            collectionView.showsVerticalScrollIndicator = false
            collectionView.alwaysBounceVertical = true
//            collectionView.register(MediaCell.self, forCellWithReuseIdentifier: "MediaCell")
            collectionView.register(LXPhotoCollectionViewCell.self, forCellWithReuseIdentifier: "LXPhotoCollectionViewCell")
            collectionView.register(MediaHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "MediaHeaderView")
            
            view.addSubview(collectionView)
            collectionView.snp.makeConstraints { make in
                //            make.edges.equalToSuperview()
                make.left.right.equalToSuperview()
                make.top.equalTo(topView.snp.bottom)
                make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).offset(listType == .drive ? 100 : 0)
            }
        }
        
        else if listType == .phone {
            setupPhoneView()
            phoneView?.filterActionClosure = {
                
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
                
                
                // 弹出动体验优化
                filter.view.alpha = 0
                self.present(filter, animated: false) {
                    UIView.animate(withDuration: 0.2, delay: 0.0, options: [], animations: {
                        filter.view.alpha = 1.0
                    }, completion: nil)
                }
            }
            
            setupMediaListView()
        }
    }

}

extension PhotosListViewController: UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
            return changeSize()
        }
    
    func changeSize() -> CGSize {
        switch currentViewType {
        case .filter_view_day:
            let dayWidth = floor((kScreenWidth - 2 * 2 - (24 + 24) ) / 3)
            return CGSize(width: dayWidth, height: dayWidth)
        case .filter_view_month:
            let monthWidth = floor((kScreenWidth - 2 * 3 - (24 + 24) ) / 4)
            return CGSize(width: monthWidth, height: monthWidth)
        case .filter_view_year:
            let yearWidth = floor((kScreenWidth - 2 * 8 - (24 + 24) ) / 9)
            return CGSize(width: yearWidth, height: yearWidth)
        default:
            let dayWidth = floor((kScreenWidth - 2 * 2 - (24 + 24) ) / 3)
            return CGSize(width: dayWidth, height: dayWidth)
        }
    }
        
    // 切换视图类型
    func viewTypeChanged(viewType: Int32) {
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

extension PhotosListViewController: UICollectionViewDataSource {
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return mediaSections.count
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return mediaSections[section].items.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "LXPhotoCollectionViewCell", for: indexPath) as! LXPhotoCollectionViewCell
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        cell.configureExternalMedia(mediaItem: mediaItem, targetSize: changeSize(), desUrl: desUrl)
//        cell.configure(listType: listType, mediaItem: mediaItem, targetSize: changeSize(), desUrl: desUrl)
        
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        if kind == UICollectionView.elementKindSectionHeader {
            let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "MediaHeaderView", for: indexPath) as! MediaHeaderView
            header.titleLabel.text = mediaSections[indexPath.section].title
            return header
        }
        return UICollectionReusableView()
    }
    
//    func loadMediaFromDisk(url: URL) {
//        do {
//            let fileURLs = try fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
//            for file in fileURLs {
//                var isDirectory: ObjCBool = false
//                if fileManager.fileExists(atPath: file.path, isDirectory: &isDirectory) {
//                    if isDirectory.boolValue {
//                        // 如果是目录，递归扫描
//                        loadMediaFromDisk(url: file)
//                    } else {
//                        
//                        if file.absoluteString.contains(".livephoto") {
//                            PhotosBackupActions().readLivePhoto(from: file) { imgUrl, videoUrl, error in
//                                if let error = error {
//                                    print("Error extracting live photo resources: \(error.localizedDescription)")
//                                    return
//                                }
//                                
//                                if let imageURL = imgUrl {
//                                    print("Successfully extracted image URL: \(imageURL)")
//                                    // 可以使用 UIImage(contentsOfFile: imageURL.path) 来创建 UIImage 对象
//                                }
//                                
//                                if let videoURL = videoUrl {
//                                    print("Successfully extracted video URL: \(videoURL)")
//                                    // 可以使用 AVAsset(url: videoURL) 来创建 AVAsset 对象
//                                }
//                                
//                                
//                                let creationDate = PhotosBackupActions().getCreationDate(from: file)
//                                let mediaItem = MediaItem(asset: PHAsset(), imgUrl: imgUrl, creationDate: creationDate, videoUrl: videoUrl)
//                                print(message: "livephoto videoUrl \(videoUrl)")
//                                self.mediaItems.append(mediaItem)
//                            }
//                        } else if PhotosBackupActions().isMediaFile(file) {
//                            let creationDate = PhotosBackupActions().getCreationDate(from: file)
//                            let mediaItem = MediaItem(asset: PHAsset(), imgUrl: file, creationDate: creationDate)
//                            mediaItems.append(mediaItem)
//                        }
//                    }
//                }
//            }
//            
//        } catch  {
//            print("Failed to load files from USB: \(error.localizedDescription)")
//        }
//    }
        
    
//    private func loadExternalSSDMedia(ssdURL: URL) {
//        LXExternalSSDMediaAccess.shared.loadMediaFromDisk(url: ssdURL) { [weak self] mediaItems in
//            LXExternalSSDMediaAccess.shared.mediaItems = mediaItems
//            
//            // TODO:Comic
//            self?.mediaItems = mediaItems
//            self?.mediaSections = PhotosBackupActions().groupMediaByViewType(mediaItems, viewType: self!.currentViewType)
//            self?.reloadDatasOnMainThread()
//        }
//    }
    
    
    private func loadExternalSSDMedia(ssdURL: URL) {
        LXExternalSSDMediaAccess.shared.loadMediaFromDisk(url: ssdURL) { [weak self] mediaItems in
            defer {
                // TODO:Comic
//                ssdURL.stopAccessingSecurityScopedResource() // Ensure we stop accessing the resource after all operations are done
            }

            guard let strongSelf = self else {
                print("Self is nil after loading media from disk")
                return
            }

            strongSelf.mediaItems = mediaItems
            strongSelf.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: strongSelf.currentViewType)
            strongSelf.reloadDatasOnMainThread()
        }
    }
    
    
//    func loadMediaFromPhone() {
//        for album in albums {
//            guard let assetCollection = LXPhotosAccess.shared.fetchAlbum(with: album.localIdentifier) else { return }
//            let assets = LXPhotosAccess.shared.fetchAssets(in: assetCollection)
//            for item in assets {
//                let mediaItem = MediaItem(asset: item, imgUrl: URL(string: "-"), creationDate: item.creationDate ?? Date())
//                mediaItems.append(mediaItem)
//            }
//        }
//    }
    
}

extension PhotosListViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        // 年 视图点击切换月
        if currentViewType == .filter_view_year {
            viewTypeChanged(viewType: 11)
            return
        }
        // TODO 预览页面跳转
        print("PhotosListViewController.didSelectItemClosure: \(indexPath)")
        
        let photoPreviewVC = LXPhotoPreviewViewController(
            mediaSourceType: .externalSSD,
            mediaSections: mediaSections,
            initialIndex: indexPath
        )
        
        // Present the view controller
        photoPreviewVC.modalPresentationStyle = .fullScreen
        self.present(photoPreviewVC, animated: true)
        
    }
}

class MediaHeaderView: UICollectionReusableView {
    var titleLabel = UILabel()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundColor = getLexarColor(type: .color_background0)
        
        titleLabel.textColor = getLexarColor(type: .color_text3)
        titleLabel.font = getLexarFont(type: .font_body_semibold3)
        addSubview(titleLabel)
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.top.bottom.equalToSuperview()
            make.right.equalTo(-24)
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

