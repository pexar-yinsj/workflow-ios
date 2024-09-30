//
//  LXSSDMediaListView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/29.
//

class LXSSDMediaListView: LXMediaListBaseView {
    
    override init(frame: CGRect, viewType: MediaViewType) {
        super.init(frame: frame, viewType: viewType)
        
        // Initialize as per the requirements
        if self.currentViewType == .grouped {
            self.currentFilterType = .filter_view_day
        }
        
        loadMediaFromSSD()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // Logic to load media from the external SSD
    override func loadMedia() {
        let backupDiskURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
        guard let desUrl = backupDiskURL else {
            print("Failed to get backup SSD URL")
            return
        }
        
        LXExternalSSDMediaAccess.shared.loadMediaFromDisk(url: desUrl) { [weak self] mediaItems in
            guard let self = self else { return }
            self.mediaItems = mediaItems
            self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: self.currentFilterType)
            DispatchQueue.main.async {
                self.updateCollectionView()
            }
        }
    }

    // Configure the cell with external SSD media
    override func configureCell(_ cell: LXPhotoCollectionViewCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        let targetSize = changeSize() // Calculate the size
        cell.configureExternalMedia(mediaItem: mediaItem, targetSize: targetSize, desUrl: desUrl)
    }

    // Load media from the external SSD
    private func loadMediaFromSSD() {
        let ssdURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
        guard let url = ssdURL else {
            print("Failed to access SSD URL.")
            return
        }

        LXExternalSSDMediaAccess.shared.loadMediaFromDisk(url: url) { [weak self] mediaItems in
            guard let self = self else { return }
            self.mediaItems = mediaItems
            self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: self.currentFilterType)
            self.updateCollectionView()
        }
    }
}
