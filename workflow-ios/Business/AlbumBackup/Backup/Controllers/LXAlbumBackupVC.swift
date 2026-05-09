//
//  LXAlbumBackupVC.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/22.
//

import UIKit
import Photos
import SDWebImage

enum PhotosListType: Int {
//    case unknow  TODO:Comic 补充这里的逻辑
    case drive
    case phone
}

protocol LXAlbumBackupVCDelegate: AnyObject {
    func didRequestCleanupPhotosBackup()
}

class LXAlbumBackupVC: LXBaseViewController, LXAlbumBackupSetupViewDelegate, PHPhotoLibraryChangeObserver, LXToBackupListVCDelegate{
    
    // MARK: - Properties
    private var initialSetupView: LXAlbumBackupSetupView?
    private let connectView = UIView()
    private let statusContainerView = UIView()
    private let statusView = LXAlbumBackupStatusView(frame: .zero, source: .photosBackup)// Updated status view
    private let albumBackupListContainerView = LXAlbumBackupContainerView()
    private var backListVC: LXToBackupListVC?
//    private var previousBackupStatus: PhotosBackupViewStatus = .idle
    private let fileManager = FileManager.default
    weak var delegate: LXAlbumBackupVCDelegate?
    var isStale: Bool = false // Whether the stored URL has expired
    var isBackupSSDAccessible: Bool = false // Whether the backup SSD is accessible
    private var isNeedScanWhenViewDidAppear: Bool? // 记录当调用 ViewDidAppear 时是否需要扫描外接盘
    // 定时监测SSD 连接状态
    private var ssdConnectionTimer: Timer?
    // 记录上次的连接状态 默认先设置为true
    private var isSSDConnected: Bool = true
    var desUrl: URL?
   
    var albums: [Album] = []

    private var hasShowErrorAlert = false
    
    private var shouldHideStatusBar = false {
        didSet {
            setNeedsStatusBarAppearanceUpdate()
        }
    }
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        // 禁止滑动手势
        cancelEdge = true
        addNotifications()
        // 检查是否设置过备份规则并进行初始化
        checkInitialSetup()
        // 创建 UI
        createSubViews()
        // 启动定时器监测 SSD 连接状态
        startSSDConnectionMonitoring()
        
        // Register for photo library changes
        PHPhotoLibrary.shared().register(self)
        
        logInfo("a-Check] viewDidLoad-- self address: \(Unmanaged.passUnretained(self).toOpaque())")
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Log page visit for tracking
        LXAppStateManager.shared.visitPage(.photoAlbumBackup)
        // 进入相册备份前台保持长亮
        UIApplication.shared.isIdleTimerDisabled = true
        // Check if the backup setup is finished
        if !LXAlbumBackupSetManager.shared.isAlbumBackupSetupFinished() && (isNeedScanWhenViewDidAppear == nil || (isNeedScanWhenViewDidAppear == false)) {
            // 未设置过备份规则，且不是从设置 LXAlbumBackupSettingVC 里返回的情况下需要展示 LXAlbumBackupSetupView
            self.showLXAlbumBackupSetupView(pageSource: .initialSetup)
        } else {
            // 已经设置过的才需要检查drive的detection
            checkExternalDriveDetectionStatus()
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // 退出相册备份详情页，关闭长亮
        UIApplication.shared.isIdleTimerDisabled = false
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if let presentedVC = self.presentedViewController, presentedVC.isKind(of: LXAlbumBackupSettingVC.self) {
            isNeedScanWhenViewDidAppear = true
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
        if ![.backuping, .checking].contains(currentStatus) &&
            (isNeedScanWhenViewDidAppear == nil || (isNeedScanWhenViewDidAppear == true)) {
            // 当前未扫描、未备份 && (单次启动里首次展示 LXAlbumBackupVC || 从设置 LXAlbumBackupSettingVC 里返回)
            isNeedScanWhenViewDidAppear = false
            scanExternalSSD()
            
            // 备份完成后，主动刷新一下还原记录
            LXPhotosAccess.shared?.refreshRestoredIdentifierMap {
                logInfo("[refreshRestoredIdentifierMap]-LXAlbumBackupVC.viewDidAppear reload in refreshPageWithConnected")
                // self.collectionView.reloadData()
            }
        }
    }
    
    override func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
        super.dismiss(animated: flag, completion: completion)
    }
    
    deinit {
//        clearPhotobackupResources()
//        logInfo("[LXAlbumBackupVC]--deinit")
        logInfo("[LXAlbumBackupVC]--deinit self: \(Unmanaged.passUnretained(self).toOpaque())")
        
        SDImageCache.shared.clearMemory()
       
        statusView.cleanResource()
        statusView.removeFromSuperview()
        
        stopSSDConnectionMonitoring()
        
//        // 彻底清理数据库
//        LXDatabaseManager.shared.clear()
        
      
        // Unregister for photo library changes
        PHPhotoLibrary.shared().unregisterChangeObserver(self)
        
        // Remove observers to avoid memory leaks
        NotificationCenter.default.removeObserver(self)
        
//        if let url = desUrl {
//            logInfo("[LXAlbumBackupVC]--🧹 stopAccessingSecurityScopedResource on \(url.path)")
//            url.stopAccessingSecurityScopedResource()
//        }
    }
    
    override var prefersStatusBarHidden: Bool {
        return shouldHideStatusBar
    }
    
    // MARK: - UI Related
    
    private func createSubViews() {
        titleView.rightBarType = .r_exit_setting
        titleView.leftBarType = .l_back
        titleView.title = "app_album_photo_backup_title".lx_localized()
        view.addSubview(titleView)
        
        titleView.dismissClosure = { [weak self] in
            guard let self = self else { return }
            // TODO:Comic 先加到这里，待优化
            let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
            // 打印当前备份状态
            logInfo("[LXAlbumBackupVC]--[dismissClosure] Current Backup Status: \(currentStatus)")
            
            if [.backuping, .checking].contains(currentStatus) {
                // Show confirmation alert if a backup, checking, or scanning process is in progress
                self.showExitConfirmationAlert()
            } else {
                // Call delegate to perform cleanup
                self.clearPhotobackupResources()
                self.delegate?.didRequestCleanupPhotosBackup()
            }
        }
        
        connectView.isUserInteractionEnabled = true
        view.addSubview(connectView)
        connectView.backgroundColor = getLexarColor(type: .color_background0)
        connectView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(0)
        }
        
