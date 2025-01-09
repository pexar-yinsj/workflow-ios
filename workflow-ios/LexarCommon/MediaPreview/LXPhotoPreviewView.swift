//
//  LXPhotoPreviewView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/30.
//

import UIKit

// Enum for source type
enum MediaSourceType {
    case systemAlbum
    case externalSSD
}

class LXPhotoPreviewView: LXBaseView, UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UIGestureRecognizerDelegate {
    
    private var initialTouchPoint: CGPoint = CGPoint(x: 0, y: 0) // Track initial touch point for downward swipe
    // 添加变量来跟踪滑动方向
    private var isHorizontalSwipe = false
    private var isVerticalSwipe = false
    private let bottomBar = LXPhotoPreviewBottomBar()
    private var titleView: LexarMiniTitleView!
    var mediaSourceType: MediaSourceType = .systemAlbum
    var initialIndex: IndexPath = IndexPath()
    var mediaSections: [MediaSection] = []
    private var currentPlayingCell: LXMediaPreviewCell?
    private var currentPlayingMediaItem: MediaItem?
    private var topMaskView: UIView!
    var desUrl: URL!
    // Separate flags for each button
    private var isSaveProcessing: Bool = false
    private var isDeleteProcessing: Bool = false
    private var isBackupProcessing: Bool = false
    
