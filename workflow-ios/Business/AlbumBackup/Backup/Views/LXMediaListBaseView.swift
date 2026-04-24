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

/// UICollection 的 Section 头部 View
class MediaHeaderView: UICollectionReusableView {
    var titleLabel = UILabel()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundColor = getLexarColor(type: .color_background0)
        titleLabel.textColor = getLexarColor(type: .color_text1)
        titleLabel.font = UIFont.boldSystemFont(ofSize: 15)
        addSubview(titleLabel)
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.top.equalTo(0)
            make.height.equalTo(20)
            make.right.equalTo(-24)
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

extension LXMediaListBaseView {
    // 滑动选择或取消
    private enum LXSlideSelectType {
        case none
        case select
        case cancel
    }
    
    // 滑动多选时自动滚动的方向
    private enum LXAutoScrollDirection {
        case none
        case top
        case bottom
    }
}

class LXMediaListBaseView: LXBaseView, LXMediaFilterViewDelegate, UIGestureRecognizerDelegate {
    // 展示和隐藏底部备份/删除的 bar 回调
    var previewBottomBarStatusChangeClosure: ((_ isShow: Bool) -> Void)?
    // Shared properties
    var mediaItems: [MediaItem] = []
    private var backupStatusBtnClickedItem: MediaItem?
    var mediaSections: [MediaSection] = []
    var currentViewType: MediaViewType = .grouped
    var currentFilterType: FilterRuleType = .filter_view_day
    // Add this property to track the current filter by media type (photos, videos, or all)
    var currentFilterMediaType: FilterRuleType = .filter_type_all
    // 点击了某个图片或视频的回调
    var didSelectItemClosure: ((IndexPath) -> Void)?
    // Store the SSD URL
    var ssdUrl: URL
    var selectedAlbums: [Album] = []
    var isProcessing: Bool = false
    var isAnimating = false
    var isScrolling = false
   
    // 标记是否进入多选模式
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
//    var deviceTabBarView = LXBackupDeviceTabBarView() // 多设备列表，横向滚动
    var filterView: LXMediaFilterView
    var deviceFilterView = LXBackupDeviceFilterView()
    var filterActionSheetVC: LXBackupActionSheetVC?
    // Additional Views
    var emptyView: LXListEmptyView?
    private var loadingView: LXLoadingView?
    /// 所有滑动经过的indexPath
    private lazy var arrSlideIndexPaths: [IndexPath] = []
    /// 所有滑动经过的indexPath的初始选择状态
    private lazy var dicOriSelectStatus: [IndexPath: Bool] = [:]
    /// 是否开始出发滑动选择
    private var beginPanSelect = false
    /// 滑动选择或取消，当初始滑动的cell处于未选择状态，则开始选择，反之，则开始取消选择
    private var panSelectType: LXMediaListBaseView.LXSlideSelectType = .none
    /// 开始滑动的indexPath
    private var beginSlideIndexPath: IndexPath?
    /// 最后滑动经过的index，开始的indexPath不计入，优化拖动手势计算，避免单个cell中冗余计算多次
    private var lastSlideIndex: IndexPath?
    private var slideCalculateQueue = DispatchQueue(label: "com.ZLhotoBrowser.slide")
    private var autoScrollTimer: CADisplayLink?
    private var lastPanUpdateTime = CACurrentMediaTime()
    private var autoScrollInfo: (direction: LXAutoScrollDirection, speed: CGFloat) = (.none, 0)
    // 最大选择的文件个数
    private static let maxSelectedItemCount: Int = 1000
    public  var longPressRecognizer: UILongPressGestureRecognizer
    
    var currentSelectedDeviceId: String = UIDevice.persistentVendorID
    // MARK: - Top Header Layout
    private let topSpacingBetweenStorageAndDevice: CGFloat = 16
    private let topSpacingBetweenDeviceAndFilter: CGFloat = 8
    
//    private var filterTopContentInset: CGFloat {
//        storageView.frame.height
//        + topSpacingBetweenStorageAndDevice
//        + deviceTabBarView.frame.height
//        + topSpacingBetweenDeviceAndFilter
//    }
    
    private var filterTopContentInset: CGFloat {
        storageView.frame.height
        + topSpacingBetweenStorageAndDevice
        + deviceFilterView.frame.height
        + topSpacingBetweenDeviceAndFilter
    }
    
