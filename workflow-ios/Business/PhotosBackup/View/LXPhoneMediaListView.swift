//
//  LXPhoneMediaListView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/19.
//

import UIKit
import Photos

//class LXPhoneMediaListView: UIView {
//    var desUrl: URL = URL(string: "-")!
//    var albums: [Album] = []
//    var mediaItems: [MediaItem] = []
//    var mediaSections: [MediaSection] = []
//    
//    var currentViewType: MediaViewType = .normal
//    var currentFilterType: filterRuleType = .filter_view_day
//    
//    // Closure to handle preview action
//    var didSelectItemClosure: ((IndexPath) -> Void)?
//    
//    private lazy var collectionView: UICollectionView = {
//        let layout = UICollectionViewFlowLayout()
//        layout.sectionInset = UIEdgeInsets(top: 8, left: 12, bottom: 0, right: 12)
//        layout.minimumInteritemSpacing = 2
//        layout.minimumLineSpacing = 2
//        layout.headerReferenceSize = CGSize(width: kScreenWidth, height: 34)
//
//
//        collectionView = UICollectionView(frame: CGRectZero, collectionViewLayout: layout)
//        collectionView.dataSource = self
//        collectionView.delegate = self
//        collectionView.isScrollEnabled = true
//        collectionView.isUserInteractionEnabled = true
//        collectionView.alwaysBounceVertical = true
//
//        // 注册单元格
//        collectionView.register(AlbumItem.self, forCellWithReuseIdentifier: "AlbumItem")
//        
//        // 注册头部视图
//        collectionView.register(LXPhotoCollectionViewCell.self, forCellWithReuseIdentifier: "LXPhotoCollectionViewCell")
//        collectionView.register(MediaHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "MediaHeaderView")
//
//        return collectionView
//    }()
//    
//    // 初始化方法
//    init(frame: CGRect, viewType: MediaViewType) {
//        super.init(frame: frame)
//        self.currentViewType = viewType
//        if self.currentViewType == .normal {
//            // normal模式，强制使用按天筛选
//            self.currentFilterType = .filter_view_day
//        }
//        
//        setupCollectionView()
//        requestAuthorizationAndLoadPhotos()
//    }
//    
//    required init?(coder: NSCoder) {
//        fatalError("init(coder:) has not been implemented")
//    }
//    
//    private func setupCollectionView() {
//        addSubview(collectionView)
//        collectionView.snp.makeConstraints { make in
//            make.left.right.equalTo(0)
//            make.bottom.equalTo(0)
//            make.top.equalTo(0)
//        }
//       
//    }
//    
//    // 设置 CollectionView 布局
//    private func configureLayout(for viewType: MediaViewType) {
//        let layout = collectionView.collectionViewLayout as! UICollectionViewFlowLayout
//        if viewType == .grouped {
//            layout.headerReferenceSize = CGSize(width: bounds.width, height: 44)
//        } else {
//            layout.headerReferenceSize = CGSize.zero
//        }
//    }
//    
//    // 请求权限并加载照片
//    private func requestAuthorizationAndLoadPhotos() {
//        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
//            guard let self = self else { return }
//            if granted {
//                self.loadPhotos()
//            } else {
//                print("没有访问相册的权限")
//            }
//        }
//    }
//    
//    // [异步]
//    func loadPhotos() {
//        // Get all albums
//        albums = LXPhotosAccess.shared.loadAlbums()
//        
//        // Fetch albums and assets asynchronously
//        LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums(albums: albums) { [weak self] mediaItems in
//            guard let self = self else { return }
//            
//            // Store the fetched media items
//            self.mediaItems = mediaItems
//            
//            // Filter and group the media items by view type if necessary
//            if self.currentViewType == .grouped {
//                self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: self.currentFilterType)
//            } else {
//                self.mediaSections = [MediaSection(title: "Normal", items: mediaItems)]
//            }
//            
//            // Update the collection view on the main thread
//            DispatchQueue.main.async {
//                self.updateCollectionView()
//            }
//        }
//    }
//    
//
//    private func updateCollectionView() {
//        // 此处编写更新UI的代码，例如重载CollectionView
//        DispatchQueue.main.async {
//            self.configureLayout(for: self.currentViewType)
//            self.collectionView.reloadData()
//        }
//    }
//    
//    // 修改当前的过滤类型并刷新视图
//    func changeFilterType(to newFilterType: filterRuleType) {
//        guard currentViewType == .grouped else { return }
//        currentFilterType = newFilterType
//        self.updateCollectionView()
//    }
//
//}
//
//
//extension LXPhoneMediaListView: UICollectionViewDelegate, UICollectionViewDataSource {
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
//        cell.configureMedia(mediaItem: mediaItem, targetSize: changeSize(), desUrl: desUrl)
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
//    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
//        // 年 视图点击切换月
////        if currentFilterType == .filter_view_year {
////            filterTypeChanged(viewType: 11)
////            return
////        }
//        // TODO 预览页面跳转
//        
//        if let didSelectItemClosure = didSelectItemClosure {
//            didSelectItemClosure(indexPath)
//        }
//    }
//}
//
//extension LXPhoneMediaListView: UICollectionViewDelegateFlowLayout {
//    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
//        return changeSize()
//    }
//    
//    func changeSize() -> CGSize {
//        switch currentFilterType {
//        case .filter_view_day:
//            let dayWidth = floor((kScreenWidth - 2 * 10 - 24) / 3)
//            return CGSize(width: dayWidth, height: dayWidth)
//        case .filter_view_month:
//            let monthWidth = floor((kScreenWidth - 2 * 8 - 24 ) / 4)
//            return CGSize(width: monthWidth, height: monthWidth)
//        case .filter_view_year:
//            let yearWidth = floor((kScreenWidth - 2 * 5 - 24 ) / 9)
//            return CGSize(width: yearWidth, height: yearWidth)
//        default:
//            let dayWidth = floor((kScreenWidth - 2 * 10 - 24) / 3)
//            return CGSize(width: dayWidth, height: dayWidth)
//        }
//    }
//    
//    // 切换视图类型
//    private func filterTypeChanged(viewType: Int32) {
//        switch viewType {
//        case 10:
//            currentFilterType = .filter_view_day
//        case 11:
//            currentFilterType = .filter_view_month
//        case 12:
//            currentFilterType = .filter_view_year
//        default:
//            break
//        }
//        mediaSections = []
//        mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: currentFilterType)
//        self.updateCollectionView()
//    }
//}


