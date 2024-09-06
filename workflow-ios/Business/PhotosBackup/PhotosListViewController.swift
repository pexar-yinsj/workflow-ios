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
    
    var desUrl: URL!
    var albums: [Album] = []
    
    var mediaItems: [MediaItem] = []
    var mediaSections: [MediaSection] = []
    
    let topView = UIView()
    var storageView = StorageSummaryReusableView()
    var phoneView = filterView()
    var collectionView: UICollectionView!
    
    private let fileManager = FileManager.default
    
    override func viewDidLoad() {
        super.viewDidLoad()

        createSubViews()
    }
    
    private func createSubViews() {
        titleView.isHidden = true
        
        setupScrollViewAndCollectionView()
        
        loadData()
    }
    
    private func loadData() {
        mediaItems = []
        mediaSections = []
        
        if listType == .drive {
            if desUrl.startAccessingSecurityScopedResource() {
                defer {
                    desUrl.stopAccessingSecurityScopedResource()
                }
                loadMediaFromDisk(url: desUrl)
                mediaSections = PhotosBackupActions().groupMediaByViewType(mediaItems, viewType: currentViewType)
                collectionView.reloadData()
            }
        }
        
        if listType == .phone {
            loadMediaFromPhone()
            mediaSections = PhotosBackupActions().groupMediaByViewType(mediaItems, viewType: currentViewType)
            collectionView.reloadData()
        }
    }
    
    private func setupScrollViewAndCollectionView() {
        
        view.addSubview(topView)
        topView.snp.makeConstraints { make in
            make.left.top.right.equalToSuperview()
        }
        
        if listType == .drive {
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
                        mediaSections = []
                        mediaSections = PhotosBackupActions().groupMediaByViewType(mediaItems, viewType: currentViewType)
                    }
                    if types.count > 1 {
                        mmkv.set(Int32(types[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
                        
                        storageView.filter.filterContent.text = titleFromRuleType(type: filterRuleType.RawValue(types[1]))
                    }
                    
                    collectionView.reloadData()
                }
                filter.modalPresentationStyle = .overFullScreen
                self.present(filter, animated: true) {
                }
            }
            storageView.snp.makeConstraints { make in
                make.left.right.bottom.equalToSuperview()
                make.top.equalTo(16)
            }
        }
        
        if listType == .phone {
            topView.addSubview(phoneView)
            phoneView.filterActionClosure = {
                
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
                        mediaSections = []
                        mediaSections = PhotosBackupActions().groupMediaByViewType(mediaItems, viewType: currentViewType)
                    }
                    if types.count > 1 {
                        mmkv.set(Int32(types[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
                        
                        phoneView.filterContent.text = titleFromRuleType(type: filterRuleType.RawValue(types[1]))
                    }
                    
                    collectionView.reloadData()
                }
                filter.modalPresentationStyle = .overFullScreen
                self.present(filter, animated: true) {
                }
            }
            phoneView.snp.makeConstraints { make in
                make.top.bottom.equalToSuperview()
                make.left.equalTo(24)
                make.right.equalTo(-24)
            }
        }
        
        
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
        collectionView.register(MediaCell.self, forCellWithReuseIdentifier: "MediaCell")
        collectionView.register(MediaHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "MediaHeaderView")
        
        view.addSubview(collectionView)
        collectionView.snp.makeConstraints { make in
//            make.edges.equalToSuperview()
            make.left.right.equalToSuperview()
            make.top.equalTo(topView.snp.bottom)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom)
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
        
        collectionView.reloadData()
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
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "MediaCell", for: indexPath) as! MediaCell
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        
        if listType == .drive {
            if desUrl.startAccessingSecurityScopedResource() {
                if let url = mediaItem.imgUrl {
//                        let imageData = try Data(contentsOf: url)
                    let img = createThumbnail(from: url, targetSize: changeSize())
                    
                    runOnMainThread {
                        cell.imageView.image = img
                    }
                }
            }
        }
        
        if listType == .phone {
            if let asset = mediaItem.asset {
                createThumbnail(for: asset, targetSize: changeSize()) { img in
                    runOnMainThread {
                        cell.imageView.image = img
                    }
                }
            }
        }
        
        cell.selectionIndicator.isHidden = !mediaItem.isSelected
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
    
    func loadMediaFromDisk(url: URL) {
        do {
            let fileURLs = try fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
            for file in fileURLs {
                var isDirectory: ObjCBool = false
                if fileManager.fileExists(atPath: file.path, isDirectory: &isDirectory) {
                    if isDirectory.boolValue {
                        // 如果是目录，递归扫描
                        loadMediaFromDisk(url: file)
                    } else {
                        if PhotosBackupActions().isMediaFile(file) {
                            let creationDate = PhotosBackupActions().getCreationDate(from: file)
                            let mediaItem = MediaItem(asset: PHAsset(), imgUrl: file, creationDate: creationDate)
                            mediaItems.append(mediaItem)
                        }
                    }
                }
            }
            
        } catch  {
            print("Failed to load files from USB: \(error.localizedDescription)")
        }
    }
        
    func loadMediaFromPhone() {
        for album in albums {
            guard let assetCollection = fetchAlbum(with: album.localIdentifier) else { return }
            let assets = fetchAssets(in: assetCollection)
            for item in assets {
                let mediaItem = MediaItem(asset: item, imgUrl: URL(string: "-"), creationDate: item.creationDate ?? Date())
                mediaItems.append(mediaItem)
            }
        }
    }
    
}

extension PhotosListViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        var mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        mediaItem.isSelected.toggle()
        mediaSections[indexPath.section].items[indexPath.item] = mediaItem
        collectionView.reloadItems(at: [indexPath])
    }
    
//    func selectAllItems() {
//        for sectionIndex in mediaSections_drive.indices {
//            for itemIndex in mediaSections_drive[sectionIndex].items.indices {
//                mediaSections_drive[sectionIndex].items[itemIndex].isSelected = true
//            }
//        }
//        collectionView_drive.reloadData()
//    }
//
//    func deselectAllItems() {
//        for sectionIndex in mediaSections_drive.indices {
//            for itemIndex in mediaSections_drive[sectionIndex].items.indices {
//                mediaSections_drive[sectionIndex].items[itemIndex].isSelected = false
//            }
//        }
//        collectionView_drive.reloadData()
//    }
}

extension PhotosListViewController : UIScrollViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        if listType == .drive {
            let offsetY = scrollView.contentOffset.y
            if offsetY >= 0 {
                let offset = offsetY > 110 ? 110 : offsetY
                UIView.animate(withDuration: 0.5) {
                    self.topView.transform = CGAffineTransform(translationX: 0, y: -offset)
                    self.collectionView.transform = CGAffineTransform(translationX: 0, y: -offset)
                }
                view.layoutIfNeeded()
            }
        }
    }
}

class MediaCell: UICollectionViewCell {
    var imageView: UIImageView!
    var selectionIndicator: UIView!
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundColor = getLexarColor(type: .color_background0)
        imageView = UIImageView()
        imageView.layer.cornerRadius = 8
        contentView.addSubview(imageView)
        imageView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        
        selectionIndicator = UIView(frame: CGRect(x: 0, y: 0, width: 20, height: 20))
        selectionIndicator.backgroundColor = .blue
        selectionIndicator.isHidden = true
        contentView.addSubview(selectionIndicator)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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