    // 滑动选择手势
    private lazy var slideSelectPanGes: UIPanGestureRecognizer = {
        let pan = UIPanGestureRecognizer(target: self, action: #selector(slideSelectAction(_:)))
        pan.delegate = self
        return pan
    }()
    
    // CollectionView is shared between the two views
    private(set) lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.sectionInset = UIEdgeInsets(top: 0, left: 0, bottom: 12, right: 0) // 设置每个 section 底部至下一个 section 的 header 的间距为 12
        layout.minimumInteritemSpacing = 1
        layout.minimumLineSpacing = 1
        layout.sectionHeadersPinToVisibleBounds = true  // 吸顶 sectionHeader
        
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.alwaysBounceVertical = true
        collectionView.register(LXMediaCell.self, forCellWithReuseIdentifier: "LXMediaCell")
        collectionView.register(MediaHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "MediaHeaderView")
        collectionView.allowsMultipleSelection = false
        collectionView.backgroundColor = getLexarColor(type: .color_background0)
        collectionView.delaysContentTouches = false
        
        // Add long press gesture recognizer to the collection view
        longPressRecognizer.addTarget(self, action: #selector(handleLongPress(_:)))
        longPressRecognizer.minimumPressDuration = 0.3
        collectionView.addGestureRecognizer(longPressRecognizer)
        return collectionView
    }()
    
    // Updated initializer with `ssdUrl` parameter
    init(frame: CGRect, viewType: MediaViewType, listType: PhotosListType, ssdUrl: URL) {
        self.ssdUrl = ssdUrl
        self.listType = listType
        self.currentViewType = viewType
        self.filterView = LXMediaFilterView(listType: listType)
        self.deviceFilterView = LXBackupDeviceFilterView()
        self.longPressRecognizer = UILongPressGestureRecognizer()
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
        setupNotificationObservers()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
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
//        updateCollectionViewTopInset()
        // 确保 loadingView 的 frame 随着视图变化更新
        if let loadingView = loadingView {
            loadingView.frame = bounds
        }
        // 确保 loadingView 的 frame 随着视图变化更新
        emptyView?.frame = bounds
    }
    
    // 更新布局，确保从顶部开始
//    private func updateHeaderViewLayout() {
//        if listType == .drive {
//            if !(storageView.frame.origin.y == 0) {
//                // 如果已经滑动了，storageView 已经离开了起始的位置就不更新
//                return
//            }
//            storageView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 76)
//            filterView.frame = CGRect(x: bounds.width/2, y: storageView.frame.maxY + 16, width: bounds.width, height: 20)
//        } else {
//            filterView.frame = CGRect(x: bounds.width/2, y: 0, width: bounds.width, height: 20)
//        }
//    }
    // 更新布局，确保从顶部开始
    private func updateHeaderViewLayout() {
        if listType == .drive {
            // 如果已经滑动了，说明 scrollViewDidScroll 已经接管位置，不要重置
            if storageView.frame.origin.y != 0 {
                return
            }
            // 1️⃣ storageView
            storageView.frame = CGRect(
                x: 0,
                y: 0,
                width: bounds.width,
                height: 76
            )
            
//            // 2️⃣ deviceTabBarView
//            deviceTabBarView.frame = CGRect(
//                x: 0,
//                y: storageView.frame.maxY + topSpacingBetweenStorageAndDevice,
//                width: bounds.width,
//                height: 52
//            )
            
            // 2️⃣ deviceFilterView
            deviceFilterView.frame = CGRect(
                x: 0,
                y: storageView.frame.maxY + topSpacingBetweenStorageAndDevice,
                width: bounds.width,
                height: 20
            )
            
            // 3️⃣ filterView
            filterView.frame = CGRect(
                x: bounds.width/2,
                y: deviceFilterView.frame.maxY + topSpacingBetweenDeviceAndFilter,
                width: bounds.width,
                height: 20
            )
            
        } else {
            
            // phone 模式
            filterView.frame = CGRect(
                x: bounds.width/2,
                y: 0,
                width: bounds.width,
                height: 20
            )
        }
    }
    
    private func updateCollectionViewTopInset() {
        let topInset: CGFloat

        if listType == .drive {
            topInset = filterTopContentInset
        } else {
            topInset = 0
        }

        let inset = UIEdgeInsets(top: topInset, left: 0, bottom: 0, right: 0)
        collectionView.contentInset = inset
        collectionView.scrollIndicatorInsets = inset
    }
    
    // 设置 CollectionView 布局
    func configureLayout(for viewType: MediaViewType) {
        DispatchQueue.main.async { [self] in
            let layout = self.collectionView.collectionViewLayout as! UICollectionViewFlowLayout
            if viewType == .grouped {
                layout.headerReferenceSize = CGSize(width: bounds.width, height: 20)
            } else {
                layout.headerReferenceSize = CGSize.zero
            }
        }
    }

    // 初始化 collectionView
    private func setupCollectionView() {
        collectionView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height)
        // 将 collectionView 添加到主视图
        addSubview(collectionView)
        addSubview(filterView) // filterView 独立于 collectionView
        filterView.isHidden = true
        if listType == .drive {
            addSubview(storageView) // storageView 仅在 .drive 模式下显示
//            addSubview(deviceTabBarView)
            addSubview(deviceFilterView)
        }
        // 设置 storageView 和 filterView 布局
        updateHeaderViewLayout()
        // 设置 collectionView 的初始 contentInset，确保其内容不会被 storageView 遮挡
//        let topInset = listType == .drive ? storageView.frame.height + 16 : 0
//        collectionView.contentInset = UIEdgeInsets(top: topInset, left: 0, bottom: 0, right: 0)
        
        updateCollectionViewTopInset()
    }
    
    private func setupEmptyView() {
        emptyView = LXListEmptyView(frame: self.bounds)
        emptyView?.isHidden = true
        emptyView?.isUserInteractionEnabled = false
        addSubview(emptyView!)
    }
        
    // MARK:-- 选择模式数据源筛选
    func getSelectedItems() -> [MediaItem] {
        return self.mediaItems.filter { $0.isSelected }
    }
    
    // 获取需要备份的 items 数据
    func getToBackupItems() -> [MediaItem] {
        var toBackupItems: [MediaItem] = []
        if let mediaItem = self.backupStatusBtnClickedItem {
            // 有单独点击某个 item 右上角的备份 button
            toBackupItems.append(mediaItem)
            self.backupStatusBtnClickedItem = nil // 需要置空
        } else {
            // 选中的 items 中筛选出未备份的 item
            let selectedItems = getSelectedItems()
            toBackupItems = selectedItems.filter { ($0.backupStatus == MediaItemBackupStatus.unknown) || ($0.backupStatus == MediaItemBackupStatus.waitingForBackup) || ($0.backupStatus == MediaItemBackupStatus.pending) }
        }
        return toBackupItems
    }
    
    // Placeholder for subclasses to override
    func loadMedia() {
        fatalError("Subclasses should override this method to load media.")
    }
    
