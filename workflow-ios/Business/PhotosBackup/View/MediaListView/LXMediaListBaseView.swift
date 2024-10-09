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


class LXMediaListBaseView: UIView, LXPhotoFilterViewDelegate {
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
    var isSelectable: Bool {
        get { return filterView.isSelectable }
        set {
            filterView.isSelectable = newValue
            collectionView.reloadData()
        }
    }
    
    // TODO:Comic
    public var listType: PhotosListType = .drive
    
    // UI elements for filtering and displaying information
    let topView = UIView()
    var storageView = LXStorageSummaryView() // For the Backup Drive
    var filterView = LXPhotoFilterView()        // Used for both Backup Drive and Phone


    // CollectionView is shared between the two views
    private(set) lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.sectionInset = UIEdgeInsets(top: 8, left: 24, bottom: 0, right: 24)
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
        
        // Add long press gesture recognizer to the collection view
        let longPressRecognizer = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
        collectionView.addGestureRecognizer(longPressRecognizer)
        
        return collectionView
    }()
    
    // Updated initializer with `listType` parameter
    init(frame: CGRect, viewType: MediaViewType, listType: PhotosListType) {
        self.listType = listType
        super.init(frame: frame)
        self.currentViewType = viewType
        if self.currentViewType == .normal {
            // normal模式，强制使用按天筛选
            self.currentFilterType = .filter_view_day
        }
        
        filterView.delegate = self
        
        // First, setup the top view
        setupTopViewForListType() // This needs to be called first
        
        // Then setup the collection view
        setupCollectionView()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        // Ensure topView gets laid out before we calculate its frame size
        layoutTopViewForListType()
        collectionView.frame = CGRect(x: 0, y: topView.frame.maxY, width: bounds.width, height: bounds.height - topView.frame.maxY)
    }
    
    // Setup collection view layout and constraints
    private func setupCollectionView() {
        addSubview(collectionView)
        collectionView.frame = CGRect(x: 0, y: topView.frame.maxY, width: bounds.width, height: bounds.height - topView.frame.maxY)
    }
    
    // Setup top view with storage and filter views
    private func setupTopViewForListType() {
        if self.listType == .drive {
            // drive
//            topView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 140)
//            storageView.frame = CGRect(x: 24, y: 0, width: topView.bounds.width - 24, height: 102)
//            filterView.frame = CGRect(x: 24, y: storageView.y + storageView.height + 8, width: topView.bounds.width - 48, height: 24)
            
            topView.addSubview(storageView)
            topView.addSubview(filterView)
        } else {
            // phone
//            topView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 40)
//            filterView.frame = CGRect(x: 24, y: 16, width: topView.bounds.width - 48, height: 24)
            topView.addSubview(filterView)
        }
        addSubview(topView)
    }
    
    private func layoutTopViewForListType() {
        if self.listType == .drive {
            // If filterView is hidden, don't account for its height
            if filterView.isHidden {
                topView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 102)
                storageView.frame = CGRect(x: 24, y: 0, width: topView.bounds.width - 48, height: 102)
            } else {
                topView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 140)
                storageView.frame = CGRect(x: 24, y: 0, width: topView.bounds.width - 48, height: 102)
                filterView.frame = CGRect(x: 24, y: storageView.frame.maxY + 8, width: topView.bounds.width - 48, height: 24)
            }
        } else {
            // phone
            if filterView.isHidden {
                // Set topView to smaller height if filterView is hidden
                topView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 16)
            } else {
                // Normal layout when filterView is shown
                topView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 40)
                filterView.frame = CGRect(x: 24, y: 16, width: topView.bounds.width - 48, height: 24)
            }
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
    
    // Method to clear all selected items