class LXPhoneMediaListView: LXMediaListBaseView {

    override init(frame: CGRect, viewType: MediaViewType) {
        super.init(frame: frame, viewType: viewType)
        if self.currentViewType == .normal {
            // In normal mode, always use the daily filter view
            self.currentFilterType = .filter_view_day
        }
        
        // Request authorization and load photos
        requestAuthorizationAndLoadPhotos()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // Method to load media from the phone's photo library
    override func loadMedia() {
        albums = LXPhotosAccess.shared.loadAlbums()
        
        // Logic to load media from the phone
        LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums(albums: albums) { [weak self] mediaItems in
            guard let self = self else { return }
            self.mediaItems = mediaItems
            
            // Group media by the selected view type
            self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: self.currentFilterType)
            
            // Filter and group the media items by view type if necessary
            if self.currentViewType == .grouped {
                self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: self.currentFilterType)
            } else {
                self.mediaSections = [MediaSection(title: "Normal", items: mediaItems)]
            }
            
            // Update the collection view on the main thread
            DispatchQueue.main.async {
                self.updateCollectionView()
            }
        }
    }
        
    // Request permission to access the photo library and load photos
    private func requestAuthorizationAndLoadPhotos() {
        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
            guard let self = self else { return }
            if granted {
                self.loadMedia() // Load photos after authorization is granted
            } else {
                print("No permission to access the photo library")
            }
        }
    }

    // Configures the cell with the correct media item
    override func configureCell(_ cell: LXPhotoCollectionViewCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        // First call the parent class's implementation
        super.configureCell(cell, with: mediaItem, at: indexPath)
        
        let targetSize = changeSize() // Calculate the appropriate size
        cell.configureMedia(mediaItem: mediaItem, targetSize: targetSize, desUrl: desUrl)
    }
}
