//
//  LXSSDMediaListView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/29.
//

import Photos

class LXSSDMediaListView: LXMediaListBaseView {
    
    private var notConnectView: LXSSDLostConnectView?
    
    private var allFileRecords: [FileRecord] = []
    // 用于存储当前页的最大 FileRecord ID
    private var lastFetchedFileRecordMaxId: Int64? = nil
    private var lastLoadPreviousTime: Date = .distantPast // 初始化为遥远过去，确保第一次加载不会受限制
    private var currentPageMaxId: Int64? // 当前分页拉取的最大 ID
    private var lastPageCreationTime: Int64? // 当前分页拉取的时间戳
    private var hasPreviousRecords: Bool = false // 首页拉取完后，返回是否还有旧数据
    private var isLoadingMedia = false
    
    // 定时器
    private var loadMoreTimer: Timer?
    
    // 定时器间隔
    private let loadMoreInterval: TimeInterval = 2.0 // 每隔1秒调用一次
    
    var restoreMediaItemsClosure: ((_ mediaItems: [MediaItem]) -> Void)?
            
    init(frame: CGRect, viewType: MediaViewType, ssdUrl: URL) {
        super.init(frame: frame, viewType: viewType, listType: .drive, ssdUrl: ssdUrl)
        
//        deviceTabBarView.didSelectPhone = { [weak self] phone, index in
//            self?.handleDidSelectPhone(phone, index: index)
//        }
        
        NotificationCenter.default.addObserver(self, selector: #selector(refreshDataFromPhoneMedia), name: .LXPhoneMediaUpdated, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleAppStateChange), name: UIApplication.willEnterForegroundNotification, object: nil)
        
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupNotification), name: .didBackupMediaToExternalDrive, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleDeleteNotification(_:)), name: .didDeleteMediaItemsFromExternalDrive, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleCurrentBackupStatusChanged(_:)), name: .currentBackupStatusChanged, object: nil)
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil)
        
        self.triggerDatabaseScanIfNeeded(context: "")
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    @objc private func refreshDataFromPhoneMedia() {
        // 手机相册准备好后刷新外接盘页面
//        self.loadMediaFromSSD()
    }
    
    @objc private func handleAppStateChange(notification: Notification) {
        self.triggerDatabaseScanIfNeeded(context: "handleAppStateChange")
    }
    
    private func triggerDatabaseScanIfNeeded(context: String) {
        let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
        if ![.backuping, .checking].contains(currentStatus) {
            LXPhotoBackupManager.shared?.scanDatabaseAndReset { [weak self]  needRefreshData in
                guard let self = self else { return }
                if needRefreshData {
                    print("Database scan completed. Refreshing data...")
                    // 扫描完数据库，清除完脏数据，强制刷新一下
                     self.loadMediaFromSSD()
                } else {
                    print("Database scan completed. No refresh needed.")
                }
            }
        } else {
            print("[\(context)] scanDatabaseAndReset skipped. Current status: \(currentStatus)")
        }
    }
    
    // 处理单个备份，非自动备份情况下
    @objc private func handleBackupNotification() {
        print("[handleBackupNotification] Backup completed. Loading more media.")
        self.loadMoreMediaFromSSD()
    }

    @objc private func handleDeleteNotification(_ notification: Notification) {
        if let deletedItems = notification.userInfo?["deletedItems"] as? [MediaItem] {
            // 调用抽取的更新方法
            self.updateLocalDataSourceAfterDeletion(deletedItems: deletedItems)
        }
    }
    
    // 更新本地数据源并刷新
    /// <#Description#>
    /// - Parameter deletedItems: <#deletedItems description#>
    private func updateLocalDataSourceAfterDeletion(deletedItems: [MediaItem]) {
        let startTime = Date()
        print("[updateLocalDataSourceAfterDeletion] Starting update...")
        print("[updateLocalDataSourceAfterDeletion] Deleted items count: \(deletedItems.count), allFileRecords: \(self.allFileRecords.count)")
        
        // 更新 allFileRecords
        let initialFileRecordsCount = self.allFileRecords.count
//        self.allFileRecords.removeAll { fileRecord in
//            let shouldRemove = deletedItems.contains { mediaItem in
//                fileRecord.fileName == mediaItem.getFileName() &&
//                fileRecord.fromResource == mediaItem.fromResource
//            }
//            if shouldRemove {
//                print("[updateLocalDataSourceAfterDeletion] Removing FileRecord: \(fileRecord.fileName), fromResource: \(fileRecord.fromResource)")
//            }
//            return shouldRemove
//        }
        
        // 1️⃣ 获取所有要删除的 ID
        let deletedItemIDs = Set(deletedItems.compactMap { $0.fileRecordID }) // 使用 Set 提高查询效率
        self.allFileRecords.removeAll { fileRecord in
            let shouldRemove = deletedItemIDs.contains(fileRecord.id ?? -1) // 直接用 ID 过滤
            if shouldRemove {
                print("[updateLocalDataSourceAfterDeletion] Removing FileRecord ID: \(fileRecord.id ?? -1)")
            }
            return shouldRemove
        }
        print("[updateLocalDataSourceAfterDeletion] FileRecords removed: \(initialFileRecordsCount - self.allFileRecords.count)")
        
        // 更新 mediaItems
        let initialMediaItemsCount = self.mediaItems.count
//        self.mediaItems.removeAll { mediaItem in
//            let shouldRemove = deletedItems.contains { deletedItem in
//                mediaItem.getFileName() == deletedItem.getFileName()
//            }
//            if shouldRemove {
//                print("[updateLocalDataSourceAfterDeletion] Removing MediaItem: \(mediaItem.getFileName())")
//            }
//            return shouldRemove
//        }
        self.mediaItems.removeAll { mediaItem in
            let shouldRemove = deletedItemIDs.contains(mediaItem.fileRecordID ?? -1) // 直接用 ID 过滤
            if shouldRemove {
                print("[updateLocalDataSourceAfterDeletion] Removing MediaItem ID: \(mediaItem.fileRecordID ?? -1)")
            }
            return shouldRemove
        }
        refreshFilterViewStatus()
        print("[updateLocalDataSourceAfterDeletion] MediaItems removed: \(initialMediaItemsCount - self.mediaItems.count)")
        
        // 更新分组
        self.mediaSections = LXPhotoBackupManager.shared?.groupMediaByViewType(
            self.mediaItems,
            viewType: self.currentFilterType,
            mediaType: self.currentFilterMediaType
        ) ?? []
        
        // 刷新 UI
        DispatchQueue.main.async {
            self.isInSelectMode = false
            self.updateCollectionView(animated: true)
        }
        
        LXPhotosAccess.shared?.didDeleteSSDMediaItemsAndRefreshSystemAlbum(mediaItems: deletedItems) {
            NotificationCenter.default.post(name: .didDeleteSSDMediaItemsAndSystemAlbumRefreshed, object: self, userInfo: nil)
        }
        
        // 计算耗时
        let endTime = Date()
        let timeElapsed = endTime.timeIntervalSince(startTime)
        print("[updateLocalDataSourceAfterDeletion] Time elapsed: \(timeElapsed) seconds")
    }
            
    deinit {
        print("[LXSSDMediaListView]--deinit")
        notConnectView?.removeFromSuperviewAndCleanup()
        NotificationCenter.default.removeObserver(self)
        stopLoadMoreTimer()
    }
    
    // 如果没有照片和视频就隐藏筛选的 view
    private func refreshFilterViewStatus () {
        runOnMainThread { [weak self] in
            guard let self = self else { return }
//            self.filterView.isHidden = !(self.mediaItems.count > 0)
            self.filterView.isHidden = false
            self.refreshFilterActionSheetVC()
        }
    }
    
    // 更新 filterActionSheetVC
    private func refreshFilterActionSheetVC () {
        runOnMainThread { [weak self] in
            guard let self = self, let actionSheetVC = self.filterActionSheetVC else { return }
            self.updateFilterActionSheetVCData(filterActionSheetVC: actionSheetVC)
            actionSheetVC.updateBackupRulesSelectView()
        }
    }
    
    // 更新 storageView 的信息
    private func refreshStorageViewInfo () {
        if LXAppStateManager.shared.getAppState() == .appInBackground {
            // App 处在后台时不刷新
            return
        }
        
        let backupDiskURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
        guard backupDiskURL != nil else {
            print("Failed to get backup SSD URL")
            return
        }
        self.storageView.refreshDiskInfo(ssdUrl: backupDiskURL!)
        self.storageView.refreshItemCount(itemCount: self.mediaItems.count)
    }
    
    // 备份状态变化
    @objc private func handleCurrentBackupStatusChanged(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let newStatus = userInfo["newStatus"] as? BackupStatus else {
            return
        }
        
        self.storageView.refreshItemCount(itemCount: self.mediaItems.count)
        
        // 根据不同状态处理逻辑
        switch newStatus {
        case .backuping:
            refreshListViewAfterBackupStatusChanged()
        default:
            print("[handleCurrentBackupStatusChanged] Status is now idle. Perform cleanup.")
        }
    }
    
    @objc private func applicationDidBecomeActive() {
        // 只要视图在窗口中就刷新
        guard self.window != nil else { return }
        
        reloadVisibleCells()
    }
    

    // Logic to load media from the external SSD
    override func loadMedia() {
        let backupDiskURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
        guard backupDiskURL != nil else {
            print("Failed to get backup SSD URL")
            return
        }
        loadMediaFromSSD()
        refreshStorageViewInfo()
        loadDeviceData()
    }
    
    private func clearMediamItemsAndRefreshCollecitonView() {
        self.stopLoadMoreTimer()
        // 磁盘断开连接后，需要重置当前选择的设置
        self.currentSelectedDeviceId = UIDevice.persistentVendorID
        self.resetMediaData()
    }

    // Configure the cell with external SSD media
    override func configureCell(_ cell: LXMediaCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        // First call the parent class's implementation
        super.configureCell(cell, with: mediaItem, at: indexPath)
                
        let isYearView = (currentFilterType == .filter_view_year)
        let targetSize = changeSize() // Calculate the size
        let hasRestored = LXPhotosAccess.shared?.isMediaItemRestored(mediaItem)
//        logDebug("[LXSSDMediaListView]--isMediaItemRestored :\(hasRestored)")
        cell.configureExternalMedia(mediaItem: mediaItem, targetSize: targetSize, desUrl: ssdUrl, isYearView: isYearView,useCacheOnly: isScrolling)
    }
    
    // [重置数据]全量刷新前清理全部变量，并刷新页面
    private func resetMediaData() {
        // 清空分页相关变量
        self.lastLoadPreviousTime = .distantPast
        self.currentPageMaxId = nil
        self.lastPageCreationTime = nil
        self.hasPreviousRecords = false

        // 清空当前数据
        self.allFileRecords.removeAll()
        self.mediaItems.removeAll()
        self.mediaSections.removeAll()
        self.selectedAlbums.removeAll()
        self.isProcessing = false

        // 刷新 CollectionView
        DispatchQueue.main.async {
            self.updateCollectionView(animated: true)
        }
        
        refreshFilterViewStatus()
    }
        
    private func loadMediaFromSSD() {
        // 重置数据
        self.resetMediaData()
        if self.mediaItems.count == 0 {
            DispatchQueue.main.async {
                // Place UI-related code here
                self.startLoading() // example call
            }
        }
        loadMediaFromSSD_V2()
    }
    
    private func loadMediaFromSSD_V2() {
        if self.allFileRecords.isEmpty {
            DispatchQueue.main.async {
                self.startLoading() // 显示加载动画
            }
        }

        let pageSize = 100 //首页数据，看性能和加载时间可以修改
        let nextPageSize = 1000 // 后续每页数据，看性能和加载时间可以修改
        
        // 初始加载第一页
        LXExternalSSDMediaAccess.shared.loadMediaFromDisk_V3(
            uniqueDeviceId: currentSelectedDeviceId,
            pageSize: pageSize,
            initialCompletion: { [weak self] initialRecords, maxID, lastCreationTime, beginId, hasPrevious in
                guard let self = self else { return }
                
                self.lastFetchedFileRecordMaxId = maxID
                self.currentPageMaxId = beginId // 设置为返回的 beginId
                self.lastPageCreationTime = lastCreationTime
                self.hasPreviousRecords = hasPrevious
                
                logDebug("[loadMediaFromSSD_V2]--Fetch Initial Page Results: lastFetchedFileRecordMaxId \(self.lastFetchedFileRecordMaxId ?? 0) currentPageMaxId: \(self.currentPageMaxId ?? 0) lastPageCreationTime: \(self.lastPageCreationTime ?? 0) hasPrevious:\(hasPrevious)")
                
                // 转换初始记录为 MediaItem
                let initialMediaItems = initialRecords.compactMap {
                    LXExternalSSDMediaAccess.shared.convertFileRecordToMediaItem(fileRecord: $0)
                }
                
                // 更新媒体项和分组
                self.mediaItems = initialMediaItems.sorted {
                    $0.creationDate > $1.creationDate
                }
                refreshStorageViewInfo()
                refreshFilterViewStatus()
                
                self.mediaSections = LXPhotoBackupManager.shared?.groupMediaByViewType(
                    self.mediaItems,
                    viewType: self.currentFilterType,
                    mediaType: self.currentFilterMediaType
                ) ?? []
                
                DispatchQueue.main.async {
                    self.startLoadMoreTimer()
                    self.updateCollectionView(animated: true)
                    
                    // 非本机设备：没有实时增量刷新，也没有后续 timer 兜底
                    // 如果当前没有数据，且也没有更多旧数据，直接结束 loading
                    if !self.isViewingCurrentDevice,
                       self.mediaItems.isEmpty,
                       self.hasPreviousRecords == false {
                        self.stopLoading()
                    }
                }

                logDebug("[loadMediaFromSSD_V2--loadPreviousMedias]- lastFetchedFileRecordMaxId \(self.lastFetchedFileRecordMaxId ?? 0) currentPageMaxId: \(self.currentPageMaxId ?? 0) lastCreationTime: \(lastCreationTime) self.lastPageCreationTime:\(self.lastPageCreationTime)")
                // 自动加载后续分页数据
                self.loadPreviousMedias(pageMaxId: self.currentPageMaxId,lastCreationTime: lastCreationTime, pageSize: nextPageSize, autoLoad: true)
            }
        )
    }
    
    // 加载更多新数据，从当前 lastFetchedFileRecordMaxId 向后拉，即拉取最新插入的数据，主要用于备份过程中，实时刷新列表
    private func loadMoreMediaFromSSD() {
        guard isViewingCurrentDevice else {
            logDebug("[loadMoreMediaFromSSD] skipped: not viewing current device")
            return
        }
        
        guard !isLoadingMedia else {
            logDebug("[loadMoreMediaFromSSD] Skipped: already loading.")
            return
        }
        isLoadingMedia = true
        
        // 当 lastFetchedFileRecordMaxId 为 0 时，尝试加载所有数据
        if lastFetchedFileRecordMaxId == 0 {
            logDebug("[loadMoreMediaFromSSD] No previous max ID. Attempting to load all data.")
        }
        
        // 调用 LXExternalSSDMediaAccess.shared.loadMore
        LXExternalSSDMediaAccess.shared.loadMore(
            after: lastFetchedFileRecordMaxId,
            uniqueDeviceId: currentSelectedDeviceId,
            completion: { [weak self] additionalFileRecords, newMaxID in
                guard let self = self else { return }
                defer { self.isLoadingMedia = false } // 确保退出时还原
                
                if additionalFileRecords.isEmpty {
//                    print("[loadMoreMediaFromSSD] No more records to load.")
                    DispatchQueue.main.async {
                        self.isLoadingMedia = false
                        self.stopLoading()
                    }
                    return
                }
                
                // 如果 newMaxID 为 0 或 nil，保持 lastFetchedFileRecordMaxId 不变
                self.lastFetchedFileRecordMaxId = newMaxID ?? self.lastFetchedFileRecordMaxId
                
                // 去重：只保留未在 allFileRecords 中的记录
                let uniqueRecords = additionalFileRecords.filter { newRecord in
                    !self.allFileRecords.contains(where: { $0.id == newRecord.id })
                }
                
                // 更新 allFileRecords
                self.allFileRecords.append(contentsOf: uniqueRecords)
                
                // 将去重后的记录转换为 MediaItem
                let newMediaItems = uniqueRecords.compactMap { LXExternalSSDMediaAccess.shared.convertFileRecordToMediaItem(fileRecord: $0) }
                
                print(message: "[loadMoreMediaFromSSD] Loaded \(additionalFileRecords.count) records. uniqueRecords: \(uniqueRecords.count) records. New maxID: \(self.lastFetchedFileRecordMaxId ?? 0)")
                
                // 合并并根据 creationDate 排序
                self.mediaItems = (self.mediaItems + newMediaItems).sorted {
                    $0.creationDate > $1.creationDate
                }
                refreshStorageViewInfo()
                refreshFilterViewStatus()
                
                // 更新分组
                self.mediaSections = LXPhotoBackupManager.shared?.groupMediaByViewType(self.mediaItems, viewType: self.currentFilterType, mediaType: self.currentFilterMediaType) ?? []
                
                DispatchQueue.main.async {
                    // 刷新 UI
                    self.isLoadingMedia = false
                    self.updateCollectionView(animated: true)
                    if self.mediaItems.count == 0 {
                        // 如果外接盘中没有资源文件就需要将正在进行的动画关闭
                        DispatchQueue.main.async {
                            self.stopLoading()
                        }
                    }
                }
            }
        )
    }
    
    // 加载更多旧数据，从当前 pageMaxId 向前拉，即拉取分页未拉取完的老数据，主要用于备份用户浏览存量照片(向上拉)
    private func loadPreviousMedias(pageMaxId: Int64?, lastCreationTime: Int64?, pageSize: Int, autoLoad: Bool = false) {
        // 判断是否有旧数据
        guard hasPreviousRecords else {
            print("[loadPreviousMedias] No more previous records to load.")
            return
        }
        
        // 避免短时间内多次调用导致主线程卡顿
        let minimumInterval: TimeInterval = 2.0
        guard Date().timeIntervalSince(self.lastLoadPreviousTime) >= minimumInterval else {
            print("[loadPreviousMedias] Skipping due to minimum interval.")
            return
        }
        
        // 记录最近一次拉取时间，做频控
        self.lastLoadPreviousTime = Date() // 更新上次加载时间
        
        LXExternalSSDMediaAccess.shared.loadPrevious(
            before: pageMaxId ?? Int64.max,
            lastCreationTime: lastCreationTime ?? 0,
            pageSize: pageSize,
            uniqueDeviceId: currentSelectedDeviceId
        ) { [weak self] previousRecords, newBeginId,lastCreationTime in
            guard let self = self else { return }
            
            if previousRecords.isEmpty {
                print("[loadPreviousMedias] No more previous records to load.")
                return
            }
            
            // 去重：只保留未在 allFileRecords 中的记录
            let uniqueRecords = previousRecords.filter { newRecord in
                !self.allFileRecords.contains(where: { $0.id == newRecord.id })
            }
            
            // 更新 allFileRecords
            self.allFileRecords.append(contentsOf: uniqueRecords)
            
            // 将新记录转换为 MediaItem
            let newMediaItems = uniqueRecords.compactMap { LXExternalSSDMediaAccess.shared.convertFileRecordToMediaItem(fileRecord: $0) }
            
            // 合并并根据 creationDate 排序
            self.mediaItems = (self.mediaItems + newMediaItems).sorted {
                $0.creationDate > $1.creationDate
            }
            refreshStorageViewInfo()
            refreshFilterViewStatus()
            
            // 更新分组
            self.mediaSections = LXPhotoBackupManager.shared?.groupMediaByViewType(self.mediaItems, viewType: self.currentFilterType, mediaType: self.currentFilterMediaType) ?? []
            
            // 更新当前分页的最大 ID
            self.currentPageMaxId = newBeginId
            self.lastPageCreationTime = lastCreationTime
            
            print("[loadPreviousMedias] total MediaItems count:\(mediaItems.count) currentPageMaxId:\(String(describing: currentPageMaxId)) lastPageCreationTime:\(String(describing: lastCreationTime))")
            DispatchQueue.main.async {
                // 刷新 UI
                self.updateCollectionView(animated: true)
            }
            
            // 自动加载下一页
            if autoLoad {
                DispatchQueue.global().asyncAfter(deadline: .now() + minimumInterval) {
                    self.loadPreviousMedias(pageMaxId: newBeginId, lastCreationTime: lastCreationTime, pageSize: pageSize, autoLoad: false)
                }
            }
        }
    }
    
    // MARK:-- Actions for the bottom bar : Override 父类方法
    func handleSaveAction_old() {
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            if !(status == .authorized) {
                // 非允许完全访问
                DispatchQueue.main.async {
                    LXAlertView.showLXAlertView(topImageName: nil,
                                                title: nil,
                                                description: "app_album_no_permission_desc".lx_localized(),
                                                attributedDescription: nil,
                                                allowBtnTitle: "ok".lx_localized(),
                                                cancleBtnTitle: "",
                                                allowCallback: nil,
                                                cancleCallBack: nil)
                }
                return
            }
            
            let selectedItems = self.getSelectedItems()
            // Only allow a single file to be saved at a time
            guard !selectedItems.isEmpty else {
                self.isProcessing = false
                print("Please select a single item to save.")
                return
            }
            
            self.showLoadingToast(message: "saving".lx_localized())
            
            // 将选中的照片或视频保存到手机相册
            selectedItems.enumerated().forEach { index, mediaItem in
                LXPhotosAccess.shared?.saveMediaItemToAlbum(mediaItem: mediaItem) { success, error in
                    self.isProcessing = false
                    // TODO：taco 这里因为交互上没有单个失败和部分失败的提示，先暂时这么提示  if success && index == selectedItems.count - 1
                    if success {
                        self.showSucceedToast(message: "saved".lx_localized())
                        // 刷新 UI
                        DispatchQueue.main.async {
                            self.isInSelectMode = false
                            self.updateCollectionView(animated: true)
                        }
                        // 自己保存照片到相册，2秒内忽略相册通知变化，不触发自动备份
                        LXPhotoBackupManager.shared?.ignorePhotoLibraryChanges = true
                        
                        NotificationCenter.default.post(name: .LXPhoneMediaUpdated, object: nil)
                        self.removeBottomBar()
                        
                    } else {
                        logError("Error saving media: \(error?.localizedDescription ?? "Unknown error")")
                        LXCustomToast.shared.hide(timeInterval: 0.0)
                        if let error = error as NSError? {
                            logError("Error saving media 保存失败: \(error.localizedDescription)")
                            logError("Error saving media 错误代码: \(error.code)")
                            logError("Error saving media 错误信息: \(error.userInfo)")
                            if error.code == LXRestoreError.missingFileOnExternalDrive.rawValue {
                                // 文件缺失，触发删除逻辑
                                LXExternalSSDMediaAccess.shared.deleteMediaRecordsOnly(selectedItems) { success, error in
                                    // 开始删除
                                    self.isProcessing = false
                                    if success {
//                                        self.showSucceedToast(message: "deleted".lx_localized())
                                        // 发送通知，传递选中的对象列表
                                        self.updateLocalDataSourceAfterDeletion(deletedItems: selectedItems)
                                        self.removeBottomBar()
                                    } else {
                                        logError("Error deleting media items: \(error?.localizedDescription ?? "Unknown error")")
//                                        self.showSucceedToast(message: "failed")
                                    }
                                }

                                // 弹框提示文件被删除
                                DispatchQueue.main.async {
                                    LXAlertView.showLXAlertView(topImageName: nil,
                                                                title: nil,
                                                                description: "drive_file_deleted".lx_localized(),
                                                                attributedDescription: nil,
                                                                allowBtnTitle: "ok".lx_localized(),
                                                                cancleBtnTitle: "",
                                                                allowCallback: nil,
                                                                cancleCallBack: nil)
                                }
                                
                            } else if error.code == PHPhotosError.internalError.rawValue
                                       || error.code == PHPhotosError.notEnoughSpace.rawValue {
                                // 空间不足
                                // 这里相册磁盘空间不足测试出来的报错实际为
                                NotificationCenter.default.post(
                                    name: .handleBackingupWriteOrReadStreamError,
                                    object: nil,
                                    userInfo: [
                                        "errorCode": NSBundleOnDemandResourceOutOfSpaceError,
                                        "errorDescription": error.localizedDescription,
                                        "sSDWriteOutOfSpaceErrorDescription": NSMutableAttributedString()
                                    ]
                                )
                            }
                            
                        }
                        
                        // 刷新 UI
                        DispatchQueue.main.async {
                            self.isInSelectMode = false
                            self.updateCollectionView(animated: true)
                            self.removeBottomBar()
                        }
                    }
                }
            }
        }
    }
    
    override func handleSaveAction() {
        let selectedItems = self.getSelectedItems()
        guard !selectedItems.isEmpty else {
//            self.isProcessing = false
            logDebug("Please select at least one item to restore.")
            return
        }
        
        // 先退出选择态，避免还原过程中继续操作当前列表
        self.isInSelectMode = false
        self.updateCollectionView(animated: true)
        self.removeBottomBar()
        
        // 还原流程交给主VC处理
        restoreMediaItemsClosure?(selectedItems)

//        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
//            guard let self = self else { return }
//            
//            if status != .authorized {
//                DispatchQueue.main.async {
//                    LXAlertView.showLXAlertView(
//                        topImageName: nil,
//                        title: nil,
//                        description: "app_album_no_permission_desc".lx_localized(),
//                        attributedDescription: nil,
//                        allowBtnTitle: "ok".lx_localized(),
//                        cancleBtnTitle: "",
//                        allowCallback: nil,
//                        cancleCallBack: nil
//                    )
//                }
//                return
//            }
//            
//            let selectedItems = self.getSelectedItems()
//            guard !selectedItems.isEmpty else {
//                self.isProcessing = false
//                logDebug("Please select at least one item to restore.")
//                return
//            }
//            
//            // TODO:Comic 这个先注释了
////            self.showLoadingToast(message: "saving".lx_localized())
//            
//            LXPhotosAccess.shared?.batchRestoreMediaItemsToAlbum(
//                mediaItems: selectedItems,
//                progressHandler: { identifier, overallProgress, completedCount, remainingCount, estimatedRemainingTime in
//                    // 这里先预留进度回调
//                    // TODO: 后续如果要在 UI 上显示恢复进度 / 剩余时间，可以在这里更新
//                    logDebug(" [batchRestoreMediaItemsToAlbum] identifier: \(identifier) overallProgress: \(overallProgress) completedCount: \(completedCount) remainingCount: \(remainingCount) estimatedRemainingTime: \(String(describing: estimatedRemainingTime)) ")
//                },
//                completion: { [weak self] result in
//                    guard let self = self else { return }
//                    
//                    self.isProcessing = false
//                    LXCustomToast.shared.hide(timeInterval: 0.0)
//                    
//                    DispatchQueue.main.async {
//                        self.isInSelectMode = false
//                        self.updateCollectionView(animated: true)
//                        self.removeBottomBar()
//                    }
//                    
//                    // 自己恢复到相册，短时间内忽略相册通知变化，避免触发自动备份
//                    LXPhotoBackupManager.shared?.ignorePhotoLibraryChanges = true
//                    NotificationCenter.default.post(name: .LXPhoneMediaUpdated, object: nil)
//                    
//                    if result.isAllSuccess {
////                        self.showSucceedToast(message: "saved".lx_localized())
//                        logInfo("[handleSaveAction] batch restore finished successfully")
//                    } else {
//                        // 部分失败 / 全部失败，交给 restoreFailed / restoreCompleted 通知去弹框和更新状态
//                        logError("[handleSaveAction] batch restore finished with errors | total:\(result.totalCount) success:\(result.successCount) failed:\(result.failedCount)")
//                    }
//                }
//            )
//        }
    }
    
    override func handleDeleteAction() {
        if LXExternalSSDMediaAccess.shared.isExternalDriveReadOnly() {
            LXExternalSSDMediaAccess.shared.showExternalDriveReadOnlyError()
            return
        }
        
        let selectedItems = self.getSelectedItems()
        // If no items are selected, simply return
        guard !selectedItems.isEmpty else {
            print("No items selected for deletion.")
            self.isProcessing = false
            return
        }
        
        // 增加弹框确认
        showDeleteConfirmationDialog { [weak self] confirmed in
            guard let self = self, confirmed else { return }
            
            // 开始删除
            LXCustomToast.shared.show(
                message: "deleting".lx_localized(),
                icon: nil,            // No icon for loading
                isLoading: true,      // Show loading indicator
                duration: 30.0,        // Duration for the toast to remain visible
                interaction: false,   // Blocks user interaction
                bottomOffset: 152     // Distance from the bottom bar
            )
            
            // Call deleteMediaItems with selected items
            LXExternalSSDMediaAccess.shared.deleteMediaItems(selectedItems) { success, error in
                // 开始删除
                self.isProcessing = false
                if success {
                    self.showSucceedToast(message: "deleted".lx_localized())
                    // 发送通知，传递选中的对象列表
                    self.updateLocalDataSourceAfterDeletion(deletedItems: selectedItems)
                    self.removeBottomBar()
                } else {
                    print("Error deleting media items: \(error?.localizedDescription ?? "Unknown error")")
                    self.showSucceedToast(message: "failed")
                }
            }
        }
    }
    
    // MARK:-- No ConnectView
    // Method to show the no connection view
    func checkExternalSSDDetectedStatus() {
        if !(LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false) {
            // 没有连接SSD
            showNoExternalSSDDetected()
            // 可能掉盘强制提交最后一批PendingRecords
            LXFileDAO.shared.flushNow {
                logInfo("[checkExternalSSDDetectedStatus] 可能掉盘强制提交最后一批[LXFileRecored]-PendingRecords")
            }
            
            LXRestoreRecordDAO.shared.flushNow {
                logInfo("[checkExternalSSDDetectedStatus] 用户强制退出，提交最后一批[LXRestoreRecord]-PendingRecords")
            }
            
            // 清空数据，重新刷新
            self.clearMediamItemsAndRefreshCollecitonView()
        } else {
            notConnectView?.removeFromSuperviewAndCleanup()
            notConnectView = nil
            print(message: "[checkExternalSSDDetectedStatus]--notConnectView remove")
        }
    }
    
    func showNoExternalSSDDetected() {
        if notConnectView == nil {
            notConnectView = LXSSDLostConnectView()
        }
        
        // Check if it's already displayed
        if notConnectView?.superview == nil {
            self.addSubview(notConnectView!)
            notConnectView?.snp.makeConstraints { make in
                make.edges.equalToSuperview()
            }
        }
        
        notConnectView?.diskConnectedClosure = {
            // Handle disk connected logic here
        }
        
        notConnectView?.refreshClosure = { [weak self] in
            guard let self = self else { return }
            // Handle refresh logic here
            print("Refreshing external disk detection...")
            if !(LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false)  {
                print("External SSD is accessible, removing disconnect view.")
                self.notConnectView?.removeFromSuperviewAndCleanup() // Remove the view if SSD becomes accessible
                self.notConnectView = nil // Reset the disconnect view reference
               
                // Handle Reconnect drive logic here
                NotificationCenter.default.post(name: .didReconnectedDrive, object: nil)
            } else {
                print("Failed to access SSD")
            }
        }
        
        notConnectView?.changeDriveClosure = {  [weak self] in
            // Handle change drive logic here
            NotificationCenter.default.post(name: .changebackupDrive, object: nil)
        }
    }
    
    // remove no-connectionView
    func removeNoConnectionView() {
        notConnectView?.removeFromSuperviewAndCleanup()
        self.notConnectView = nil
    }
    
    
    // 更新 CollectionView，并处理动画逻辑
    override func updateCollectionView(animated: Bool) {
        guard !self.isAnimating else {
            print("Animation in progress, skipping updates.")
            return // Prevent overlapping animations
        }
        UIView.transition(with: self.collectionView,
                          duration: 0.3,  // The duration of the animation
                          options: .transitionCrossDissolve,  // Type of transition animation
                          animations: {
            self.configureLayout(for: self.currentViewType)
            self.collectionView.reloadData()  // This is where the reload happens with animation
        }) { finished in
            self.isAnimating = false
        }
        
        if self.mediaItems.count > 0{
            DispatchQueue.main.async {
                self.stopLoading()
            }
        }
    }
    
    // 启动定时器
    private func startLoadMoreTimer() {
        guard isViewingCurrentDevice else {
            stopLoadMoreTimer()
            return
        }
        
        self.stopLoadMoreTimer() // 确保之前的定时器已停止
        self.loadMoreTimer = Timer.scheduledTimer(withTimeInterval: loadMoreInterval, repeats: true) { [weak self] _ in
            self?.loadMoreMediaFromSSD()
        }
    }
    
    // 停止并释放定时器的方法
    private func stopLoadMoreTimer() {
        if let timer = loadMoreTimer {
            timer.invalidate()
            loadMoreTimer = nil
            print("[LXSSDMediaListView] Timer invalidated")
        }
    }
    
    override func scrollViewDidScroll(_ scrollView: UIScrollView) {
        super.scrollViewDidScroll(scrollView)
        
        let offsetY = scrollView.contentOffset.y
        let contentHeight = scrollView.contentSize.height
        let height = scrollView.frame.size.height
        
        // 如果滚动到内容的尾部 20%，触发分页加载
        if offsetY > contentHeight - height * 1.2 {
            if let lastFetchedId = self.lastFetchedFileRecordMaxId,
               let lastCreationTime = self.lastPageCreationTime,
               let currentPageId = self.currentPageMaxId,
               lastFetchedId > 0, lastCreationTime > 0, currentPageId > 0 {
                   
                self.loadPreviousMedias(pageMaxId: currentPageId, lastCreationTime: lastCreationTime, pageSize: 1000, autoLoad: false)
            } 
        }
    }
    
    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        isScrolling = true
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        isScrolling = false
        reloadVisibleCells()
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate {
            isScrolling = false
            reloadVisibleCells()
        }
    }