    func loadDeviceData() {
        guard listType == .drive else { return }
        var phones = LXPhoneInfoDAO.shared.fetchAllPhones()
        let currentUID = UIDevice.persistentVendorID
        // ⭐ 当前设备置顶，其它保持原顺序
        phones.sort { lhs, rhs in
            let lhsIsCurrent = lhs.uniqueDeviceId == currentUID
            let rhsIsCurrent = rhs.uniqueDeviceId == currentUID

            if lhsIsCurrent != rhsIsCurrent {
                return lhsIsCurrent
            }
            return false
        }

        guard !phones.isEmpty else {
//            deviceTabBarView.updatePhones([], selectedIndex: 0)
            deviceFilterView.updateViewWithSelectedDevice(device: nil)
            return
        }

        let index = phones.firstIndex {
            $0.uniqueDeviceId == currentUID
        } ?? 0

        currentSelectedDeviceId = phones[index].uniqueDeviceId
        //        deviceTabBarView.updatePhones(phones, selectedIndex: index)
        deviceFilterView.updateViewWithSelectedDevice(device: phones[index])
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
        // 移除 loadingView 并停止加载动画
        loadingView?.stopLoading()
        loadingView?.removeFromSuperview()
        loadingView = nil
        // Show emptyView if there are no items
        emptyView?.isHidden = !(self.mediaSections.count == 0)
    }
    
    // Update the collection view based on whether animation is enabled
    func updateCollectionView(animated: Bool = false) {
        self.configureLayout(for: self.currentViewType)
        self.collectionView.reloadData()
        DispatchQueue.main.async {
            print(message: "LXMediaListBase--updateCollectionView")
            if self.mediaItems.count > 0{
                self.stopLoading()
            } else {
                self.emptyView?.isHidden = false
            }
        }
    }
    
    func updateCollectionView(animated: Bool = false, isFinalRequest: Bool = false) {
        self.configureLayout(for: self.currentViewType)
        self.collectionView.reloadData()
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
        }
    }
    
    // Size calculation logic
    func changeSize() -> CGSize {
        switch currentFilterType {
        case .filter_view_day:
            let dayWidth = floor((kScreenWidth - 1 * 2) / 3)
            return CGSize(width: dayWidth, height: dayWidth)
        case .filter_view_month:
            let monthWidth = floor((kScreenWidth - 3 * 1) / 4)
            return CGSize(width: monthWidth, height: monthWidth)
        case .filter_view_year:
            let yearWidth = floor((kScreenWidth - 8 * 1) / 9)
            return CGSize(width: yearWidth, height: yearWidth)
        default:
            let dayWidth = floor((kScreenWidth - 1 * 2) / 3)
            return CGSize(width: dayWidth, height: dayWidth)
        }
    }
    
    func configureCell(_ cell: LXMediaCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        cell.updateCellAfterMultiSelectModeChanged(isInSelectMode: isInSelectMode)
        if listType == .drive {
            let m = mediaSections[indexPath.section].items[indexPath.item]
            let selectedCount = mediaSections.flatMap { $0.items }.filter { $0.isSelected }.count
            let isShowDisable = (selectedCount >= LXMediaListBaseView.maxSelectedItemCount) && !m.isSelected
            cell.updateDisableStatus(isInSelectMode: isInSelectMode, showDisable: isShowDisable)
        }
    }
    
    // Long press handler
    @objc private func handleLongPress(_ gestureRecognizer: UILongPressGestureRecognizer) {
        guard gestureRecognizer.state == .began else { return }
        
        let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
        if [.backuping, .checking].contains(currentStatus){
            // 备份中、扫描中时不能进入多选模式
            let msg = (currentStatus == .backuping) ? "app_album_task_in_progress_tip".lx_localized() : "app_album_loading_try_later".lx_localized()
            DispatchQueue.main.async {
                LXCustomToast.shared.show(
                    message: msg.lx_localized(),
                    icon: nil,
                    isLoading: false,
                    duration: 3.0,
                    interaction: true,
                    bottomOffset: kScreenHeight/2 + 48
                )
            }
            return
        }
        
        // 年模式或者已经处在选择模式时不能进入选择模式
        if currentFilterType == .filter_view_year || isInSelectMode {
            return
        }
        
        let location = gestureRecognizer.location(in: collectionView)
        if let indexPath = collectionView.indexPathForItem(at: location) {
            toggleSelectionMode()
            collectionView.selectItem(at: indexPath, animated: true, scrollPosition: [])
            mediaSections[indexPath.section].items[indexPath.item].isSelected = true
            updateSelectedCountInFilterView()
            showBottomBar()
        }
    }
        
    // Toggle selection mode
    func toggleSelectionMode() {
        isInSelectMode.toggle()
        toggleSlideSelectPanGes()
        collectionView.reloadData()
        if !isInSelectMode {
            removeBottomBar()  // Remove the bottom bar when exiting selection mode
        }
    }
    
    /// 处理滑动选择图片的手势
    /// 多选模式下添加，非多选模式下移除，否则会跟左右滑动切换 tab 的手势冲突
    func toggleSlideSelectPanGes () {
        if !isInSelectMode {
            self.removeGestureRecognizer(slideSelectPanGes)
        } else {
            self.addGestureRecognizer(slideSelectPanGes)
        }
        
        if listType == .drive {
            self.deviceFilterView.updateUIWithSelectionMode(isSelectionMode: isInSelectMode)
            self.layoutIfNeeded()
        }
    }
    
    // 更新选中个数的 view
    private func updateSelectedCountInFilterView() {
        if !isInSelectMode {return}
        let selectedCount = mediaSections.flatMap { $0.items }.filter { $0.isSelected }.count
        filterView.selectedCount = selectedCount
        if selectedCount > 0 {
            showBottomBar()
        } else {
            removeBottomBar()
        }
    }

