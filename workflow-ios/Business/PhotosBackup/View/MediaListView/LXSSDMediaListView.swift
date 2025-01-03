//
//  LXSSDMediaListView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/29.
//

import ProgressHUD

class LXSSDMediaListView: LXMediaListBaseView {
    
    private var notConnectView: PhotosBackupNotConnectView?
    
    private var allFileRecords: [FileRecord] = []
    // 用于存储当前页的最大 FileRecord ID
    private var lastFetchedFileRecordMaxId: Int64? = nil
    
    // 定时器
    private var loadMoreTimer: Timer?
    
    // 定时器间隔
    private let loadMoreInterval: TimeInterval = 2.0 // 每隔1秒调用一次
        
    init(frame: CGRect, viewType: MediaViewType, ssdUrl: URL) {
        super.init(frame: frame, viewType: viewType, listType: .drive, ssdUrl: ssdUrl)
        NotificationCenter.default.addObserver(self, selector: #selector(refreshDataFromPhoneMedia), name: .LXPhoneMediaUpdated, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleAppStateChange), name: UIApplication.willEnterForegroundNotification, object: nil)
        
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupNotification), name: .didBackupMediaToExternalDrive, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleDeleteNotification(_:)), name: .didDeleteMediaItemsFromExternalDrive, object: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    @objc private func refreshDataFromPhoneMedia() {
        // 手机相册准备好后刷新外接盘页面
        self.loadMediaFromSSD()
    }
    
    
    @objc private func handleAppStateChange(notification: Notification) {
        self.triggerDatabaseScanIfNeeded(context: "handleAppStateChange")
    }
    
    private func triggerDatabaseScanIfNeeded(context: String) {
        let currentStatus = LXPhotoBackupManager.shared.currentBackupStatus
        if ![.backuping, .checking, .scanning].contains(currentStatus) {
            LXPhotoBackupManager.shared.scanDatabaseAndReset { needRefreshData in
                if needRefreshData {
                    print("Database scan completed. Refreshing data...")
                    // 刷新页面的逻辑
                    self.loadMediaFromSSD_V2()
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
            // 将 MediaItem 转换为 FileRecord
            let deletedRecords = deletedItems.map { LXFileDAO.shared.convertMediaItemToFileRecord($0) }
            
            // 提取 filename 和 diskId
            let filenames = deletedRecords.map { $0.fileName }
            let diskId = LXExternalSSDMediaAccess.shared.getCurrentDiskId() ?? "unknown"
            
            print("[handleDeleteNotification] Filenames to delete: \(filenames)")
            
            // 调用软删除方法
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try LXFileDAO.shared.softDeleteByFilename(filenames: filenames, diskId: diskId)
                    print("[handleDeleteNotification] Successfully marked files as deleted in the database.")
                    
                    // 更新 UI 数据
                    DispatchQueue.main.async {
                        // 从当前数据中移除被删除的项
                        self.allFileRecords.removeAll { fileRecord in
                            filenames.contains(fileRecord.fileName)
                        }
                        self.mediaItems.removeAll { mediaItem in
                            filenames.contains(mediaItem.imgUrl?.lastPathComponent ?? "")
                        }
                        
                        // 刷新 UI
                        self.updateCollectionView(animated: true)
                    }
                } catch {
                    print("[handleDeleteNotification] Failed to mark files as deleted: \(error)")
                }
            }
        }
    }
    
    // New method to accept external media items and process them
    func updateWithExternalMediaItems(_ externalMediaItems: [MediaItem]) {
        // TODO:[RefactorDb-Delete]
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        stopLoadMoreTimer()
    }

    // Logic to load media from the external SSD
    override func loadMedia() {
        let backupDiskURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
        guard backupDiskURL != nil else {
            print("Failed to get backup SSD URL")
            return
        }
        loadMediaFromSSD()
        
     
        // TODO:Comic 这里有可能在首次copy的时候，没有触发扫描
        self.storageView.refreshDiskInfo(ssdUrl: ssdUrl)
    }
    
    func clearMediamItemsAndRefreshCollecitonView() {
        self.mediaItems.removeAll()
        self.mediaSections.removeAll()
        self.updateCollectionView()
    }

    // Configure the cell with external SSD media
    override func configureCell(_ cell: LXPhotoCollectionViewCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        // First call the parent class's implementation
        super.configureCell(cell, with: mediaItem, at: indexPath)
        
        let isYearView = (currentFilterType == .filter_view_year)
        let targetSize = changeSize() // Calculate the size
        cell.configureExternalMedia(mediaItem: mediaItem, targetSize: targetSize, desUrl: ssdUrl,isYearView: isYearView)
    }
        