        setupStatusView()
        setupBottomView()
        connectStatusChange(isStale: isStale)
    }
    
    /// 创建头部的相册备份状态 statusView
    private func setupStatusView() {
        connectView.addSubview(statusContainerView)
        statusContainerView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(16)
            make.height.equalTo(66)
        }
        
        statusContainerView.addSubview(statusView)
        statusView.statusViewActionClosure = { [weak self] status in
            guard let self = self else { return }
            // 备份过程中始终允许点击
            // 打开备份列表视图控制器
            if self.backListVC == nil {
                self.backListVC = LXToBackupListVC()
                self.backListVC?.delegate = self
                self.backListVC?.desUrl = self.desUrl ?? URL(string: "-")!
                self.backListVC?.modalPresentationStyle = .fullScreen
            }
            if let backListVC = self.backListVC {
                backListVC.updateBackupStatus(self.statusView.currentBackupStatus)
                self.present(backListVC, animated: true) {
//                    backListVC.updateBackupStatus(self?.statusView.currentBackupStatus ?? .idle)
                }
            }

        }
        
        statusView.iconActionClosure = { [weak self] in
            guard let self = self else { return }
            self.startBackupDirectly()
        }
        
        statusView.stopRestoreClosure = { [weak self] in
            self?.stopRestore()
        }
        
        statusView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            if status == .authorized {
                // 允许完全访问
                statusView.configure(with: .checking)
            } else {
                // 受限访问或无权限
                statusView.configure(with: .phoneAlbumPermissionDenied)
            }
        }
    }
    
    /// 创建 statusView 下方的 view
    private func setupBottomView() {
        albumBackupListContainerView.presentControllerClosure = { [weak self] viewController in
            guard let self = self else { return }
            self.present(viewController, animated: false) {
                UIView.animate(withDuration: 0.1) {
                    viewController.view.alpha = 1.0
                }
            }
        }
        albumBackupListContainerView.onTabSwitched = { [weak self] isBackupDriveSelected in
            guard let self = self else { return }
            self.checkAndHandlePhotoLibraryAccess()
        }
        
        albumBackupListContainerView.restoreMediaItemsClosure = { [weak self] items in
            guard let self = self else { return }
            self.showRestoreTipsAlert(mediaItems: items)
        }
        
        connectView.addSubview(albumBackupListContainerView)
        albumBackupListContainerView.snp.makeConstraints { make in
            make.top.equalTo(statusContainerView.snp.bottom).offset(16)
            make.left.right.bottom.equalToSuperview()
        }
        
        albumBackupListContainerView.mediaListView?.backupSelectedMultipleItemsClosure = { [weak self] selectedMediaItems in
            guard let self = self else { return }
            self.backupSelectedMultipleItems(selectedMediaItems: selectedMediaItems)
        }
    }
        
    // 还原开始前展示提示弹窗
    private func showRestoreTipsAlert(mediaItems: [MediaItem]) {
        let k_LXRestoreTipsNotShowClicked = "k_LXRestoreTipsNotShowClicked"
        if UserDefaults.standard.value(forKey: k_LXRestoreTipsNotShowClicked) as? Bool == nil {
            DispatchQueue.main.async {
                let okAction = { [weak self] in
                    guard let self = self else { return }
                    self.startBatchRestore(mediaItems: mediaItems)
                }
                let cancleAction = { [weak self] in
                    guard let self = self else { return }
                    UserDefaults.standard.set(true, forKey: k_LXRestoreTipsNotShowClicked)
                    self.startBatchRestore(mediaItems: mediaItems)
                }
                
                LXAlertView.showLXAlertView(topImageName: "backup_alert_connection_warning",
                                            title: nil,
                                            description: "app_album_restore_speed_slower".lx_localized(),
                                            attributedDescription: nil,
                                            allowBtnTitle: "ok".lx_localized(),
                                            cancleBtnTitle: "app_album_restore_not_show".lx_localized(),
                                            cancleBtnType: LXAlertButtonType.light,
                                            allowCallback: okAction,
                                            cancleCallBack: cancleAction)
            }
        }
    }
    
    // 退出备份时展示确认弹窗
    func showExitConfirmationAlert() {
        if let topController = getTopMostViewController(), topController is UIAlertController {
            topController.dismiss(animated: false, completion: nil)
        }
        let alertController = UIAlertController(
            title: "",
            message: "app_filemanager_exit_while_backup_tip".lx_localized(),
            preferredStyle: .alert
        )
        let noAction = UIAlertAction(title: "no".lx_localized(), style: .default, handler: nil)
        let yesAction = UIAlertAction(title: "yes".lx_localized(), style: .default) { _ in
            self.clearPhotobackupResources()
            self.delegate?.didRequestCleanupPhotosBackup()
           
            // 用户强制退出，提交最后一批PendingRecords
            LXFileDAO.shared.flushNow {
                logInfo("[checkExternalSSDDetectedStatus] 用户强制退出，提交最后一批[LXFile]-PendingRecords")
            }
            
            LXRestoreRecordDAO.shared.flushNow {
                logInfo("[checkExternalSSDDetectedStatus] 用户强制退出，提交最后一批[LXRestoreRecord]-PendingRecords")
            }
            
            
        }
        
        // 设置两个按钮的字体颜色为相同的颜色
        // 设置字体颜色相同
        let actionColor = UIColor.black
        noAction.setValue(actionColor, forKey: "titleTextColor")
        yesAction.setValue(actionColor, forKey: "titleTextColor")
        
        alertController.addAction(noAction)
        alertController.addAction(yesAction)
        present(alertController, animated: true, completion: nil)
    }
    
    // 第一次使用相册备份时展示备份设置的 View
    private func showLXAlbumBackupSetupView(pageSource: PageSource, isChangeDrive: Bool = false) {
        if initialSetupView != nil {
            print("Initial setup view is already displayed, skipping.")
            return
        }
        
        // 恢复设置状态
        LXPhotoBackupManager.shared?.isInitialSetupInProgress = true

        // 初始化首次设置的页面
        initialSetupView = LXAlbumBackupSetupView(pageSource: pageSource)
        initialSetupView?.delegate = self  // Set the delegate to self
        initialSetupView?.translatesAutoresizingMaskIntoConstraints = false
        
        // Closure to handle removal
        initialSetupView?.closeClosure = { [weak initialSetupView] in
            initialSetupView?.removeFromSuperview()
        }
        
        // Add setupView to the view hierarchy
        guard let setupView = initialSetupView else { return }
        self.view.addSubview(setupView)
        
        // Set up constraints to position it below titleView and fill the remaining space
        NSLayoutConstraint.activate([
            setupView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
            setupView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
            setupView.topAnchor.constraint(equalTo: self.titleView.bottomAnchor), // Position below the titleView
            setupView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor) // Fill the remaining space
        ])
        
        // If it's an initial setup, set up the behavior for back button based on the page
        if pageSource == .initialSetup {
            // 初始设置页，没有设置按钮
            titleView.rightBarType = .r_close
            titleView.backClosure = { [weak self] in
                guard let self = self, let page = self.initialSetupView?.currentPage else { return }
                switch page {
                case .selectDrive:
                    // 第一页无返回操作
                    break
                case .selectAlbums:
                    // 从第二页返回第一页
                    self.initialSetupView?.scrollToPage(.selectDrive)
                case .selectBackupRule:
                    // 从第三页返回第二页
                    self.initialSetupView?.scrollToPage(.selectAlbums)
                }
            }
            titleView.closeClosure = {  [weak self]  in
                guard let self = self else { return }
                let alert = UIAlertController(title: "", message: "app_sure_to_exit_tip".lx_localized(), preferredStyle: .alert)
                let noAction = UIAlertAction(title: "no".lx_localized(), style: .default) { _ in
                    // 停留在当前页面
                }
                alert.addAction(noAction)
                let yesAction = UIAlertAction(title: "yes".lx_localized(), style: .default) { _ in
                    if isChangeDrive {
                        self.initialSetupView?.removeFromSuperview()
                        self.initialSetupView = nil
                        self.titleView.rightBarType = .r_exit_setting
                        LXPhotoBackupManager.shared?.isInitialSetupInProgress = false
                    } else {
                        self.initialSetupView?.removeFromSuperview()
                        self.initialSetupView = nil
                        self.dismiss(animated: true)
                    }
                }
                alert.addAction(yesAction)
                noAction.setValue(getLexarColor(type: .color_text0), forKey: "titleTextColor")
                yesAction.setValue(getLexarColor(type: .color_text0), forKey: "titleTextColor")
                self.present(alert, animated: true, completion: nil)
            }
        }
    }
    
    // MARK: - Private Methods
    
    /// 添加 Notifications
    private func addNotifications () {
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupCompletion(_:)), name: .backupCompleted, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupFailure(_:)), name: .backupFailed, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleEnterForegroundNotification), name: UIApplication.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleEnterBackgroundNotification), name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleScreenshotNotification), name: UIApplication.userDidTakeScreenshotNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleChangebackupDrive), name: .changebackupDrive, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleDidReconnectedDrive), name: .didReconnectedDrive, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleAutoBackupNotEnabled(_:)), name: .autoBackupNotEnabled, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleSingleAssetBackupStarted(_:)), name: .singleAssetBackupStarted, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleStreamErrorNotification(_:)), name: .handleBackingupWriteOrReadStreamError, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleCurrentBackupStatusChanged(_:)), name: .currentBackupStatusChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleDeleteSSDMediaItemsAndSystemAlbumRefresh(_:)), name: .didDeleteSSDMediaItemsAndSystemAlbumRefreshed, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleStatusBarState(_:)), name: .previewMediaModeChanged, object: nil)
        
        // Restore
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSingleAssetRestoreStarted(_:)),
            name: .singleAssetRestoreStarted,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRestoreCompletion(_:)),
            name: .restoreCompleted,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRestoreFailure(_:)),
            name: .restoreFailed,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRestoreCancelled(_:)),
            name: .restoreCancelled,
            object: nil
        )
        
    }
    
    /// 处理预览模式下 statusbar 的展示和隐藏
    @objc private func handleStatusBarState (_ notification: Notification) {
        if let userInfo = notification.userInfo, let hideStatusBar = userInfo["hideStatusBar"] as? Bool, hideStatusBar == true {
            shouldHideStatusBar = true
        } else {
            shouldHideStatusBar = false
        }
    }
    
    // MARK: -- Handle Restore Notifications
    @objc private func handleSingleAssetRestoreStarted(_ notification: Notification) {
//        guard let userInfo = notification.userInfo,
//              let identifier = userInfo["identifier"] as? String else { return }
        guard let userInfo = notification.userInfo,
                let mediaItem = userInfo["mediaItem"] as? MediaItem else { return }
        
        DispatchQueue.main.async {
            self.statusView.setRestoringIcon(mediaItem: mediaItem)
        }
    }
    
    // Restore完成处理：完全成功