    // 修改当前的过滤类型并刷新视图
    func changeFilterType(to newViewType: FilterRuleType, mediaType: FilterRuleType) {
        guard currentViewType == .grouped else { return }
        currentFilterType = newViewType
        currentFilterMediaType = mediaType
        
        // Group media items by both filters
        // TODO:Comic 这里的数据过滤要放到异步线程队列处理，待实现
        self.mediaSections = LXPhotoBackupManager.shared?.groupMediaByViewType(self.mediaItems, viewType: currentFilterType, mediaType: currentFilterMediaType) ?? []
        // Refresh the collection view with new filters applied
        self.updateCollectionView(animated: false)
        DispatchQueue.main.async {
            // 如果没有满足筛选条件的图片或视频就需要展示暂无内容的视图
            self.emptyView?.isHidden = !(self.mediaSections.count == 0)
            self.bringSubviewToFront(self.filterView)
        }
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
    
    // 在待备份列表备份成功或开始备份后，让备份盘和手机列表页面退出多选模式并清除选中的 items
    func refreshListViewAfterBackupStatusChanged () {
        if !isInSelectMode {return}
        clearSelectedItems()
        toggleSelectionMode()
    }
    
    // MARK: - LXMediaFilterViewDelegate methods
    func clearAllSelectedItems() {
        clearSelectedItems() // Clear selected items when switching out of selection mode
        toggleSlideSelectPanGes()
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
    
    // 设置 filterActionSheetVC 相关的数据
    func updateFilterActionSheetVCData(filterActionSheetVC: LXBackupActionSheetVC) {
        let views = ContentItem(sectionTitle: "group_type".lx_localized(),
                                itemTitles: ["day".lx_localized(),
                                             "month".lx_localized(),
                                             "year".lx_localized()],
                                toFilterData: [.filter(.filter_view_day),
                                               .filter(.filter_view_month),
                                               .filter(.filter_view_year)],
                                disable: (self.mediaItems.isEmpty))
        let types = ContentItem(sectionTitle: "type".lx_localized(),
                                itemTitles: ["app_album_photos_and_videos".lx_localized(),
                                             "app_album_photos".lx_localized(),
                                             "app_album_videos".lx_localized()],
                                toFilterData: [.filter(.filter_type_all),
                                               .filter(.filter_type_photo),
                                               .filter(.filter_type_video)],
                                disable: (self.mediaItems.isEmpty))

        var phones = LXPhoneInfoDAO.shared.fetchAllPhones()
        let currentUID = UIDevice.persistentVendorID
        // ⭐ 当前设备置顶，其它保持原顺序
        phones.sort { lhs, rhs in
            let lhsIsCurrent = lhs.uniqueDeviceId == currentUID
            let rhsIsCurrent = rhs.uniqueDeviceId == currentUID

            if lhsIsCurrent != rhsIsCurrent {
                return lhsIsCurrent
            }
            return false
        }

        let deviceItems: [LXBackUpToFilterData] = phones.map { .device($0) }
        let modelNames: [String] = phones.map { $0.displayTitle }
        let folders = ContentItem(sectionTitle: "app_album_lexar_backup_folder".lx_localized(),
                                  itemTitles: modelNames,
                                  toFilterData: deviceItems,
                                  disable: false)
        
        let selectedView = self.currentFilterType
        let selectedType = self.currentFilterMediaType
        let selectedDeviceIndex = phones.firstIndex { $0.uniqueDeviceId == self.currentSelectedDeviceId } ?? 0
        
        let isDriveSelected = (self.listType == .drive)
        filterActionSheetVC.listType = isDriveSelected ? .drive : .phone
        filterActionSheetVC.filterData = isDriveSelected ? [views, types, folders] : [views, types]
        filterActionSheetVC.selectedFilterData = isDriveSelected ? [.filter(selectedView) , .filter(selectedType), .index(selectedDeviceIndex)] : [.filter(selectedView) , .filter(selectedType)]
        filterActionSheetVC.actionSheetType = .filterTypes
        filterActionSheetVC.ruleSelectedClosure = {[weak self] results in
            guard let self = self else { return }
            var viewType: FilterRuleType?
            var mediaType: FilterRuleType?
            var selectedDevice: LXPhoneRecord?
            
            for item in results {
                switch item {
                case .filter(let type):
                    switch type {
                    case .filter_view_day, .filter_view_month, .filter_view_year:
                        viewType = type
                    case .filter_type_all, .filter_type_photo, .filter_type_video:
                        mediaType = type
                    default:
                        break
                    }
                case .device(let device):
                    selectedDevice = device
                }
            }
            
            if let viewType = viewType,
               let mediaType = mediaType {
                if let ssdListView = self as? LXSSDMediaListView,
                   let device = selectedDevice,
                   (device.uniqueDeviceId != currentSelectedDeviceId) {
                    // 切换了设备才会调用，如果点击的是原来的设备则不调用
                    // 拿到点击的设备的下标
                    let selectedPhoneIndex = phones.firstIndex { $0.uniqueDeviceId == device.uniqueDeviceId }
                    ssdListView.handleDidSelectPhone(device, index: selectedPhoneIndex!)
                    // 切换了设备统一重置选择
                    self.filterView.updateFilterContentText(with: FilterRuleType.filter_type_all.rawValue)
                    self.deviceFilterView.updateFilterContentLabel(with: FilterRuleType.filter_type_all.rawValue)
                    self.changeFilterType(to: FilterRuleType.filter_view_day, mediaType: FilterRuleType.filter_type_all)
                } else {
                    self.filterView.updateFilterContentText(with: mediaType.rawValue)
                    self.deviceFilterView.updateFilterContentLabel(with: mediaType.rawValue)
                    self.changeFilterType(to: viewType, mediaType: mediaType)
                }
            } else {
                print("Invalid filter selection")
            }
        }
    }
    
    // MARK: - bottom bar
    // Setup bottom bar and add it to the view
    private func showBottomBar() {
        guard bottomBar == nil else {
            updateBottomBar()
            return
        }
        bottomBar = LXPhotoPreviewBottomBar(frame: .zero)
        bottomBar?.mediaSourceType = (self.listType == .drive ? .externalSSD : .systemAlbum)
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
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            bottomBar.leadingAnchor.constraint(equalTo: self.leadingAnchor),
            bottomBar.trailingAnchor.constraint(equalTo: self.trailingAnchor),
            bottomBar.bottomAnchor.constraint(equalTo: self.bottomAnchor),
            bottomBar.heightAnchor.constraint(equalToConstant: 98)
        ])
        
        bottomBar.transform = CGAffineTransform(translationX: 0, y: 98)
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.8, options: .curveEaseOut, animations: {
            bottomBar.transform = .identity
        }, completion: nil)
        // 隐藏底部左右切换的 tabBar
        previewBottomBarStatusChangeClosure?(true)
        updateBottomBar()
    }
    
    // Remove the bottom bar
    func removeBottomBar() {
        DispatchQueue.main.async {
            self.bottomBar?.removeFromSuperview()
            if !self.isInSelectMode {
                // 展示底部左右切换的 tabBar
                self.previewBottomBarStatusChangeClosure?(false)
            }
            self.bottomBar = nil
        }
    }
    
    private func updateBottomBar() {
        if !isInSelectMode {return}
        var canSave = false
        var canDelete = false
        var canBackup = false
        // 判断磁盘有没有连接上
        let isBackupedSSDAccessible = LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false
        if listType == .phone {
            canSave = false
            canDelete = true
            let selectedItems = getToBackupItems()
            let hasUnBackedUpItems = selectedItems.count > 0 // 选中的 items 中存在至少一个未备份的 item
            canBackup = isBackupedSSDAccessible && hasUnBackedUpItems
        } else if listType == .drive {
            let array: [MediaItem]? = getSelectedItems()
//            canSave = array?.count ?? 0 == 1 // 选择一个时允许保存，选中多个不允许保存
            canSave = !(array?.isEmpty ?? true)
            canDelete = isBackupedSSDAccessible
            canBackup = false
        }
        
        // 如果当前正在备份、扫描则置灰不允许点击
        let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
        if [.backuping, .checking].contains(currentStatus) {
            canSave = false
            canDelete = false
            canBackup = false
        }
        bottomBar?.updateButtonsState(canSave: canSave, canDelete: canDelete, canBackup: canBackup)
    }
    
    
    
    // MARK:-d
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

