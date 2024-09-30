//
//  LXMediaListBaseView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/29.
//

import UIKit
import Photos

enum MediaViewType {
    case normal
    case grouped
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


class LXMediaListBaseView: UIView {
    // Shared properties
    var mediaItems: [MediaItem] = []
    var mediaSections: [MediaSection] = []
    
    var currentViewType: MediaViewType = .grouped
    var currentFilterType: filterRuleType = .filter_view_day
    
    // Closure to handle item selection
    var didSelectItemClosure: ((IndexPath) -> Void)?
    
    var desUrl: URL = URL(string: "-")!
    var albums: [Album] = []
   
    // Add a flag to track whether selection mode is enabled
    var isSelectable: Bool = false {
        didSet {
            collectionView.reloadData()
        }
    }


    // CollectionView is shared between the two views
    private(set) lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.sectionInset = UIEdgeInsets(top: 8, left: 12, bottom: 0, right: 12)
        layout.minimumInteritemSpacing = 2
        layout.minimumLineSpacing = 2
        layout.headerReferenceSize = CGSize(width: kScreenWidth, height: 44)
        
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.alwaysBounceVertical = true
        collectionView.register(LXPhotoCollectionViewCell.self, forCellWithReuseIdentifier: "LXPhotoCollectionViewCell")
        collectionView.register(MediaHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "MediaHeaderView")
        collectionView.allowsMultipleSelection = true
        
        return collectionView
    }()
    
    // Initialization
    init(frame: CGRect, viewType: MediaViewType) {
        super.init(frame: frame)
        self.currentViewType = viewType
        if self.currentViewType == .normal {
            // normal模式，强制使用按天筛选
            self.currentFilterType = .filter_view_day
        }
        setupCollectionView()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // Setup collection view layout and constraints
    private func setupCollectionView() {
        addSubview(collectionView)
        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }
    
    // 设置 CollectionView 布局
    private func configureLayout(for viewType: MediaViewType) {
        let layout = collectionView.collectionViewLayout as! UICollectionViewFlowLayout
        if viewType == .grouped {
            layout.headerReferenceSize = CGSize(width: bounds.width, height: 44)
        } else {
            layout.headerReferenceSize = CGSize.zero
        }
    }
    
    // Placeholder for subclasses to override
    func loadMedia() {
        fatalError("Subclasses should override this method to load media.")
    }
    
    // Update the collection view
    func updateCollectionView() {
        DispatchQueue.main.async {
            self.configureLayout(for: self.currentViewType)
            self.collectionView.reloadData()
        }
    }
    
    // Size calculation logic
    func changeSize() -> CGSize {
        switch currentFilterType {
        case .filter_view_day:
            let dayWidth = floor((kScreenWidth - 2 * 10 - 24) / 3)
            return CGSize(width: dayWidth, height: dayWidth)
        case .filter_view_month:
            let monthWidth = floor((kScreenWidth - 2 * 8 - 24 ) / 4)
            return CGSize(width: monthWidth, height: monthWidth)
        case .filter_view_year:
            let yearWidth = floor((kScreenWidth - 2 * 5 - 24 ) / 9)
            return CGSize(width: yearWidth, height: yearWidth)
        default:
            let dayWidth = floor((kScreenWidth - 2 * 10 - 24) / 3)
            return CGSize(width: dayWidth, height: dayWidth)
        }
    }
    
    // Update `configureCell` to handle selection mode
    func configureCell(_ cell: LXPhotoCollectionViewCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        // Pass the selection mode state to the cell
        cell.updateSelectionMode(isSelectable: isSelectable)
    }
    
    // Method to toggle selection mode
    func toggleSelectionMode() {
        isSelectable.toggle()
        collectionView.reloadData()
    }
    
    
    // 修改当前的过滤类型并刷新视图
    func changeFilterType(to newFilterType: filterRuleType) {
        guard currentViewType == .grouped else { return }
        currentFilterType = newFilterType
        
        self.updateCollectionView()
    }
    
    // 切换视图类型
    private func filterTypeChanged(viewType: Int32) {
        switch viewType {
        case 10:
            currentFilterType = .filter_view_day
        case 11:
            currentFilterType = .filter_view_month
        case 12:
            currentFilterType = .filter_view_year
        default:
            break
        }
        mediaSections = []
        mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: currentFilterType)
        self.updateCollectionView()
    }
}

extension LXMediaListBaseView: UICollectionViewDelegate, UICollectionViewDataSource ,UICollectionViewDelegateFlowLayout{
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return mediaSections.count
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return mediaSections[section].items.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "LXPhotoCollectionViewCell", for: indexPath) as! LXPhotoCollectionViewCell
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        if isSelectable{
            cell.updateSelection(isSelected: mediaItem.isSelected)
        }
        configureCell(cell, with: mediaItem, at: indexPath)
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
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if isSelectable {
            // If in selection mode, toggle the selected state of the item
            // TODO:Comic
//            mediaItem.isSelected.toggle()
            // Directly update the data source
            mediaSections[indexPath.section].items[indexPath.item].isSelected.toggle()
            let cell = collectionView.cellForItem(at: indexPath) as! LXPhotoCollectionViewCell
//            cell.updateSelection(isSelected: mediaItem.isSelected)
            cell.updateSelection(isSelected: mediaSections[indexPath.section].items[indexPath.item].isSelected)
//            collectionView.reloadItems(at: [indexPath]) // Reload the specific cell to update the selection state
        } else {
            // If not in selection mode, proceed with normal behavior (e.g., opening or previewing the media)
            didSelectItemClosure?(indexPath) // Execute any defined closure for normal selection mode
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return changeSize()
    }
        
}