//    @objc private func handleRestoreCompletion(_ notification: Notification) {
//        DispatchQueue.main.async { [weak self] in
//            guard let self = self else { return }
//            
//            if let userInfo = notification.userInfo,
//               let failedItems = userInfo["failed"] as? Int,
//               let totalItems = userInfo["total"] as? Int,
//               let completedCount = userInfo["completedCount"] as? Int {
//                
//                if failedItems > 0 {
//                    self.statusView.configure(with: .completedWithError(failed: failedItems, total: totalItems))
//                    
//                    let icon = UIImage(named: "connection_error")
//                    let description: String
//                    
//                    if totalItems > 1 {
//                        description = String(
//                            format: "app_album_restore_part_fail_tip".lx_localized(),
//                            completedCount,
//                            failedItems
//                        )
//                    } else {
//                        description = "app_album_restore_failed".lx_localized()
//                    }
//                    
//                    LXCustomAlertView.showCustomAlert(
//                        icon: icon!,
//                        title: "app_album_restore_partial_complete".lx_localized(),
//                        description: description,
//                        buttonText: "ok".lx_localized()
//                    )
//                } else {
//                    let icon = UIImage(named: "backup_alert_success")
//                    
//                    self.statusView.configure(with: .completed)
//                    
//                    LXCustomAlertView.showCustomAlert(
//                        icon: icon!,
//                        title: "app_album_restore_completed_dialog_title".lx_localized(),
//                        description: String(
//                            format: "app_album_items_num_restored".lx_localized(),
//                            completedCount
//                        ),
//                        buttonText: "ok".lx_localized()
//                    )
//                    
//                    // TODO:
//                    // 这里后续如果要刷新“已恢复状态”或重新查询数据库，可以放这里
//                    // self.reloadRestoreStateIfNeeded()
//                }
//            }
//        }
//    }
//    
//    // Restore完成处理：部分成功
//    @objc private func handleRestoreFailure(_ notification: Notification) {
//        DispatchQueue.main.async { [weak self] in
//            guard let self = self else { return }
//            
//            self.statusView.configure(with: .failed(error: nil))
//            
//            if let userInfo = notification.userInfo,
//               let failedItems = userInfo["failed"] as? Int,
//               let totalItems = userInfo["total"] as? Int,
//               let completedCount = userInfo["completedCount"] as? Int {
//                
//                let icon = UIImage(named: "connection_error")
//                let description: String
//                
//                if totalItems > 1 {
//                    description = String(
//                        format: "app_album_restore_part_fail_tip".lx_localized(),
//                        completedCount,
//                        failedItems
//                    )
//                } else {
//                    description = "app_album_restore_failed".lx_localized()
//                }
//                
//                LXCustomAlertView.showCustomAlert(
//                    icon: icon!,
//                    title: "app_album_restore_partial_complete".lx_localized(),
//                    description: description,
//                    buttonText: "ok".lx_localized()
//                )
//                
//                // TODO:
//                // 这里后续如果恢复成功写库后，需要刷新“已恢复状态”
//                // 可以在这里触发 reload / query
//            }
//        }
//    }
    
    // Restore完成处理：完全成功 / 全跳过 / 部分跳过但执行成功
    @objc private func handleRestoreCompletion(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            guard let userInfo = notification.userInfo,
                  let failedItems = userInfo["failed"] as? Int,
                  let totalItems = userInfo["total"] as? Int,
                  let completedCount = userInfo["completedCount"] as? Int else {
                return
            }
            
            let skippedCount = userInfo["skipped"] as? Int ?? 0
            let originalCount = userInfo["originalCount"] as? Int ?? totalItems + skippedCount
            
            logInfo("[handleRestoreCompletion] original:\(originalCount) total:\(totalItems) completed:\(completedCount) failed:\(failedItems) skipped:\(skippedCount)")
            
            // 只要进了 restoreCompleted，这里就统一先收尾成 completed
            self.statusView.configure(with: .completed)
            
            let icon = UIImage(named: "backup_alert_success")
            
//            // 场景1：全部跳过（全部都已还原）
//            if totalItems == 0 && skippedCount > 0 {
//                LXCustomAlertView.showCustomAlert(
//                    icon: icon!,
//                    title: "app_album_restore_completed_dialog_title".lx_localized(),
//                    description: String(
//                        format: "app_album_restore_skipped_all_tip".lx_localized(),
//                        skippedCount
//                    ),
//                    buttonText: "ok".lx_localized()
//                )
//                return
//            }
//            
//            // 场景2：执行成功，且有跳过
//            if skippedCount > 0 {
//                LXCustomAlertView.showCustomAlert(
//                    icon: icon!,
//                    title: "app_album_restore_completed_dialog_title".lx_localized(),
//                    description: String(
//                        format: "app_album_items_num_restored_with_skipped".lx_localized(),
//                        completedCount,
//                        skippedCount
//                    ),
//                    buttonText: "ok".lx_localized()
//                )
//                return
//            }
            
            
            let boldStr = String(originalCount)
            let description = String(
                format: "app_album_restore_cancle_msg_ios".lx_localized(),
                boldStr
            )
            let descriptionStr = description.boldSubstring(substring: boldStr, normalFontSize: 15, boldFontSize: 15, color: getLexarColor(type: .color_text2))
            // 场景3：普通完全成功
            LXAlertView.showLXAlertView(topImageName: "backup_alert_success",
                                        title: "app_album_restore_completed".lx_localized(),
                                        description: nil,
                                        attributedDescription: descriptionStr,
                                        allowBtnTitle: "ok".lx_localized(),
                                        cancleBtnTitle: nil,
                                        allowCallback: nil,
                                        cancleCallBack: nil)
            LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(backupSuccess: true, msg: "app_album_restore_success_tip".lx_localized())
        }
    }
    
    // Restore失败处理：部分失败 / 全部失败
    @objc private func handleRestoreFailure(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            guard let userInfo = notification.userInfo,
                  let failedItems = userInfo["failed"] as? Int,
                  let totalItems = userInfo["total"] as? Int,
                  let completedCount = userInfo["completedCount"] as? Int else {
                return
            }
            
            let skippedCount = userInfo["skipped"] as? Int ?? 0
            let originalCount = userInfo["originalCount"] as? Int ?? totalItems + skippedCount
            let reason = userInfo["reason"] as? LXRestoreStopReason ?? .none
            logInfo("[handleRestoreFailure] original:\(originalCount) total:\(totalItems) completed:\(completedCount) failed:\(failedItems) skipped:\(skippedCount) reason:\(reason)")
            
            var title = "app_album_write_error_title".lx_localized()
            var descriptionStr =  NSMutableAttributedString()
            let readOnlyErrorStr = "app_album_restore_write_error_first_msg".lx_localized().boldSubstring(substring: "app_album_restore_write_error_read_ony".lx_localized(), normalFontSize: 15, boldFontSize: 15, color: getLexarColor(type: .color_text2))
            let useErrorStr = "app_album_restore_write_error_second_msg".lx_localized().boldSubstring(substring: "app_album_restore_write_error_used".lx_localized(), normalFontSize: 15, boldFontSize: 15, color: getLexarColor(type: .color_text2))
            descriptionStr.append(readOnlyErrorStr)
            descriptionStr.append(useErrorStr)
            
            if reason == .notEnoughSpace {
                title = "app_album_restore_insufficient_phone_space".lx_localized()
                descriptionStr = (originalCount == 1) ?
                "app_album_restore_single_insufficient_phone_space_msg".lx_localized().boldSubstring(substring: "", normalFontSize: 15, boldFontSize: 15, color: getLexarColor(type: .color_text2)) :
                String(
                    format: "app_album_restore_insufficient_phone_space_msg_ios".lx_localized(),
                    completedCount,
                    originalCount
                ).boldSubstring(substring: "app_album_restore_insufficient_phone_space_bold_msg".lx_localized(), normalFontSize: 15, boldFontSize: 15, color: getLexarColor(type: .color_text2))
            }
            
            LXAlertView.showLXAlertView(topImageName: "connection_error",
                                        title: title,
                                        description: nil,
                                        attributedDescription: descriptionStr,
                                        allowBtnTitle: "ok".lx_localized(),
                                        cancleBtnTitle: nil,
                                        allowCallback: nil,
                                        cancleCallBack: nil)
            LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(backupSuccess: false, msg: "app_album_restore_fail_tip".lx_localized())
        }
    }
    
    @objc private func handleRestoreFailure_old(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            guard let userInfo = notification.userInfo,
                  let failedItems = userInfo["failed"] as? Int,
                  let totalItems = userInfo["total"] as? Int,
                  let completedCount = userInfo["completedCount"] as? Int else {
                return
            }
            
            let skippedCount = userInfo["skipped"] as? Int ?? 0
            let originalCount = userInfo["originalCount"] as? Int ?? totalItems + skippedCount
            let reason = userInfo["reason"] as? LXRestoreStopReason ?? .none
            
            logInfo("[handleRestoreFailure] original:\(originalCount) total:\(totalItems) completed:\(completedCount) failed:\(failedItems) skipped:\(skippedCount) reason:\(reason)")
            
            let icon = UIImage(named: "connection_error")
            
            // TODO:Comic 先加在这里展示，待补充翻译文案
            func appendReasonIfNeeded(_ description: String) -> String {
                guard reason != .none else { return description }
                return "\(description)\n\nReason: \(reason)"
            }
            
            // 场景1：部分成功，部分失败
            if completedCount > 0 && failedItems > 0 {
                self.statusView.configure(with: .completedWithError(failed: failedItems, total: totalItems))
                
                let baseDescription: String
                if skippedCount > 0 {
                    baseDescription = String(
                        format: "app_album_restore_part_fail_with_skipped_tip".lx_localized(),
                        completedCount,
                        failedItems,
                        skippedCount
                    )
                } else if totalItems > 1 {
                    baseDescription = String(
                        format: "app_album_restore_part_fail_tip".lx_localized(),
                        completedCount,
                        failedItems
                    )
                } else {
                    baseDescription = "app_album_restore_failed".lx_localized()
                }
                
                LXCustomAlertView.showCustomAlert(
                    icon: icon!,
                    title: "app_album_restore_partial_complete".lx_localized(),
                    description: appendReasonIfNeeded(baseDescription),
                    buttonText: "ok".lx_localized()
                )
                return
            }
            
            // 场景2：全部失败
            self.statusView.configure(with: .failed(error: nil))
            
            let baseDescription: String
            if skippedCount > 0 {
                baseDescription = String(
                    format: "app_album_restore_all_fail_with_skipped_tip".lx_localized(),
                    failedItems,
                    skippedCount
                )
            } else if totalItems > 1 {
                baseDescription = String(
                    format: "app_album_restore_all_fail_tip".lx_localized(),
                    failedItems
                )
            } else {
                baseDescription = "app_album_restore_failed".lx_localized()
            }
            
            LXCustomAlertView.showCustomAlert(
                icon: icon!,
                title: "app_album_restore_failed_title".lx_localized(),
                description: appendReasonIfNeeded(baseDescription),
                buttonText: "ok".lx_localized()
            )
        }
    }

    
    @objc private func handleRestoreCancelled(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            guard let userInfo = notification.userInfo,
                  let failedItems = userInfo["failed"] as? Int,
                  let totalItems = userInfo["total"] as? Int,
                  let completedCount = userInfo["completedCount"] as? Int else {
                return
            }
            
            let skippedCount = userInfo["skipped"] as? Int ?? 0
            let originalCount = userInfo["originalCount"] as? Int ?? totalItems + skippedCount
            let cancelledCount = userInfo["cancelledCount"] as? Int ?? max(0, totalItems - completedCount - failedItems)
            
            logInfo("[handleRestoreCancelled] original:\(originalCount) total:\(totalItems) completed:\(completedCount) failed:\(failedItems) skipped:\(skippedCount) cancelled:\(cancelledCount)")
            
            // 用户主动停止，不展示 restoring
            if failedItems > 0 {
                self.statusView.configure(with: .completedWithError(failed: failedItems, total: totalItems))
            } else {
                self.statusView.configure(with: .completed)
            }
            
            let boldStr = String(completedCount)
            let description = String(
                format: "app_album_restore_cancle_msg_ios".lx_localized(),
                boldStr
            )
            let descriptionStr = description.boldSubstring(substring: boldStr, normalFontSize: 15, boldFontSize: 15, color: getLexarColor(type: .color_text2))
            LXAlertView.showLXAlertView(topImageName: "restore_cancle_tip",
                                        title: "app_album_restore_cancled".lx_localized(),
                                        description: nil,
                                        attributedDescription: descriptionStr,
                                        allowBtnTitle: "ok".lx_localized(),
                                        cancleBtnTitle: nil,
                                        allowCallback: nil,
                                        cancleCallBack: nil)
        }
    }
    
    
    /// 清除备份资源
    @objc private func clearPhotobackupResources() {
        logInfo("[LXAlbumBackupVC]--clearPhotobackupResources")
        
        // 清除所有通知，不再接受失败回调
        NotificationCenter.default.removeObserver(self)
        
        // 停掉定时器
        stopSSDConnectionMonitoring()
        
        // 清理 UI 相关的资源
        clearUIResources()
        
        // 清理管理器相关的资源
        clearManagerResources()
    }

    /// 清理 UI 相关的资源
    private func clearUIResources() {
        albumBackupListContainerView.removeFromSuperview()
        backListVC?.delegate = nil
        backListVC = nil
    }

    /// 清理管理器相关的资源
    private func clearManagerResources() {
        LXExternalSSDMediaAccess.shared.clearSSDMediaAccess()
        
        // stopAccessingSecurityScopedResource
        if let url = desUrl {
            logInfo("[LXAlbumBackupVC]--clearManagerResources🧹 stopAccessingSecurityScopedResource on \(url.path)")
            url.stopAccessingSecurityScopedResource()
        }
        
        // 彻底清理数据库
        LXDatabaseManager.shared.clear()
        
        LXPhotosAccess.releaseInstance()
        LXPhotoBackupManager.releaseInstance()
    }
    

    private func connectStatusChange(isStale: Bool) {
        
    }
    
    /// 定时器，监测SSD drive的连接状态
    private func startSSDConnectionMonitoring() {
        ssdConnectionTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            // 只在首次设置未进行时才进行检查
            if !(LXPhotoBackupManager.shared?.isInitialSetupInProgress ?? false) {
                self?.getCurrentExternalSSDDetectedStatus()
            }
        }
    }
    
    /// 停止监测 SSD 连接状态
    private func stopSSDConnectionMonitoring() {
        ssdConnectionTimer?.invalidate()
        ssdConnectionTimer = nil
    }
    
    // 检查当前 SSD 连接状态 改成异步
    @objc private func getCurrentExternalSSDDetectedStatus() {
        DispatchQueue.global(qos: .background).async { [weak self] in
            guard let self = self else { return }
            let currentStatus = LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false
            
            DispatchQueue.main.async {
                let preStatus = self.isSSDConnected
                if currentStatus != self.isSSDConnected {
                    if currentStatus, !preStatus {
                        // 重新连接磁盘需要重置一下是否从旧库导入过数据到新库的状态
                        LXDatabaseManager.shared.hasKickedLegacyImport = false
                        self.handleDidReconnectedDrive()
                    }
                    
                    self.isSSDConnected = currentStatus
                    LXPhotoBackupManager.shared?.isExternalDriveConnected = self.isSSDConnected
                    self.checkExternalDriveDetectionStatus()
                    self.albumBackupListContainerView.checkDriveConnectingStatus()
                    self.backListVC?.checkDriveConnectingStatus()
                }
            }
        }
    }
    
    // 初始化系统相册数据，筛选出待备份数据
    @objc private func initializeSystemAlbum() {
        let selectedAlbums: [Album] = LXAlbumBackupSetManager.shared.getUserSelectedAlbumBackupAlbums() ?? [] // 获取选择的相册
        
//        // 先判断desUrl 是否有效
//        guard let ssdURL = self.desUrl else {
//            logError("[initializeSystemAlbum] ❌ desUrl is nil, cannot start backup.")
//            
//            DispatchQueue.main.async {
//                self.statusView.configure(with: .pending(remainBackup: 0))
//            }
//            return
//        }
        
        guard !selectedAlbums.isEmpty else {
            logInfo("[LXAlbumBackupVC]-- No selected albums or no available albums.")
            // 这里可以加上完成回调或状态更新，比如：
            // self.currentBackupStatus = .checkDone
            // completion([], 0, 0, BackupProgressManager(totalAssets: 0))
            return
        }
    
        logInfo("[LXAlbumBackupVC]--[initializeSystemAlbum]--begin initializeAllSystemAlbumMediaItems")
        // 查询并初始化系统相册
        LXPhotosAccess.shared?.initializeAllSystemAlbumMediaItems(selectedAlbums: selectedAlbums) { unbackedAssets in
            if unbackedAssets == nil {
                logInfo("[LXAlbumBackupVC]--unbackedItems: nil")
            } else {
                logInfo("[LXAlbumBackupVC]--unbackedItems:\(unbackedAssets.count)")
            }
  
            // 刷新系统相册列表
            DispatchQueue.main.async {
                self.albumBackupListContainerView.updateDataSourceForSystemAlbum()
            }
            
            // 先判断desUrl 是否有效
            guard let ssdURL = self.desUrl else {
                logError("[initializeSystemAlbum] ❌ desUrl is nil, cannot start backup.")
                
                DispatchQueue.main.async {
                    self.statusView.configure(with: .pending(remainBackup: 0))
                }
                return
            }
            
            
            // 判断磁盘能不能访问，不能只需更新系统相册的数据，不再触发备份
            if  !(LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false) {
                self.statusView.configure(with: .noDetectedDrives)
                self.backListVC?.statusView?.configure(with: .noDetectedDrives)
                return
            }
            
            logInfo("[LXAlbumBackupVC]--after:\(unbackedAssets.count)")
            
            LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
                guard let self = self else { return }
                if status == .authorized {
                    // 允许完全访问
                    // 检查有没有数据要备份
                    if unbackedAssets == nil || unbackedAssets.isEmpty {
                        logInfo("[LXAlbumBackupVC]--[initializeAllSystemAlbumMediaItems]-- No unbacked assets found.")
                        
                        DispatchQueue.main.async {
                            self.statusView.configure(with: .pending(remainBackup: 0))
                        }
                        return
                    }

                    guard let ssdURL = self.desUrl else {
                        logError("[LXAlbumBackupVC]--[initializeSystemAlbum] ❌ desUrl is nil, cannot start backup.")
                        
                        DispatchQueue.main.async {
                            self.statusView.configure(with: .pending(remainBackup: 0))
                        }
                        return
                    }
                    
                    // Call checkAndPrepareForBackup, passing necessary arguments
                    LXPhotoBackupManager.shared?.checkAndPrepareForBackup(
                        ssdURL: ssdURL,  // The SSD URL for backup
                        unbackedItems: unbackedAssets,  // Unbacked media items
                        completion: { updatedUnbackedItems, progressManager in
                            // Handle completion with the updated unbacked items and progress manager
                            logInfo("[LXAlbumBackupVC]--[checkAndPrepareForBackup]--Updated unbackedItems count: \(updatedUnbackedItems.count)")
                            self.backListVC?.refreshViewAfterScanExternalSSD()
                            
                            let isExternalDriveReadOnly = LXExternalSSDMediaAccess.shared.isExternalDriveReadOnly()
                            if LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup() && !isExternalDriveReadOnly {
                                logInfo("[LXAlbumBackupVC]--[checkAndScanForUnbackedAssets]-- Starting automatic backup")
                               
                                // 忽略自己保存到相册后触发自动备份
                                if LXPhotoBackupManager.shared?.ignorePhotoLibraryChanges ?? false {
                                    logInfo("[LXAlbumBackupVC]--[checkAndScanForUnbackedAssets] photoLibraryDidChange忽略了来自自己写入的变化")
                                    DispatchQueue.main.async {
                                        // Configure status view initially
                                        self.statusView.configure(with: .pending(remainBackup: 0))
                                    }
                                    return
                                }
              
                                DispatchQueue.main.async {
                                    // Configure status view initially
                                    self.statusView.configure(with: .backingUp(completed: 0, total: 0, progress: 0, speed: 0, remainingTime: ""))
                                    self.backListVC?.updateBackupStatus(.backingUp(completed: 0, total: 0,progress: 0, speed: 0, remainingTime: ""))
                                }
                                
                                // Start backup
                                LXPhotoBackupManager.shared?.backupPhotosToSSD_V2(
                                    unbackedAssets,
                                    diskPath: ssdURL,
                                    inputProgressManager: progressManager,
                                    progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed, remainingTime in
                                        let totalItems = completedPhotos + remainingAssets
                                        DispatchQueue.main.async {
                                            // Optionally, update the UI with real-time progress data
                                            self.statusView.configure(with: .backingUp(completed: completedPhotos, total: totalItems,progress:progress, speed: speed,remainingTime: remainingTime))
                                            self.backListVC?.updateBackupStatus(.backingUp(completed: completedPhotos, total: totalItems,progress:progress, speed: speed, remainingTime:remainingTime))
                                        }
                                        
                                    },
                                    completion: { success, error in
                                        DispatchQueue.main.async {
                                            if success {
                                                logInfo("[LXAlbumBackupVC]--[checkAndPrepareForBackup]-- Backup completed successfully!")
                                                self.statusView.configure(with: .completed)
                                            } else {
                                                logError("[LXAlbumBackupVC]--[checkAndPrepareForBackup]-- Backup failed: \(error?.localizedDescription ?? "Unknown error")")
                                                // TODO:Comic 这里需要设置结束，不然会一直checking 或者 backing up
                                                self.statusView.configure(with: .failed(error: nil))
                                            }
                                        }
                                    },
                                    sizeCompletion: { totalSize in
                                        // Handle the total size of the unbacked items
                                        logInfo("[LXAlbumBackupVC]--[checkAndPrepareForBackup]--Total size of unbacked items: \(totalSize) bytes")
                                        DispatchQueue.main.async {
                                            //                                    self.pendingProgressManager?.updateTotalSize(totalSize)
                                            self.statusView.updateTotalSize(totalSize)
                                            self.backListVC?.statusView?.updateTotalSize(totalSize)
                                        }
                                    }
                                )
                            } else {
                                logInfo("[LXAlbumBackupVC]--[checkAndPrepareForBackup]-- Non-automatic backup mode")
                                DispatchQueue.main.async {
                                    self.statusView.configure(with: .pending(remainBackup: unbackedAssets.count))
                                    self.backListVC?.updateBackupStatus(.pending(remainBackup: unbackedAssets.count))
                                    if isExternalDriveReadOnly {
                                        LXExternalSSDMediaAccess.shared.showExternalDriveReadOnlyError()
                                    }
                                }
                            }
                            
                        },
                        sizeCompletion: { totalSize in
                            // Handle the total size of the unbacked items
                            logInfo("[LXAlbumBackupVC]--[checkAndPrepareForBackup]--Total size of unbacked items: \(totalSize) bytes")
                            DispatchQueue.main.async {
                                //                        self.pendingProgressManager?.updateTotalSize(totalSize)
                                self.statusView.updateTotalSize(totalSize)
                                self.backListVC?.statusView?.updateTotalSize(totalSize)
                                self.backListVC?.refreshViewAfterScanExternalSSD()
                            }
                        }
                    )
                } else {
                    // 受限访问或无权限
                    DispatchQueue.main.async {
                        self.statusView.configure(with: .phoneAlbumPermissionDenied)
                    }
                }
            }
            
        }
    }
    
    /// 扫描外接盘同时处理备份操作
    @objc private func scanExternalSSD() {
        if LXPhotoBackupManager.shared?.isCancelled ?? false  {
            logInfo("[scanExternalSSD] LXPhotoBackupManager has been cancelled")
            return
        }
        
        if LXPhotosAccess.shared?.isCancelled ?? false {
            logInfo("[scanExternalSSD] Cancelled before handling UI. Skipping UI update.")
            return
        }
        
        // 3️⃣ backup 状态
        let backupStatus = LXPhotoBackupManager.shared?.currentBackupStatus
        
        // 4️⃣ restore 状态（👉 新增）
        let restoreStatus = LXPhotosAccess.shared?.currentRestoreStatus
        
        // 5️⃣ 统一 busy 判断（核心）
        let isBackupBusy = [.backuping, .checking].contains(backupStatus)
        let isRestoreBusy = (restoreStatus == .restoring)
        
        // 只有当前状态不是 `backuping` , `checking` ,restoring 时，才能进行扫描
        guard !isBackupBusy, !isRestoreBusy else {
            logInfo("[scanExternalSSD] Skip scan - busy | backupStatus: \(String(describing: backupStatus)) restoreStatus: \(String(describing: restoreStatus))")
            return
        }
        
        logInfo("[scanExternalSSD] 开始扫描外接盘，并初始化系统相册 self address: \(Unmanaged.passUnretained(self).toOpaque())")
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            
            // 6️⃣ 初始化中保护
            guard let isBusy = LXPhotosAccess.shared?.isInitializing, !isBusy else {
                logInfo("[scanExternalSSD] initializeAllSystemAlbumMediaItems 正在进行中，跳过本轮动画")
                return
            }
            
            self.statusView.configure(with: .checking)
            self.initializeSystemAlbum()
        }
    }
    
    // 没开自动备份，点击按钮时候的操作
    private func startBackupDirectly() {
        if LXExternalSSDMediaAccess.shared.isExternalDriveReadOnly() {
            LXExternalSSDMediaAccess.shared.showExternalDriveReadOnlyError()
            return
        }
        LXPhotoBackupManager.shared?.getUnbackedAssets { [weak self] unbackedAssets in
            guard let self = self, !unbackedAssets.isEmpty else {
                logError("[startBackupDirectly] No unbacked assets available for backup.")
                return
            }
            
            // 从已扫描的结果中获取 totalSize
            logInfo("[startBackupDirectly] Starting backup with \(unbackedAssets.count).")
            
             // 先判断desUrl 是否有效
             guard let ssdURL = self.desUrl else {
                 logError("[startBackupDirectly] ❌ desUrl is nil, cannot start backup.")
                 
                 DispatchQueue.main.async {
                     self.statusView.configure(with: .pending(remainBackup: 0))
                 }
                 return
             }
            
            // 启动备份
            LXPhotoBackupManager.shared?.backupPhotosToSSD_V2(
                unbackedAssets,
                diskPath: ssdURL,
//                inputProgressManager: pendingProgressManager,
                progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed, remainingTime in
                    let totalItems = completedPhotos + remainingAssets
                    DispatchQueue.main.async {
                        self.statusView.configure(with: .backingUp(completed: completedPhotos, total: totalItems, progress: progress, speed: speed, remainingTime: remainingTime))
                        self.backListVC?.updateBackupStatus(.backingUp(completed: completedPhotos, total: totalItems, progress: progress, speed: speed, remainingTime: remainingTime))
                    }
                },
                completion: { success, error in
                    DispatchQueue.main.async {
                        if success {
                            print("[startBackupDirectly] Backup completed successfully!")
                            self.statusView.configure(with: .completed)
                        } else {
                            print("[startBackupDirectly] Backup failed: \(error?.localizedDescription ?? "Unknown error")")
                            self.statusView.configure(with: .failed(error: nil))
                        }
                    }
                }, 
                sizeCompletion: { totalSize in
                    // Handle the total size of the unbacked items
                    print("[checkAndPrepareForBackup]--Total size of unbacked items: \(totalSize) bytes")
                    DispatchQueue.main.async {
//                        self.pendingProgressManager?.updateTotalSize(totalSize)
                        self.statusView.updateTotalSize(totalSize)
                        self.backListVC?.statusView?.updateTotalSize(totalSize)
                    }
                }
            )
        }
    }
    
    private func stopRestore() {
        logInfo("[LXAlbumBackupVC]--stopRestore")
//        LXPhotosAccess.shared?.stopRestore()
        LXPhotosAccess.shared?.stopRestore(reason: .userCancelled)
    }
    
    /// 选中多个资源后备份
    private func backupSelectedMultipleItems (selectedMediaItems: [MediaItem]?) {
        guard let selectedItems = selectedMediaItems, !selectedItems.isEmpty else {
            return
        }
        
        // 先判断desUrl 是否有效
        guard let ssdURL = self.desUrl else {
            logError("[backupSelectedMultipleItems] ❌ desUrl is nil, cannot start backup.")
            
            DispatchQueue.main.async {
                self.statusView.configure(with: .pending(remainBackup: 0))
            }
            return
        }
        
        if LXExternalSSDMediaAccess.shared.isExternalDriveReadOnly() {
            LXExternalSSDMediaAccess.shared.showExternalDriveReadOnlyError()
            return
        }
        
        LXPhotoBackupManager.shared?.backupPhotosToSSD_V2(
            selectedItems,
            diskPath: ssdURL,
            progressHandler: {[weak self]  assetId, progress, completedPhotos, remainingAssets, speed, remainingTime in
                guard let self = self else { return }
                let totalItems = completedPhotos + remainingAssets
                DispatchQueue.main.async {
                    self.statusView.configure(with: .backingUp(completed: completedPhotos, total: totalItems, progress: progress, speed: speed, remainingTime: remainingTime))
                    self.backListVC?.updateBackupStatus(.backingUp(completed: completedPhotos, total: totalItems, progress: progress, speed: speed, remainingTime: remainingTime))
                }
                print("Backing up asset \(assetId) - Progress: \(progress * 100)%")
                print("Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(speed) bytes/sec, remainingTime: \(remainingTime)")
            },
            completion: {[weak self] success, error in
                guard let self = self else { return }
                albumBackupListContainerView.mediaListView?.isProcessing = false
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
                    self.statusView.updateTotalSize(totalSize)
                    self.backListVC?.statusView?.updateTotalSize(totalSize)
                }
            }
        )
    }
    
    // MARK: - LXAlbumBackupSetupViewDelegate
    
    // Delegate method called when setup is completed
    func setupDidFinishSuccessfully() {
        titleView.backClosure = nil
        titleView.leftBarType = .l_back
        titleView.title = "app_album_photo_backup_title".lx_localized()
        titleView.rightBarType = .r_exit_setting
        
        initialSetupView?.removeFromSuperview()
        initialSetupView = nil
        
        if LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false {
            // 移除弹出错误view
            albumBackupListContainerView.ssdMediaListView?.removeNoConnectionView()
        }
        
        // 首次设置完成
        LXPhotoBackupManager.shared?.isInitialSetupInProgress = false

        // Re-check setup status and proceed with the backup
        checkInitialSetup()
    }
    
    // 首次设置的时候，磁盘可能是之前已经备份过的，此时没有备份的文件，需要更新statusView的状态
    func setupDidFetchNoUnbackedMediaItems() {
        DispatchQueue.main.async {
            self.statusView.configure(with: .pending(remainBackup: 0))
        }
    }
        
    // 初始化设置时，系统相册数据拉取完，刷新列表
    func reloadDataSourceForSystemAlbum()
    {
        // 刷新系统相册列表
        DispatchQueue.main.async {
            self.albumBackupListContainerView.updateDataSourceForSystemAlbum()
        }
    }
    
    func updateTotalSizeOfBackingUpMediaItems(to totalSize: Int64) {
        print("[updateTotalSizeOfBackingUpMediaItems]-- Asynchronously calculated total size: \(totalSize) bytes.")
        // Update UI or other components with the accurate size and time information
        self.statusView.updateTotalSize(totalSize)
        self.backListVC?.statusView?.updateTotalSize(totalSize)
//        self.pendingProgressManager?.updateTotalSize(totalSize)
    }
    
    func updateBackingUpProgressWith(completedPhotos: Int, totalItems: Int, progress: Double, speed: Double, remainingTime: String){
        self.statusView.configure(with: .backingUp(completed: completedPhotos, total: totalItems,progress:progress, speed: speed, remainingTime: remainingTime))
        self.backListVC?.updateBackupStatus(.backingUp(completed: completedPhotos, total: totalItems,progress:progress, speed: speed, remainingTime: remainingTime))
    }
    
    func didChangePage(to page: PageType) {
        switch page {
        case .selectDrive:
            titleView.leftBarType = .l_back // Do not show back button
            titleView.title = "app_album_photo_backup_title".lx_localized()
        case .selectAlbums, .selectBackupRule:
            titleView.leftBarType = .l_back_title // Show back button
            titleView.title = "app_album_photo_backup_title".lx_localized()
        }
        
        // Update backClosure to handle back action for each page
        titleView.backClosure = { [weak self] in
            guard let self = self else { return }
            switch page {
            case .selectDrive:
                // Do nothing, no back action
                break
            case .selectAlbums:
                self.initialSetupView?.scrollToPage(.selectDrive)
                // 此时有可能被selectAlbum 页面黑灰不能点，要重置一下
                self.initialSetupView?.nextButton.isEnabled = true
            case .selectBackupRule:
                self.initialSetupView?.scrollToPage(.selectAlbums)
            }
        }
    }
    
    // MARK: - Blocks && Notifications
    /// 进入待备份列表后，备份完成后的回调
    func cleanupAfterBackupCompletion() {
        albumBackupListContainerView.mediaListView?.refreshListViewAfterBackupStatusChanged()
        albumBackupListContainerView.ssdMediaListView?.refreshListViewAfterBackupStatusChanged()
        
        // 先dismiss LXToBackupListVC
        if let backListVC = backListVC {
            backListVC.dismiss(animated: false, completion: {
                // 清理backListVC，并释放相关资源
                self.backListVC = nil
            })
        }
    }
    
    // MARK: - PHPhotoLibraryChangeObserver
    func photoLibraryDidChange(_ changeInstance: PHChange) {
        let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
        if [.backuping, .checking].contains(currentStatus) {
            logDebug("[photoLibraryDidChange]--当前状态为 \(currentStatus)，跳过处理 photoLibraryDidChange")
            return
        }
              
        // 重新扫描数据
        scanExternalSSD()
    }
        
    // MARK: --
    func didTapBackupIcon(from controller: LXToBackupListVC) {
        startBackupDirectly()
    }
    
}

