//
//  LexarSelectPhotosView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import UIKit
import Photos

protocol LexarSelectPhotosViewDelegate: AnyObject {
    func didGrantPhotoLibraryAccess()
    func didDenyPhotoLibraryAccess()
    func didLimitedPhotoLibraryAccess(albumCount: Int) // Updated with albumCount parameter
}

class LexarSelectPhotosView: UIView, UICollectionViewDataSource, UICollectionViewDelegate {
    var selectPhotosNextClosure: (([Album]) -> Void)?
    
    weak var delegate: LexarSelectPhotosViewDelegate?
    
    private var pageSource: PageSource = .initialSetup
    // 全选
    private var actionSelectAll: Bool = false
    // 选中的相册index
    private var indexesOfSelectedAlbum: Set = [0]
    // 相册数据源
    private var albumsWithAssets: [Album] = []
    
    private let itemSize = floor((kScreenWidth - (24 + 6) * 2 ) / 3)
    
    // Track if selection mode is active
    private var isSelectionModeActive: Bool = false
    
    var hasRequestedAlbums = false  // Flag to prevent multiple requests
    
    // Access Restricted View
    private lazy var accessRestrictedView: LXAccessRestrictedView = {
        return LXAccessRestrictedView()
    }()
    
    private lazy var emptyView: LXListEmptyView = {
        let emptyView = LXListEmptyView()
        emptyView.isHidden = true
        return emptyView
    }()
    
    var dynamicHeight: CGFloat {
        let itemHeight = itemSize + 54 // 每个单元格的高度
        let numberOfRows: CGFloat = 2
        let headerHeight: CGFloat = 50 // albumHeader 高度
        let headerOffset: CGFloat = 16 // header 下方的偏移量
        
        // 总高度包括 header、高度偏移量以及两行 collection view item 的高度
        return headerHeight + headerOffset + (numberOfRows * itemHeight)
    }
    
    // Header view (no longer part of the collection view)
    private lazy var albumHeader: LXSelectAlbumHeader = {
        let header = LXSelectAlbumHeader()
        header.config(title: "app_album_albums".lx_localized(), description: String(format:  "app_album_selected_albums_tip".lx_localized(), (indexesOfSelectedAlbum.count)), buttonTitle: "app_album_select_all".lx_localized())
        header.selectAllClosure = { [weak self] selectAll in
            guard let self = self else { return }
            self.setIndexes(select: selectAll)
            self.updateAlbumHeaderDescription()
            self.updateVisibleCellsSelection()   // Update selection icons only
        }
        return header
    }()
    
    private lazy var collection: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.itemSize = CGSize(width: itemSize, height: itemSize + 52)
        layout.sectionInset = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
        layout.minimumInteritemSpacing = 2
        layout.minimumLineSpacing = 2
        
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.backgroundColor = getLexarColor(type: .color_background0)
        collectionView.allowsMultipleSelection = true
        collectionView.showsVerticalScrollIndicator = false
        // Register AlbumItem cells
        collectionView.register(AlbumItem.self, forCellWithReuseIdentifier: "AlbumItem")
        