    private func loadMediaFromSSD() {
        if self.mediaItems.count == 0 {
            DispatchQueue.main.async {
                // Place UI-related code here
                self.startLoading() // example call
            }
        }
        
        loadMediaFromSSD_V2()
        
        
//        // Load media from SSD with preloadCompletion and final completion
//        LXExternalSSDMediaAccess.shared.loadMediaFromDisk(
//            url: ssdUrl,
//            preloadCompletion: { [weak self] preloadedMediaItems in
//                guard let self = self else { return }
//                // Handle preloaded items (e.g., first 50 items)
//                self.mediaItems = preloadedMediaItems
//                self.mediaSections = LXPhotoBackupManager.shared.groupMediaByViewType(self.mediaItems, viewType: self.currentFilterType, mediaType: self.currentFilterMediaType)
//                // Update the collection view with preloaded data on the main thread
//                DispatchQueue.main.async {
//                    print(message: "[loadMediaFromSSD] -- preloadedMediaItems: \(preloadedMediaItems.count)")
//                    self.updateCollectionView(animated: false)
//                }
//            },
//            completion: { [weak self] loadedMediaItems in
//                guard let self = self else { return }
//                // Handle all loaded items once loading is complete
//                self.mediaItems = loadedMediaItems
//                self.mediaSections = LXPhotoBackupManager.shared.groupMediaByViewType(loadedMediaItems, viewType: self.currentFilterType, mediaType: self.currentFilterMediaType)
//                // Update the collection view with all the loaded data on the main thread
//                DispatchQueue.main.async {
//                    print(message: "[loadMediaFromSSD] -- loadedMediaItems: \(loadedMediaItems.count)")
//                    self.updateCollectionView(animated: false,isFinalRequest: true)
//                }
//            }
//        )
    }
    
    
    private func loadMediaFromSSD_V2() {
        if self.allFileRecords.isEmpty {
            DispatchQueue.main.async {
                self.startLoading() // 显示加载动画
            }
        }
        
        // 调用 LXExternalSSDMediaAccess.shared.loadMediaFromDisk_V2
        LXExternalSSDMediaAccess.shared.loadMediaFromDisk_V2(
            completion: { [weak self] allFileRecords, maxID in
                guard let self = self else { return }
                
                self.allFileRecords = allFileRecords
                self.lastFetchedFileRecordMaxId = maxID
                print(message: "[loadMediaFromSSD_V2]--allFileRecords count: \(allFileRecords.count) maxID: \(self.lastFetchedFileRecordMaxId)")
                
                // 将 FileRecord 转换为 MediaItem
                let mediaItems = allFileRecords.compactMap { LXExternalSSDMediaAccess.shared.convertFileRecordToMediaItem(fileRecord: $0) }
                
                self.mediaItems = mediaItems
                self.mediaSections = LXPhotoBackupManager.shared.groupMediaByViewType(self.mediaItems, viewType: self.currentFilterType, mediaType: self.currentFilterMediaType)
                // TODO:Comic
                DispatchQueue.main.async {
                    self.stopLoading() // 显示加载动画
                    self.updateCollectionView(animated: false)
                    self.startLoadMoreTimer()
                    // 调用封装的方法
                    self.triggerDatabaseScanIfNeeded(context: "loadMediaFromSSD_V2")
                }
            }
        )
    }
    
    private func loadMoreMediaFromSSD() {
        // 当 lastFetchedFileRecordMaxId 为 0 时，尝试加载所有数据
        if lastFetchedFileRecordMaxId == 0 {
            print("[loadMoreMediaFromSSD] No previous max ID. Attempting to load all data.")
        }
        
        // 调用 LXExternalSSDMediaAccess.shared.loadMore
        LXExternalSSDMediaAccess.shared.loadMore(
            after: lastFetchedFileRecordMaxId,
            completion: { [weak self] additionalFileRecords, newMaxID in
                guard let self = self else { return }
                
                if additionalFileRecords.isEmpty {
                    print("[loadMoreMediaFromSSD] No more records to load.")
                    return
                }
                
                // 更新数据
                self.allFileRecords.append(contentsOf: additionalFileRecords)
                self.lastFetchedFileRecordMaxId = newMaxID
                print(message: "[loadMoreMediaFromSSD] Loaded \(additionalFileRecords.count) records. New maxID: \(self.lastFetchedFileRecordMaxId ?? 0)")
                
                // 将新增的 FileRecord 转换为 MediaItem
                let newMediaItems = additionalFileRecords.compactMap { LXExternalSSDMediaAccess.shared.convertFileRecordToMediaItem(fileRecord: $0) }
                // 合并并根据 creationDate 排序
                let combinedMediaItems = (self.mediaItems + newMediaItems).sorted {
                    $0.creationDate > $1.creationDate // 按 creationDate 倒序
                }
                self.mediaItems = combinedMediaItems
                
                // 更新分组
                self.mediaSections = LXPhotoBackupManager.shared.groupMediaByViewType(self.mediaItems, viewType: self.currentFilterType, mediaType: self.currentFilterMediaType)
                
                DispatchQueue.main.async {
                    // 刷新 UI
                    self.updateCollectionView(animated: true)
                }
            }
        )
    }
    