extension LXAlbumBackupVC{
    
    /// 检查是否设置过备份规则
    /// 如果已经设置过则根据之前本地方存储的相册和外接盘地址进行初始化
    private func checkInitialSetup() {
        guard let bookmarkData = LXAlbumBackupSetManager.shared.getAlbumBackupDriveBookmarkData() else {
            return
        }
        
        // 读取之前本地存储的备份相册及外接盘地址
        let albums = LXAlbumBackupSetManager.shared.getUserSelectedAlbumBackupAlbums()
        // 检查外接盘是否可用
        var isStale = true
        var isSSDAccessable = false
        var url = URL(string: "-")
        var desUrl = URL(string: "-")
                
        if (LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false) {
            do {
                url = try URL(resolvingBookmarkData: bookmarkData, options: [.withoutImplicitStartAccessing], relativeTo: nil, bookmarkDataIsStale: &isStale)

                guard let resolvedUrl = url else {
                    logError("[LXDatabaseManager]--❌ Failed to resolve the URL from bookmark data")
                    return
                }

                logInfo("[LXAblumBackupVC]--resolvedUrl: \(resolvedUrl.path)")
                

                // ✅ 开启权限访问
                guard resolvedUrl.startAccessingSecurityScopedResource() else {
                    logError("[LXAblumBackupVC]--❌ Failed to start accessing security scoped resource for: \(resolvedUrl.path)")
                    return
                }

                // ✅ 设置数据库（已具访问权限）
                try LXDatabaseManager.shared.setupDatabase(usbURL: resolvedUrl)

                // ✅ 注册或更新手机到磁盘记录上
                try LXPhoneInfoDAO.shared.registerOrUpdateCurrentPhoneInDisk()
                
                
                // ✅ 创建或获取备份文件夹（确保路径合法）
                desUrl = LXPhotoBackupManager.shared?.createOrRetrieveBackupFolderInSSD(usbURL: resolvedUrl)
                
                if let desUrl = desUrl {
                    logInfo("[LXAblumBackupVC]--✅-desUrl: \(desUrl.path)")
                } else {
                    logError("[LXAblumBackupVC]--❌ desUrl is nil after createOrRetrieveBackupFolderInSSD")
                }

                isSSDAccessable = true

            } catch {
                logError("[LXAblumBackupVC]--❌ Failed to resolve bookmark data or setup database: \(error.localizedDescription)")
            }
        }
        
        self.desUrl = desUrl
        self.albums = albums ?? []
        self.isStale = isStale
        self.isBackupSSDAccessible = isSSDAccessable
        self.albumBackupListContainerView.desUrl = desUrl ?? URL(string: "-")!
        self.albumBackupListContainerView.loadAllData()
    }
    
