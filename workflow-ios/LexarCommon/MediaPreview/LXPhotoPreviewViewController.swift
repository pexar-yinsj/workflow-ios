//
//  LXPhotoPreviewViewController.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/21.
//

import UIKit
import Photos
import AVKit
import ProgressHUD

// Enum for source type
enum MediaSourceType {
    case systemAlbum
    case externalSSD
}

class LXPhotoPreviewViewController: LexarViewController, UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UIGestureRecognizerDelegate {
    
    private var initialTouchPoint: CGPoint = CGPoint(x: 0, y: 0) // Track initial touch point for downward swipe
    private var currentImageScale: CGFloat = 1.0 // Track current scale for image shrinking
    
    var mediaSourceType: MediaSourceType = .systemAlbum
    var initialIndex: IndexPath = IndexPath()
    var mediaSections: [MediaSection] = []
    
    private var videoPlayController: LXVideoPlayController!
    private var currentPlayingCell: LXMediaPreviewCell?
    private var currentPlayingMediaItem: MediaItem?
    
    private var topMaskView: UIView!
    
    // Separate flags for each button
    private var isSaveProcessing: Bool = false
    private var isDeleteProcessing: Bool = false
    private var isBackupProcessing: Bool = false
    
    // CollectionView for browsing media
    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.itemSize = view.bounds.size
        layout.minimumLineSpacing = 0
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.isPagingEnabled = true
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.register(LXMediaPreviewCell.self, forCellWithReuseIdentifier: LXMediaPreviewCell.identifier)
        return collectionView
    }()
    
    init(mediaSourceType: MediaSourceType, mediaSections: [MediaSection] = [], initialIndex: IndexPath) {
        self.mediaSourceType = mediaSourceType
        self.mediaSections = mediaSections
        self.initialIndex = initialIndex
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Register for video play/pause state updates
        NotificationCenter.default.addObserver(self, selector: #selector(handlePlayPauseStateUpdate(_:)), name: .videoPlayPauseStateUpdated, object: nil)
        
        // Register for video progress updates
        NotificationCenter.default.addObserver(self, selector: #selector(handleVideoProgressUpdate(_:)), name: .videoProgressUpdated, object: nil)
        
        // Create a topMaskView with a white background
        topMaskView = UIView()
        topMaskView.backgroundColor = .white
        view.addSubview(topMaskView)
        
        view.backgroundColor = .black
        titleView.leftBarType = .l_back_title
        titleView.rightBarType = .r_none
        titleView.backgroundColor = .white
        view.addSubview(titleView)
        
        // Set the frame of topMaskView to align with titleView
        topMaskView.frame = CGRect(x: 0, y: 0, width: view.bounds.width, height: titleView.frame.maxY)

        setupUI()
        
        // Add tap gesture to hide/show topBar, bottomBar, and playPauseButton
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(toggleUIElements))
        tapGesture.delegate = self
        view.addGestureRecognizer(tapGesture)
        
        // Add downward swipe gesture to dismiss the view controller
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
        panGesture.delegate = self
        view.addGestureRecognizer(panGesture)
        
        // Scroll to initial index
        let indexPath = initialIndex
        DispatchQueue.main.async {
            self.collectionView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: false)
            self.updateTitleForIndexPath(indexPath)
        }
    }
    
    deinit {
        // Remove observers
        NotificationCenter.default.removeObserver(self, name: .videoPlayPauseStateUpdated, object: nil)
        NotificationCenter.default.removeObserver(self, name: .videoProgressUpdated, object: nil)
    }
    
    private func setupUI() {
        view.addSubview(collectionView)
        collectionView.frame = CGRect(
            x: 0,
            y: titleView.frame.maxY,
            width: view.bounds.width,
            height: view.bounds.height - titleView.frame.maxY - 98
        )
        setupVideoPlayController()
        view.bringSubviewToFront(titleView)
    }
    
    private func setupVideoPlayController() {
        videoPlayController = LXVideoPlayController(frame: CGRect.zero,mediaSourceType: mediaSourceType)
        view.addSubview(videoPlayController)
        videoPlayController.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            videoPlayController.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            videoPlayController.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            videoPlayController.topAnchor.constraint(equalTo: view.topAnchor),
            videoPlayController.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        videoPlayController.isHidden = false  // Initially hidden
        
        videoPlayController.playPauseAction = { [weak self] isPlaying in
            guard let self = self, let cell = self.currentPlayingCell else { return }
            
            // Toggle play/pause on the correct cell
            if isPlaying {
                cell.playVideo()
            } else {
                cell.pauseVideo()
            }
        }
        
        videoPlayController.progressSliderAction = { [weak self] progress in
            guard let self = self, let cell = self.currentPlayingCell else { return }
            
            // Seek to the specified progress in the current cell
            cell.seekVideo(to: progress)
        }
        
        // Set up the actions with individual debounce logic
        videoPlayController.saveAction = { [weak self] in
            self?.debouncedAction(
                isProcessingFlag: { self?.isSaveProcessing ?? false },
                setProcessingFlag: { self?.isSaveProcessing = $0 },
                action: { self?.saveMedia() }
            )
        }
        
        videoPlayController.deleteAction = { [weak self] in
            self?.debouncedAction(
                isProcessingFlag: { self?.isDeleteProcessing ?? false },
                setProcessingFlag: { self?.isDeleteProcessing = $0 },
                action: { self?.deleteMedia() }
            )
        }
        
        videoPlayController.backupAction = { [weak self] in
            self?.debouncedAction(
                isProcessingFlag: { self?.isBackupProcessing ?? false },
                setProcessingFlag: { self?.isBackupProcessing = $0 },
                action: { self?.backupMedia() }
            )
        }
    }
    
    // Method to save media
    private func saveMedia() {
        guard let mediaItem = currentPlayingMediaItem else {
            print("No media item available to save.")
            isSaveProcessing = false
            return
        }
        
        if mediaSourceType == .externalSSD {
            LXPhotosAccess.shared.saveMediaItemToAlbum(mediaItem: mediaItem) { success, error in
                self.isSaveProcessing = false // Reset after async action completes
                if success {
                    print("Media saved successfully to the system album.")
                    ProgressHUD.succeed("[TODO]Media saved successfully")
                } else {
                    print("Failed to save media: \(error?.localizedDescription ?? "Unknown error")")
                    ProgressHUD.error("[TODO] Failed to save media")
                }
            }
        } else {
            // No save operation for systemAlbum
            isSaveProcessing = false
        }
    }
    
    // Method to delete media
    private func deleteMedia() {
        guard let mediaItem = currentPlayingMediaItem else {
            print("No media item available to delete.")
            isDeleteProcessing = false
            return
        }
        
        if mediaSourceType == .systemAlbum {
            if let asset = mediaItem.asset {
                LXPhotosAccess.shared.deletePhotos(assets: [asset]) { success, error in
                    self.isDeleteProcessing = false // Reset after async action completes
                    if success {
                        print("Media deleted successfully.")
                        self.handleMediaDeletion()
                        ProgressHUD.succeed("[TODO] Media deleted successfully")
                    } else {
                        print("Failed to delete media: \(error?.localizedDescription ?? "Unknown error")")
                        ProgressHUD.error("[TODO] Failed to delete media")
                    }
                }
            }
        } else {
            LXExternalSSDMediaAccess.shared.deleteMediaItems([mediaItem]) { success, error in
                self.isDeleteProcessing = false // Reset after async action completes
                if success {
                    print("Media deleted successfully from SSD.")
                    self.handleMediaDeletion()
                    ProgressHUD.succeed("[TODO] Media deleted successfully from SSD")
                } else {
                    print("Failed to delete media from SSD: \(error?.localizedDescription ?? "Unknown error")")
                    ProgressHUD.error("[TODO] Failed to delete media from SSD")
                }
            }
        }
    }
    
    // Method to handle media backup
    private func backupMedia() {
        guard let mediaItem = currentPlayingMediaItem else {
            print("No media item available to backup.")
            isBackupProcessing = false
            return
        }
        
        if mediaSourceType == .systemAlbum {
            let diskPath = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
            LXPhonePhotoBackupManager.shared.backupPhotosToSSD_V2(
                [mediaItem],
                diskPath: diskPath!,
                progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed, averageSpeed in
                    // Calculate the total number of items
                    let totalItems = completedPhotos + remainingAssets
                    
                    // Log the progress
                    print("Backing up asset \(assetId) - Progress: \(progress * 100)%")
                    print("Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(speed) bytes/sec, Average Speed: \(averageSpeed) bytes/sec")
                    
                },
                preBackupCompletion: { backedUpItems in
                    print("Pre-backup completed for 50 items.")
                },
                completion: { success, error in
                    // Reset the processing flag after backup completion
                    self.isBackupProcessing = false
                    
                    if success {
                        print("Backup completed successfully!")
                        ProgressHUD.succeed("Backup completed successfully!")
                    } else {
                        // Handle backup failure
                        print("Backup failed: \(error?.localizedDescription ?? "Unknown error")")
                        ProgressHUD.error("Backup failed")
                    }
                }
            )
        } else {
            isBackupProcessing = false
            print("Backup operation is not applicable for external SSD media.")
        }
    }
    
    private func handleMediaDeletion() {
        guard let currentItemIndex = collectionView.indexPathsForVisibleItems.first else { return }

        // Remove the current item from the data source
        var section = mediaSections[currentItemIndex.section]
        let deletedItem = section.items.remove(at: currentItemIndex.item)
        
        if section.items.isEmpty {
            // Remove the entire section if it's empty
            mediaSections.remove(at: currentItemIndex.section)
        } else {
            mediaSections[currentItemIndex.section] = section
        }

        if mediaSections.isEmpty {
            // If no more items are left, close the view controller
            self.dismiss(animated: true, completion: nil)
        } else {
            // Otherwise, update the collection view and scroll to the next item if possible
            collectionView.performBatchUpdates({
                collectionView.deleteItems(at: [currentItemIndex])
            }) { _ in
                // Scroll to the next item if it exists
                let nextItemIndex = currentItemIndex.item < section.items.count ? currentItemIndex.item : currentItemIndex.item - 1
                let nextIndexPath = IndexPath(item: nextItemIndex, section: currentItemIndex.section)

                if self.mediaSections.indices.contains(nextIndexPath.section),
                   self.mediaSections[nextIndexPath.section].items.indices.contains(nextIndexPath.item) {
                    self.collectionView.scrollToItem(at: nextIndexPath, at: .centeredHorizontally, animated: true)
                    self.updateTitleForIndexPath(nextIndexPath)
                }
            }
        }

        // Notify LXBackupPhotolistView with the updated media sections
        let notificationName = NSNotification.Name.backupPhotolistViewDidUpdate(for: mediaSourceType)

        NotificationCenter.default.post(name: notificationName, object: nil, userInfo: [
            "mediaSourceType": mediaSourceType,
            "updatedMediaSections": mediaSections,
            "deletedItem": deletedItem
        ])
    }
    
    
    // Toggle UI elements visibility
    @objc private func toggleUIElements() {
        let isHidden = titleView.isHidden
        titleView.isHidden = !isHidden
        topMaskView.isHidden = !isHidden
        videoPlayController.isHidden = !isHidden
    }
    
    // MARK: - Handle Pan Gesture for Dismiss with Animation
    @objc private func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: view)
        let velocity = gesture.velocity(in: view)
        
        switch gesture.state {
        case .began:
            initialTouchPoint = gesture.location(in: view)
        case .changed:
            if translation.y > 0 { // Downward swipe
                // Adjust alpha and scale based on swipe distance
                let percentage = translation.y / view.frame.height // Normalize the translation to a percentage
                
                // Scale down the collectionView
                let scaleFactor = max(0.85, 1 - percentage) // Shrink the collectionView, with a minimum scale of 0.85
                currentImageScale = scaleFactor
                collectionView.transform = CGAffineTransform(scaleX: scaleFactor, y: scaleFactor)
                
                // Fade out the titleView and videoPlayController more aggressively
                let alphaFactor = max(0, 1 - (percentage * 3)) // Alpha fades faster, scaling by a factor of 2
                titleView.alpha = alphaFactor
                topMaskView.alpha = alphaFactor
                
                videoPlayController.alpha = alphaFactor
                
                // Move the collectionView down based on the swipe
                collectionView.transform = collectionView.transform.translatedBy(x: 0, y: translation.y)
            }
        case .ended, .cancelled:
            // If the swipe distance or velocity exceeds the threshold, dismiss the view controller
            if translation.y > 150 || velocity.y > 500 {
                UIView.animate(withDuration: 0.3, animations: {
                    self.collectionView.alpha = 0
                    self.collectionView.transform = CGAffineTransform(translationX: 0, y: self.view.frame.height)
                }) { _ in
                    self.dismiss(animated: false, completion: nil)
                }
            } else {
                // Otherwise, restore everything back to its original state
                UIView.animate(withDuration: 0.3, animations: {
                    self.collectionView.transform = CGAffineTransform.identity
                    self.titleView.alpha = 1.0
                    self.topMaskView.alpha = 1.0
                    self.videoPlayController.alpha = 1.0
                })
            }
        default:
            break
        }
    }
        
    
    private func updateTitleForIndexPath(_ indexPath: IndexPath) {
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        currentPlayingMediaItem = mediaItem
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short
        
        // Example usage with a mediaItem
        configureTitleView(with: mediaItem.creationDate)
        
        // Hide video controls if media is not a video
        if mediaItem.mediaItemType != .MediaItem_video {
            videoPlayController.setVideoControlsHidden(true)
        } else {
            videoPlayController.setVideoControlsHidden(false)
        }
        
        if mediaSourceType == .systemAlbum
        {
            // Set canBackup default to true
            var canBackup: Bool = true
            if mediaItem.backupStatus == .backupCompleted {
                canBackup = false
            }
            
            // Update the bottom bar state
            videoPlayController.updateBottomBarState(canSave: false, canDelete: true, canBackup: canBackup)
        } else {
            // externalSSD TODO:Comic
            // externalSSD的保存功能的置逻辑待定
        }
    }
    
    
    // Create a method to configure the mainTitle and subtitle
    func configureTitleView(with date: Date) {
        // Date Formatter for the main title (e.g., "May 25, 2024")
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MMMM dd, yyyy"
        let mainTitle = dateFormatter.string(from: date)
        
        // Date Formatter for the subtitle (e.g., "19:28")
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"
        let subtitle = timeFormatter.string(from: date)
        
        // Set the two-line title with the formatted date and time
        titleView.setTwoLineTitle(mainTitle: mainTitle, subtitle: subtitle)
    }

    // MARK: - UICollectionView DataSource
    
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return mediaSections.count
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return mediaSections[section].items.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: LXMediaPreviewCell.identifier, for: indexPath) as! LXMediaPreviewCell
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        
        if mediaSourceType == .systemAlbum {
            cell.configureWithPHAsset(mediaItem.asset!, targetSize: collectionView.size)
        } else if mediaSourceType == .externalSSD {
            cell.configureSSDWithMediaItem(mediaItem, targetSize: collectionView.size)
        }
        
        // Keep reference to the cell that is playing the video
        currentPlayingCell = cell
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return collectionView.bounds.size
    }
    
    // Update title when scrolling
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        let visibleIndexPaths = collectionView.indexPathsForVisibleItems
        if let visibleIndexPath = visibleIndexPaths.first {
            updateTitleForIndexPath(visibleIndexPath)
        }
    }
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if touch.view?.isDescendant(of: titleView) == true {
            return false
        }
        return true
    }
    
    // Allow gestures to work simultaneously
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        // Allow videoPlayController and collectionView gestures to work together
        return true
    }

    
    @objc private func handleVideoProgressUpdate(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let progress = userInfo["progress"] as? Float,
              let currentTime = userInfo["currentTime"] as? String,
              let totalTime = userInfo["totalTime"] as? String else { return }
        
        // Update the progress slider in the videoPlayController
        videoPlayController.progressSlider.value = progress
        
        // Call updateTime to update the time labels
        videoPlayController.updateTime(currentTime: currentTime, totalTime: totalTime)
    }
    
    @objc private func handlePlayPauseStateUpdate(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let isPlaying = userInfo["isPlaying"] as? Bool else { return }
        
        // Update the play/pause button state
        videoPlayController.setPlayPauseState(isPlaying: isPlaying)
    }
}
