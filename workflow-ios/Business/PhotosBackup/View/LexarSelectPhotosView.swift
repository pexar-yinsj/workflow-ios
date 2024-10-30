//
//  LexarSelectPhotosView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import UIKit
import Photos

class LexarSelectPhotosView: UIView, UICollectionViewDataSource, UICollectionViewDelegate {
    var selectPhotosNextClosure: (([Album]) -> Void)?
    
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

    // Header view (no longer part of the collection view)
    private lazy var albumHeader: LXSelectAlbumHeader = {
        let header = LXSelectAlbumHeader()
        header.config(title: "Albums", description: "Selected \(indexesOfSelectedAlbum.count) albums", buttonTitle: "Select All")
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
        requestAlbums()
    }
    
    // Default init for when pageSource is not explicitly passed
    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
        requestAlbums()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }

//    private func requestAlbums() {
//        // 使用LXPhotosAccess单例请求照片库访问权限
//        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
//            guard let self = self else { return }
//            if granted {
//                if self.pageSource == .initialSetup {
//                    // 获取所有相册及图片
//                    self.albumsWithAssets = LXPhotosAccess.shared.loadAlbums()
//                    self.setIndexes(select: true) // Default select all in initial setup
//                } else if self.pageSource == .settingPage {
//                    // Retrieve previously saved user-selected albums
//                    if let savedAlbums = LXPhonePhotoBackupManager.shared.retriveUserSelectedPhotosBackupAlbums() {
//                        // Load all albums
//                        let allAlbums = LXPhotosAccess.shared.loadAlbums()
//                        // Filter and mark saved albums as selected
//                        self.albumsWithAssets = self.markSavedAlbumsAsSelected(allAlbums: allAlbums, savedAlbums: savedAlbums)
//                        self.setIndexesForSavedAlbums(savedAlbums: savedAlbums)
//                    } else {
//                        self.albumsWithAssets = LXPhotosAccess.shared.loadAlbums() // Load all if nothing is saved
//                        self.setIndexes(select: true)
//                    }
//                }
//                DispatchQueue.main.async {
//                    self.collection.reloadData()
//                    self.updateAlbumHeaderDescription() // Update description when data is loaded
//                }
//            } else {
//                print("没有访问相册的权限")
//            }
//        }
//    }
    
    private func initializeSelection() {
        indexesOfSelectedAlbum.insert(0) // Assuming the first album is "Recents"
    }
    
    private func updateVisibleCellsSelection() {
        collection.performBatchUpdates({
            let visibleIndexPaths = collection.indexPathsForVisibleItems
            for indexPath in visibleIndexPaths {
                if let cell = collection.cellForItem(at: indexPath) as? AlbumItem {
                    let isSelected = indexesOfSelectedAlbum.contains(indexPath.item)
                    cell.updateSelectionState(isSelected) // Update only the selection state
                }
            }
        }, completion: nil)
    }
    
    private func requestAlbums() {
        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
            guard let self = self else { return }
            if granted {
                self.albumsWithAssets = self.pageSource == .initialSetup ? LXPhotosAccess.shared.loadAlbums() : self.loadSavedAlbums()
                self.initializeSelection()
                DispatchQueue.main.async {
                    self.collection.reloadData()
                    self.updateAlbumHeaderDescription()
                }
            } else {
                print("没有访问相册的权限")
            }
        }
    }
    
    private func loadSavedAlbums() -> [Album] {
        if let savedAlbums = LXPhonePhotoBackupManager.shared.retriveUserSelectedPhotosBackupAlbums() {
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
        for savedAlbum in savedAlbums {
            if let index = updatedAlbums.firstIndex(where: { $0.localIdentifier == savedAlbum.localIdentifier }) {
                updatedAlbums[index].select = true // Mark this album as selected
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
    }
    
//    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
//        if indexPath.item == 0 { return }
//        if indexesOfSelectedAlbum.contains(indexPath.item) {
//            indexesOfSelectedAlbum.remove(indexPath.item)
//        } else {
//            indexesOfSelectedAlbum.insert(indexPath.item)
//        }
//        // 同步全选按钮状态
//        let isAllSelected = indexesOfSelectedAlbum.count == albumsWithAssets.count
//        albumHeader.synSelectButtonStatus(status: isAllSelected)
//        // 更新 descriptionLabel 文案，显示当前选中的相册数量
//        updateAlbumHeaderDescription()
//
//        collection.reloadItems(at: [indexPath])
//    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        toggleSelection(at: indexPath.item)
    }

//    func collectionView(_ collectionView: UICollectionView, didDeselectItemAt indexPath: IndexPath) {
//        toggleSelection(at: indexPath.item)
//    }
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
        updateSelectionState()
    }
    
    private func updateSelectionState() {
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
        albumHeader.updateDescriptionLabelText(with: "Selected \(indexesOfSelectedAlbum.count) albums")
    }

    func nextAction() {
        var arr: [Album] = []
        if actionSelectAll {
            arr = albumsWithAssets
        } else {
            let indexArr = indexesOfSelectedAlbum.sorted()
            for item in indexArr {
                arr.append(albumsWithAssets[item])
            }
        }
        processSelectedAlbums(assets: arr)
    }

    private func processSelectedAlbums(assets: [Album]) {
        LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(assets)
        
        if let selectPhotosNext = selectPhotosNextClosure {
            selectPhotosNext(assets)
        }
    }
}

extension LexarSelectPhotosView: UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: itemSize, height: itemSize + 52)
    }
}