    @objc private func handleSingleAssetBackupStarted(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let identifier = userInfo["identifier"] as? String else { return } // Added identifier
        DispatchQueue.main.async {
            self.statusView.setBackingUpIcon(localIdentifier: identifier)
        }
    }
    
    // 备份完成的处理方法
    @objc private func handleBackupCompletion(_ notification: Notification) {
        if LXPhotoBackupManager.shared?.isCancelled ?? false {
            // 处理完最后一部分的问题，不再弹框
            return
        }
        
        if let userInfo = notification.userInfo,
           let failedItems = userInfo["failed"] as? Int,
           let totalItems = userInfo["total"] as? Int {
            if failedItems > 0 {
                statusView.configure(with: .completedWithError(failed: failedItems, total: totalItems))
                
                let icon = UIImage(named: "connection_error") // 使用自定义的图片
                       
                let description: String
                
                if totalItems > 1 {
                    description = String(
                        format: "app_album_part_fail_tip_1".lx_localized(),
                        totalItems - failedItems, failedItems
                    )
                } else {
                    description = "app_album_icloud_must_downloaded".lx_localized()
                }
                
                LXCustomAlertView.showCustomAlert(
                    icon: icon!,
                    title: "app_album_partial_complete".lx_localized(),
                    description: description,
                    buttonText: "ok".lx_localized()
                )
                
                // 备份有失败的情况，在自动备份的情况不能再触发备份
                if !LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup()
                {
                    print("[handleBackupCompletion]  isSupportAlbumAutoBackup=false的情况下再交启动扫盘")
                    scanExternalSSD()
                    // 备份完成后，主动刷新一下还原记录
                    LXPhotosAccess.shared?.refreshRestoredIdentifierMap {
                        logInfo("[refreshRestoredIdentifierMap]-备份有失败 reload in handleBackupCompletion")
                        // self.collectionView.reloadData()
                    }
                }
            }else {
                // 备份完成，弹框提示
                let icon = UIImage(named: "backup_alert_success") // 使用自定义的图片
                LXCustomAlertView.showCustomAlert(
                    icon: icon!,
                    title: "app_album_backup_completed_dialog_title".lx_localized(),
                    description: String(format:  "app_album_items_num_backed_up".lx_localized(), totalItems - failedItems),
                    buttonText: "ok".lx_localized()
                )
                
                // 完全成功后，可以检查一下当前是否有新的文件
                scanExternalSSD()
                // 备份完成后，主动刷新一下还原记录
                LXPhotosAccess.shared?.refreshRestoredIdentifierMap {
                    logInfo("[refreshRestoredIdentifierMap]-备份成功 reload in handleBackupCompletion")
                    // self.collectionView.reloadData()
                }
            }
        }
    }

