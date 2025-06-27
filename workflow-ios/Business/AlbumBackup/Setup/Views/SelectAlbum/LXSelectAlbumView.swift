//
//  LXSelectAlbumView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/26.
//

import UIKit
import Photos

protocol LXSelectAlbumViewDelegate: AnyObject {
    func didGrantPhotoLibraryAccess()
    func didDenyPhotoLibraryAccess()
    func didLimitedPhotoLibraryAccess(albumCount: Int) // Updated with albumCount parameter
    
    /// 通知是否可以进行下一步（至少选择了一个相册）
    func albumSelectionDidChange(canProceed: Bool)
}

class LXSelectAlbumView: UIView, UICollectionViewDataSource, UICollectionViewDelegate {
    // 选择完相册的回调
    var selectAlbumsNextClosure: (() -> Void)?
    weak var delegate: LXSelectAlbumViewDelegate?
    private var pageSource: PageSource = .initialSetup
    // 存储所有选中的相册对应的 index
//    private var indexesOfSelectedAlbum: Set = [0]
    // [Remove First Required]
    private var indexesOfSelectedAlbum: Set<Int> = []
    // 存储相册数据源
    private var albumsWithAssets: [Album] = []
    private let itemSize = floor((kScreenWidth - (24 + 6) * 2 ) / 3)
    private var hasRequestedAlbums = false  // Flag to prevent multiple requests
    
    // 权限不足的 view
    private lazy var accessRestrictedView: LXAlbumAccessRestrictView = {
        return LXAlbumAccessRestrictView()
    }()
    
    // 图片数量为 0 的 view
    private lazy var emptyView: LXListEmptyView = {
        let emptyView = LXListEmptyView()
        emptyView.isHidden = true
        return emptyView
    }()
    
    // 头部 view （全选及选中的相册数量）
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
    
    // 展示相册的 CollectionView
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
        // Register LXAlbumItem cells
        collectionView.register(LXAlbumItem.self, forCellWithReuseIdentifier: "LXAlbumItem")
        
        return collectionView
    }()
    
    init(frame: CGRect, pageSource: PageSource) {
        self.pageSource = pageSource
        super.init(frame: frame)
        createSubViews()
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
    // 初始化选中的相册的下标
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
//            indexesOfSelectedAlbum.insert(0) // Assuming the first album is "Recents"
        }
        
