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
        
        titleLabel.textColor = getLexarColor(type: .color_text1)
        titleLabel.font = getLexarFont(type: .font_body_regular2)
        addSubview(titleLabel)
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.top.equalTo(16)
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
    var oldItems: [MediaItem] = []
    
    var mediaSections: [MediaSection] = []
    
    var currentViewType: MediaViewType = .grouped
    var currentFilterType: FilterRuleType = .filter_view_day
    // Add this property to track the current filter by media type (photos, videos, or all)
    var currentFilterMediaType: FilterRuleType = .filter_type_all
    
    // Closure to handle item selection
    var didSelectItemClosure: ((IndexPath) -> Void)?
    
    // Store the SSD URL
    var ssdUrl: URL
    var selectedAlbums: [Album] = []
    var isProcessing: Bool = false
   
    // Add a flag to track whether selection mode is enabled
    var isInSelectMode: Bool {
        get { return filterView.isSelectable }
        set {
            filterView.isSelectable = newValue
            collectionView.allowsMultipleSelection = newValue  // 在选择模式下允许多选
            collectionView.reloadData()
            if !newValue {
                removeBottomBar()  // Remove the bottom bar if selection mode is disabled
            }
        }
    }
    
    // Bottom bar for actions (hidden initially)
    private var bottomBar: LXPhotoPreviewBottomBar?
    
    // TODO:Comic 这里先加载了SSD,第二页才是phone
    public var listType: PhotosListType = .drive
    
    // 标志位，记录 filterView 是否已经吸顶
     var isFilterViewPinned = false
    
    // UI elements for filtering and displaying information
    var storageView = LXStorageSummaryView() // For the Backup Drive
    var filterView: LXPhotoFilterView
    
    // Additional Views
    private var emptyView: LXListEmptyView?
    private var loadingView: LXLoadingView?


    // CollectionView is shared between the two views
    private(set) lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.sectionInset = UIEdgeInsets(top: 8, left: 0, bottom: 0, right: 0)
        layout.minimumInteritemSpacing = 1
        layout.minimumLineSpacing = 1
        layout.sectionHeadersPinToVisibleBounds = true  // 吸顶 sectionHeader
        
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.alwaysBounceVertical = true
        collectionView.register(LXPhotoCollectionViewCell.self, forCellWithReuseIdentifier: "LXPhotoCollectionViewCell")
        collectionView.register(MediaHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "MediaHeaderView")
        collectionView.allowsMultipleSelection = false
        collectionView.backgroundColor = getLexarColor(type: .color_background0)
        collectionView.delaysContentTouches = false
        
        // Add long press gesture recognizer to the collection view
        let longPressRecognizer = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
        longPressRecognizer.minimumPressDuration = 0.3
        collectionView.addGestureRecognizer(longPressRecognizer)
        
        return collectionView
    }()
    
    // Updated initializer with `ssdUrl` parameter
    init(frame: CGRect, viewType: MediaViewType, listType: PhotosListType, ssdUrl: URL) {
        self.ssdUrl = ssdUrl
        self.listType = listType
        self.currentViewType = viewType
        self.filterView = LXPhotoFilterView(listType: listType) // Pass listType here
        
        super.init(frame: frame)
            
        self.clipsToBounds = true
        self.backgroundColor = getLexarColor(type: .color_background0)
 
        if self.currentViewType == .normal {
            // normal模式，强制使用按天筛选
            self.currentFilterType = .filter_view_day
        }
        
        filterView.delegate = self
        setupCollectionView()
        setupEmptyView() // Add empty view setup
        filterView.updateForFilterType(self.currentFilterType)
        
        setupNotificationObservers()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: .backupStatusDidChange, object: nil)
        print("[LXMediaListBaseView]--deinit")
    }
    
    private func setupNotificationObservers() {
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupStatusChange), name: .backupStatusDidChange, object: nil)
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
    
        // 确保 collectionView 填满整个视图
        collectionView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height)
        updateHeaderViewLayout()
        
        // 确保 loadingView 的 frame 随着视图变化更新
        if let loadingView = loadingView {
            loadingView.frame = bounds
        }
        
        // 确保 loadingView 的 frame 随着视图变化更新
        emptyView?.frame = bounds
    }
    
    // 更新布局，确保从顶部开始
    private func updateHeaderViewLayout() {
        if listType == .drive {
            storageView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 76)
            filterView.frame = CGRect(x: 0, y: storageView.frame.maxY + 12, width: bounds.width, height: 24)
        } else {
            filterView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 24)
        }
    }
    
    
    // 设置 CollectionView 布局
    func configureLayout(for viewType: MediaViewType) {
        let layout = collectionView.collectionViewLayout as! UICollectionViewFlowLayout
        if viewType == .grouped {
            layout.headerReferenceSize = CGSize(width: bounds.width, height: 36)
        } else {
            layout.headerReferenceSize = CGSize.zero
        }
    }

    // 初始化 collectionView
    private func setupCollectionView() {
        collectionView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height)
        
        // 将 collectionView 添加到主视图
        addSubview(collectionView)
        addSubview(filterView) // filterView 独立于 collectionView
        if listType == .drive {
            addSubview(storageView) // storageView 仅在 .drive 模式下显示
        }
        
        // 设置 storageView 和 filterView 布局
        if listType == .drive {
            storageView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 76)
            filterView.frame = CGRect(x: 0, y: storageView.frame.maxY + 12, width: bounds.width, height: 24)
        } else {
            filterView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 24)
        }
        
        // 设置 collectionView 的 contentInset，确保其内容不会被 filterView 或 storageView 遮挡
        let topInset = listType == .drive ? storageView.frame.height + filterView.frame.height + 8 : filterView.frame.height
        collectionView.contentInset = UIEdgeInsets(top: topInset, left: 0, bottom: 0, right: 0)
    }
    
    private func setupEmptyView() {
        emptyView = LXListEmptyView(frame: self.bounds)
        emptyView?.isHidden = true
        addSubview(emptyView!)
    }
        
    // MARK:-- 选择模式数据源筛选
    // Method to get selected media items
    func getSelectedItems() -> [MediaItem] {
        return self.mediaItems.filter { $0.isSelected }
    }
    
    // Placeholder for subclasses to override
    func loadMedia() {
        fatalError("Subclasses should override this method to load media.")
    }
    
    // Show/hide loading view based on the `isLoading` property
    func startLoading() {
        print(message: "[LXMediaListBaseView]--[Loading]--startLoading")
        if loadingView == nil {
            // 创建并添加 loadingView
            loadingView = LXLoadingView(frame: self.bounds)
            addSubview(loadingView!)
            loadingView?.startLoading()
        }
        emptyView?.isHidden = true
    }

    func stopLoading() {
        print(message: "[LXMediaListBaseView]--[Loading]--stopLoading")
        // 移除 loadingView 并停止加载动画
        loadingView?.stopLoading()
        loadingView?.removeFromSuperview()
        loadingView = nil
        
        // Show emptyView if there are no items
        emptyView?.isHidden = !mediaItems.isEmpty
    }
    
    // Update the collection view based on whether animation is enabled
    func updateCollectionView(animated: Bool = false) {
        DispatchQueue.main.async {
            if self.mediaItems.count > 0{
                self.stopLoading()
            }
            else{
                self.emptyView?.isHidden = false
            }
            
            print(message: "LXMediaListBase--updateCollectionView")
            self.configureLayout(for: self.currentViewType)
            self.collectionView.reloadData()
        }
    }
    
    func updateCollectionView(animated: Bool = false, isFinalRequest: Bool = false) {
        DispatchQueue.main.async {
            if self.mediaItems.count > 0 {
                self.stopLoading()
                self.emptyView?.isHidden = true
            } else if isFinalRequest {
                // Show empty view only if this is the final request and no media items are present
                self.stopLoading()
                self.emptyView?.isHidden = false
            }
            
            print(message: "LXMediaListBase--updateCollectionView with isFinalRequest")
            self.configureLayout(for: self.currentViewType)
            self.collectionView.reloadData()
        }
    }
    
    // Size calculation logic
    func changeSize() -> CGSize {
        switch currentFilterType {
        case .filter_view_day:
            let dayWidth = floor((kScreenWidth - 2 * 1) / 3)
            return CGSize(width: dayWidth, height: dayWidth)
        case .filter_view_month:
            let monthWidth = floor((kScreenWidth - 3 * 1) / 4)
            return CGSize(width: monthWidth, height: monthWidth)
        case .filter_view_year:
            let yearWidth = floor((kScreenWidth - 8 * 1) / 9)
            return CGSize(width: yearWidth, height: yearWidth)
        default:
            let dayWidth = floor((kScreenWidth - 2 * 1) / 3)
            return CGSize(width: dayWidth, height: dayWidth)
        }
    }
    
    // Update `configureCell` to handle selection mode
    func configureCell(_ cell: LXPhotoCollectionViewCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        // Pass the selection mode state to the cell
        cell.updateSelectionMode(isSelectable: isInSelectMode)
    }
    
    
    // Long press handler
    @objc private func handleLongPress(_ gestureRecognizer: UILongPressGestureRecognizer) {
        guard gestureRecognizer.state == .began else { return }
        
        // 年模式不能进入选择模式
        if currentFilterType == .filter_view_year{
            return
        }
        
        // Ignore long press if already in selection mode
        if isInSelectMode {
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
            
            // Show the bottom bar when entering selection mode
            showBottomBar()
        }
    }
    
    // Toggle selection mode
    func toggleSelectionMode() {
        isInSelectMode.toggle()
        collectionView.reloadData()
        if !isInSelectMode {
            removeBottomBar()  // Remove the bottom bar when exiting selection mode
        }
    }
    
    // Update the selected count in the filter view
    private func updateSelectedCountInFilterView() {
        let selectedCount = mediaSections.flatMap { $0.items }.filter { $0.isSelected }.count
        filterView.selectedCount = selectedCount
        
        if isInSelectMode {
            if selectedCount > 0 {
                showBottomBar()  // Show bottom bar if there are selected items
            } else {
                removeBottomBar()  // Remove bottom bar if no items are selected
            }
            
            // Disable saveButton or backupButton if selected count > 1
            if selectedCount > 1 {
                // Disable save or backup based on media source type
                let currentStatus = LXPhotoBackupManager.shared.currentBackupStatus
                if [.backuping, .checking, .scanning].contains(currentStatus){
                    bottomBar?.updateButtonsState(canSave: false, canDelete: false, canBackup: false)
                }
                else{
                    if listType == .drive {
                        bottomBar?.updateButtonsState(canSave: false, canDelete: true, canBackup: false)
                    } else if listType == .phone {
                        bottomBar?.updateButtonsState(canSave: false, canDelete: true, canBackup: false)
                    }
                }
            } else {
                // Re-enable save or backup when selected count is 1 or less
                let currentStatus = LXPhotoBackupManager.shared.currentBackupStatus
                if [.backuping, .checking, .scanning].contains(currentStatus){
                    bottomBar?.updateButtonsState(canSave: false, canDelete: false, canBackup: false)
                }
                else{
                    if listType == .drive {
                        bottomBar?.updateButtonsState(canSave: true, canDelete: true, canBackup: false)
                    } else if listType == .phone {
                        bottomBar?.updateButtonsState(canSave: false, canDelete: true, canBackup: true)
                    }
                }
            }
        }
    }

    // 修改当前的过滤类型并刷新视图
    func changeFilterType(to newViewType: FilterRuleType, mediaType: FilterRuleType) {
        guard currentViewType == .grouped else { return }
        currentFilterType = newViewType
        currentFilterMediaType = mediaType
        
        // Group media items by both filters
        // TODO:Comic 这里的数据过滤要放到异步线程队列处理，待实现
        self.mediaSections = LXPhotoBackupManager.shared.groupMediaByViewType(self.mediaItems, viewType: currentFilterType, mediaType: currentFilterMediaType)
        
        // Update the filter view for the view type
        filterView.updateForFilterType(newViewType)
        
        // Refresh the collection view with new filters applied
        self.updateCollectionView(animated: false)
    }
    
    func clearSelectedItems() {
        for (sectionIndex, section) in mediaSections.enumerated() {
            for (itemIndex, _) in section.items.enumerated() {
                mediaSections[sectionIndex].items[itemIndex].isSelected = false // Reset selection for each item
            }
        }
        
        filterView.selectedCount = 0 // Reset the selected count in the filter view
        updateCollectionView(animated: false)
    }
    
    // MARK: - LXPhotoFilterViewDelegate methods
    func didToggleSelectionMode(isSelectable: Bool) {
        self.isInSelectMode = isSelectable
    }
    
    func clearAllSelectedItems() {
        clearSelectedItems() // Clear selected items when switching out of selection mode
        removeBottomBar()
    }
    
    // Implementation of the new delegate method
    func getCurrentFilterType() -> FilterRuleType.RawValue {
        return currentFilterMediaType.rawValue
    }
    
    // Debounce mechanism to prevent multiple clicks
    func debouncedAction(_ action: @escaping () -> Void) {
        guard !isProcessing else {
            // Ignore action if an operation is already in progress
            return
        }
        
        // Mark as processing
        isProcessing = true
        
        // Perform the action
        action()
        
        // Reset processing flag after a short delay (or after async completion)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.isProcessing = false
        }
    }
    
    // MARK: - bottom bar
    // Setup bottom bar and add it to the view
    private func showBottomBar() {
        // If bottom bar already exists, don't create a new one
        guard bottomBar == nil else { return }
        
        // Initialize the bottom bar with the current listType
        bottomBar = LXPhotoPreviewBottomBar(frame: .zero)
        bottomBar?.mediaSourceType = (self.listType == .drive ? .externalSSD : .systemAlbum)
        // Assign the action handlers to the buttons
        bottomBar?.saveAction = { [weak self] in
            self?.debouncedAction {
                self?.handleSaveAction()
            }
        }
        bottomBar?.deleteAction = { [weak self] in
            self?.debouncedAction {
                self?.handleDeleteAction()
            }
        }
        bottomBar?.backupAction = { [weak self] in
            self?.debouncedAction {
                self?.handleBackupAction()
            }
        }
        
        guard let bottomBar = bottomBar else { return }
        addSubview(bottomBar)
        updateBottomBar()
        
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            bottomBar.leadingAnchor.constraint(equalTo: self.leadingAnchor),
            bottomBar.trailingAnchor.constraint(equalTo: self.trailingAnchor),
            bottomBar.bottomAnchor.constraint(equalTo: self.bottomAnchor),
            bottomBar.heightAnchor.constraint(equalToConstant: 98)
        ])
    }
    
    // Remove the bottom bar
    func removeBottomBar() {
        bottomBar?.removeFromSuperview()
        bottomBar = nil
    }
    
    private func updateBottomBar() {
        var canSave = false
        var canDelete = false
        var canBackup = false
        
        let currentStatus = LXPhotoBackupManager.shared.currentBackupStatus
        if listType == .phone {
            canDelete = true
            canBackup = true
            canSave = false
            // Only allow backup if it's not already backed up
            if [.backuping, .checking, .scanning].contains(currentStatus) {
                canDelete = false
                canBackup = false
            }
            
        } else if listType == .drive {
            canSave = true
            canDelete = true
            canBackup = false // No backup from external SSD
            if [.backuping, .checking, .scanning].contains(currentStatus) {
                canSave = false
                canDelete = false
            }
        }
        
        // Update bottom bar state with available actions
        bottomBar?.updateButtonsState(canSave: canSave, canDelete: canDelete, canBackup: canBackup)
    }
    
    
    
    // MARK:-
    // These methods should be overridden by subclasses
    func handleSaveAction() {
        fatalError("Subclasses should implement `handleSaveAction`.")
    }
    
    func handleDeleteAction() {
        fatalError("Subclasses should implement `handleDeleteAction`.")
    }
    
    func handleBackupAction() {
        fatalError("Subclasses should implement `handleBackupAction`.")
    }
    
    // Retrieve the saved filter view type by user
    func getFilterViewByUser() -> FilterRuleType {
        return self.currentFilterMediaType
    }
    
    @objc private func handleBackupStatusChange(notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            // Check if bottomBar exists before updating the filter view count
            if let bottomBar = self.bottomBar {
                self.updateSelectedCountInFilterView()
            } else {
               // print("Bottom bar does not exist, skipping updateSelectedCountInFilterView.")
            }
        }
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
       
        // 验证 section 和 item 的合法性
        guard indexPath.section < mediaSections.count else {
            print("Invalid section index: \(indexPath.section), total sections: \(mediaSections.count)")
            return cell // 返回空白 cell 以防止崩溃
        }
        
        guard indexPath.item < mediaSections[indexPath.section].items.count else {
            print("Invalid item index: \(indexPath.item) in section \(indexPath.section), total items in section: \(mediaSections[indexPath.section].items.count)")
            return cell // 返回空白 cell 以防止崩溃
        }
        
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        if isInSelectMode{
            cell.updateSelection(isSelected: mediaItem.isSelected)
        }
        configureCell(cell, with: mediaItem, at: indexPath)
        return cell
    }

    // MARK: - CollectionView Header (Global header and section headers)
    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        if kind == UICollectionView.elementKindSectionHeader {
            // 分区 Header (section header)
            let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "MediaHeaderView", for: indexPath) as! MediaHeaderView
            // 调用新方法，根据 title 和 displayTitle 确定显示内容
            let section = mediaSections[indexPath.section]
            header.titleLabel.text = getFormattedHeaderTitle(for: section.title, displayTitle: section.displayTitle)
            return header
        }
        return UICollectionReusableView()
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        print(message: "[Comic-collectionView]--didSelectItemAt isInSelectMode:\(isInSelectMode)")
        if currentFilterType == .filter_view_year {
            // Update MMKV cache for filter view type            
//            let mmkv = LexarMMKVManager().MMKV_Module_Files()
//            mmkv.set(Int32(FilterRuleType.filter_view_month.rawValue), forKey: getFilterViewKey())
            self.currentFilterType = FilterRuleType.filter_view_month
            // If in year view, switch to month view and regroup items by month
            changeFilterType(to: .filter_view_month, mediaType: self.currentFilterMediaType)
        } else if isInSelectMode {
            // If in selection mode, toggle the selected state of the item
            mediaSections[indexPath.section].items[indexPath.item].isSelected.toggle()
            let cell = collectionView.cellForItem(at: indexPath) as! LXPhotoCollectionViewCell
            cell.updateSelection(isSelected: mediaSections[indexPath.section].items[indexPath.item].isSelected)
            // Update the selected count in the filter view
            updateSelectedCountInFilterView()
        } else {
            // If not in selection mode, proceed with normal behavior (e.g., opening or previewing the media)
            didSelectItemClosure?(indexPath) // Execute any defined closure for normal selection mode
        }
    }
    
    // Handle deselection of an item
    func collectionView(_ collectionView: UICollectionView, didDeselectItemAt indexPath: IndexPath) {
        print(message: "[Comic-collectionView]--didDeselectItemAt isInSelectMode:\(isInSelectMode)")
        if isInSelectMode {
            // Update the deselected state of the media item
            mediaSections[indexPath.section].items[indexPath.item].isSelected = false
            let cell = collectionView.cellForItem(at: indexPath) as! LXPhotoCollectionViewCell
            cell.updateSelection(isSelected: false)
            
            // Update the selected count in the filter view
            updateSelectedCountInFilterView()
        }else {
            // If not in selection mode, proceed with normal behavior (e.g., opening or previewing the media)
            // TODO:Comic先注释这里，之前有遇到过打不开预览页的情况
//            didSelectItemClosure?(indexPath) // Execute any defined closure for normal selection mode
        }
    }
        
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return changeSize()
    }
    
    // MARK: - UIScrollViewDelegate
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let offsetY = scrollView.contentOffset.y
        // 处理非 .drive 模式的 filterView 吸顶逻辑
        if listType == .phone {
            // 如果向下滚动导致 contentOffset.y 小于 0，恢复 filterView 到顶部
            if offsetY < 0 {
                filterView.frame.origin.y = 0
            } else {
                // 确保 filterView 吸顶时，紧贴顶部
                filterView.frame.origin.y = 0
            }
        } else {
            // .drive 模式的处理逻辑（已存在的逻辑）
            let storageViewHeight = storageView.frame.height
            let filterViewHeight = filterView.frame.height
            
            // 计算初始的负偏移量
            let initialOffset = -(storageViewHeight + filterViewHeight + 8)
            
            // 当 offsetY 小于初始的负偏移量时，保持 storageView 和 filterView 的位置不动
            if offsetY < initialOffset {
                storageView.frame.origin.y = 0
                filterView.frame.origin.y = storageView.frame.maxY + 12
                collectionView.contentInset = UIEdgeInsets(top: storageViewHeight + filterViewHeight + 12, left: 0, bottom: 0, right: 0)
            }
            // 当 offsetY 在初始负偏移量和 0 之间时，storageView 和 filterView 一起滚动
            else if offsetY < 0 {
                let relativeOffset = offsetY - initialOffset
                storageView.frame.origin.y = -relativeOffset
                filterView.frame.origin.y = storageView.frame.maxY + 12
                collectionView.contentInset = UIEdgeInsets(top: storageViewHeight + filterViewHeight + 12 - relativeOffset, left: 0, bottom: 0, right: 0)
            }
            // 当 offsetY 大于 0 时，storageView 滚出视图，filterView 吸顶
            else {
                storageView.frame.origin.y = -storageViewHeight
                filterView.frame.origin.y = 0
                collectionView.contentInset = UIEdgeInsets(top: filterViewHeight, left: 0, bottom: 0, right: 0)
            }
        }
    }
    
    // MARK: - 使用 targetContentOffsetForProposedContentOffset 微调滚动停止后的偏移量
    func collectionView(_ collectionView: UICollectionView, targetContentOffsetForProposedContentOffset proposedContentOffset: CGPoint, withScrollingVelocity velocity: CGPoint) -> CGPoint {
        let visibleRect = CGRect(origin: proposedContentOffset, size: collectionView.bounds.size)
        let layoutAttributes = collectionView.collectionViewLayout.layoutAttributesForElements(in: visibleRect)
        
        guard let layoutAttributes = layoutAttributes else {
            return proposedContentOffset
        }
        
        var closestAttributes: UICollectionViewLayoutAttributes?
        let proposedContentOffsetCenterY = proposedContentOffset.y + collectionView.bounds.size.height / 2
        
        for attributes in layoutAttributes {
            if let closest = closestAttributes {
                let a = abs(attributes.center.y - proposedContentOffsetCenterY)
                let b = abs(closest.center.y - proposedContentOffsetCenterY)
                closestAttributes = (a < b) ? attributes : closest
            } else {
                closestAttributes = attributes
            }
        }
        
        guard let closest = closestAttributes else {
            return proposedContentOffset
        }
        
        return CGPoint(x: proposedContentOffset.x, y: closest.center.y - collectionView.bounds.size.height / 2)
    }
    
    // Header 时间格式处理
    func getFormattedHeaderTitle(for title: String, displayTitle: String) -> String {
        // 定义只处理 "yyyy-MM-dd" 格式的日期
        let dateFormat = "yyyy-MM-dd"
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = dateFormat
        
        // 如果 title 不符合 "yyyy-MM-dd" 格式，直接返回 displayTitle
        guard let sectionDate = dateFormatter.date(from: title) else {
            return displayTitle
        }
        
        // 获取今天和昨天的日期
        let today = Date()
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: today)
        let yesterdayStart = calendar.date(byAdding: .day, value: -1, to: todayStart)!
        
        // 判断日期并返回相应的文本
        if sectionDate == todayStart {
            return "Today"
        } else if sectionDate == yesterdayStart {
            return "Yesterday"
        } else {
            return displayTitle
        }
    }
}