      // 备份失败的处理方法
    @objc private func handleBackupFailure(_ notification: Notification) {
        DispatchQueue.main.async { [self] in
            if LXPhotoBackupManager.shared?.isCancelled ?? false {
                // 处理完最后一部分的问题，不再弹框
                return
            }
            
            logError("[LXAlbumBackupVC-Check] handleBackupFailure-- self address: \(Unmanaged.passUnretained(self).toOpaque())")
            
            if let userInfo = notification.userInfo, let error = userInfo["error"] as? Error {
                self.statusView.configure(with: .failed(error: error))
            } else {
                self.statusView.configure(with: .failed(error: nil))
            }
            
            if let userInfo = notification.userInfo,
               let failedItems = userInfo["failed"] as? Int,
               let totalItems = userInfo["total"] as? Int,
               let completedCount = userInfo["completedCount"] as? Int { // ✅ 优先使用 userInfo 的 completedCount
                // TODO:Comic 弹出错误
                // 备份失败，弹框提示
                let icon = UIImage(named: "connection_error") // 使用自定义的图片
                
                let description: String
                
                if totalItems > 1 {
                    description = String(
                        format: "app_album_part_fail_tip".lx_localized(),
                        completedCount, failedItems
                    )
                } else {
                    description = "app_album_icloud_must_downloaded".lx_localized()
                }
                
                LXCustomAlertView.showCustomAlert(
                    icon: icon!,
                    title: "app_album_partial_complete".lx_localized(),
                    description: description,
                    buttonText: "ok".lx_localized()
                )
                
                // 检查一下当前是否有新的文件 这里如果失败，不能再触发，否会死循循环，只有在非自动备份下去扫描，这里只弹框提示一下
                if !LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup()
                {
                    logInfo("[LXAlbumBackupVC-Check] handleBackupFailure isSupportAlbumAutoBackup=false的情况下再交启动扫盘")
                    scanExternalSSD()
                }
            }
        }
    }
        