extension LXMediaListBaseView {
    // MARK: - 滑动选择相关
    // 滑动手势选择图片的方法
    @objc private func slideSelectAction(_ pan: UIPanGestureRecognizer) {
        if !isInSelectMode {
            return
        }
        
        if pan.state == .ended || pan.state == .cancelled {
            stopAutoScroll()
            beginPanSelect = false
            panSelectType = .none
            arrSlideIndexPaths.removeAll()
            dicOriSelectStatus.removeAll()
            return
        }
        
        let point = pan.location(in: collectionView)
        guard let indexPath = collectionView.indexPathForItem(at: point) else {
            return
        }
        
        let cell = collectionView.cellForItem(at: indexPath) as? LXMediaCell
        if pan.state == .began {
            // 开始手势滑动
            beginPanSelect = cell != nil
            if beginPanSelect {
                runOnMainThread { [self] in
                    let m = mediaSections[indexPath.section].items[indexPath.item]
                    panSelectType = m.isSelected ? .cancel : .select
//                    beginSlideIndexPath = indexPath
//                    if !m.isSelected {
//                        collectionView.selectItem(at: indexPath, animated: true, scrollPosition: [])
//                        m.isSelected = true
//                    } else if m.isSelected {
//                        collectionView.deselectItem(at: indexPath, animated: true)
//                        m.isSelected = false
//                    }
//                    lastSlideIndex = indexPath
//                    updateSelectedCountInFilterView()
                    
                    beginSlideIndexPath = indexPath
                    lastSlideIndex = indexPath
                    self.updateItemSelectStateWithIndexPath(indexPath: indexPath)
                }
            }
        } else if pan.state == .changed {
            // 滑动位置发生了变化
            if !beginPanSelect ||
                panSelectType == .none ||
                cell == nil {
                return
            }
            
            autoScrollWhenSlideSelect(pan)
            // ✅ 新增：同一个 cell 内滑动不处理
            if indexPath == lastSlideIndex {
                return
            }
            lastSlideIndex = indexPath
            guard let beginIndexPath = beginSlideIndexPath else {
                return
            }
            lastPanUpdateTime = CACurrentMediaTime()
            let visiblePaths = collectionView.indexPathsForVisibleItems
            slideCalculateQueue.async { [self] in
                let copiedVisiblePaths = visiblePaths
                let selectIndexPaths = collectionView.indexPathsInRange(collectionView: collectionView, from: indexPath, to: beginIndexPath)
                runOnMainThread { [self] in
                    for selectIndexPath in selectIndexPaths {
                        if !self.arrSlideIndexPaths.contains(selectIndexPath) {
                            self.arrSlideIndexPaths.append(selectIndexPath)
                            let m = mediaSections[selectIndexPath.section].items[selectIndexPath.item]
                            self.dicOriSelectStatus[selectIndexPath] = m.isSelected
                        }
                    }
                    
                    for path in self.arrSlideIndexPaths {
                        if !copiedVisiblePaths.contains(path) {
                            continue
                        }
                        if listType == .phone {
                            // 无数量限制
                            self.updateDragSelectItemWithNoLimit(path: path, selectIndexPaths: selectIndexPaths)
                        } else {
                            // 有数量限制
                            self.updateDragSelectItemWithLimit(path: path, selectIndexPaths: selectIndexPaths)
                        }
                    }
                }
            }
        }
    }
    
    // 拖动时更新有数量限制的情况的选中状态
    private func updateDragSelectItemWithLimit(path: IndexPath, selectIndexPaths: [IndexPath]) {
        // 是否在最初和现在的间隔区间内
        let inSection = selectIndexPaths.contains(path)
        let m = mediaSections[path.section].items[path.item]
        if inSection {
            // 在最初和现在的间隔区间内
            if self.panSelectType == .select {
                if !m.isSelected {
                    self.updateItemSelectStateWithIndexPath(indexPath: path, isToggle: false, selected: true)
                }
            } else if self.panSelectType == .cancel {
                self.updateItemSelectStateWithIndexPath(indexPath: path, isToggle: false, selected: false)
            }
        } else {
            // 未在区间内的model还原为初始选择状态
            let selected = self.dicOriSelectStatus[path] ?? false
            self.updateItemSelectStateWithIndexPath(indexPath: path, isToggle: false, selected: selected)
        }
    }
    
