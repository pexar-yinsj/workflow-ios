//
//  LXSSDMediaListView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/29.
//

import ProgressHUD

class LXSSDMediaListView: LXMediaListBaseView {
    
    private var notConnectView: PhotosBackupNotConnectView?
        
    init(frame: CGRect, viewType: MediaViewType, ssdUrl: URL) {
        super.init(frame: frame, viewType: viewType, listType: .drive, ssdUrl: ssdUrl)
        
        NotificationCenter.default.addObserver(self, selector: #selector(refreshDataFromPhoneMedia), name: .LXPhoneMediaUpdated, object: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    @objc private func refreshDataFromPhoneMedia() {
        // Refresh the SSD media list view when phone media is updated
        self.loadMediaFromSSD()
    }
    
    // New method to accept external media items and process them
    func updateWithExternalMediaItems(_ externalMediaItems: [MediaItem]) {
        // Check if the current data source already has items
        guard mediaItems.isEmpty else {
            print("Data source already has items, canceling the current refresh.")
            return // Cancel the current refresh if mediaItems already has data
        }
        // TODO:Comic 现在做了分页，可能会出现多次刷新，看看怎么优化
        // Set the external media items to the class's mediaItems property
        self.mediaItems = externalMediaItems
        
        // Group the media items by the current view type (day, month, year, etc.)
        self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(externalMediaItems, viewType: self.currentFilterType, mediaType:self.currentFilterMediaType)
        
        // Update the collection view with the new media items on the main thread
        DispatchQueue.main.async {
            print(message: "[updateWithExternalMediaItems] -- externalMediaItems: \(externalMediaItems.count)")
            self.updateCollectionView(animated: false)
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: .LXPhoneMediaUpdated, object: nil)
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
        
        // Load media from SSD with preloadCompletion and final completion
        LXExternalSSDMediaAccess.shared.loadMediaFromDisk(
            url: ssdUrl,
            preloadCompletion: { [weak self] preloadedMediaItems in
                guard let self = self else { return }
                // Handle preloaded items (e.g., first 50 items)
                self.mediaItems = preloadedMediaItems
                self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(self.mediaItems, viewType: self.currentFilterType, mediaType: self.currentFilterMediaType)
                
                // Update the collection view with preloaded data on the main thread
                DispatchQueue.main.async {
                    print(message: "[loadMediaFromSSD] -- preloadedMediaItems: \(preloadedMediaItems.count)")
                    self.updateCollectionView(animated: false)
                }
            },
            completion: { [weak self] loadedMediaItems in
                guard let self = self else { return }
                // Handle all loaded items once loading is complete
                
                self.mediaItems = loadedMediaItems
                self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(loadedMediaItems, viewType: self.currentFilterType, mediaType: self.currentFilterMediaType)
                
                // Update the collection view with all the loaded data on the main thread
                DispatchQueue.main.async {
                    print(message: "[loadMediaFromSSD] -- loadedMediaItems: \(loadedMediaItems.count)")
                    self.updateCollectionView(animated: false)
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
        if LXPhonePhotoBackupManager.shared.isBackupSetupFinished() && !LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible()
        {
            // 没有连接SSD
            showNoExternalSSDDetected()
            // 清空数据，重新刷新
            self.clearMediamItemsAndRefreshCollecitonView()
        }
        else
        {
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
            if LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible() {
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
}
