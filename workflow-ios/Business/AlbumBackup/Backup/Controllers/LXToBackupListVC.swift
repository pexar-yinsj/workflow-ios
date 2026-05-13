//
//  LXToBackupListVC.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/14.
//

import UIKit

extension Array {
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

protocol LXToBackupListVCDelegate: AnyObject {
    func didTapBackupIcon(from controller: LXToBackupListVC)
}

class LXToBackupListVC: LXBaseViewController, UIGestureRecognizerDelegate {
    
    weak var delegate: LXToBackupListVCDelegate?  // 添加代理属性

    var desUrl: URL = URL(string: "-")!
    
    var backupStatus: PhotosBackupViewStatus = .idle

    var statusView: LXAlbumBackupStatusView?
    private var mediaListView: LXPhoneMediaListView?
    
    private var refreshTimer: Timer?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        createSubViews()
        // Register notification observers
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupCompletion(_:)), name: .backupCompleted, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupFailure(_:)), name: .backupFailed, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleSingleAssetBackupStarted(_:)), name: .singleAssetBackupStarted, object: nil)
        
//        // 启动定时器
//        startRefreshTimer()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
       
        self.mediaListView?.isHidden = false
        refreshMediaListView(animated: false)
        
        print(message: "[LXToBackupListVC] currentBackupStatus:\(LXPhotoBackupManager.shared?.currentBackupStatus)")
        // 切换成正在备份状态的时候，需要去启动定时器刷新界面
        if LXPhotoBackupManager.shared?.currentBackupStatus == .backuping{
            startRefreshTimer()
        }
    }
    
    deinit {
        print(message: "[LXToBackupListVC]--deinit")
        NotificationCenter.default.removeObserver(self)
        stopRefreshTimer()
        
        // 清理视图引用
        statusView?.cleanResource()
        statusView?.removeFromSuperview()
        statusView = nil
        mediaListView = nil
    }
    
    public func refreshViewAfterScanExternalSSD () {
        refreshMediaListView(animated: false)
    }
    
    private func createSubViews() {
        titleView.leftBarType = .l_back_title
        titleView.title = "app_album_backup_list".lx_localized()
        titleView.rightBarType = .r_none
        titleView.backClosure = { [weak self] in
            guard let self = self else { return }
            
            // 通过父视图控制器 LXAlbumBackupVC 进行清理
            if let parentVC = self.presentingViewController as? LXAlbumBackupVC {
                self.dismiss(animated: true, completion: {
                    parentVC.cleanupAfterBackupCompletion()  // 清理 backListVC 实例
                })
            } else {
                self.dismiss(animated: true)
            }
        }
        
        view.addSubview(titleView)
        self.view.isUserInteractionEnabled = true
        
        setupStatusView()
        setupMediaListView()
    }

    private func setupMediaListView() {
        // Setup the media list view positioning below the status view
        mediaListView = LXPhoneMediaListView(frame: CGRectMake(0, self.statusView!.y + self.statusView!.height, self.view.width, self.view.height - self.statusView!.y - self.statusView!.height), viewType: .normal,ssdUrl: desUrl, pageSource: .backupListStatusView)
        mediaListView?.isHidden = true
        
        if let mediaListView = mediaListView {
            // Add to the view controller's view
            view.addSubview(mediaListView)
            mediaListView.filterView.isHidden = true
            updateCollectionViewTopInset()
        }
        
        mediaListView?.didSelectItemClosure = { [weak self] indexPath in
            guard self != nil else { return }
        }
        
        mediaListView?.backupSelectedMultipleItemsClosure = { [weak self] selectedMediaItems in
            guard let self = self else { return }
            self.backupSelectedMultipleItems(selectedMediaItems: selectedMediaItems)
        }
        
        let rule = LXAlbumBackupSetManager.shared.getAlbumBackupFileType()
        
        // Determine mediaType based on the rule
        let mediaType: FilterRuleType
        switch rule {
        case FilterRuleType.rule_photo_video:
            mediaType = .filter_type_all
        case FilterRuleType.rule_photo:
            mediaType = .filter_type_photo
        case FilterRuleType.rule_video:
            mediaType = .filter_type_video
        default:
            mediaType = .filter_type_all
        }
        
        // If the filter type needs to be changed
        mediaListView?.changeFilterType(to: .filter_view_day, mediaType: mediaType)
    }
    
    /// Setup the backup status view
    private func setupStatusView() {
        let safeInsets = AppDelegate.getSafeAreaInsets()
        statusView = LXAlbumBackupStatusView(frame: CGRectMake(24, safeInsets!.top + kUIStatusBarHeight, self.view.width - 24*2, 66),source: .backupList)
        
        if let statusView = statusView {
            // Add to the view controller's view
            view.addSubview(statusView)
        }
        
        // Add gesture recognizer for tapping the status view
        let tapStatusViewGesture = UITapGestureRecognizer(target: self, action: #selector(handleTapStatusView(_:)))
        statusView?.isUserInteractionEnabled = true
        statusView?.addGestureRecognizer(tapStatusViewGesture)

        // Define action when the status view is tapped
        statusView?.statusViewActionClosure = { [weak self] status in
            guard let self = self else { return }
            print(message: "Status view clicked, current status: \(status)")
        }
        
        statusView?.iconActionClosure = { [weak self] in
            guard let self = self else { return }
            self.delegate?.didTapBackupIcon(from: self)
        }
        
        // Initially configure the status view to show new items checking
        statusView?.configure(with: backupStatus)
    }
    
    @objc func handleTapStatusView(_ sender: UITapGestureRecognizer) {
    }

    // TODO:Comic 这个方法，应该不用了，待确认删除
    /// Function to update the status view based on the backup status
    func updateBackupStatus(_ newStatus: PhotosBackupViewStatus) {
        backupStatus = newStatus
        statusView?.configure(with: newStatus)
        
        print(message: "[LXToBackupListVC] currentBackupStatus:\(LXPhotoBackupManager.shared?.currentBackupStatus)")
        // 切换成正在备份状态的时候，需要去启动定时器刷新界面
        if LXPhotoBackupManager.shared?.currentBackupStatus == .backuping {
            startRefreshTimer()
        }
    }
    
    private func refreshMediaListView(animated: Bool = true) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.mediaListView?.loadUnbackedupAssets(animated: animated)
        }
    }
    
    private func updateCollectionViewTopInset() {
        let inset = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
        mediaListView?.collectionView.contentInset = inset
        mediaListView?.collectionView.scrollIndicatorInsets = inset
    }
    
    /// 选中多个资源后备份
    private func backupSelectedMultipleItems (selectedMediaItems: [MediaItem]?) {
        guard let selectedItems = selectedMediaItems, !selectedItems.isEmpty else {
            return
        }
        if LXExternalSSDMediaAccess.shared.isExternalDriveReadOnly() {
            LXExternalSSDMediaAccess.shared.showExternalDriveReadOnlyError()
            return
        }
        
        LXPhotoBackupManager.shared?.backupPhotosToSSD_V2(
            selectedItems,
            diskPath: self.desUrl,
            progressHandler: {[weak self]  assetId, progress, completedPhotos, remainingAssets, speed, remainingTime in
                guard let self = self else { return }
                let totalItems = completedPhotos + remainingAssets
                DispatchQueue.main.async {
                    self.updateBackupStatus(.backingUp(completed: completedPhotos, total: totalItems, progress: progress, speed: speed, remainingTime: remainingTime))
                }
                print("Backing up asset \(assetId) - Progress: \(progress * 100)%")
                print("Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(speed) bytes/sec, remainingTime: \(remainingTime)")
            },
            completion: { success, error in
                DispatchQueue.main.async {
                    if success {
                        print("Backup completed successfully!")
                        NotificationCenter.default.post(name: .LXSSDMediaUpdated, object: nil)
                    } else {
                        print("Backup failed: \(error?.localizedDescription ?? "Unknown error")")
                    }
                }
            },
            sizeCompletion: { totalSize in
                print("[handleBackupAction]--Total size of unbacked items: \(totalSize) bytes")
                DispatchQueue.main.async {
                    self.statusView?.updateTotalSize(totalSize)
                }
            }
        )
    }
    
    func checkDriveConnectingStatus() {
        // 重新设置一下备份列表磁盘的状态
        mediaListView?.updateBackupedSSDAccessible()
    }
}