    // 拖动时更新无数量限制的情况的选中状态
    private func updateDragSelectItemWithNoLimit(path: IndexPath, selectIndexPaths: [IndexPath]) {
        // 是否在最初和现在的间隔区间内
        let inSection = selectIndexPaths.contains(path)
        let m = mediaSections[path.section].items[path.item]
        if inSection {
            // 在最初和现在的间隔区间内
            if self.panSelectType == .select {
                if !m.isSelected {
                    m.isSelected = true
                }
            } else if self.panSelectType == .cancel {
                m.isSelected = false
            }
        } else {
            // 未在区间内的model还原为初始选择状态
            m.isSelected = self.dicOriSelectStatus[path] ?? false
        }
        
        if m.isSelected {
            collectionView.selectItem(at: path, animated: true, scrollPosition: [])
        } else {
            collectionView.deselectItem(at: path, animated: true)
        }
        updateSelectedCountInFilterView()
    }
    
    /// 判断滑动选择时自动滚动的方向
    private func autoScrollWhenSlideSelect(_ pan: UIPanGestureRecognizer) {
        if !isInSelectMode {
            return
        }
        let point = pan.location(in: self)
        let top = filterView.bounds.maxY
        let bottom = self.bounds.height - 98 - collectionView.getRowHeight(collectionView: collectionView)!
        var diff: CGFloat = 0
        var direction: LXAutoScrollDirection = .none
        if point.y < top {
            diff = top - point.y
            direction = .top
        } else if point.y > bottom {
            diff = point.y - bottom
            direction = .bottom
        } else {
            stopAutoScroll()
            return
        }
        
        guard diff > 0 else { return }
        let s = min(diff, 60) / 60 * 600 // 默认最大滑动速度为 600
        autoScrollInfo = (direction, s)
        if autoScrollTimer == nil {
            cleanTimer()
            autoScrollTimer = CADisplayLink(target: LXWeakProxy(target: self), selector: #selector(autoScrollAction))
            autoScrollTimer?.add(to: RunLoop.current, forMode: .common)
        }
    }
    
    /// 清除滑动选择时自动滚动的定时器
    private func cleanTimer() {
        autoScrollTimer?.remove(from: RunLoop.current, forMode: .common)
        autoScrollTimer?.invalidate()
        autoScrollTimer = nil
    }
    
    /// 停止滑动选择时自动滚动
    private func stopAutoScroll() {
        autoScrollInfo = (.none, 0)
        cleanTimer()
    }
    
    /// 滑动选择时自动滚动
    @objc private func autoScrollAction() {
        guard autoScrollInfo.direction != .none, slideSelectPanGes.state != .possible else {
            stopAutoScroll()
            return
        }
        let duration = CGFloat(autoScrollTimer?.duration ?? 1 / 60)
        if CACurrentMediaTime() - lastPanUpdateTime > 0.2 {
            // 进入滑动选择状态时手指可能未滑动
            slideSelectAction(slideSelectPanGes)
        }
        runOnMainThread { [self] in
            let distance = autoScrollInfo.speed * duration
            let offset = collectionView.contentOffset
            let inset = collectionView.contentInset
            if autoScrollInfo.direction == .top, offset.y + inset.top > distance {
                collectionView.contentOffset = CGPoint(x: 0, y: offset.y - distance)
            } else if autoScrollInfo.direction == .bottom, offset.y + collectionView.bounds.height + distance - inset.bottom < collectionView.contentSize.height {
                collectionView.contentOffset = CGPoint(x: 0, y: offset.y + distance)
            }
        }
    }
}

extension LXMediaListBaseView {
    // MARK: - 更新选中状态相关
    
    // item 可选中的状态枚举
    enum ItemSelectionState {
        case selected     // 已经被选中
        case selectable   // 可以被选中
        case unselectable // 不可选
    }
    
    // 更新 item 的选中状态
    private func updateItemSelectStateWithIndexPath(indexPath: IndexPath, isToggle: Bool = true, selected: Bool = false) {
        guard isInSelectMode,
              indexPath.section < mediaSections.count,
              indexPath.item < mediaSections[indexPath.section].items.count else {
            return
        }
        if listType == .phone {
            // 手机列表的直接选中或非选
            self.setCollectionViewItemSeletcion(indexPath: indexPath)
            return
        }
        
        let selectable = isItemSelectable(indexPath: indexPath)
        switch selectable {
        case .selected:
            self.setCollectionViewItemSeletcion(indexPath: indexPath, isToggle: isToggle, selected: selected)
            let selectedCount = mediaSections.flatMap { $0.items }.filter { $0.isSelected }.count
            if selectedCount == (LXMediaListBaseView.maxSelectedItemCount - 1) {
                collectionView.reloadData() // 移除 cell 上不可点击的蒙层
            }
            break
        case .selectable:
            self.setCollectionViewItemSeletcion(indexPath: indexPath, isToggle:isToggle, selected: selected)
            let selectedCount = mediaSections.flatMap { $0.items }.filter { $0.isSelected }.count
            if selectedCount == LXMediaListBaseView.maxSelectedItemCount {
                showMaxCountInstrictToast()
                collectionView.reloadData() // 添加 cell 上不可点击的蒙层
            }
            break
        case .unselectable:
            showMaxCountInstrictToast()
            break
        }
    }
    
    // 判断 item 是否可选
    private func isItemSelectable(indexPath: IndexPath) -> ItemSelectionState {
        guard isInSelectMode,
              indexPath.section < mediaSections.count,
              indexPath.item < mediaSections[indexPath.section].items.count else {
            return .selectable
        }
        
        let selectedCount = mediaSections.flatMap { $0.items }.filter { $0.isSelected }.count
        if self.mediaSections[indexPath.section].items[indexPath.item].isSelected {
            // 当前已经是选中状态
            return .selected
        } else if (selectedCount < LXMediaListBaseView.maxSelectedItemCount) {
            // 已经选中的个数小于 maxSelectedItemCount
            return .selectable
        } else {
            return .unselectable
        }
    }
    