    @objc private func handleEnterForegroundNotification() {
        logInfo("[handleEnterForegroundNotification] -- ReChecking.")
        
        // ⚠️ 如果曾经损坏，这里尝试重建
        LXDatabaseManager.shared.resetupDatabaseIfNeeded()
        
        checkExternalDriveDetectionStatus()
    }
    
    @objc private func handleEnterBackgroundNotification() {
        logInfo("[handleEnterBackgroundNotification].")
    }
    
    @objc private func handleScreenshotNotification() {
        logInfo("[handleScreenshotNotification] -- ReChecking.")
    }
    
    @objc private func handleChangebackupDrive() {
        print("[handleChangebackupDrive]")
        self.showLXAlbumBackupSetupView(pageSource: .initialSetup, isChangeDrive: true)
    }
    
    @objc private func handleStreamErrorNotification(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let errorCode = userInfo["errorCode"] as? Int,
              let errorDescription = userInfo["errorDescription"] as? String,
              let sSDWriteOutOfSpaceErrorDescription = userInfo["sSDWriteOutOfSpaceErrorDescription"] as? NSMutableAttributedString else {
            return
        }
        
        // TODO 准备弹出错误弹框，待调整文案
        DispatchQueue.main.async {
            // 如果已经显示过错误提示，直接返回，避免重复弹框
            if self.hasShowErrorAlert {
                return
            }

            // 设置 hasShowErrorAlert 标志位为 true，表示已经显示过错误提示
            self.hasShowErrorAlert = true
            
            // 强制更新一下statuView的状态
            self.statusView.configure(with: .failed(error: nil))
            // 再判断一下当前磁盘的连接情况
            if !(LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false) {
                self.statusView.configure(with: .noDetectedDrives)
                self.backListVC?.statusView?.configure(with: .noDetectedDrives)
            }
            else{
                // 检查一下当前是否有新的文件 这里如果失败，不能再触发，否会死循循环，只有在非自动备份下去扫描，这里只弹框提示一下
                if !LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup()
                {
                    logInfo("[LXAlbumBackupVC-Check] handleBackupFailure isSupportAlbumAutoBackup=false的情况下再交启动扫盘")
                    self.scanExternalSSD()
                }
            }
            logError("[Photobackup--handleErrorDuringTransfer] Error Code: \(errorCode), Description: \(errorDescription)")

            var topImageName: String = ""
            var title: String = "app_album_connection_error_title".lx_localized()
            var description: String = "app_album_connection_error_dialog_tip".lx_localized()
            var attributedDescription: NSMutableAttributedString =  NSMutableAttributedString()
            var allowBtnTitle: String = "ok".lx_localized()
            var cancleBtnTitle: String = ""
            var allowCallBack: LXAlertAllowCallBack = { [weak self] in
                // 确保 self 不为 nil
                guard let self = self else { return }
                
                // 打印日志
                print("Allow button clicked. Resetting the photo backup manager...")
                
                // 调用重置方法
                LXPhotoBackupManager.shared?.reset()
                
                // 重置
                self.hasShowErrorAlert = false
            }
            
            var cancleCallBack: LXAlertCancleCallBack = {}
            
            // 根据错误码设置 title 和 description
            switch errorCode {
            case NSFileNoSuchFileError, NSFileReadNoSuchFileError,5,6:
                // 连接错误
                topImageName = "connection_error"
                title = "app_album_connection_error_title".lx_localized()
                description = "app_album_connection_error_dialog_tip".lx_localized()
                allowBtnTitle = "ok".lx_localized()
                cancleBtnTitle = ""
                allowCallBack = allowCallBack
                cancleCallBack = {}
                
            case NSFileWriteOutOfSpaceError:
                // 磁盘空间不足
                topImageName = "common_error"
                title = "app_album_insufficient_drive_space_dialog_tip".lx_localized()
                description = ""
                allowBtnTitle = "ok".lx_localized()
                cancleBtnTitle = ""
                allowCallBack = allowCallBack
                cancleCallBack = {}
            
            case NSBundleOnDemandResourceOutOfSpaceError, 28:
                // 手机磁盘空间不足
                topImageName = "common_error"
                title = "app_album_insufficient_phone_space_dialog_tip".lx_localized()
                description = ""
                attributedDescription = sSDWriteOutOfSpaceErrorDescription
                allowBtnTitle = "ok".lx_localized()
                cancleBtnTitle = ""
                allowCallBack = allowCallBack
                cancleCallBack = {}
            
            case NSFileWriteUnknownError, NSFileWriteNoPermissionError, NSFileWriteInvalidFileNameError, NSFileWriteVolumeReadOnlyError:
                // 写入失败
                
                let one = NSAttributedString(string: "1. ", attributes: [.foregroundColor: getLexarColor(type: .color_text0)])
                let readOnlyErrorStr = "app_album_read_only_dialog_tip".lx_localized().boldSubstring(substring: "app_album_read_only_dialog_tip_highlight".lx_localized(), normalFontSize: 20, boldFontSize: 20, color: getLexarColor(type: .color_text0))
                let lineBreak = NSAttributedString(string: "\n\n", attributes: [.foregroundColor: getLexarColor(type: .color_text0)])
                let two = NSAttributedString(string: "2. ", attributes: [.foregroundColor: getLexarColor(type: .color_text0)])
                let useErrorStr = "app_album_file_in_use_dialog_tip".lx_localized().boldSubstring(substring: "app_album_file_in_use_dialog_tip_highlight".lx_localized(), normalFontSize: 20, boldFontSize: 20, color: getLexarColor(type: .color_text0))
                attributedDescription.append(one)
                attributedDescription.append(readOnlyErrorStr)
                attributedDescription.append(lineBreak)
                attributedDescription.append(two)
                attributedDescription.append(useErrorStr)
                
                
                topImageName = "common_error" // 写入失败 error_write // TODO
                title = "app_album_write_error_title".lx_localized()
                description = ""
                allowBtnTitle = "ok".lx_localized()
                cancleBtnTitle = ""
                allowCallBack = allowCallBack
                cancleCallBack = {}
                
            default:
                // 默认者是写入失败
                
                let one = NSAttributedString(string: "1. ", attributes: [.foregroundColor: getLexarColor(type: .color_text0)])
                let readOnlyErrorStr = "app_album_read_only_dialog_tip".lx_localized().boldSubstring(substring: "app_album_read_only_dialog_tip_highlight".lx_localized(), normalFontSize: 15, boldFontSize: 15, color: getLexarColor(type: .color_text0))
                let lineBreak = NSAttributedString(string: "\n\n", attributes: [.foregroundColor: getLexarColor(type: .color_text0)])
                let two = NSAttributedString(string: "2. ", attributes: [.foregroundColor: getLexarColor(type: .color_text0)])
                let useErrorStr = "app_album_file_in_use_dialog_tip".lx_localized().boldSubstring(substring: "app_album_file_in_use_dialog_tip_highlight".lx_localized(), normalFontSize: 15, boldFontSize: 15, color: getLexarColor(type: .color_text0))
                
                attributedDescription.append(one)
                attributedDescription.append(readOnlyErrorStr)
                attributedDescription.append(lineBreak)
                attributedDescription.append(two)
                attributedDescription.append(useErrorStr)
                
                topImageName = "common_error" // 写入失败 error_write // TODO
                title = "app_album_write_error_title".lx_localized()
                description = ""
                allowBtnTitle = "ok".lx_localized()
                cancleBtnTitle = ""
                allowCallBack = allowCallBack
                cancleCallBack = {}
            }
            // 显示自定义弹框
            LXAlertView.showLXAlertView(topImageName: topImageName,
                                        title: title,
                                        description: description,
                                        attributedDescription: attributedDescription,
                                        allowBtnTitle: allowBtnTitle,
                                        cancleBtnTitle: cancleBtnTitle,
                                        allowCallback: allowCallBack,
                                        cancleCallBack: cancleCallBack)
            LXLocalNotificationService.shared.pushLocalNotificationsWhenBackupFinish(backupSuccess: false, msg: "app_album_backup_fail_tip".lx_localized())
        }
    }
    
