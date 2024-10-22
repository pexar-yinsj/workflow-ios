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
    
    private let itemSize = floor((kScreenWidth - (11 + 12) * 2 ) / 3)
    
    private var header = AlbumHeader()
    
//    private lazy var desLabel: UILabel = {
//        let label = UILabel()
//        label.text = "Select the albums you want to back up"
//        label.textColor = getLexarColor(type: .color_text0)
//        label.font = getLexarFont(type: .font_body_semibold2)
//        label.textAlignment = .left
//        label.numberOfLines = 0
//        return label
//    }()
    
    private lazy var collection: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.itemSize = CGSize(width: itemSize, height: itemSize + 54)
//        layout.sectionInset = UIEdgeInsets(top: 20, left: 24, bottom: 20, right: 24)
        layout.sectionInset = UIEdgeInsets(top: 8, left: 12, bottom: 0, right: 12)
        layout.minimumInteritemSpacing = 2
        layout.minimumLineSpacing = 2
        layout.headerReferenceSize = CGSize(width: kScreenWidth, height: 34)
        
        collection = UICollectionView(frame: CGRectZero, collectionViewLayout: layout)
        collection.dataSource = self
        collection.delegate = self

        // 注册单元格
        collection.register(AlbumItem.self, forCellWithReuseIdentifier: "AlbumItem")
        
        // 注册头部视图
        collection.register(AlbumHeader.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "AlbumHeader")

        return collection
    }()
    
//    lazy var nextButton: UIButton = {
//        let btnTitle = pageSource == .settingPage ? "Confirm" : "Next"
//        let btn = getLexarPriaryButton(title: btnTitle, sizeType: .s_large)
//        btn.isEnabled = true
//        btn.addTarget(self, action: #selector(nextAction), for: .touchUpInside)
//        return btn
//    }()
    
    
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

    private func requestAlbums() {
        // 使用LXPhotosAccess单例请求照片库访问权限
        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
            guard let self = self else { return }
            if granted {
                if self.pageSource == .initialSetup {
                    // 获取所有相册及图片
                    self.albumsWithAssets = LXPhotosAccess.shared.loadAlbums()
                    self.setIndexes(select: true) // Default select all in initial setup
                } else if self.pageSource == .settingPage {
                    // Retrieve previously saved user-selected albums
                    if let savedAlbums = LXPhonePhotoBackupManager.shared.retriveUserSelectedPhotosBackupAlbums() {
                        // Load all albums
                        let allAlbums = LXPhotosAccess.shared.loadAlbums()
                        // Filter and mark saved albums as selected
                        self.albumsWithAssets = self.markSavedAlbumsAsSelected(allAlbums: allAlbums, savedAlbums: savedAlbums)
                        self.setIndexesForSavedAlbums(savedAlbums: savedAlbums)
                    } else {
                        self.albumsWithAssets = LXPhotosAccess.shared.loadAlbums() // Load all if nothing is saved
                        self.setIndexes(select: true)
                    }
                }
                DispatchQueue.main.async {
                    self.collection.reloadData()
                }
            } else {
                print("没有访问相册的权限")
            }
        }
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
//        addSubview(desLabel)
        addSubview(collection)
//        addSubview(nextButton)
        
        self.backgroundColor = .white
        
//        desLabel.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.top.equalTo(32)
//        }
//        
//        nextButton.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.bottom.equalTo(-34)
//            make.height.equalTo(52)
//        }
        
        collection.snp.makeConstraints { make in
            make.left.right.equalTo(0)
//            make.bottom.equalTo(nextButton.snp.top).offset(-8)
//            make.top.equalTo(desLabel.snp.bottom).offset(26)
            make.top.bottom.equalTo(0)
        }
        
//        let btnTitle = pageSource == .settingPage ? "Confirm" : "Next"
//        nextButton.setTitle(btnTitle, for: .normal)
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if indexPath.item == 0 {return}
        if indexesOfSelectedAlbum.contains(indexPath.item) {
            indexesOfSelectedAlbum.remove(indexPath.item)
        } else {
            indexesOfSelectedAlbum.insert(indexPath.item)
        }
        // 同步全选按钮状态
        header.synSelectButtonStatus(status: indexesOfSelectedAlbum.count == albumsWithAssets.count)
        
        collection.reloadItems(at: [indexPath])
    }
    
//    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
//        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "AlbumItem", for: indexPath) as! AlbumItem
//        let album = albumsWithAssets[indexPath.row]
//        if let collection = LXPhotosAccess.shared.fetchAlbum(with: album.localIdentifier) {
//            let assets = LXPhotosAccess.shared.fetchAssets(in: collection)
//            if let lastAsset = assets.first {
//                LXPhotosAccess.shared.getThumbnailImage(from: lastAsset, targetSize: CGSizeMake(itemSize, itemSize)) { image in
//                    DispatchQueue.main.async {
//                        if let img = image {
//                            var select = album.select
//                            if self.indexesOfSelectedAlbum.contains(indexPath.item) {
//                                select = true
//                            }
//                            cell.configure(with: img, title: album.title, subtitle: String(assets.count), selected: select)
//                        }
//                    }
//                }
//            }
//        }
//        return cell
//    }
    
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

    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        if kind == UICollectionView.elementKindSectionHeader {
            header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "AlbumHeader", for: indexPath) as! AlbumHeader
            header.config(title: "Album", buttonTitle: "Select All")
            header.selectAllClosure = { [self] selectAll in
                setIndexes(select: selectAll)
                collection.reloadData()
            }
            return header
        }
        return UICollectionReusableView()
    }
    
    private func updateSelectAlbums() {
        
    }
    
    // 替换后的 nextAction 方法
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
        
        // 调用新的方法处理逻辑
        processSelectedAlbums(assets: arr)
    }
    
    // 处理相册选择逻辑的方法
    private func processSelectedAlbums(assets: [Album]) {
        LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(assets)
    }
    
    
//    @objc private func nextAction() {
//        var selectedAlbums: [Album] = []
//        
//        let indexArr = indexesOfSelectedAlbum.sorted()
//        for item in indexArr {
//            selectedAlbums.append(albumsWithAssets[item])
//        }
//        
//        if let next = selectPhotosNextClosure {
//            next(selectedAlbums)
//        }
//        
//        if pageSource == .settingPage {
//            // Save selected albums if we are in the settingPage
//            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(selectedAlbums)
//        }
//    }
}


extension LexarSelectPhotosView: UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: itemSize, height: itemSize + 54)
    }
    
}