extension LXToBackupListVC{
    @objc private func handleSingleAssetBackupStarted(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let identifier = userInfo["identifier"] as? String else { return } // Added identifier
        DispatchQueue.main.async {
            self.statusView?.setBackingUpIcon(localIdentifier: identifier)
        }
    }

       // Handle backup completion notification
    @objc private func handleBackupCompletion(_ notification: Notification) {
        DispatchQueue.main.async {
            if let userInfo = notification.userInfo,
               let failedItems = userInfo["failed"] as? Int,
               let totalItems = userInfo["total"] as? Int {
                if failedItems > 0 {
                    self.statusView?.configure(with: .completedWithError(failed: failedItems, total: totalItems))
                }else{
                    self.statusView?.configure(with: .completed)
                }
            }
            self.stopRefreshTimer() // 停止定时器，避免多余的刷新
            
            // 最后再强制刷新一下数据源，不然会一直停留在最后一个
            self.mediaListView?.loadUnbackedupAssets(animated: true)
            
//            // 这里通知 LXAlbumBackupVC 来进行 dismiss 和清理操作
//            if let parentVC = self.presentingViewController as? LXAlbumBackupVC {
//                parentVC.cleanupAfterBackupCompletion()
//            }
        }
    }

       // Handle backup failure notification
    @objc private func handleBackupFailure(_ notification: Notification) {
        guard let error = notification.object as? Error else { return }
        
        DispatchQueue.main.async {
            self.statusView?.configure(with: .failed(error: error))
            self.stopRefreshTimer() // 停止定时器，避免多余的刷新
            // 最后再强制刷新一下数据源，不然会一直停留在最后一个
            self.mediaListView?.loadUnbackedupAssets(animated: true)
        }
    }
        
    // MARK: -- 定时器
    // 定时器启动
    private func startRefreshTimer() {
        // 如果已经存在定时器，不重复创建
        guard refreshTimer == nil else { return }
        
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            self?.mediaListView?.isHidden = false
            self?.refreshMediaListView(animated: false)
        }
    }

    // 停止定时器
    private func stopRefreshTimer() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }
}