    // CollectionView for browsing media
    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.itemSize = self.bounds.size
        layout.minimumLineSpacing = 0
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.isPagingEnabled = true
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.register(LXMediaPreviewCell.self, forCellWithReuseIdentifier: LXMediaPreviewCell.identifier)
        return collectionView
    }()
        
    init(frame: CGRect, mediaSourceType: MediaSourceType, mediaSections: [MediaSection], initialIndex: IndexPath, desUrl: URL) {
        self.mediaSourceType = mediaSourceType
        self.mediaSections = mediaSections
        self.initialIndex = initialIndex
        self.desUrl = desUrl
        super.init(frame: frame)
        setupNotificationObservers()
        createSubViews()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        setupTitleView()
        setupUI()
        setupBottomBar()
        
        // Add tap gesture to hide/show topBar, bottomBar, and playPauseButton
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(toggleUIElements))
        tapGesture.delegate = self
        self.addGestureRecognizer(tapGesture)
        
        // Add downward swipe gesture to dismiss the view controller
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
        panGesture.delegate = self
        self.addGestureRecognizer(panGesture)
        
        // Scroll to initial index
        let indexPath = initialIndex
        DispatchQueue.main.async {
            self.collectionView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: false)
            self.updateTitleForIndexPath(indexPath)
        }
    }
    
    private func setupTitleView() {
        topMaskView = UIView()
        topMaskView.backgroundColor = .white
        addSubview(topMaskView)
        // TODO:Comic 待换用新api
        titleView = LexarMiniTitleView(frame: CGRect(x: 0, y: UIApplication.shared.statusBarFrame.height, width: UIScreen.main.bounds.width, height: 70))
        titleView.leftBarType = .l_back
        titleView.rightBarType = .r_none
        titleView.backgroundColor = .white
        titleView.backClosure = { [weak self] in
            self?.removeFromSuperview()
        }
        addSubview(titleView)
        topMaskView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: titleView.frame.maxY)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: .backupStatusDidChange, object: nil)
        print("[LXPhotoPreviewView]--deinit")
    }
    
    private func setupUI() {
        self.addSubview(collectionView)
        collectionView.frame = CGRect(
            x: 0,
            y: 0,
            width: self.bounds.width,
            height: self.bounds.height
        )
        
        self.bringSubviewToFront(topMaskView)
        self.bringSubviewToFront(titleView)
    }
    
    private func setupBottomBar() {
        bottomBar.mediaSourceType = self.mediaSourceType
        self.addSubview(bottomBar)
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            bottomBar.leadingAnchor.constraint(equalTo: self.leadingAnchor),
            bottomBar.trailingAnchor.constraint(equalTo: self.trailingAnchor),
            bottomBar.bottomAnchor.constraint(equalTo: self.bottomAnchor),
            bottomBar.heightAnchor.constraint(equalToConstant: 98)
        ])
        
        // Set initial state for buttons
        bottomBar.updateButtonsState(canSave: false, canDelete: false, canBackup: false)
        
        bottomBar.saveAction = { [weak self] in
            self?.saveMedia()
        }
        
        bottomBar.deleteAction = { [weak self] in
            self?.deleteMedia()
        }
        
        bottomBar.backupAction = { [weak self] in
            self?.backupMedia()
        }
    }
    
    // Update BottomBar based on the current media item
    private func updateBottomBar(for mediaItem: MediaItem) {
        var canSave = false
        var canDelete = false
        var canBackup = false
        
        if mediaSourceType == .systemAlbum {
            canDelete = true
            canBackup = mediaItem.backupStatus != .backupCompleted // Only allow backup if it's not already backed up
            if LXExternalSSDMediaAccess.shared.isAssetBackedup(asset: mediaItem.asset!, in: self.desUrl) {
                // 如果已经备份到磁盘，则黑灰
                canBackup = false
            }
        
        } else if mediaSourceType == .externalSSD {
            canSave = true
            canDelete = true
            canBackup = false // No backup from external SSD
        }
        
        // Update bottom bar state with available actions
        bottomBar.updateButtonsState(canSave: canSave, canDelete: canDelete, canBackup: canBackup)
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
                
                self.showLoadingToast(message: "saving".lx_localized())
                
                if success {
                    print("Media saved successfully to the system album.")
                    self.showSucceedToast(message: "Media saved successfully")
                } else {
                    print("Failed to save media: \(error?.localizedDescription ?? "Unknown error")")
                    self.showSucceedToast(message: "Failed to save media")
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
                    self.showLoadingToast(message: "deleting".lx_localized())
                    if success {
                        print("Media deleted successfully.")
                        self.handleMediaDeletion()
                        self.showSucceedToast(message: "deleted".lx_localized())
                    } else {
                        print("Failed to delete media: \(error?.localizedDescription ?? "Unknown error")")
                        self.showSucceedToast(message: "Deleted Failed")
                    }
                }
            }
        } else {
//            LXExternalSSDMediaAccess.shared.deleteMediaItems([mediaItem]) { success, error in
//                self.isDeleteProcessing = false // Reset after async action completes
//                self.showLoadingToast(message: "Deleting")
//                if success {
//                    print("Media deleted successfully from SSD.")
//                    self.handleMediaDeletion()
//                    self.showSucceedToast(message: "Delete")
//                } else {
//                    print("Failed to delete media from SSD: \(error?.localizedDescription ?? "Unknown error")")
//                    self.showSucceedToast(message: "Deleted Failed")
//                }
//            }
            // Show confirmation dialog before deleting
            showDeleteConfirmationDialog { [weak self] confirmed in
                guard let self = self, confirmed else { return }
                
                // Proceed with deletion after confirmation
                LXExternalSSDMediaAccess.shared.deleteMediaItems([mediaItem]) { success, error in
                    self.isDeleteProcessing = false // Reset after async action completes
                    self.showLoadingToast(message: "deleting".lx_localized())
                    if success {
                        print("Media deleted successfully from SSD.")
                        // 发送通知，传递选中的对象列表
                        NotificationCenter.default.post(name: .didDeleteMediaItemsFromExternalDrive, object: nil, userInfo: ["deletedItems": [mediaItem]])
                                   
                        self.handleMediaDeletion()
                        self.showSucceedToast(message: "delete".lx_localized())
                    } else {
                        print("Failed to delete media from SSD: \(error?.localizedDescription ?? "Unknown error")")
                        self.showSucceedToast(message: "Deleted Failed")
                    }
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
            let diskPath = self.desUrl
            LXPhotoBackupManager.shared.backupPhotosToSSD_V2(
                [mediaItem],
                diskPath: diskPath!,
                progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed, remainingTime in
                    // Calculate the total number of items
                    let totalItems = completedPhotos + remainingAssets
                    
                    // Log the progress
                    print("Backing up asset \(assetId) - Progress: \(progress * 100)%")
                    print("Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(speed) bytes/sec, remainingTime: \(remainingTime)")
                    
                    self.showLoadingToast(message: "backing_up".lx_localized())
                },
                completion: { success, error in
                    // Reset the processing flag after backup completion
                    self.isBackupProcessing = false
                    
                    if success {
                        print("Backup completed successfully!")
                        // 批量插入操作需要50条才会自动提交一次，这里单个或少量备份，需要手动flash一下
                        LXFileDAO.shared.flushNow {
                            print("[FlushNow]强制写入数据库成功，通知页面刷新数据")
                            // 发送通知
                            NotificationCenter.default.post(name: .didBackupMediaToExternalDrive, object: nil)
                        }
                        
                        self.showSucceedToast(message: "backed_up".lx_localized())
                    } else {
                        // Handle backup failure
                        print("Backup failed: \(error?.localizedDescription ?? "Unknown error")")
                        self.showSucceedToast(message: "Backed up Failed")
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
        
        // Track if the section will be removed
        let sectionShouldBeRemoved = section.items.isEmpty
        
        collectionView.performBatchUpdates({
            if sectionShouldBeRemoved {
                // Remove the entire section if it's empty
                mediaSections.remove(at: currentItemIndex.section)
                collectionView.deleteSections(IndexSet(integer: currentItemIndex.section))
            } else {
                // Just remove the item if the section still has other items
                mediaSections[currentItemIndex.section] = section
                collectionView.deleteItems(at: [currentItemIndex])
            }
        }) { _ in
            // Handle scrolling to the next item if the current section was not removed
            if !sectionShouldBeRemoved {
                let nextItemIndex = currentItemIndex.item < section.items.count ? currentItemIndex.item : currentItemIndex.item - 1
                let nextIndexPath = IndexPath(item: nextItemIndex, section: currentItemIndex.section)
                
                if self.mediaSections.indices.contains(nextIndexPath.section),
                   self.mediaSections[nextIndexPath.section].items.indices.contains(nextIndexPath.item) {
                    self.collectionView.scrollToItem(at: nextIndexPath, at: .centeredHorizontally, animated: true)
                    self.updateTitleForIndexPath(nextIndexPath)
                }
            } else if self.mediaSections.isEmpty {
                // If all sections are removed, dismiss the view controller
                self.dismiss(animated: true, completion: nil)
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
    
    // Method to show the confirmation dialog
    private func showDeleteConfirmationDialog(completion: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: "app_album_delete_dialog_tip".lx_localized(), preferredStyle: .alert)
        let noAction = UIAlertAction(title: "No", style: .default) { _ in
            completion(false)
        }
        alert.addAction(noAction)
        let yesAction = UIAlertAction(title: "Yes", style: .default) { _ in
            completion(true)
        }
        alert.addAction(yesAction)
        if let topController = getTopMostViewController() {
            topController.present(alert, animated: true, completion: nil)
        }
        
        // 设置两个按钮的字体颜色为相同的颜色
        // 设置字体颜色相同
        let actionColor = UIColor.black
        noAction.setValue(actionColor, forKey: "titleTextColor")
        yesAction.setValue(actionColor, forKey: "titleTextColor")
    }
    
    
    // Toggle UI elements visibility
    @objc private func toggleUIElements() {
        let isHidden = titleView.isHidden
        titleView.isHidden = !isHidden
        topMaskView.isHidden = !isHidden
        bottomBar.isHidden = !isHidden
        //        self.backgroundColor = !isHidden ? .black : getLexarColor(type: .color_background0)
        collectionView.backgroundColor = !isHidden ? .black : getLexarColor(type: .color_background0)
        
        // Adjust the current cell's background color
        if let currentCell = collectionView.visibleCells.first as? LXMediaPreviewCell {
            currentCell.backgroundColor = !isHidden ? .black : getLexarColor(type: .color_background0)
            
            // Determine if the current media item is a video
            let isVideo: Bool
            if let asset = currentPlayingMediaItem?.asset {
                isVideo = asset.mediaType == .video
            } else {
                isVideo = currentPlayingMediaItem?.mediaItemType == .MediaItem_video
            }
            
            // Show or hide the videoPlayController if the media is a video
            if isVideo {
                currentCell.videoPlayController?.isHidden = !isHidden 
            }
        }
    }
    
    // MARK: - Handle Pan Gesture for Dismiss with Animation
//    @objc private func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
//        let translation = gesture.translation(in: self)
//        
//        switch gesture.state {
//        case .began:
//            // Reset initial conditions and track the touch starting point
//            initialTouchPoint = gesture.location(in: self)
//            isHorizontalSwipe = false
//            isVerticalSwipe = false
//            collectionView.isScrollEnabled = true // Enable horizontal scrolling initially
//            
//        case .changed:
//            // Determine initial swipe direction only once
//            if !isHorizontalSwipe && !isVerticalSwipe {
//                if abs(translation.x) > abs(translation.y) {
//                    isHorizontalSwipe = true
//                } else {
//                    isVerticalSwipe = true
//                    collectionView.isScrollEnabled = false // Disable horizontal scrolling when vertical swipe is detected
//                }
//            }
//            
//            if isHorizontalSwipe {
//                // Allow horizontal swipe and block vertical animations
//                return
//            }
//            
//            if isVerticalSwipe && translation.y > 0 {
//                // Handle vertical swipe with cell scaling and move effect
//                if let currentCell = collectionView.visibleCells.first {
//                    let translationPercentageY = translation.y / self.frame.height
//                    let scaleFactor = max(0.6, 1 - translationPercentageY) // Calculate scaling based on vertical distance
//                    
//                    // Adjust scaling and translation for the cell
//                    currentCell.transform = CGAffineTransform(translationX: translation.x, y: translation.y)
//                        .scaledBy(x: scaleFactor, y: scaleFactor)
//                    
//                    // Adjust alpha for other views
//                    let alphaFactor = max(0, 1 - translationPercentageY * 0.5)
//                    titleView.alpha = alphaFactor
//                    topMaskView.alpha = alphaFactor
//                    bottomBar.alpha = alphaFactor
//                    self.alpha = alphaFactor
//                }
//            }
//            
//        case .ended, .cancelled:
//            if isVerticalSwipe && translation.y > 10 {
//                // Trigger dismissal if vertical swipe was sufficient
//                if let currentCell = collectionView.visibleCells.first {
//                    dismissWithAnimation(for: currentCell)
//                }
//            } else {
//                // Revert any changes if swipe was too short
//                if let currentCell = collectionView.visibleCells.first {
//                    UIView.animate(withDuration: 0.1) {
//                        currentCell.transform = .identity
//                        self.titleView.alpha = 1.0
//                        self.topMaskView.alpha = 1.0
//                        self.bottomBar.alpha = 1.0
//                    }
//                }
//            }
//            collectionView.isScrollEnabled = true // Re-enable horizontal scrolling after gesture ends or is cancelled
//
//        default:
//            break
//        }
//    }
    
    @objc private func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: self)
        
        switch gesture.state {
        case .began:
            // Reset initial conditions and track the touch starting point
            initialTouchPoint = gesture.location(in: self)
            isHorizontalSwipe = false
            isVerticalSwipe = false
            collectionView.isScrollEnabled = true // Enable horizontal scrolling initially
            
        case .changed:
            // Determine initial swipe direction only once
            if !isHorizontalSwipe && !isVerticalSwipe {
                if abs(translation.x) > abs(translation.y) {
                    isHorizontalSwipe = true
                } else {
                    isVerticalSwipe = true
                    collectionView.isScrollEnabled = false // Disable horizontal scrolling when vertical swipe is detected
                }
            }
            
            if isHorizontalSwipe {
                // Allow horizontal swipe and block vertical animations
                return
            }
            
            if isVerticalSwipe {
                // Handle downward swipe with cell scaling and alpha change
                if translation.y > 0 {
                    if let currentCell = collectionView.visibleCells.first {
                        let translationPercentageY = translation.y / self.frame.height
                        let scaleFactor = max(0.6, 1 - translationPercentageY) // Calculate scaling based on downward distance
                        
                        // Apply scaling and translation for downward movement
                        currentCell.transform = CGAffineTransform(translationX: translation.x, y: translation.y)
                            .scaledBy(x: scaleFactor, y: scaleFactor)
                        
                        // Adjust alpha for other views
                        let alphaFactor = max(0, 1 - translationPercentageY * 0.3)
                        titleView.alpha = alphaFactor
                        topMaskView.alpha = alphaFactor
                        bottomBar.alpha = alphaFactor
                        self.alpha = alphaFactor
                    }
                } else {
                    // Handle upward movement without changing scale or alpha
                    if let currentCell = collectionView.visibleCells.first {
                        currentCell.transform = CGAffineTransform(translationX: translation.x, y: translation.y)
                    }
                }
            }
            
        case .ended, .cancelled:
            if isVerticalSwipe && translation.y > 10 {
                // Trigger dismissal if vertical swipe was sufficient
                if let currentCell = collectionView.visibleCells.first {
                    dismissWithAnimation(for: currentCell)
                }
            } else {
                // Revert any changes if swipe was too short
                if let currentCell = collectionView.visibleCells.first {
                    UIView.animate(withDuration: 0.1) {
                        currentCell.transform = .identity
                        self.titleView.alpha = 1.0
                        self.topMaskView.alpha = 1.0
                        self.bottomBar.alpha = 1.0
                    }
                }
            }
            collectionView.isScrollEnabled = true // Re-enable horizontal scrolling after gesture ends or is cancelled

        default:
            break
        }
    }
            
    private func dismissWithAnimation(for cell: UICollectionViewCell) {
        UIView.animate(withDuration: 0.2, animations: {
            // 将cell缩放并移动到屏幕外右下角
            cell.transform = CGAffineTransform(translationX: self.frame.width, y: self.frame.height).scaledBy(x: 0.1, y: 0.1)
            // 逐渐隐藏titleView, topMaskView, bottomBar
            self.titleView.alpha = 0
            self.topMaskView.alpha = 0
            self.bottomBar.alpha = 0
        }) { _ in
            self.dismiss(animated: false, completion: nil)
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
        
        // Update the bottom bar for the current media item
        updateBottomBar(for: mediaItem)
        
        // Reset touch point and swipe direction when switching index
        initialTouchPoint = CGPoint(x: 0, y: 0)
        isVerticalSwipe = false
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
            let cell = collectionView.cellForItem(at: visibleIndexPath) as? LXMediaPreviewCell
//            cell?.startPlayingVideoIfReady()
            updateTitleForIndexPath(visibleIndexPath)
        }
    }
    
    // Called when the cell is about to appear on the screen
    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        guard let mediaCell = cell as? LXMediaPreviewCell else { return }
        // 延迟确保在 cellForItemAt 之后处理
        DispatchQueue.main.async {
            // 当 cell 将要显示时，开始播放视频
            mediaCell.startPlayingVideoIfReady()
        }
    }
    
    // Called when the cell is no longer visible on the screen
    func collectionView(_ collectionView: UICollectionView, didEndDisplaying cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        guard let mediaCell = cell as? LXMediaPreviewCell else { return }
        
        // 当 cell 不再可见时，暂停视频播放
        mediaCell.pauseVideo()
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
    
    // MARK: -- Toast
    // TODO:Comic 这里晚点处理取消逻辑和异常信息
    func showSucceedToast(message: String) {
        DispatchQueue.main.async {
            // Show success toast with interaction allowed
            LXCustomToast.shared.show(
                message: message,
                icon: UIImage(named: "preview_operation_done"), // Success icon
                isLoading: false,    // No loading indicator
                duration: 1.0,       // Duration for the toast to remain visible
                interaction: true,   // Allows user interaction
                bottomOffset: 110    // Distance from the bottom bar
            )
        }
    }
    
    func showLoadingToast(message: String) {
        DispatchQueue.main.async {
            // Show loading toast with interaction blocked
            LXCustomToast.shared.show(
                message: message,
                icon: nil,            // No icon for loading
                isLoading: true,      // Show loading indicator
                duration: 2.0,        // Duration for the toast to remain visible
                interaction: false,   // Blocks user interaction
                bottomOffset: 100     // Distance from the bottom bar
            )
        }
    }
    
    // TODO:Comic 自定义dismiss方法，模仿系统相册
    func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
        print("[LXPhotoPreviewView]-- Dismiss triggered for \(self)")
        self.removeFromSuperview()
    }
    
    private func setupNotificationObservers() {
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupStatusChange), name: .backupStatusDidChange, object: nil)
    }

    @objc private func handleBackupStatusChange(notification: Notification) {
        guard let status = notification.userInfo?["status"] as? PhotosBackupViewStatus else { return }
        
        switch status {
        case .backingUp, .checking, .noDetectedDrives:
            // Disable buttons based on current status
            DispatchQueue.main.async {
                if self.mediaSourceType == .systemAlbum {
                    self.bottomBar.updateButtonsState(canSave: false, canDelete: false, canBackup: false)
                } else if self.mediaSourceType == .externalSSD {
                    self.bottomBar.updateButtonsState(canSave: false, canDelete: false, canBackup: false)
                }
            }
        case .phoneAlbumPermissionDenied:
            DispatchQueue.main.async {
                if self.mediaSourceType == .externalSSD {
                    self.bottomBar.updateButtonsState(canSave: false, canDelete: true, canBackup: false)
                }
            }
        case .idle, .completed, .completedWithError, .failed, .pending:
            fallthrough
        default:
            // Restore default button states
            DispatchQueue.main.async {
                if let mediaItem = self.currentPlayingMediaItem {
                    self.updateBottomBar(for: mediaItem)
                }
            }
        }
    }
}
