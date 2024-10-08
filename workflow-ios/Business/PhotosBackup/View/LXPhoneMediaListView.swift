//
//  LXPhoneMediaListView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/19.
//

import UIKit
import Photos

class LXPhoneMediaListView: LXMediaListBaseView {

    init(frame: CGRect, viewType: MediaViewType) {
        // Pass listType to the parent class
        super.init(frame: frame, viewType: viewType, listType: .phone)
        
        if self.currentViewType == .normal {
            // In normal mode, always use the daily filter view
            self.currentFilterType = .filter_view_day
        }
        
        //TODO:Comic
        // Request authorization and load photos
        //        requestAuthorizationAndLoadPhotos()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadMedia() {
        requestAuthorizationAndLoadPhotos()
    }
    
    // Method to load media from the phone's photo library
    private func loadPhoneMedias() {
        // TODO:Comic
        albums = LXPhotosAccess.shared.loadAlbums()
        
        // Logic to load media from the phone
        LXPhotosAccess.shared.fetchAlbumsWithSelectedAlbums(albums: albums) { [weak self] mediaItems in
            guard let self = self else { return }
            self.mediaItems = mediaItems
            
            // Group media by the selected view type
            self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: self.currentFilterType)
            
            // Filter and group the media items by view type if necessary
            if self.currentViewType == .grouped {
                self.mediaSections = LXPhonePhotoBackupManager.shared.groupMediaByViewType(mediaItems, viewType: self.currentFilterType)
            } else {
                self.mediaSections = [MediaSection(title: "Normal", items: mediaItems)]
            }
            
            // Update the collection view on the main thread
            DispatchQueue.main.async {
                self.updateCollectionView()
            }
        }
    }
        
    // Request permission to access the photo library and load photos
    private func requestAuthorizationAndLoadPhotos() {
        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
            guard let self = self else { return }
            if granted {
                self.loadPhoneMedias() // Load photos after authorization is granted
            } else {
                print("No permission to access the photo library")
            }
        }
    }

    // Configures the cell with the correct media item
    override func configureCell(_ cell: LXPhotoCollectionViewCell, with mediaItem: MediaItem, at indexPath: IndexPath) {
        // First call the parent class's implementation
        super.configureCell(cell, with: mediaItem, at: indexPath)
        
        let targetSize = changeSize() // Calculate the appropriate size
        cell.configureMedia(mediaItem: mediaItem, targetSize: targetSize, desUrl: desUrl)
    }
}