    // 设置 item 选中状态
    private func setCollectionViewItemSeletcion (indexPath: IndexPath, isToggle: Bool = true, selected: Bool = false) {
        guard isInSelectMode,
              indexPath.section < mediaSections.count,
              indexPath.item < mediaSections[indexPath.section].items.count else {
            return
        }
        
        let item = self.mediaSections[indexPath.section].items[indexPath.item]
        if isToggle {
            item.isSelected.toggle()
        } else {
            item.isSelected = selected
        }
        if let cell = collectionView.cellForItem(at: indexPath) as? LXMediaCell {
            cell.updateSelection(isSelected: item.isSelected)
        }
        self.updateSelectedCountInFilterView()
        if item.isSelected {
            collectionView.selectItem(at: indexPath, animated: true, scrollPosition: [])
        } else if item.isSelected {
            collectionView.deselectItem(at: indexPath, animated: true)
        }
    }
        
    // 展示选中上限的 toast
    private func showMaxCountInstrictToast() {
        let maxSelectedItemCountStr = String.formatNumberWithCommas(LXMediaListBaseView.maxSelectedItemCount)
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.stopAutoScroll()
            // ✅ 终止本次滑动
            beginPanSelect = false
            panSelectType = .none
            
            LXCustomToast.shared.show(
                message: String(format: "app_album_restore_file_count_instrict_ios".lx_localized(), maxSelectedItemCountStr),
                icon: UIImage(named: "toast_warning"),
                isLoading: false,
                duration: 3.0,
                interaction: true,
                isHideWhenTapped: false,
                bottomOffset: 150
            )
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
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "LXMediaCell", for: indexPath) as! LXMediaCell
       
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
        // cell 上的备份状态 button 点击后的回调
        cell.backupStatusBtnClickedClosure = { [weak self] clickedMediaItem in
            self?.backupStatusBtnClickedItem = clickedMediaItem
            // 开始备份
            self?.debouncedAction {
                self?.handleBackupAction()
            }
        }
        cell.clickedDisableMaskViewClosure = { [weak self] in
            guard let self = self else { return }
            self.showMaxCountInstrictToast()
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
//            header.titleLabel.text = getFormattedHeaderTitle(for: section.title, displayTitle: section.displayTitle)
            if self.currentViewType == .normal {
                header.titleLabel.text = "" // ✅ 直接置空
            } else {
                header.titleLabel.text = getFormattedHeaderTitle(for: section.title, displayTitle: section.displayTitle)
            }
            return header
        }
        return UICollectionReusableView()
    }
        
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        print(message: "[Comic-collectionView]--didSelectItemAt isInSelectMode:\(isInSelectMode)")
        if currentFilterType == .filter_view_year {
            self.currentFilterType = FilterRuleType.filter_view_month
            // If in year view, switch to month view and regroup items by month
            changeFilterType(to: .filter_view_month, mediaType: self.currentFilterMediaType)
        } else if isInSelectMode {
            self.updateItemSelectStateWithIndexPath(indexPath: indexPath)
        } else {
            // If not in selection mode, proceed with normal behavior (e.g., opening or previewing the media)
            didSelectItemClosure?(indexPath) // Execute any defined closure for normal selection mode
        }
    }
    
    // Handle deselection of an item
    func collectionView(_ collectionView: UICollectionView, didDeselectItemAt indexPath: IndexPath) {
        print(message: "[Comic-collectionView]--didDeselectItemAt isInSelectMode:\(isInSelectMode)")
        if isInSelectMode {
            self.updateItemSelectStateWithIndexPath(indexPath: indexPath)
        }else {
            // If not in selection mode, proceed with normal behavior (e.g., opening or previewing the media)
            // TODO:Comic先注释这里，之前有遇到过打不开预览页的情况
//            didSelectItemClosure?(indexPath) // Execute any defined closure for normal selection mode
        }
    }
        
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return changeSize()
    }
    