    // MARK:-- Actions for the bottom bar : Override 父类方法
    override func handleSaveAction() {
            let selectedItems = self.getSelectedItems()
            // Only allow a single file to be saved at a time
            guard selectedItems.count == 1, let mediaItem = selectedItems.first else {
                self.isProcessing = false
                print("Please select a single item to save.")
                return
            }
            
            // Call saveMediaItemToAlbum for the selected item
            LXPhotosAccess.shared.saveMediaItemToAlbum(mediaItem: mediaItem) { success, error in
                self.isProcessing = false
                if success {
                    print("Media saved to Lexar album successfully!")
                    ProgressHUD.succeed("Media saved to Lexar album successfully")
                    
                    // Notify the phone media list view to update its data source
                    NotificationCenter.default.post(name: .LXPhoneMediaUpdated, object: nil)
                    // TODO:Comic 移除悬浮条
                    self.removeBottomBar()
                } else {
                    print("Error saving media: \(error?.localizedDescription ?? "Unknown error")")
                    ProgressHUD.error("[TODO] Error saving media")
                }
            }
    }
    
    override func handleDeleteAction() {
            let selectedItems = self.getSelectedItems()
            // If no items are selected, simply return
            guard !selectedItems.isEmpty else {
                print("No items selected for deletion.")
                self.isProcessing = false
                return
            }
            
            // Call deleteMediaItems with selected items
            LXExternalSSDMediaAccess.shared.deleteMediaItems(selectedItems) { success, error in
                self.isProcessing = false
                if success {
                    print("Selected media items deleted successfully.")
                    // Update the UI after deletion
                    // TODO:Comic
                    self.loadMediaFromSSD()
                    
                    ProgressHUD.succeed("[TODO] Selected media items deleted successfully")
                    
                    // 发送通知，传递选中的对象列表
                    NotificationCenter.default.post(name: .didDeleteMediaItemsFromExternalDrive, object: nil, userInfo: ["deletedItems": selectedItems])
                               
                    
                    // TODO:Comic 移除悬浮条
                    self.removeBottomBar()
                } else {
                    print("Error deleting media items: \(error?.localizedDescription ?? "Unknown error")")
                    
                    ProgressHUD.error("[TODO] Error deleting media items")
                }
            }
    }
    
    // MARK:-- No ConnectView
    // Method to show the no connection view
    func checkExternalSSDDetectedStatus() {
        if LXPhotoBackupManager.shared.isBackupSetupFinished() && !LXPhotoBackupManager.shared.isBackupedSSDAccessible() {
            // 没有连接SSD
            showNoExternalSSDDetected()
            // 清空数据，重新刷新
            self.clearMediamItemsAndRefreshCollecitonView()
        } else {
            notConnectView?.removeFromSuperviewAndCleanup()
            print(message: "[checkExternalSSDDetectedStatus]--notConnectView remove")
        }
    }
    
    func showNoExternalSSDDetected() {
        if notConnectView == nil {
            notConnectView = PhotosBackupNotConnectView()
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
        
        notConnectView?.refreshClosure = {
            // Handle refresh logic here
            print("Refreshing external disk detection...")
            if LXPhotoBackupManager.shared.isBackupedSSDAccessible() {
                print("External SSD is accessible, removing disconnect view.")
                self.notConnectView?.removeFromSuperviewAndCleanup() // Remove the view if SSD becomes accessible
                self.notConnectView = nil // Reset the disconnect view reference
               
                // Handle Reconnect drive logic here
                NotificationCenter.default.post(name: .didReconnectedDrive, object: nil)
            } else {
                print("Failed to access SSD")
            }
        }
        
        notConnectView?.changeDriveClosure = {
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
        
        if self.mediaItems.count > 0{
            DispatchQueue.main.async {
                self.stopLoading()
                // Continue with other UI code if needed
            }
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
    }
    
    // 启动定时器
    private func startLoadMoreTimer() {
        self.stopLoadMoreTimer() // 确保之前的定时器已停止
        self.loadMoreTimer = Timer.scheduledTimer(withTimeInterval: loadMoreInterval, repeats: true) { [weak self] _ in
            self?.loadMoreMediaFromSSD()
        }
    }
    
    // 停止定时器
    private func stopLoadMoreTimer() {
        self.loadMoreTimer?.invalidate()
        self.loadMoreTimer = nil
    }
}