//    func clearSelectedItems() {
//        for (sectionIndex, section) in mediaSections.enumerated() {
//            for (itemIndex, _) in section.items.enumerated() {
//                mediaSections[sectionIndex].items[itemIndex].isSelected = false // Reset selection for each item
//            }
//        }
//        
//        updateCollectionView()
//        filterView.selectedCount = 0 // Reset the selected count in the filter view
//    }
    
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
            let dayWidth = floor((kScreenWidth - 2 * 10 - 48) / 3)
            return CGSize(width: dayWidth, height: dayWidth)
        case .filter_view_month:
            let monthWidth = floor((kScreenWidth - 2 * 8 - 48 ) / 4)
            return CGSize(width: monthWidth, height: monthWidth)
        case .filter_view_year:
            let yearWidth = floor((kScreenWidth - 2 * 5 - 48 ) / 9)
            return CGSize(width: yearWidth, height: yearWidth)
        default:
            let dayWidth = floor((kScreenWidth - 2 * 10 - 48) / 3)
            return CGSize(width: dayWidth, height: dayWidth)
        }
    }
    
    // Update `configureCell` to handle selection mode
    func configureCell(_ cell: LXPhotoCollectionViewCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        // Pass the selection mode state to the cell
        cell.updateSelectionMode(isSelectable: isSelectable)
    }
    
    
    // Long press handler
    @objc private func handleLongPress(_ gestureRecognizer: UILongPressGestureRecognizer) {
        guard gestureRecognizer.state == .began else { return }
        
        // Ignore long press if already in selection mode
        if isSelectable {
            return
        }
        
        // Get the location of the long press and find the corresponding index path
        let location = gestureRecognizer.location(in: collectionView)
        if let indexPath = collectionView.indexPathForItem(at: location) {
            // Enter selection mode and select the item at the long-pressed location
            toggleSelectionMode()
            collectionView.selectItem(at: indexPath, animated: true, scrollPosition: [])
            mediaSections[indexPath.section].items[indexPath.item].isSelected = true
            updateSelectedCountInFilterView()
        }
    }
    
    // Toggle selection mode
//    func toggleSelectionMode() {
//        isSelectable.toggle() // This will sync the filterView's state as well
//        filterView.toggleSelectableMode() // Trigger UI update in filterView
//        collectionView.reloadData()
//    }
    func toggleSelectionMode() {
        isSelectable.toggle()
        collectionView.reloadData()
    }
    
    // Update the selected count in the filter view
    private func updateSelectedCountInFilterView() {
        let selectedCount = mediaSections.flatMap { $0.items }.filter { $0.isSelected }.count
        filterView.selectedCount = selectedCount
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
    
//    // Delegate method implementation to respond to changes in the filter view's selection mode
//    func didToggleSelectionMode(isSelectable: Bool) {
//        self.isSelectable = isSelectable
//        collectionView.reloadData() // Refresh the collection view
//    }
    
//    func clearSelectedItems() {
//        for section in mediaSections {
//            for item in section.items {
//                item.isSelected = false
//            }
//        }
//        filterView.selectedCount = 0
//        updateCollectionView()
//    }
    
    func clearSelectedItems() {
        for (sectionIndex, section) in mediaSections.enumerated() {
            for (itemIndex, _) in section.items.enumerated() {
                mediaSections[sectionIndex].items[itemIndex].isSelected = false // Reset selection for each item
            }
        }
        
        filterView.selectedCount = 0 // Reset the selected count in the filter view
        updateCollectionView()
    }
    
    
    // MARK: - LXPhotoFilterViewDelegate methods
    
    func didToggleSelectionMode(isSelectable: Bool) {
        self.isSelectable = isSelectable
    }
    
    func clearAllSelectedItems() {
        clearSelectedItems() // Clear selected items when switching out of selection mode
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
            
            // Update the selected count in the filter view
            updateSelectedCountInFilterView()
        } else {
            // If not in selection mode, proceed with normal behavior (e.g., opening or previewing the media)
            didSelectItemClosure?(indexPath) // Execute any defined closure for normal selection mode
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return changeSize()
    }

}