//     MARK: - UIScrollViewDelegate
//    func scrollViewDidScroll(_ scrollView: UIScrollView) {
//        let offsetY = scrollView.contentOffset.y
//
//        if listType == .phone {
//            // 手机相册页面筛选的 filterView 吸顶
//            filterView.frame.origin.y = 0
//            return
//        }
//        
//        if listType == .drive {
//            // 外接盘页面处理逻辑
//            let storageViewHeight = storageView.frame.height
//            let initialOffset = -(storageViewHeight + 16) // 初始的负偏移量
//            
//            if offsetY < initialOffset {
//                // 当 offsetY 小于初始的负偏移量时，保持 storageView 和 filterView 的位置不动
//                storageView.frame.origin.y = 0
//                filterView.frame.origin.y = storageView.frame.maxY + 16
//                collectionView.contentInset = UIEdgeInsets(top: storageViewHeight + 16, left: 0, bottom: 0, right: 0)
//            } else if offsetY < 0 {
//                // 当 offsetY 在初始负偏移量和 0 之间时，storageView 和 filterView 一起滚动
//                let relativeOffset = offsetY - initialOffset
//                storageView.frame.origin.y = -relativeOffset
//                filterView.frame.origin.y = storageView.frame.maxY + 16
//                collectionView.contentInset = UIEdgeInsets(top: storageViewHeight + 16 - relativeOffset, left: 0, bottom: 0, right: 0)
//            } else {
//                // 当 offsetY 大于 0 时，storageView 滚出视图，filterView 吸顶
//                storageView.frame.origin.y = -storageViewHeight
//                filterView.frame.origin.y = 0
//                collectionView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
//            }
//        }
//    }
    
    func scrollViewDidScroll_old(_ scrollView: UIScrollView) {
        let offsetY = scrollView.contentOffset.y

        if listType == .phone {
            filterView.frame.origin.y = 0
            bringTopHeaderViewsToFront()
            return
        }

        guard listType == .drive else { return }

        let storageHeight = storageView.frame.height
        let deviceHeight = deviceFilterView.frame.height

        let fullInset = filterTopContentInset
        let initialOffset = -fullInset

        // storage 下方到 device 的初始间距
        let deviceInitialY = storageHeight + topSpacingBetweenStorageAndDevice

        // filter 固定在 device 下方时，还剩的顶部占位
        let pinnedInset = deviceHeight + topSpacingBetweenDeviceAndFilter

        // 第一阶段结束点：deviceFilterView 顶到顶部
        let devicePinnedOffset = -pinnedInset

        if offsetY < initialOffset {
            // ① 完全展开
            storageView.frame.origin.y = 0
            deviceFilterView.frame.origin.y = deviceInitialY
            filterView.frame.origin.y = deviceFilterView.frame.maxY + topSpacingBetweenDeviceAndFilter

            let inset = UIEdgeInsets(top: fullInset, left: 0, bottom: 0, right: 0)
            collectionView.contentInset = inset
            collectionView.scrollIndicatorInsets = inset

        } else if offsetY < devicePinnedOffset {
            // ② 三者联动上推，直到 deviceFilterView 吸顶
            let relativeOffset = offsetY - initialOffset

            storageView.frame.origin.y = -relativeOffset
            deviceFilterView.frame.origin.y = storageView.frame.maxY + topSpacingBetweenStorageAndDevice
            filterView.frame.origin.y = deviceFilterView.frame.maxY + topSpacingBetweenDeviceAndFilter

            let insetTop = fullInset - relativeOffset
            let inset = UIEdgeInsets(top: insetTop, left: 0, bottom: 0, right: 0)
            collectionView.contentInset = inset
            collectionView.scrollIndicatorInsets = inset

        } else if offsetY < 0 {
            // ③ deviceFilterView + filterView 已吸顶，继续把 inset 从 pinnedInset 减到 0
            storageView.frame.origin.y = -(storageHeight + topSpacingBetweenStorageAndDevice)
            deviceFilterView.frame.origin.y = 0
            filterView.frame.origin.y = deviceHeight + topSpacingBetweenDeviceAndFilter

            let insetTop = -offsetY
            let inset = UIEdgeInsets(top: insetTop, left: 0, bottom: 0, right: 0)
            collectionView.contentInset = inset
            collectionView.scrollIndicatorInsets = inset

        } else {
            // ④ 完全吸顶
            storageView.frame.origin.y = -(storageHeight + topSpacingBetweenStorageAndDevice)
            deviceFilterView.frame.origin.y = 0
            filterView.frame.origin.y = deviceHeight + topSpacingBetweenDeviceAndFilter

            let inset = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
            collectionView.contentInset = inset
            collectionView.scrollIndicatorInsets = inset
        }

        bringTopHeaderViewsToFront()
    }
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let offsetY = scrollView.contentOffset.y

        if listType == .phone {
            filterView.frame.origin.y = 0
            bringTopHeaderViewsToFront()
            return
        }

        guard listType == .drive else { return }

        let storageHeight = storageView.frame.height
        let deviceHeight = deviceFilterView.frame.height

        let fullInset = filterTopContentInset
        let initialOffset = -fullInset

        let deviceInitialY = storageHeight + topSpacingBetweenStorageAndDevice
        let pinnedInset = 0.0 //topSpacingBetweenDeviceAndFilter
        let devicePinnedOffset = -pinnedInset

        if offsetY < initialOffset {
            // ① 完全展开
            storageView.frame.origin.y = 0
            deviceFilterView.frame.origin.y = deviceInitialY
            filterView.frame.origin.y = deviceFilterView.frame.maxY + topSpacingBetweenDeviceAndFilter

            let inset = UIEdgeInsets(top: fullInset, left: 0, bottom: 0, right: 0)
            collectionView.contentInset = inset
            collectionView.scrollIndicatorInsets = inset

        } else if offsetY < devicePinnedOffset {
            // ② 三者联动上推，直到 filterView 吸顶
            let relativeOffset = offsetY - initialOffset

            storageView.frame.origin.y = -relativeOffset
            deviceFilterView.frame.origin.y = storageView.frame.maxY + topSpacingBetweenStorageAndDevice
            filterView.frame.origin.y = deviceFilterView.frame.maxY + topSpacingBetweenDeviceAndFilter

            let insetTop = fullInset - relativeOffset
            let inset = UIEdgeInsets(top: insetTop, left: 0, bottom: 0, right: 0)
            collectionView.contentInset = inset
            collectionView.scrollIndicatorInsets = inset

        } else {
            // ③ filterView 固定吸顶
            storageView.frame.origin.y = -(storageHeight + topSpacingBetweenStorageAndDevice)
            deviceFilterView.frame.origin.y = -(deviceHeight + topSpacingBetweenDeviceAndFilter)
            filterView.frame.origin.y = pinnedInset
            let inset = UIEdgeInsets(top: pinnedInset, left: 0, bottom: 0, right: 0)
            collectionView.contentInset = inset
            collectionView.scrollIndicatorInsets = inset
        }

        bringTopHeaderViewsToFront()
    }
    
    private func bringTopHeaderViewsToFront() {
        // TODO:Comic 这个方法会在磁盘没有连接的页面展示storageView和deviceTabBarView，先注掉
//        if listType == .drive {
//            bringSubviewToFront(storageView)
//            bringSubviewToFront(deviceTabBarView)
//        }
//        bringSubviewToFront(filterView)
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, referenceSizeForHeaderInSection section: Int) -> CGSize {
        if self.currentViewType == .normal {
            return CGSize(width: collectionView.bounds.width, height: 56)
        } else {
            return CGSize(width: collectionView.bounds.width, height: 32)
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
            return "today".lx_localized()
        } else if sectionDate == yesterdayStart {
            return "yesterday".lx_localized()
        } else {
            return displayTitle
        }
    }
}
