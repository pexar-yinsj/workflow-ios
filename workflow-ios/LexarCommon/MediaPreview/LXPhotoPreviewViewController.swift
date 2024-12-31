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
//enum MediaSourceType {
//    case systemAlbum
//    case externalSSD
//}

class LXPhotoPreviewViewController: LexarViewController, UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UIGestureRecognizerDelegate {
    
    private var initialTouchPoint: CGPoint = CGPoint(x: 0, y: 0) // Track initial touch point for downward swipe
    // 添加变量来跟踪滑动方向
    private var isHorizontalSwipe = false
    private var isVerticalSwipe = false
    
    // 用于跟踪加载提示的状态
    private var isShowingLoadingToast = false
    
    private let bottomBar = LXPhotoPreviewBottomBar()
    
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
        
        // Create a topMaskView with a white background
        topMaskView = UIView()
        topMaskView.backgroundColor = .white
        view.addSubview(topMaskView)
        
        view.backgroundColor = getLexarColor(type: .color_background0)
        titleView.leftBarType = .l_back_title
        titleView.rightBarType = .r_none
        titleView.backgroundColor = .white
        view.addSubview(titleView)
        
        // Set the frame of topMaskView to align with titleView
        topMaskView.frame = CGRect(x: 0, y: 0, width: view.bounds.width, height: titleView.frame.maxY)