        return collectionView
    }()
    
    // Custom initializer that accepts pageSource
    init(frame: CGRect, pageSource: PageSource) {
        self.pageSource = pageSource
        super.init(frame: frame)
        createSubViews()
    }
    
    // Default init for when pageSource is not explicitly passed
    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
    private func initializeSelection() {
        if self.pageSource == .initialSetup
        {
            //首次 默认全选所有相册
            for index in 0..<albumsWithAssets.count {
                indexesOfSelectedAlbum.insert(index)
            }
        }
        else
        {
            //非首次 只插入最近一个
            indexesOfSelectedAlbum.insert(0) // Assuming the first album is "Recents"
        }
    }
        
    private func updateVisibleCellsSelection() {
        let visibleIndexPaths = collection.indexPathsForVisibleItems
        for indexPath in visibleIndexPaths {
            if let cell = collection.cellForItem(at: indexPath) as? AlbumItem {
                let isSelected = indexesOfSelectedAlbum.contains(indexPath.item)
                cell.updateSelectionState(isSelected)
            }
        }
    }
    
    func loadAlbumsIfNeeded() {
        if albumsWithAssets.isEmpty {  // Ensure it only loads once
            requestAlbums()
        }
    }
    
    private func requestAlbums() {
        // Check if albums have already been requested
        guard !hasRequestedAlbums else {
            // If albums were already requested, check if either emptyView or accessRestrictedView is visible
            // TODO:Comic 这里晚点再想想如何设置
//            if !emptyView.isHidden || !accessRestrictedView.isHidden {
//                self.delegate?.didDenyPhotoLibraryAccess()
//            }
            return
        }
            
        hasRequestedAlbums = true
        print(message: "[LexarSelectPhotosView]--requestAlbums--hasRequestedAlbums")
        
        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
            guard let self = self else { return }
            if granted {
                self.albumsWithAssets = self.pageSource == .initialSetup ? LXPhotosAccess.shared.loadAlbums() : self.loadSavedAlbums()
                self.initializeSelection()
                DispatchQueue.main.async {
                    self.delegate?.didGrantPhotoLibraryAccess()
                    self.cleanupRestrictedAccessView()
                    self.collection.reloadData()
                    self.updateAlbumHeaderSelectionState()
                    self.showEmptyViewIfNoAlbumsSelected()
                }
            } else {
                print("没有访问相册的权限")
                // Show restricted access view if permissions are denied
                DispatchQueue.main.async {
                    self.delegate?.didDenyPhotoLibraryAccess()
                    self.addRestrictedAccessView()
                    self.emptyView.isHidden = true
                }
            }
        }
    }
    
    private func loadSavedAlbums() -> [Album] {
        if let savedAlbums = LXPhotoBackupManager.shared.retriveUserSelectedPhotosBackupAlbums() {
            let allAlbums = LXPhotosAccess.shared.loadAlbums()
            self.albumsWithAssets = self.markSavedAlbumsAsSelected(allAlbums: allAlbums, savedAlbums: savedAlbums)
            self.setIndexesForSavedAlbums(savedAlbums: savedAlbums)
        } else {
            self.albumsWithAssets = LXPhotosAccess.shared.loadAlbums()
            self.setIndexes(select: true)
        }
        return self.albumsWithAssets
    }
    
    private func markSavedAlbumsAsSelected(allAlbums: [Album], savedAlbums: [Album]) -> [Album] {
        var updatedAlbums = allAlbums
        
        for (index, album) in updatedAlbums.enumerated() {
            if savedAlbums.contains(where: { $0.localIdentifier == album.localIdentifier }) {
                // 如果在 savedAlbums 中，设置 select 为 true
                updatedAlbums[index].select = true
            } else {
                // 如果不在 savedAlbums 中，设置 select 为 false
                updatedAlbums[index].select = false
            }
        }
        return updatedAlbums
    }
    
    private func setIndexesForSavedAlbums(savedAlbums: [Album]) {
        indexesOfSelectedAlbum.removeAll()
        for (index, album) in albumsWithAssets.enumerated() {
            if savedAlbums.contains(where: { $0.localIdentifier == album.localIdentifier }) {
                indexesOfSelectedAlbum.insert(index)
            }
        }
    }
    
    /// 初始化 下标set
    private func setIndexes(select: Bool) {
        if select {
            for idx in 0..<albumsWithAssets.count {
                indexesOfSelectedAlbum.insert(idx)
            }
        } else {
            indexesOfSelectedAlbum = [0]
        }
    }
    
    private func createSubViews() {
        addSubview(albumHeader)
        addSubview(collection)
        addSubview(emptyView)
        
        self.backgroundColor = getLexarColor(type: .color_background0)
        
        // Setup header constraints (fixed at top)
        albumHeader.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(0)
            make.left.right.equalToSuperview().inset(0)
            make.height.equalTo(50) // Adjust header height as needed
        }
        
        // Calculate the required height for two rows
        let itemHeight = itemSize + 54
        let numberOfRows: CGFloat = 2
        let totalHeight = (numberOfRows * itemHeight)
        
        // Setup collection view constraints (starts below the header)
        collection.snp.makeConstraints { make in
            make.top.equalTo(albumHeader.snp.bottom).offset(16)
            make.left.right.bottom.equalToSuperview().inset(0)
            make.height.equalTo(totalHeight) // Set height for two rows
        }
        
        emptyView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        setupAuthorizationObserver()
        // Set up the access restricted view (initially hidden)
        addSubview(accessRestrictedView)
        accessRestrictedView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        accessRestrictedView.isHidden = true
    }
    
    
    // Setup authorization observer to handle permissions dynamically
    private func setupAuthorizationObserver() {
        NotificationCenter.default.addObserver(self, selector: #selector(checkAuthorizationStatus), name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        toggleSelection(at: indexPath.item)
    }
    
    func collectionView(_ collectionView: UICollectionView, didDeselectItemAt indexPath: IndexPath) {
        if indexPath.item != 0 {
            toggleSelection(at: indexPath.item)
        } else {
            // Re-select the first item if it's the mandatory album
            collectionView.selectItem(at: indexPath, animated: false, scrollPosition: [])
        }
    }
    
    private func toggleSelection(at index: Int) {
        // Prevent deselection of the first album (assumed to be "Recents")
        if index == 0 {
            // Ensure it remains selected, even if the user tries to deselect
            indexesOfSelectedAlbum.insert(index)
        } else {
            // Toggle selection for other items
            if indexesOfSelectedAlbum.contains(index) {
                indexesOfSelectedAlbum.remove(index)
            } else {
                indexesOfSelectedAlbum.insert(index)
            }
        }
        
        // Update the selection state of the specific cell
        if let cell = collection.cellForItem(at: IndexPath(item: index, section: 0)) as? AlbumItem {
            let isSelected = indexesOfSelectedAlbum.contains(index)
            cell.updateSelectionState(isSelected) // Update only the selection indicator
        }
        
        // Update header and any other UI as necessary
        updateAlbumHeaderSelectionState()
    }
    
    private func updateAlbumHeaderSelectionState() {
        let isAllSelected = indexesOfSelectedAlbum.count == albumsWithAssets.count
        albumHeader.synSelectButtonStatus(status: isAllSelected)
        updateAlbumHeaderDescription()
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "AlbumItem", for: indexPath) as! AlbumItem
        let album = albumsWithAssets[indexPath.row]
        if let collection = LXPhotosAccess.shared.fetchAlbum(with: album.localIdentifier) {
            let assets = LXPhotosAccess.shared.fetchAssets(in: collection)
            if let lastAsset = assets.first {
                LXPhotosAccess.shared.getThumbnailImage(from: lastAsset, targetSize: CGSizeMake(itemSize, itemSize)) { image in
                    DispatchQueue.main.async {
                        if let img = image {
                            let isSelected = self.indexesOfSelectedAlbum.contains(indexPath.item)
                            cell.configure(with: img, title: album.title, subtitle: String(assets.count), selected: isSelected)
                        }
                    }
                }
            }
        }
        return cell
    }
    
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 1
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return albumsWithAssets.count
    }
    
    private func updateAlbumHeaderDescription() {
        // 给个数字符加粗
        let fullStr = String(format:  "app_album_selected_albums_tip".lx_localized(), (indexesOfSelectedAlbum.count))
        let boldStr = String(format:  "%d", (indexesOfSelectedAlbum.count))
        
        let fullText = NSMutableAttributedString(string: fullStr)
        let regularFont = UIFont.systemFont(ofSize: 15)
        let boldFont = UIFont.boldSystemFont(ofSize: 15)
        fullText.addAttribute(.font, value: regularFont, range: NSRange(location: 0, length: fullStr.count))
        if let range = fullStr.range(of: boldStr) {
            let nsRange = NSRange(range, in: fullStr)
            fullText.addAttribute(.font, value: boldFont, range: nsRange)
            albumHeader.updateDescriptionLabelText(with: fullText)
        }
    }
    
    func nextAction() {
        var arr: [Album] = []
        
        // Ensure albumsWithAssets is not empty before proceeding
        guard !albumsWithAssets.isEmpty else {
            print("No albums available.")
            return
        }
        
        if actionSelectAll {
            arr = albumsWithAssets
        } else {
            let indexArr = indexesOfSelectedAlbum.sorted()
            for item in indexArr {
                // Ensure the index is within bounds to prevent crashes
                if item >= 0 && item < albumsWithAssets.count {
                    arr.append(albumsWithAssets[item])
                } else {
                    print("Index \(item) is out of bounds for albumsWithAssets.")
                }
            }
        }
        
        // Proceed only if arr is not empty
        guard !arr.isEmpty else {
            print("No valid albums selected.")
            return
        }
        
        processSelectedAlbums(assets: arr)
    }
    
    private func processSelectedAlbums(assets: [Album]) {
        LXPhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(assets)
        
        if let selectPhotosNext = selectPhotosNextClosure {
            selectPhotosNext(assets)
        }
    }
    
    // MARK:-- AccessRestrictedView 处理
    @objc private func checkAuthorizationStatus() {
        requestAlbums()
    }
    
    private func addRestrictedAccessView() {
        accessRestrictedView.isHidden = false
    }

    private func cleanupRestrictedAccessView() {
        accessRestrictedView.isHidden = true
    }
    
    private func showEmptyViewIfNoAlbumsSelected() {
        // Load system albums and check if either albumsWithAssets or systemAlbums is empty
        let systemAlbums = LXPhotosAccess.shared.loadAlbums()
        
        // Show emptyView if both are empty
        emptyView.isHidden = !systemAlbums.isEmpty
        
        self.albumHeader.isHidden = !emptyView.isHidden
        
        self.delegate?.didLimitedPhotoLibraryAccess(albumCount: systemAlbums.count)
    }
}

extension LexarSelectPhotosView: UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: itemSize, height: itemSize + 52)
    }
}