    // 处理状态变化
    @objc private func handleCurrentBackupStatusChanged(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let newStatus = userInfo["newStatus"] as? BackupStatus else {
            print("[handleCurrentBackupStatusChanged] No valid status found in notification.")
            return
        }
        print("[handleCurrentBackupStatusChanged] New backup status received: \(newStatus)")
        
        // 根据不同状态处理逻辑
        switch newStatus {
        case .checking:
            print("[handleCurrentBackupStatusChanged] UpdateUI due to .checking status")
//            self.statusView.configure(with: .checking)
//        case .checkDone:
//            print("[handleCurrentBackupStatusChanged] UpdateUI due to .checking status")
//            self.statusView.configure(with: .completed)
        default:
            print("[handleCurrentBackupStatusChanged] Status is now idle. Perform cleanup.")
        }
    }
    
    // 连接上重新设置一下页面
    private func refreshPageWithConnected() {
        // 重新检查磁盘，刷新一下页面
        checkInitialSetup()
        if LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false {
            self.albumBackupListContainerView.refreshDiskData()
            self.statusView.configure(with: .checking)
            LXPhotoBackupManager.shared?.isCancelled = false
            scanExternalSSD()
            // 备份完成后，主动刷新一下还原记录
            LXPhotosAccess.shared?.refreshRestoredIdentifierMap {
                logInfo("[refreshRestoredIdentifierMap]-重新检查磁盘 reload in refreshPageWithConnected")
                // self.collectionView.reloadData()
            }
        }
    }
    
    @objc private func handleDeleteSSDMediaItemsAndSystemAlbumRefresh (_ notification: Notification) {
        if !(LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false){
            return
        }
        self.statusView.configure(with: .checking)
        
        // 备份有失败的情况，在自动备份的情况不能再触发备份
        if !LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup()
        {
            logInfo("[handleDeleteSSDMediaItemsAndSystemAlbumRefresh]  isSupportAlbumAutoBackup=false的情况下再交启动扫盘")
            scanExternalSSD()
        }
    }
    
    
    @objc private func handleDidReconnectedDrive() {
        logInfo("[handleDidReconnectedDrive]")
        
        // ✅ 重建数据库
        LXDatabaseManager.shared.resetupDatabaseIfNeeded()
        
        // 重新连接上外接盘后需要先删除磁盘中文件被删除对应的数据库的记录
        LXPhotoBackupManager.shared?.scanDatabaseAndReset { [weak self] needRefreshData in
            guard let self = self else { return }
            self.refreshPageWithConnected()
        }
    }
    
    @objc private func handleAutoBackupNotEnabled(_ notification: Notification) {
        if let userInfo = notification.userInfo,
           let status = userInfo["status"] as? String,
           let totalItems = userInfo["totalItems"] as? Int,
           let message = userInfo["message"] as? String {
            print("[handleAutoBackupNotEnabled]--Auto backup status: \(status), Total items: \(totalItems), Message: \(message)")
            self.statusView.configure(with: .pending(remainBackup: totalItems))
            
            // 重置并创建新的 progressManager
//            resetPendingProgressManager(totalAssets: totalItems)
        }
    }
    
//    private func resetPendingProgressManager(totalAssets: Int) {
//        if pendingProgressManager != nil {
//            print("[resetPendingProgressManager] Clearing old pendingProgressManager.")
//            pendingProgressManager = nil
//        }
//        
//        // 创建新的 progressManager
//        pendingProgressManager = BackupProgressManager(totalAssets: totalAssets)
//        print("[resetPendingProgressManager] Created new pendingProgressManager with totalAssets: \(totalAssets).")
//    }
    
    // 检查当前备份drive是否连接
    private func checkExternalDriveDetectionStatus() {
        if !(LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false) {
            self.isSSDConnected = false
            // 关闭数据库
            LXDatabaseManager.shared.closeIfOpen()
            
            LXPhotoBackupManager.shared?.isExternalDriveConnected = false
            // 没有连接弹出错误view
            self.statusView.configure(with: .noDetectedDrives)
            self.backListVC?.statusView?.configure(with: .noDetectedDrives)
            // 还要做清理工作 TODO:Comic
//            self.clearManagerResources()
            
//            // 确保数据库已建立（内部已做 isOpen 判断，不会重复创建）
//            LXDatabaseManager.shared.resetupDatabaseIfNeeded()
            
            logInfo("[checkExternalDriveDetectionStatus]--isSSDConnected = NO")
        }
        else
        {
            LXPhotoBackupManager.shared?.isExternalDriveConnected = true
            self.isSSDConnected = true
            
            logInfo("[checkExternalDriveDetectionStatus]--isSSDConnected = YES")
        }
    }
    
    private func checkAndHandlePhotoLibraryAccess() {
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            if !(status == .authorized) {
                // 非允许完全访问
                self.statusView.configure(with: .phoneAlbumPermissionDenied)
            }
        }
    }
}

// MARK: -- Restore
extension LXAlbumBackupVC{
    // 还原主入口
    private func startBatchRestore(mediaItems: [MediaItem]) {
        guard !mediaItems.isEmpty else { return }
        
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            
            if status != .authorized {
                DispatchQueue.main.async {
                    LXAlertView.showLXAlertView(
                        topImageName: nil,
                        title: nil,
                        description: "app_album_no_permission_desc".lx_localized(),
                        attributedDescription: nil,
                        allowBtnTitle: "ok".lx_localized(),
                        cancleBtnTitle: "",
                        allowCallback: nil,
                        cancleCallBack: nil
                    )
                }
                return
            }
            
            DispatchQueue.main.async {
                self.statusView.configure(
                    with: .restoring(
                        completed: 0,
                        total: mediaItems.count,
                        progress: 0,
                        speed: 0,
                        remainingTime: "calculating".lx_localized()
                    )
                )
            }
            
            LXPhotosAccess.shared?.batchRestoreMediaItemsToAlbum(
                mediaItems: mediaItems,
                skipAlreadyRestored: true,
                progressHandler: { [weak self] identifier, progress, completedCount, remainingCount, estimatedRemainingTime in
                    guard let self = self else { return }
                    
                    let totalItems = completedCount + remainingCount
                    
                    DispatchQueue.main.async {
                        self.statusView.configure(
                            with: .restoring(
                                completed: completedCount,
                                total: totalItems,
                                progress: progress,
                                speed: 0,
                                remainingTime: "calculating".lx_localized()
                            )
                        )
                    }
                    
                    logDebug("[startBatchRestore] restoring asset \(identifier) - progress:\(progress) completed:\(completedCount) remaining:\(remainingCount)")
                },
                completion: { [weak self] result in
                    guard let self = self else { return }
                    
                    DispatchQueue.main.async {
                        // 自己恢复到相册，短时间内忽略相册通知变化，避免触发自动备份
                        LXPhotoBackupManager.shared?.ignorePhotoLibraryChanges = true
                        NotificationCenter.default.post(name: .LXPhoneMediaUpdated, object: nil)
                        
                        logInfo("[startBatchRestore] restore finished | original:\(result.originalCount) total:\(result.totalCount) success:\(result.successCount) failed:\(result.failedCount) skipped:\(result.skippedCount)")
                        
                        if result.totalCount == 0 && result.skippedCount > 0 {
                            logInfo("[startBatchRestore] all selected items were skipped because they were already restored.")
                            self.statusView.configure(with: .completed)
                        } else if result.isAllSuccess {
                            logInfo("[startBatchRestore] batch restore finished successfully")
                            self.statusView.configure(with: .completed)
                        } else if result.isPartialSuccess {
                            logError("[startBatchRestore] batch restore finished partially | total:\(result.totalCount) success:\(result.successCount) failed:\(result.failedCount) skipped:\(result.skippedCount)")
                            self.statusView.configure(with: .completedWithError(
                                failed: result.failedCount,
                                total: result.totalCount))
                        } else {
                            logError("[startBatchRestore] batch restore finished with errors | total:\(result.totalCount) success:\(result.successCount) failed:\(result.failedCount) skipped:\(result.skippedCount)")
                            self.statusView.configure(with: .failed(error: nil))
                        }
                    }
                }
            )
        }
    }
}
