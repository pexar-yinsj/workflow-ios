//
//  LXPhotoPreviewView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/30.
//

import UIKit
import Photos

// Enum for source type
enum MediaSourceType {
    case systemAlbum
    case externalSSD
}

class LXPhotoPreviewView: LXBaseView, UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UIGestureRecognizerDelegate {
    
    private let cellLineSpacing = 48.0
    private var initialTouchPoint: CGPoint = CGPoint(x: 0, y: 0) // Track initial touch point for downward swipe
    // 添加变量来跟踪滑动方向
    private var isHorizontalSwipe = false
    private var isVerticalSwipe = false
    private let bottomBar = LXPhotoPreviewBottomBar()
    private var titleView: LXMiniTitleView!
    private var dominantIndexPath: IndexPath = IndexPath() // 当屏幕上展示了两个 cell 时，标记展示超过宽度超过屏幕宽度 50% 的 cell 对应的 IndexPath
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
    private var isScrollingToInitialIndex = true
    var restoreMediaItemsClosure: ((_ mediaItems: [MediaItem]) -> Void)?
    
    // MARK: - Life Cycle
    
    // CollectionView for browsing media
    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = cellLineSpacing
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.isPagingEnabled = false
        collectionView.decelerationRate = .fast
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.register(LXMediaPreviewCell.self, forCellWithReuseIdentifier: LXMediaPreviewCell.identifier)
        return collectionView
    }()
    
    // Add a UIImageView for the Live Photo icon
    private let livePhotoIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "preview_backup_livephoto") // Use the appropriate image
        imageView.contentMode = .scaleAspectFit
        imageView.isHidden = true // Initially hidden
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()
    
    init(frame: CGRect, mediaSourceType: MediaSourceType, mediaSections: [MediaSection], initialIndex: IndexPath, desUrl: URL) {
        self.mediaSourceType = mediaSourceType
        self.mediaSections = mediaSections
        self.initialIndex = initialIndex
        self.desUrl = desUrl
        super.init(frame: frame)
        createSubViews()
        NotificationCenter.default.addObserver(self, selector: #selector(handleProcessingStatusChange), name: .backupStatusDidChange, object: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: .backupStatusDidChange, object: nil)
        NotificationCenter.default.post(name: .previewMediaModeChanged, object: nil, userInfo: ["hideStatusBar": false])
        print("[LXPhotoPreviewView]--deinit")
    }
    
    // MARK: - UI Related
    
    private func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        setupTitleView()
        setupUICollectionView()
        setupBottomBar()
        addLivePhotoIcon()
        
        // Add tap gesture to hide/show topBar, bottomBar, and playPauseButton
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(toggleUIElements))
        tapGesture.delegate = self
        self.addGestureRecognizer(tapGesture)
        
        // Add downward swipe gesture to dismiss the view controller
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
        panGesture.delegate = self
        self.addGestureRecognizer(panGesture)
    }
    
    // Setup Live Photo Icon
    private func addLivePhotoIcon() {
        addSubview(livePhotoIcon)
        // Add constraints for the live photo icon
        NSLayoutConstraint.activate([
            livePhotoIcon.widthAnchor.constraint(equalToConstant: 65.5),
            livePhotoIcon.heightAnchor.constraint(equalToConstant: 28),
            livePhotoIcon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 24),
            livePhotoIcon.topAnchor.constraint(equalTo: topAnchor, constant: getStatusBarHeight() + 70 + 24)
        ])
    }
    
    private func setupTitleView() {
        // 创建 topMaskView
        topMaskView = UIView()
        topMaskView.backgroundColor = getLexarColor(type: .color_background0)
        addSubview(topMaskView)
        
        // 计算状态栏高度
        let statusBarHeight = getStatusBarHeight()
        
        // 创建 titleView，注意这里的 frame 是相对于 topMaskView 的坐标
        titleView = LXMiniTitleView(frame: CGRect(x: 0, y: statusBarHeight, width: UIScreen.main.bounds.width, height: 70))
        titleView.leftBarType = .l_back
        titleView.rightBarType = .r_none
        titleView.backgroundColor = getLexarColor(type: .color_background0)
        titleView.backClosure = { [weak self] in
            guard let self = self else { return }
            if let currentCell = collectionView.visibleCells.first as? LXMediaPreviewCell {
                let cellCenterInWindow = currentCell.superview?.convert(currentCell.center, to: nil) ?? currentCell.center
                let screenCenter = CGPoint(x: UIScreen.main.bounds.midX, y: UIScreen.main.bounds.midY)
                let translationX = screenCenter.x - cellCenterInWindow.x
                let translationY = screenCenter.y - cellCenterInWindow.y
                self.titleView.alpha = 1.0
                self.topMaskView.alpha = 1.0
                self.bottomBar.alpha = 1.0
                self.alpha = 1.0
                
                UIView.animate(withDuration: 0.3, animations: {
                    // 缩放并平移到屏幕中心
                    currentCell.transform = CGAffineTransform(translationX: translationX, y: translationY)
                        .scaledBy(x: 0.1, y: 0.1)
                    self.titleView.alpha = 0
                    self.topMaskView.alpha = 0
                    self.bottomBar.alpha = 0
                    self.alpha = 0
                }) { _ in
                    self.dismiss(animated: true, completion: nil)
                }
            }
        }
        
        // 将 titleView 添加到 topMaskView 内
        topMaskView.addSubview(titleView)
        
        // 根据 titleView 的最大 Y 值设置 topMaskView 的高度
        topMaskView.frame = CGRect(x: 0, y: 0, width: bounds.width, height: titleView.frame.maxY)
    }
    
    private func setupUICollectionView() {
        let indexPath = self.initialIndex
        // **如果是 (0,0)，不执行滚动，直接解除拦截**
        if indexPath == IndexPath(item: 0, section: 0) {
            self.isScrollingToInitialIndex = false
        } else {
            // **先设置 true，确保 willDisplay 逻辑生效**
            self.isScrollingToInitialIndex = true
        }
        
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
        bottomBar.updateButtonsState(canSave: false, canDelete: false, canBackup: false,isAlreadyBackedUp: false)
        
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
    
    // 更新底部的更新、备份、删除的 Bar
    private func updateBottomBar(for mediaItem: MediaItem) {
        var canSave = false
        var canDelete = false
        var canBackup = false
        var isAlreadyBackedUp = false
        
        if mediaSourceType == .systemAlbum {
            canDelete = true
            // 备份前检查，确保 `mediaItem` 既未完成备份
            let isBackupedSSDAccessible = LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false
            isAlreadyBackedUp = mediaItem.backupStatus == .backupCompleted
            
            if isBackupedSSDAccessible {
                canBackup = true
                if LXExternalSSDMediaAccess.shared.isAssetBackedup(asset: mediaItem.asset!, in: self.desUrl) {
                    // 如果已经备份到磁盘，则置灰
                    isAlreadyBackedUp = true
                }
            }else{
                canBackup = false
            }
        } else if mediaSourceType == .externalSSD {
            canSave = true
            canDelete = true
            canBackup = false
        }
        
        // 如果当前正在备份、扫描则置灰不允许点击
        let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
        if [.backuping, .checking].contains(currentStatus) {
            canSave = false
            canDelete = false
            canBackup = false
        }
        bottomBar.updateButtonsState(canSave: canSave, canDelete: canDelete, canBackup: canBackup,isAlreadyBackedUp: isAlreadyBackedUp)
    }
    
    /// 点击资源文件后隐藏底部和标题
    @objc private func toggleUIElements() {
        // 这里根据 topMaskView 是否隐藏来判断是否需要显示
        let shouldShow = topMaskView.isHidden
        if shouldShow {
            showTopMaskViewAndBottomBar()
        } else {
            hideTopMaskViewAndBottomBar()
        }
    }
    
    // 展示头部和底部
    private func showTopMaskViewAndBottomBar () {
        // 显示时，先将 topMaskView 和 bottomBar 设为可见
        topMaskView.isHidden = false
        bottomBar.isHidden = false
        NotificationCenter.default.post(name: .previewMediaModeChanged, object: nil, userInfo: ["hideStatusBar": false])
        
        // 初始状态：topMaskView 从上面移入，bottomBar 从下方移入，且 topMaskView 透明
        topMaskView.transform = CGAffineTransform(translationX: 0, y: -topMaskView.frame.height)
        bottomBar.transform = CGAffineTransform(translationX: 0, y: bottomBar.frame.height)
        topMaskView.alpha = 0
        
        // 在动画期间，将背景色设置为黑色
        collectionView.backgroundColor = .black
        if let currentCell = collectionView.visibleCells.first as? LXMediaPreviewCell {
            //            currentCell.backgroundColor = .black
            // 如果当前正在播放视频，则显示视频播放控制器
            if let asset = currentPlayingMediaItem?.asset {
                let isHidden = !(asset.mediaType == .video)
                currentCell.videoPlayController?.isHidden = isHidden
                currentCell.videoPlayController?.setVideoControlsHidden(isHidden)
            } else {
                let isHidden = !(currentPlayingMediaItem?.mediaItemType == .MediaItem_video)
                currentCell.videoPlayController?.isHidden = isHidden
                currentCell.videoPlayController?.setVideoControlsHidden(isHidden)
            }
        }
        
        // 执行动画：topMaskView 和 bottomBar 分别滑入原位，topMaskView 透明度渐变到1，
        // 同时背景色恢复到原来的颜色
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut, animations: {
            self.topMaskView.transform = .identity
            self.bottomBar.transform = .identity
            self.topMaskView.alpha = 1
            self.collectionView.backgroundColor = getLexarColor(type: .color_background0)
        }, completion: nil)
    }
    
    // 隐藏头部和底部
    private func hideTopMaskViewAndBottomBar () {
        // 隐藏时：执行动画，将 topMaskView 向上滑出，bottomBar 向下滑出，同时 topMaskView 渐隐
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseIn, animations: {
            self.topMaskView.transform = CGAffineTransform(translationX: 0, y: -self.topMaskView.frame.height)
            self.bottomBar.transform = CGAffineTransform(translationX: 0, y: self.bottomBar.frame.height)
            self.topMaskView.alpha = 0
            self.collectionView.backgroundColor = .black
        }, completion: { _ in
            // 动画完成后，隐藏视图并还原 transform
            self.topMaskView.isHidden = true
            self.bottomBar.isHidden = true
            self.topMaskView.transform = .identity
            self.bottomBar.transform = .identity
        })
        NotificationCenter.default.post(name: .previewMediaModeChanged, object: nil, userInfo: ["hideStatusBar": true])
        
        if let currentCell = collectionView.visibleCells.first as? LXMediaPreviewCell {
            //            currentCell.backgroundColor = .black
            currentCell.videoPlayController?.isHidden = true
        }
    }
    
    override func didMoveToWindow() {
        super.didMoveToWindow()
        
        guard window != nil else { return }
        
        DispatchQueue.main.async {
            let indexPath = self.initialIndex
            self.collectionView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: false)
            self.updateTitleForIndexPath(indexPath)
            
            self.cleanIfMissingCurrentItem()          // ✅ 只检查初始项一次

            if let mediaCell = self.collectionView.cellForItem(at: indexPath) as? LXMediaPreviewCell {
                self.currentPlayingCell = mediaCell
            }
            
            self.isScrollingToInitialIndex = false
        }
    }
    
    /// 退出预览模式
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
    
    private func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
        print("[LXPhotoPreviewView]-- Dismiss triggered for \(self)")
        self.removeFromSuperview()
    }
    
    /// 更新预览的标题
    private func updateTitleForIndexPath(_ indexPath: IndexPath) {
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        currentPlayingMediaItem = mediaItem
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short
        configureTitleView(with: mediaItem.creationDate)
        updateBottomBar(for: mediaItem)
        initialTouchPoint = CGPoint(x: 0, y: 0)
        isVerticalSwipe = false
        
        updateLivePhotoIconVisiblity(indexPath)
    }
    
    // 更新主标题和副标题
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
    
    // MARK: - Private Methods
    
    /// 备份状态同步
    @objc private func handleProcessingStatusChange(notification: Notification) {
        guard let status = notification.userInfo?["status"] as? PhotosBackupViewStatus else { return }
        
        switch status {
        case .noDetectedDrives:
            // Disable buttons based on current status
            DispatchQueue.main.async {
                if self.mediaSourceType == .systemAlbum {
                    self.bottomBar.updateButtonsState(canSave: false, canDelete: true, canBackup: false)
                } else if self.mediaSourceType == .externalSSD {
                    self.bottomBar.updateButtonsState(canSave: false, canDelete: false, canBackup: false)
                }
            }
        case .backingUp, .checking, .restoring:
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
    
    /// 处理滑动手势
    @objc private func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: self)
        
        switch gesture.state {
        case .began:
            initialTouchPoint = gesture.location(in: self)
            isHorizontalSwipe = false
            isVerticalSwipe = false
            collectionView.isScrollEnabled = true
        case .changed:
            if !isHorizontalSwipe && !isVerticalSwipe {
                if abs(translation.x) > abs(translation.y) {
                    isHorizontalSwipe = true
                } else {
                    isVerticalSwipe = true
                    collectionView.isScrollEnabled = false
                }
            }
            if isHorizontalSwipe {
                return
            }
            if isVerticalSwipe {
                if translation.y > 0 {
                    if let currentCell = collectionView.visibleCells.first {
                        let translationPercentageY = translation.y / self.frame.height
                        let scaleFactor = max(0.6, 1 - translationPercentageY)
                        
                        currentCell.transform = CGAffineTransform(translationX: translation.x, y: translation.y)
                            .scaledBy(x: scaleFactor, y: scaleFactor)
                        
                        let alphaFactor = max(0, 1 - translationPercentageY * 0.3)
                        titleView.alpha = alphaFactor
                        topMaskView.alpha = alphaFactor
                        bottomBar.alpha = alphaFactor
                        self.alpha = alphaFactor
                    }
                } else {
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
                updateVisibleItem()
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
    
    /// 更新可见区域的 items
    private func updateVisibleItem () {
        let visibleIndexPaths = collectionView.indexPathsForVisibleItems
        if let visibleIndexPath = visibleIndexPaths.first {
            let cell = collectionView.cellForItem(at: visibleIndexPath) as? LXMediaPreviewCell
            updateTitleForIndexPath(visibleIndexPath)
        }
    }
    
    // 更新 livePhoto icon 的可见状态
    private func updateLivePhotoIconVisiblity (_ indexPath: IndexPath) {
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        if mediaSourceType == .systemAlbum {
            livePhotoIcon.isHidden = !(mediaItem.asset!.mediaSubtypes.contains(.photoLive))
        } else if mediaSourceType == .externalSSD {
            livePhotoIcon.isHidden = !(mediaItem.mediaItemType == .MediaItem_livephoto)
        }
    }
    
    // 释放不可见的播放器资源
    private func cleanupNonVisibleCells() {
        guard let currentItemIndex = collectionView.indexPathsForVisibleItems.first else { return }
        for cell in collectionView.visibleCells {
            if let videoCell = cell as? LXMediaPreviewCell, let indexPath = collectionView.indexPath(for: videoCell) {
                if indexPath != currentItemIndex {
                    videoCell.pauseVideo()
                }
            }
        }
    }
    
    // 获取展示超过屏幕宽度 50% 的 cell 的 IndexPath
    private func dominantVisibleCellIndexPath(in collectionView: UICollectionView) -> IndexPath? {
        let visibleRect = CGRect(origin: collectionView.contentOffset,
                                 size: collectionView.bounds.size)
        let halfWidth = collectionView.bounds.width / 2
        
        var dominantIndexPath: IndexPath?
        var maxVisibleWidth: CGFloat = 0
        
        for indexPath in collectionView.indexPathsForVisibleItems {
            if let attributes = collectionView.layoutAttributesForItem(at: indexPath) {
                let intersection = visibleRect.intersection(attributes.frame)
                let visibleWidth = intersection.width
                if visibleWidth > halfWidth, visibleWidth > maxVisibleWidth {
                    maxVisibleWidth = visibleWidth
                    dominantIndexPath = indexPath
                }
            }
        }
        return dominantIndexPath
    }
    
    
    // MARK: - Save && Delete && Backup Actions
    
    /// 点击保存后保存资源文件
    private func saveMedia_old() {
        guard let mediaItem = currentPlayingMediaItem else {
            print("No media item available to save.")
            isSaveProcessing = false
            return
        }
        
        if mediaSourceType == .externalSSD {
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
                
                self.showLoadingToast(message: "saving".lx_localized())
                
                // 将选中的照片或视频保存到手机相册
                LXPhotosAccess.shared?.saveMediaItemToAlbum(mediaItem: mediaItem) { success, error in
                    self.isSaveProcessing = false
                    // TODO：taco 这里因为交互上没有单个失败和部分失败的提示，先暂时这么提示  if success && index == selectedItems.count - 1
                    if success {
                        self.showSucceedToast(message: "saved".lx_localized())
                        // 自己保存照片到相册，2秒内忽略相册通知变化，不触发自动备份
                        LXPhotoBackupManager.shared?.ignorePhotoLibraryChanges = true
                        
                        NotificationCenter.default.post(name: .LXPhoneMediaUpdated, object: nil)
                    } else {
                        print("Error saving media: \(error?.localizedDescription ?? "Unknown error")")
                        LXCustomToast.shared.hide(timeInterval: 0.0)
                        if let error = error as NSError? {
                            logDebug("Error saving media 保存失败: \(error.localizedDescription)")
                            logDebug("Error saving media 错误代码: \(error.code)")
                            logDebug("Error saving media 错误信息: \(error.userInfo)")

                            if error.code == LXRestoreError.missingFileOnExternalDrive.rawValue {
                                // 文件缺失，触发删除逻辑
                                LXExternalSSDMediaAccess.shared.deleteMediaRecordsOnly([mediaItem]) { success, delError in
                                    if success {
                                        NotificationCenter.default.post(
                                            name: .didDeleteMediaItemsFromExternalDrive,
                                            object: nil,
                                            userInfo: ["deletedItems": [mediaItem]]
                                        )
                                        self.handleMediaDeletion()
                                    } else {
                                        print("❌ Failed to delete media from SSD: \(delError?.localizedDescription ?? "Unknown error")")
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
                    }
                }
            }
        } else {
            // No save operation for systemAlbum
            isSaveProcessing = false
        }
    }
    
    /// 点击保存后保存资源文件
    private func saveMedia() {
        guard let mediaItem = currentPlayingMediaItem else {
            logError("No media item available to save.")
            isSaveProcessing = false
            return
        }
        
        guard mediaSourceType == .externalSSD else {
            // systemAlbum 不支持 restore/save 到系统相册
            isSaveProcessing = false
            return
        }
        
        // 缺文件时仍然沿用原来的 records-only 删除逻辑
        if isLocalFileMissing(for: mediaItem) {
            LXExternalSSDMediaAccess.shared.deleteMediaRecordsOnly([mediaItem]) { [weak self] success, error in
                guard let self = self else { return }
                self.isSaveProcessing = false
                
                if success {
                    NotificationCenter.default.post(
                        name: .didDeleteMediaItemsFromExternalDrive,
                        object: nil,
                        userInfo: ["deletedItems": [mediaItem]]
                    )
                    self.handleMediaDeletion()
                } else {
                    logError("❌ Failed to delete media from SSD: \(error?.localizedDescription ?? "Unknown error")")
                }
            }
            
            DispatchQueue.main.async {
                LXAlertView.showLXAlertView(
                    topImageName: nil,
                    title: nil,
                    description: "drive_file_deleted".lx_localized(),
                    attributedDescription: nil,
                    allowBtnTitle: "ok".lx_localized(),
                    cancleBtnTitle: "",
                    allowCallback: nil,
                    cancleCallBack: nil
                )
            }
            return
        }
        
        // restore 流程交给外部 VC 统一处理
        restoreMediaItemsClosure?([mediaItem])
        isSaveProcessing = false
    }
    
    /// 点击了删除后删除资源
    private func deleteMedia() {
        guard let mediaItem = currentPlayingMediaItem else {
            print("No media item available to delete.")
            isDeleteProcessing = false
            return
        }
        
        if mediaSourceType == .systemAlbum {
            if let asset = mediaItem.asset {
                LXPhotosAccess.shared?.deletePhotos(mediaItems: [mediaItem]) { success, error in
                    self.isDeleteProcessing = false
                    if success {
                        print("Media deleted successfully.")
                        self.handleMediaDeletion()
                    } else {
                        print("Failed to delete media: \(error?.localizedDescription ?? "Unknown error")")
                        var msg = "Failed".lx_localized()
                        let nsError = error as NSError?
                        if nsError?.code == 3072 {
                            // 用户点击了不允许，这时不弹窗
                            return
                        }
                        self.showSucceedToast(message: msg)
                    }
                }
            }
        } else {
            if LXExternalSSDMediaAccess.shared.isExternalDriveReadOnly() {
                LXExternalSSDMediaAccess.shared.showExternalDriveReadOnlyError()
                return
            }
            
            showDeleteConfirmationDialog { [weak self] confirmed in
                guard let self = self, confirmed else { return }
                LXExternalSSDMediaAccess.shared.deleteMediaItems([mediaItem]) { success, error in
                    self.isDeleteProcessing = false
                    if success {
                        print("Media deleted successfully from SSD.")
                        // 发送通知，传递选中的对象列表
                        NotificationCenter.default.post(name: .didDeleteMediaItemsFromExternalDrive, object: nil, userInfo: ["deletedItems": [mediaItem]])
                        
                        self.handleMediaDeletion()
                    } else {
                        print("Failed to delete media from SSD: \(error?.localizedDescription ?? "Unknown error")")
                        self.showSucceedToast(message: "Failed".lx_localized())
                    }
                }
            }
        }
    }
    
    /// 点击了备份后备份资源
    private func backupMedia() {
        guard let mediaItem = currentPlayingMediaItem else {
            print("No media item available to backup.")
            isBackupProcessing = false
            return
        }
        
        if mediaSourceType == .systemAlbum {
            // 连接异常
            if !(LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false) {
                // 提前弹框
                DispatchQueue.main.async {
                    LXAlertView.showLXAlertView(topImageName: "connection_error",
                                                title: "app_album_connection_error_title".lx_localized(),
                                                description: "app_album_connection_error_dialog_tip".lx_localized(),
                                                attributedDescription: nil,
                                                allowBtnTitle: "ok".lx_localized(),
                                                cancleBtnTitle: "",
                                                allowCallback: nil,
                                                cancleCallBack: nil)
                }
                return
            }
            
            if LXExternalSSDMediaAccess.shared.isExternalDriveReadOnly() {
                LXExternalSSDMediaAccess.shared.showExternalDriveReadOnlyError()
                return
            }
            
            let diskPath = self.desUrl
            LXPhotoBackupManager.shared?.backupPhotosToSSD_V2(
                [mediaItem],
                diskPath: diskPath!,
                progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed, remainingTime in
                    let totalItems = completedPhotos + remainingAssets
                    print("Backing up asset \(assetId) - Progress: \(progress * 100)%")
                    print("Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(speed) bytes/sec, remainingTime: \(remainingTime)")
                },
                completion: { success, error in
                    self.isBackupProcessing = false
                    
                    if success {
                        print("Backup completed successfully!")
                        // 批量插入操作需要50条才会自动提交一次，这里单个或少量备份，需要手动flash一下
                        LXFileDAO.shared.flushNow {
                            print("[FlushNow]强制写入数据库成功，通知页面刷新数据")
                            // 发送通知
                            NotificationCenter.default.post(name: .didBackupMediaToExternalDrive, object: nil)
                        }
                    } else {
                        print("Backup failed: \(error?.localizedDescription ?? "Unknown error")")
                        self.showSucceedToast(message: "app_album_backup_fail_tip".lx_localized())
                    }
                },
                sizeCompletion: { totalSize in
                    print("[backupMedia]--Total size of unbacked items: \(totalSize) bytes")
                    //                    DispatchQueue.main.async {
                    //                        self.pendingProgressManager?.updateTotalSize(totalSize)
                    //                        self.statusView.updateTotalSize(totalSize)
                    //                        self.backListVC?.statusView?.updateTotalSize(totalSize)
                    //                    }
                }
            )
        } else {
            isBackupProcessing = false
            print("Backup operation is not applicable for external SSD media.")
        }
    }
    
    /// 处理删除的动作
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
        
        // Notify LXAlbumBackupContainerView with the updated media sections
        let notificationName = NSNotification.Name.backupPhotolistViewDidUpdate(for: mediaSourceType)
        NotificationCenter.default.post(name: notificationName, object: nil, userInfo: [
            "mediaSourceType": mediaSourceType
        ])
    }
    
    
    // MARK: 缺文件→仅删库记录（只在外部盘资源下检查）
    private func cleanIfMissingCurrentItem() {
        guard mediaSourceType == .externalSSD,
              let item = currentPlayingMediaItem else { return }
        
        if isLocalFileMissing(for: item) {
            LXExternalSSDMediaAccess.shared.deleteMediaRecordsOnly([item]) { [weak self] ok, err in
                guard let self = self else { return }
                DispatchQueue.main.async {
                    if ok {
                        // 通知上层 & 从 UI 移除
                        NotificationCenter.default.post(
                            name: .didDeleteMediaItemsFromExternalDrive,
                            object: nil,
                            userInfo: ["deletedItems": [item]]
                        )
                        
                        //                        NotificationCenter.default.post(
                        //                            name: .handleBackingupWriteOrReadStreamError,
                        //                            object: nil,
                        //                            userInfo: [
                        //                                "errorCode": LXRestoreError.missingFileOnExternalDrive.rawValue,
                        //                                "errorDescription": "",
                        //                                "sSDWriteOutOfSpaceErrorDescription": NSMutableAttributedString()
                        //                            ]
                        //                        )
                        LXAlertView.showLXAlertView(topImageName: nil,
                                                    title: nil,
                                                    description: "drive_file_deleted".lx_localized(),
                                                    attributedDescription: nil,
                                                    allowBtnTitle: "ok".lx_localized(),
                                                    cancleBtnTitle: "",
                                                    allowCallback: nil,
                                                    cancleCallBack: nil)
                        
                        self.handleMediaDeletion()
                    } else {
                        print("records-only delete failed: \(err?.localizedDescription ?? "unknown")")
                    }
                }
            }
        }
    }
    
    // 任意一个需要的本地资源缺失，就视为“缺文件”
    private func isLocalFileMissing(for item: MediaItem) -> Bool {
        let fm = FileManager.default
        switch item.mediaItemType {
        case .MediaItem_image:
            if let u = item.imgUrl { return !fm.fileExists(atPath: u.path) }
            return true
        case .MediaItem_video:
            if let v = item.videoUrl { return !fm.fileExists(atPath: v.path) }
            return true
        case .MediaItem_livephoto:
            // 只要照片或配对视频有一个缺失，就算坏
            let imgMissing = (item.imgUrl.map { !fm.fileExists(atPath: $0.path) } ?? true)
            let vidMissing = (item.videoUrl.map { !fm.fileExists(atPath: $0.path) } ?? true)
            return imgMissing || vidMissing
        default:
            // 其它类型当作缺失处理，防御性
            return true
        }
    }

    // MARK: - UICollectionView DataSource
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return mediaSections.count
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return mediaSections[section].items.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        print("======= LXPhotoPreviewView cellForItemAt section = %d, item = %d", indexPath.section, indexPath.item)
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: LXMediaPreviewCell.identifier, for: indexPath) as! LXMediaPreviewCell
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return collectionView.bounds.size
    }
    
    // 滑动完后更新标题
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        updateVisibleItem()
        cleanupNonVisibleCells()
    }
    
    func scrollViewWillEndDragging(_ scrollView: UIScrollView,
                                   withVelocity velocity: CGPoint,
                                   targetContentOffset: UnsafeMutablePointer<CGPoint>) {
        let pageWidth = self.bounds.width + cellLineSpacing // cell宽 + 间距
        let approximatePage = scrollView.contentOffset.x / pageWidth
        let currentPage = velocity.x == 0 ? round(approximatePage) :
        (velocity.x > 0 ? floor(approximatePage + 1) : ceil(approximatePage - 1))
        
        targetContentOffset.pointee = CGPoint(x: currentPage * pageWidth,
                                              y: targetContentOffset.pointee.y)
    }
    
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        insetForSectionAt section: Int) -> UIEdgeInsets {
        let numberOfSections = collectionView.numberOfSections
        if numberOfSections == 1 && (collectionView.numberOfItems(inSection: 0) == 1) {
            // 只有一个 section 且该 section 中只有一个 cell
            return UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
        }
        
        if section == numberOfSections - 1 {
            // 最后一组，右边距为 0
            return UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
        } else {
            // 其他组右边距保持 48
            return UIEdgeInsets(top: 0, left: 0, bottom: 0, right: cellLineSpacing)
        }
    }
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(scrollStopped), object: nil)
        self.perform(#selector(scrollStopped), with: nil, afterDelay: 0.1)
        
        let visibleIndexPaths = collectionView.indexPathsForVisibleItems
        if visibleIndexPaths.count == 2,
           let dominantVisibleCellIndexPath = dominantVisibleCellIndexPath(in: collectionView),
           dominantVisibleCellIndexPath != dominantIndexPath {
            // 当展示了两个 cell，且当前展示超过屏幕宽度 50% 的 cell 与之前的记录的一个 cell 的 IndexPath 不一致的时候去更新 livePhoto icon 的可见性
            dominantIndexPath = dominantVisibleCellIndexPath
            updateLivePhotoIconVisiblity(dominantIndexPath)
        }
    }
    
    @objc func scrollStopped() {
        if !collectionView.isDragging && !collectionView.isDecelerating {
            updateVisibleItem()
            cleanupNonVisibleCells()
        }
    }
    
    // cell 即将展示
    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        print("======= LXPhotoPreviewView willDisplay section = %d, item = %d", indexPath.section, indexPath.item)
        if isScrollingToInitialIndex {
            print("[LXPhotoPreviewView]-LXPhotoPreviewView willDisplay section = %d, item = %d", indexPath.section, indexPath.item)
            return
        }
        
        guard let mediaCell = cell as? LXMediaPreviewCell else { return }
        let mediaItem = mediaSections[indexPath.section].items[indexPath.item]
        
        print(message: "[LXPhotoPreviewView]-willDisplay mediaItem-mediaItemType:\(mediaItem.mediaItemType) fileAssetIdentifier:\(mediaItem.fileAssetIdentifier)  imgUrl:\(mediaItem.imgUrl) videoUrl:\(mediaItem.videoUrl)")
        
        if mediaSourceType == .systemAlbum {
            mediaCell.configureWithPHAsset(mediaItem.asset!, targetSize: collectionView.size)
        } else if mediaSourceType == .externalSSD {
            mediaCell.configureSSDWithMediaItem(mediaItem, targetSize: collectionView.size)
        }
        currentPlayingCell?.pauseVideo()
        currentPlayingCell = mediaCell
        
        mediaCell.tapedVideoPlayOrPause = { [weak self] isPlaying in
            guard let self = self else { return }
            if isPlaying && !topMaskView.isHidden {
                if LXAppStateManager.shared.isFirstTimePlay {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                        guard let self = self else { return }
                        self.hideTopMaskViewAndBottomBar()
                    }
                } else {
                    self.hideTopMaskViewAndBottomBar()
                }
            }
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, didEndDisplaying cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
    }
    
    // MARK: - UIGestureRecognizerDelegate
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if touch.view?.isDescendant(of: titleView) == true {
            return false
        }
        return true
    }
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        return true
    }
}
