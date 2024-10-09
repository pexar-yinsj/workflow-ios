//
//  LXSSDMediaListView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/29.
//

class LXSSDMediaListView: LXMediaListBaseView {
    
    var ssdUrl: URL
    
    init(frame: CGRect, viewType: MediaViewType, ssdUrl: URL) {
        self.ssdUrl = ssdUrl
        
        // Pass listType to the parent class
        super.init(frame: frame, viewType: viewType, listType: .drive)
        
        // Initialize as per the requirements
        if self.currentViewType == .grouped {
            self.currentFilterType = .filter_view_day
        }
        
        // TODO:Comic
        // loadMediaFromSSD()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // Logic to load media from the external SSD
    override func loadMedia() {
        let backupDiskURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
        guard backupDiskURL != nil else {
            print("Failed to get backup SSD URL")
            return
        }
        
        loadMediaFromSSD()
        
        // TODO:Comic
        self.storageView.refreshDiskInfo(ssdUrl: ssdUrl)
    }

    // Configure the cell with external SSD media
    override func configureCell(_ cell: LXPhotoCollectionViewCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        // First call the parent class's implementation
        super.configureCell(cell, with: mediaItem, at: indexPath)
        
        let targetSize = changeSize() // Calculate the size
        cell.configureExternalMedia(mediaItem: mediaItem, targetSize: targetSize, desUrl: desUrl)
    }

    // Load media from the external SSD
//    private func loadMediaFromSSD() {
//        self.mediaItems.removeAll()
//        
//        LXExternalSSDMediaAccess.shared.loadMediaFromDisk(url: ssdUrl) { [weak self] mediaItems in
//            guard let self = self else { return }
//            self.mediaItems = mediaItems
//            self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: self.currentFilterType)
//            print(message: "[loadMediaFromSSD]--mediaItems.count :\(mediaItems.count)")
//            DispatchQueue.main.async {
//                self.updateCollectionView()
//            }
//        }
//    }
    
    // 分页拉取
    private func loadMediaFromSSD() {
        // Load media from SSD in batches
        LXExternalSSDMediaAccess.shared.loadMediaFromDisk(url: ssdUrl) { [weak self] mediaItems in
            guard let self = self else { return }
            self.mediaItems = mediaItems
            self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: self.currentFilterType)

            // Update the collection view with grouped data on the main thread
            DispatchQueue.main.async {
                self.updateCollectionView()
            }
        }
    }
}