//        // 判断下一步按钮能不能点
//        self.delegate?.albumSelectionDidChange(canProceed: !indexesOfSelectedAlbum.isEmpty)
        
        // 判断下一步按钮能不能点
        DispatchQueue.main.async {
            self.delegate?.albumSelectionDidChange(canProceed: !self.indexesOfSelectedAlbum.isEmpty)
        }
    }
    
    // 更新选中的 cell 区域
    private func updateVisibleCellsSelection() {
        let visibleIndexPaths = collection.allIndexPaths(collectionView: collection)
        for indexPath in visibleIndexPaths {
            if let cell = collection.cellForItem(at: indexPath) as? LXAlbumItem {
                let isSelected = indexesOfSelectedAlbum.contains(indexPath.item)
                cell.updateSelectionState(isSelected)
            }
        }
    }

    // 默认选中所有相册
    func loadAlbumsIfNeeded() {
        if albumsWithAssets.isEmpty {  // Ensure it only loads once
            requestAlbums()
        }
    }
    
    // 请求相册数据
    private func requestAlbums() {
        // Check if albums have already been requested
        guard !hasRequestedAlbums else {
            return
        }
            
        hasRequestedAlbums = true
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            if status == .authorized {
                // 允许完全访问
//                if self.pageSource == .initialSetup {
//                    self.albumsWithAssets = LXPhotosAccess.shared?.loadAlbums() ?? []
//                } else {
//                    self.albumsWithAssets = self.loadSavedAlbums() ?? []
//                }
//                self.initializeSelection()
                
                let oldAlbums = self.albumsWithAssets
                
//                // 加载新的 albums
//                let newAlbums: [Album]
//                if self.pageSource == .initialSetup {
//                    newAlbums = LXPhotosAccess.shared?.loadAlbums() ?? []
//                } else {
//                    newAlbums = self.loadSavedAlbums() ?? []
//                }
//                
//                // 比较是否和之前一样
//                let isSame = oldAlbums.count == newAlbums.count &&
//                zip(oldAlbums, newAlbums).allSatisfy { $0.localIdentifier == $1.localIdentifier }
//                
//                self.albumsWithAssets = newAlbums
//                
//                if !isSame {
//                    self.initializeSelection()
//                }
                
                // 新的获取逻辑（不影响 self.albumsWithAssets）
                let (newAlbums, savedAlbums) = self.pageSource == .initialSetup
                ? (LXPhotosAccess.shared?.loadAlbums() ?? [], nil)
                : self.getSavedAlbumsMerged()
                
                // 比较是否完全一致
                let isSame = oldAlbums.count == newAlbums.count &&
                zip(oldAlbums, newAlbums).allSatisfy { $0.localIdentifier == $1.localIdentifier }
                
                self.albumsWithAssets = newAlbums
                
                if !isSame {
                    self.initializeSelection()
                    if let saved = savedAlbums {
                        self.setIndexesForSavedAlbums(savedAlbums: saved)
                    } else {
                        self.setIndexes(select: true)
                    }
                }
                
                DispatchQueue.main.async {
                    self.delegate?.didGrantPhotoLibraryAccess()
                    self.cleanupRestrictedAccessView()
                    self.collection.reloadData()
                    self.updateAlbumHeaderSelectionState()
                    self.showEmptyViewIfNoAlbumsSelected()
                }
            } else {
                // 受限访问或无权限
                DispatchQueue.main.async {
                    self.delegate?.didDenyPhotoLibraryAccess()
                    self.addRestrictedAccessView()
                    self.emptyView.isHidden = true
                }
            }
        }
    }
    
    // 加载存储在本地的选中的相册数据 --deprected
    private func loadSavedAlbums() -> [Album] {
        if let savedAlbums = LXAlbumBackupSetManager.shared.getUserSelectedAlbumBackupAlbums() {
            let allAlbums = LXPhotosAccess.shared?.loadAlbums() ?? []
            self.albumsWithAssets = self.markSavedAlbumsAsSelected(allAlbums: allAlbums, savedAlbums: savedAlbums)
            self.setIndexesForSavedAlbums(savedAlbums: savedAlbums)
        } else {
            self.albumsWithAssets = LXPhotosAccess.shared?.loadAlbums() ?? []
            self.setIndexes(select: true)
        }
        return self.albumsWithAssets
    }
    
    private func getSavedAlbumsMerged() -> (albums: [Album], savedAlbums: [Album]?) {
        let allAlbums = LXPhotosAccess.shared?.loadAlbums() ?? []
        let savedAlbums = LXAlbumBackupSetManager.shared.getUserSelectedAlbumBackupAlbums()

        if let savedAlbums = savedAlbums {
            let merged = self.markSavedAlbumsAsSelected(allAlbums: allAlbums, savedAlbums: savedAlbums)
            return (merged, savedAlbums)
        } else {
            return (allAlbums, nil)
        }
    }
    
    
    // 读取到本地存储的选中的相册之后设置其选中状态标记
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
    
    // 读取到本地存储的选中的相册将其加入选中相册数组中
    private func setIndexesForSavedAlbums(savedAlbums: [Album]) {
        indexesOfSelectedAlbum.removeAll()
        for (index, album) in albumsWithAssets.enumerated() {
            if savedAlbums.contains(where: { $0.localIdentifier == album.localIdentifier }) {
                indexesOfSelectedAlbum.insert(index)
            }
        }
    }
    
    // 初始化下标set
    private func setIndexes(select: Bool) {
        if select {
            for idx in 0..<albumsWithAssets.count {
                indexesOfSelectedAlbum.insert(idx)
            }
        } else {
//            indexesOfSelectedAlbum = [0]
            indexesOfSelectedAlbum = []
        }
        
        // 判断下一步按钮能不能点
        DispatchQueue.main.async {
            self.delegate?.albumSelectionDidChange(canProceed: !self.indexesOfSelectedAlbum.isEmpty)
        }
        
//        // 判断下一步按钮能不能点
//        self.delegate?.albumSelectionDidChange(canProceed: !indexesOfSelectedAlbum.isEmpty)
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
//        if indexPath.item != 0 {
//            toggleSelection(at: indexPath.item)
//        } else {
//            // Re-select the first item if it's the mandatory album
//            collectionView.selectItem(at: indexPath, animated: false, scrollPosition: [])
//        }
        toggleSelection(at: indexPath.item)
    }
    
    private func toggleSelection(at index: Int) {
        // Prevent deselection of the first album (assumed to be "Recents")
//        if index == 0 {
//            // Ensure it remains selected, even if the user tries to deselect
//            indexesOfSelectedAlbum.insert(index)
//        } else {
//            // Toggle selection for other items
//            if indexesOfSelectedAlbum.contains(index) {
//                indexesOfSelectedAlbum.remove(index)
//            } else {
//                indexesOfSelectedAlbum.insert(index)
//            }
//        }
//        
        // Toggle selection for other items
        if indexesOfSelectedAlbum.contains(index) {
            indexesOfSelectedAlbum.remove(index)
        } else {
            indexesOfSelectedAlbum.insert(index)
        }
        
        // Update the selection state of the specific cell
        if let cell = collection.cellForItem(at: IndexPath(item: index, section: 0)) as? LXAlbumItem {
            let isSelected = indexesOfSelectedAlbum.contains(index)
            cell.updateSelectionState(isSelected) // Update only the selection indicator
        }
        
        // Update header and any other UI as necessary
        updateAlbumHeaderSelectionState()
        
//        // 判断下一步按钮能不能点
//        self.delegate?.albumSelectionDidChange(canProceed: !indexesOfSelectedAlbum.isEmpty)
        // 判断下一步按钮能不能点
        DispatchQueue.main.async {
            self.delegate?.albumSelectionDidChange(canProceed: !self.indexesOfSelectedAlbum.isEmpty)
        }
    }
    
    private func updateAlbumHeaderSelectionState() {
        let isAllSelected = indexesOfSelectedAlbum.count == albumsWithAssets.count
        albumHeader.synSelectButtonStatus(status: isAllSelected)
        updateAlbumHeaderDescription()
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "LXAlbumItem", for: indexPath) as! LXAlbumItem
        let album = albumsWithAssets[indexPath.row]
        
        if let coverAsset = album.coverAsset {
            LXPhotosAccess.shared?.getThumbnailImage(from: coverAsset, targetSize: CGSize(width: itemSize, height: itemSize)) { image in
                DispatchQueue.main.async {
                    let isSelected = self.indexesOfSelectedAlbum.contains(indexPath.item)
                    cell.configure(with: image, title: album.title, subtitle: "\(album.photoCount)", selected: isSelected)
                }
            }
        } else {
            // 如果没有封面，使用占位图
            let isSelected = indexesOfSelectedAlbum.contains(indexPath.item)
            cell.configure(with: UIImage(named: "listview_thumbImage_placeholder"), title: album.title, subtitle: "0", selected: isSelected)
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
        
        let indexArr = indexesOfSelectedAlbum.sorted()
        for item in indexArr {
            // Ensure the index is within bounds to prevent crashes
            if item >= 0 && item < albumsWithAssets.count {
                arr.append(albumsWithAssets[item])
            } else {
                print("Index \(item) is out of bounds for albumsWithAssets.")
            }
        }
        
        // Proceed only if arr is not empty
        guard !arr.isEmpty else {
            print("No valid albums selected.")
            return
        }
        if let selectPhotosNext = selectAlbumsNextClosure {
            LXAlbumBackupSetManager.shared.setSelectedAlbums(selectedAlbums: arr)
            selectPhotosNext()
        }
    }
        
    // MARK:-- AccessRestrictedView 处理
    @objc private func checkAuthorizationStatus() {
        hasRequestedAlbums = false
        requestAlbums()
    }
    
    private func addRestrictedAccessView() {
        accessRestrictedView.isHidden = false
    }

    private func cleanupRestrictedAccessView() {
        accessRestrictedView.isHidden = true
    }
    
    private func showEmptyViewIfNoAlbumsSelected() {
        let systemAlbums = LXPhotosAccess.shared?.loadAlbums() ?? []
        emptyView.isHidden = !systemAlbums.isEmpty
        self.albumHeader.isHidden = !emptyView.isHidden
        self.delegate?.didLimitedPhotoLibraryAccess(albumCount: systemAlbums.count)
    }
}

extension LXSelectAlbumView: UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: itemSize, height: itemSize + 52)
    }
}