        setupUI()
        setupBottomBar()
        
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
        print(message: "[LXPhotoPreviewViewController]--deinit")
    }
    
    private func setupUI() {
        view.addSubview(collectionView)
        collectionView.frame = CGRect(
            x: 0,
            y: 0,
            width: view.bounds.width,
            height: view.bounds.height
        )
        
        view.bringSubviewToFront(topMaskView)
        view.bringSubviewToFront(titleView)
    }
    
    private func setupBottomBar() {
        bottomBar.mediaSourceType = self.mediaSourceType
        view.addSubview(bottomBar)
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            bottomBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottomBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomBar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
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
//                    ProgressHUD.succeed("[TODO]Media saved successfully")
                    self.showSucceedToast(message: "Media saved successfully")
                } else {
                    print("Failed to save media: \(error?.localizedDescription ?? "Unknown error")")
//                    ProgressHUD.error("[TODO] Failed to save media")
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
            LXExternalSSDMediaAccess.shared.deleteMediaItems([mediaItem]) { success, error in
                self.isDeleteProcessing = false // Reset after async action completes
                self.showLoadingToast(message: "deleting".lx_localized())
                if success {
                    print("Media deleted successfully from SSD.")
                    self.handleMediaDeletion()
                    self.showSucceedToast(message: "delete".lx_localized())
                } else {
                    print("Failed to delete media from SSD: \(error?.localizedDescription ?? "Unknown error")")
                    self.showSucceedToast(message: "Deleted Failed")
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
                preBackupCompletion: { backedUpItems in
                    print("Pre-backup completed for 50 items.")
                },
                completion: { success, error in
                    // Reset the processing flag after backup completion
                    self.isBackupProcessing = false
                    
                    if success {
                        print("Backup completed successfully!")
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
    
    
    // Toggle UI elements visibility
    @objc private func toggleUIElements() {
        let isHidden = titleView.isHidden
        titleView.isHidden = !isHidden
        topMaskView.isHidden = !isHidden
        bottomBar.isHidden = !isHidden
        view.backgroundColor = !isHidden ? .black : getLexarColor(type: .color_background0)
 
    }
    
    // MARK: - Handle Pan Gesture for Dismiss with Animation
//    @objc private func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
//        let translation = gesture.translation(in: view)
//        let velocity = gesture.velocity(in: view)
//
//        switch gesture.state {
//        case .began:
//            initialTouchPoint = gesture.location(in: view)
//            
//        case .changed:
//            // 处理向下滑动，cell跟着手势向下移动和缩小
//            if translation.y > 0 {
//                // 获取当前可见的cell
//                if let currentCell = collectionView.visibleCells.first {
//                    let translationPercentageY = translation.y / view.frame.height
//                    let scaleFactor = max(0.5, 1 - translationPercentageY) // 根据垂直滑动距离计算缩放比例
//
//                    // 计算相应的缩放后的尺寸
//                    let scaledWidth = currentCell.bounds.width * scaleFactor
//                    let scaledHeight = currentCell.bounds.height * scaleFactor
//                    
//                    // 计算滑动过程中，cell的偏移和缩放保持手势点为锚点
//                    let translationX = translation.x
//                    let translationY = translation.y
//                    
//                    // 应用缩放和移动变换
//                    currentCell.transform = CGAffineTransform(translationX: translationX, y: translationY).scaledBy(x: scaleFactor, y: scaleFactor)
//
//                    // 调整alpha透明度
//                    let alphaFactor = max(0, 1 - translationPercentageY * 1.5)
//                    titleView.alpha = alphaFactor
//                    topMaskView.alpha = alphaFactor
//                    bottomBar.alpha = alphaFactor
//                    self.view.alpha = alphaFactor
//                }
//            }
//            
//        case .ended, .cancelled:
//            // 检查手势是否足够向下滑动，决定是否dismiss
//            if translation.y > 10 {
//                if let currentCell = collectionView.visibleCells.first {
//                    dismissWithAnimation(for: currentCell)
//                }
//            } else {
//                // 如果滑动不够，恢复cell到初始状态
//                if let currentCell = collectionView.visibleCells.first {
//                    UIView.animate(withDuration: 0.3) {
//                        currentCell.transform = CGAffineTransform.identity
//                        self.titleView.alpha = 1.0
//                        self.topMaskView.alpha = 1.0
//                        self.bottomBar.alpha = 1.0
//                    }
//                }
//            }
//            
//        default:
//            break
//        }
//    }
    
    @objc private func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: view)
        
        switch gesture.state {
        case .began:
            // 重置滑动方向
            initialTouchPoint = gesture.location(in: view)
            isHorizontalSwipe = false
            isVerticalSwipe = false
            
        case .changed:
            // 判断滑动方向，只在初始时判断一次
            if !isHorizontalSwipe && !isVerticalSwipe {
                if abs(translation.x) > abs(translation.y) {
                    isHorizontalSwipe = true
                } else {
                    isVerticalSwipe = true
                }
            }
            
            // 如果是横向滑动，不触发下滑手势的事件
            if isHorizontalSwipe {
                // 这里可以处理横向滑动的逻辑（如果有需要）
                return
            }
            
            // 如果是纵向滑动，处理向下滑动的缩小效果
            if isVerticalSwipe && translation.y > 0 {
                // 获取当前可见的cell
                if let currentCell = collectionView.visibleCells.first {
                    let translationPercentageY = translation.y / view.frame.height
                    let scaleFactor = max(0.6, 1 - translationPercentageY) // 根据垂直滑动距离计算缩放比例
                    
                    // 计算缩放后的尺寸
                    let scaledWidth = currentCell.bounds.width * scaleFactor
                    let scaledHeight = currentCell.bounds.height * scaleFactor
                    
                    // 计算滑动过程中，cell的偏移和缩放保持手势点为锚点
                    let translationX = translation.x
                    let translationY = translation.y
                    
                    // 应用缩放和移动变换
                    currentCell.transform = CGAffineTransform(translationX: translationX, y: translationY).scaledBy(x: scaleFactor, y: scaleFactor)
                    
                    // 调整alpha透明度
                    let alphaFactor = max(0, 1 - translationPercentageY * 1.5)
                    titleView.alpha = alphaFactor
                    topMaskView.alpha = alphaFactor
                    bottomBar.alpha = alphaFactor
                    self.view.alpha = alphaFactor
                }
            }
            
        case .ended, .cancelled:
            // 判断是否需要 dismiss
            if isVerticalSwipe && translation.y > 10 {
                if let currentCell = collectionView.visibleCells.first {
                    dismissWithAnimation(for: currentCell)
                }
            } else {
                // 如果滑动距离小于10点，恢复cell到初始状态
                if let currentCell = collectionView.visibleCells.first {
                    UIView.animate(withDuration: 0.3) {
                        currentCell.transform = CGAffineTransform.identity
                        self.titleView.alpha = 1.0
                        self.topMaskView.alpha = 1.0
                        self.bottomBar.alpha = 1.0
                    }
                }
            }
            
        default:
            break
        }
    }
            
    private func dismissWithAnimation(for cell: UICollectionViewCell) {
        UIView.animate(withDuration: 0.3, animations: {
            // 将cell缩放并移动到屏幕外右下角
            cell.transform = CGAffineTransform(translationX: self.view.frame.width, y: self.view.frame.height).scaledBy(x: 0.1, y: 0.1)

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
        
        // 重置加载提示状态
        isShowingLoadingToast = false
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
        // 如果已经在显示加载提示，直接返回
        guard !isShowingLoadingToast else { return }
        
        DispatchQueue.main.async {
        let loadingToastDuration: TimeInterval = 2.0
            
            // Show loading toast with interaction blocked
            LXCustomToast.shared.show(
                message: message,
                icon: nil,            // No icon for loading
                isLoading: true,      // Show loading indicator
                duration: loadingToastDuration,        // Duration for the toast to remain visible
                interaction: false,   // Blocks user interaction
                bottomOffset: 100     // Distance from the bottom bar
            )
            
            // 在显示的时长后重置 isShowingLoadingToast
            DispatchQueue.main.asyncAfter(deadline: .now() + loadingToastDuration) {
                self.isShowingLoadingToast = false
            }
        }
    }
}