//    private func reloadVisibleCells() {
//        let visibleIndexPaths = collectionView.indexPathsForVisibleItems
//        collectionView.reloadItems(at: visibleIndexPaths)
//    }
    
    // 修复后的方法
    private func reloadVisibleCells() {
        guard UIApplication.shared.applicationState == .active,
              self.window != nil else {
            logInfo("[LXSSDMediaListView]--reloadVisibleCells 切后台不再刷新可见cell")
            return
        }
        
        collectionView.performBatchUpdates({
            let visibleIndexPaths = collectionView.indexPathsForVisibleItems
            let validIndexPaths = visibleIndexPaths.filter { indexPath in
                indexPath.section < collectionView.numberOfSections &&
                indexPath.item < collectionView.numberOfItems(inSection: indexPath.section)
            }
            
            if !validIndexPaths.isEmpty {
                collectionView.reloadItems(at: validIndexPaths)
            }
        }, completion: nil)
    }
}


extension LXSSDMediaListView {
    
    func handleDidSelectPhone(_ phone: LXPhoneRecord, index: Int) {
        guard currentSelectedDeviceId != phone.uniqueDeviceId else { return }
        currentSelectedDeviceId = phone.uniqueDeviceId
        logDebug("[LXSSDMediaListView] switch device -> \(phone.modelName), uid=\(phone.uniqueDeviceId)")
        switchToSelectedDevice(phone)
    }
    
    private func switchToSelectedDevice(_ phone: LXPhoneRecord) {
        stopLoadMoreTimer()
//        resetMediaData()
        loadMediaFromSSD()
        self.filterView.updateViewWithSelectedDevice(device: phone)
    }
    
    private var isViewingCurrentDevice: Bool {
        currentSelectedDeviceId == UIDevice.persistentVendorID
    }
}
