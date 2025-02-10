//
//  LXAlbumBackupVC.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/22.
//

import UIKit
import Photos

enum PhotosListType: Int {
//    case unknow  TODO:Comic 补充这里的逻辑
    case drive
    case phone
}

protocol LXAlbumBackupVCDelegate: AnyObject {
    func didRequestCleanupPhotosBackup()
}

class LXAlbumBackupVC: LexarViewController, LXAlbumBackupSetupViewDelegate, PHPhotoLibraryChangeObserver, LXToBackupListVCDelegate{
    
    // MARK: - Properties
    private var initialSetupView: LXAlbumBackupSetupView?
    private let connectView = UIView()
    private let statusContainerView = UIView()
    private let statusView = LXAlbumBackupStatusView(frame: .zero, source: .photosBackup)// Updated status view
    private let backupPhotoListView = LXAlbumBackupContainerView()
    private var backListVC: LXToBackupListVC?
    private var previousBackupStatus: PhotosBackupViewStatus = .idle
    private let fileManager = FileManager.default
    weak var delegate: LXAlbumBackupVCDelegate?
    var isStale: Bool = false // Whether the stored URL has expired
    var isBackupSSDAccessible: Bool = false // Whether the backup SSD is accessible
    private var isFirstAppearance = true // Track whether this is the first appearance of the view controller
    // 定时监测SSD 连接状态
    private var ssdConnectionTimer: Timer?
    // 记录上次的连接状态 默认先设置为true
    private var isSSDConnected: Bool = true
    var desUrl: URL!
    var albums: [Album] = []
    
    // 没开自动备份的进度管理器，需要等接收size计算的更新
//    var pendingProgressManager : BackupProgressManager?
    private var pendingTasks: [MediaItem] = [] // 存储待备份的任务
    private var globalInsertedAssets: Set<String> = [] // 存储已处理的 insertedAssets 的 localIdentifier
    
    private var hasShowErrorAlert = false
    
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
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Log page visit for tracking
        AppStateManager.shared.visitPage(.photoAlbumBackup)
        // 进入相册备份前台保持长亮
        UIApplication.shared.isIdleTimerDisabled = true
        // Check if the backup setup is finished
        if !LXAlbumBackupSetManager.shared.isAlbumBackupSetupFinished() {
            // Initialize and add the setup view
            self.showLXAlbumBackupSetupView(pageSource: .initialSetup)
        } else {
            // 已经设置过的才需要检查drive的detection
            checkExternalDriveDetectionStatus()
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // 退出相册备份详情页，关闭长亮
        UIApplication.shared.isIdleTimerDisabled = false
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // 单次启动中首次展示备份页面时扫描外接盘
        if isFirstAppearance {
            isFirstAppearance = false
            scanExternalSSD()
        }
    }
    
    override func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
        super.dismiss(animated: flag, completion: completion)
    }
    
    deinit {
//        clearPhotobackupResources()
        print(message: "[LXAlbumBackupVC]--deinit")
       
        statusView.cleanResource()
        statusView.removeFromSuperview()
        
        stopSSDConnectionMonitoring()
        
        // Unregister for photo library changes
        PHPhotoLibrary.shared().unregisterChangeObserver(self)
        
        // Remove observers to avoid memory leaks
        NotificationCenter.default.removeObserver(self)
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
            let currentStatus = LXPhotoBackupManager.shared.currentBackupStatus
            // 打印当前备份状态
            print("[dismissClosure] Current Backup Status: \(currentStatus)")
            
            if [.backuping, .checking, .scanning].contains(currentStatus) {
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
                self.backListVC?.desUrl = self.desUrl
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
        
        statusView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        statusView.configure(with: .checking)
    }
    
    /// 创建 statusView 下方的 view
    private func setupBottomView() {
        backupPhotoListView.presentControllerClosure = { [weak self] viewController in
            guard let self = self else { return }
            self.present(viewController, animated: true) {
                UIView.animate(withDuration: 0.1) {
                    viewController.view.alpha = 1.0
                }
            }
        }
        backupPhotoListView.onTabSwitched = { [weak self] isBackupDriveSelected in
            guard let self = self else { return }
            if isBackupDriveSelected {
                self.restoreBackupDriveStatus()
            } else {
                self.checkAndHandlePhotoLibraryAccess()
            }
        }
        connectView.addSubview(backupPhotoListView)
        backupPhotoListView.snp.makeConstraints { make in
            make.top.equalTo(statusContainerView.snp.bottom).offset(16)
            make.left.right.bottom.equalToSuperview()
        }
    }
    
    // 退出备份时展示确认弹窗
    func showExitConfirmationAlert() {
        if let topController = getTopMostViewController(), topController is UIAlertController {
            topController.dismiss(animated: false, completion: nil)
        }
        let alertController = UIAlertController(
            title: "Alert",
            message: "app_filemanager_exit_while_backup_tip".lx_localized(),
            preferredStyle: .alert
        )
        let noAction = UIAlertAction(title: "No", style: .default, handler: nil)
        let yesAction = UIAlertAction(title: "Yes", style: .default) { _ in
            self.clearPhotobackupResources()
            self.delegate?.didRequestCleanupPhotosBackup()
           
            // 用户强制退出，提交最后一批PendingRecords
            LXFileDAO.shared.flushNow {
                print("[checkExternalSSDDetectedStatus] 用户强制退出，提交最后一批PendingRecords")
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
        LXPhotoBackupManager.shared.isInitialSetupInProgress = true
//        LXPhotoBackupManager.shared.isCancelled = false
//        LXPhotoBackupManager.shared.reset()
        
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
            titleView.rightBarType = isChangeDrive ? .r_close : .r_exit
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
            titleView.closeClosure = { [self] in
                initialSetupView?.removeFromSuperview()
                initialSetupView = nil
                titleView.rightBarType = .r_exit_setting
            }
        }
    }
    
    // MARK: - Private Methods
    
    /// 添加 Notifications
    private func addNotifications () {
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupCompletion(_:)), name: .backupCompleted, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupFailure(_:)), name: .backupFailed, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleEnterForegroundNotification), name: UIApplication.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleScreenshotNotification), name: UIApplication.userDidTakeScreenshotNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleChangebackupDrive), name: .changebackupDrive, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleDidReconnectedDrive), name: .didReconnectedDrive, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleAutoBackupNotEnabled(_:)), name: .autoBackupNotEnabled, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleSingleAssetBackupStarted(_:)), name: .singleAssetBackupStarted, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleStreamErrorNotification(_:)), name: .handleBackingupWriteOrReadStreamError, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleCurrentBackupStatusChanged(_:)), name: .currentBackupStatusChanged, object: nil)
    }
    
    /// 清除备份资源
    /// 清除备份资源
    @objc private func clearPhotobackupResources() {
        // 清理 UI 相关的资源
        clearUIResources()
        
        // 清理管理器相关的资源
        clearManagerResources()
    }

    /// 清理 UI 相关的资源
    private func clearUIResources() {
        backupPhotoListView.removeFromSuperview()
        backListVC?.delegate = nil
        backListVC = nil
    }

    /// 清理管理器相关的资源
    private func clearManagerResources() {
        // 如果需要清除全局插入的 assets，可以取消注释
        // globalInsertedAssets.removeAll()
        
        LXExternalSSDMediaAccess.shared.clearSSDMediaAccess()
        LXPhotosAccess.shared.cancel()
        LXPhotoBackupManager.shared.cancel()
    }
    

    private func connectStatusChange(isStale: Bool) {
        
    }
    
    /// 定时器，监测SSD drive的连接状态
    private func startSSDConnectionMonitoring() {
        ssdConnectionTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            // 只在首次设置未进行时才进行检查
            if !LXPhotoBackupManager.shared.isInitialSetupInProgress {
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
            let currentStatus = LXPhotoBackupManager.shared.isBackupedSSDAccessible()
            
            DispatchQueue.main.async {
                let preStatus = self.isSSDConnected
                if currentStatus != self.isSSDConnected {
                    if currentStatus, !preStatus {
                        self.refreshPageWithConnected()
                    }
                    
                    self.isSSDConnected = currentStatus
                    self.checkExternalDriveDetectionStatus()
                    self.backupPhotoListView.checkDriveConnectingStatus()
                }
            }
        }
    }
    
    // 初始化系统相册数据，筛选出待备份数据
    @objc private func initializeSystemAlbum() {
        let selectedAlbums: [Album] = LXAlbumBackupSetManager.shared.getUserSelectedAlbumBackupAlbums() ?? [] // 获取选择的相册
        
        guard !selectedAlbums.isEmpty else {
            print("[initializeSystemAlbum] No selected albums or no available albums.")
            // 这里可以加上完成回调或状态更新，比如：
            // self.currentBackupStatus = .checkDone
            // completion([], 0, 0, BackupProgressManager(totalAssets: 0))
            return
        }
        
        print(message: "[initializeSystemAlbum]--begin initializeAllSystemAlbumMediaItems")
        // 查询并初始化系统相册
        LXPhotosAccess.shared.initializeAllSystemAlbumMediaItems(selectedAlbums: selectedAlbums) { unbackedAssets in
            // 处理 unbackedItems，这是未备份的媒体项数组
            print(message: "[initializeSystemAlbum]--unbackedItems:\(unbackedAssets.count)")
            
            // 刷新系统相册列表
            DispatchQueue.main.async {
                self.backupPhotoListView.updateDataSourceForSystemAlbum()
            }
            
            // 判断磁盘能不能访问，不能只需更新系统相册的数据，不再触发备份
            if  !LXPhotoBackupManager.shared.isBackupedSSDAccessible() {
                self.statusView.configure(with: .noDetectedDrives)
                return
            }
            
            print(message: "[initializeSystemAlbum]--after:\(unbackedAssets.count)")
            // 检查有没有数据要备份
            if unbackedAssets.isEmpty {
                print("[initializeAllSystemAlbumMediaItems]-- No unbacked assets found.")
                
                DispatchQueue.main.async {
                    self.statusView.configure(with: .pending(remainBackup: 0))
                }
                return
            }
            
            
            // Call checkAndPrepareForBackup, passing necessary arguments
            LXPhotoBackupManager.shared.checkAndPrepareForBackup(
                ssdURL: self.desUrl,  // The SSD URL for backup
                unbackedItems: unbackedAssets,  // Unbacked media items
                completion: { updatedUnbackedItems, progressManager in
                    // Handle completion with the updated unbacked items and progress manager
                    print("[checkAndPrepareForBackup]--Updated unbackedItems count: \(updatedUnbackedItems.count)")
                    
                    if LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup() {
                        print("[checkAndScanForUnbackedAssets]-- Starting automatic backup")
                        DispatchQueue.main.async {
                            // Configure status view initially
                            self.statusView.configure(with: .backingUp(completed: 0, total: 0, progress: 0, speed: 0, remainingTime: ""))
                            self.backListVC?.updateBackupStatus(.backingUp(completed: 0, total: 0,progress: 0, speed: 0, remainingTime: ""))
                        }
                        
                        // Start backup
                        LXPhotoBackupManager.shared.backupPhotosToSSD_V2(
                            unbackedAssets,
                            diskPath: self.desUrl,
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
                                        print("[checkAndPrepareForBackup]-- Backup completed successfully!")
                                        self.statusView.configure(with: .completed)
                                    } else {
                                        print("[checkAndPrepareForBackup]-- Backup failed: \(error?.localizedDescription ?? "Unknown error")")
                                        // TODO:Comic 这里需要设置结束，不然会一直checking 或者 backing up
                                        self.statusView.configure(with: .failed(error: nil))
                                    }
                                }
                            },
                            sizeCompletion: { totalSize in
                                // Handle the total size of the unbacked items
                                print("[checkAndPrepareForBackup]--Total size of unbacked items: \(totalSize) bytes")
                                DispatchQueue.main.async {
                                    //                                    self.pendingProgressManager?.updateTotalSize(totalSize)
                                    self.statusView.updateTotalSize(totalSize)
                                    self.backListVC?.statusView?.updateTotalSize(totalSize)
                                }
                            }
                        )
                    } else {
                        print("[checkAndPrepareForBackup]-- Non-automatic backup mode")
                        DispatchQueue.main.async {
                            //                            self.resetPendingProgressManager(totalAssets: unbackedAssets.count)
                            self.statusView.configure(with: .pending(remainBackup: unbackedAssets.count))
                            self.backListVC?.updateBackupStatus(.pending(remainBackup: unbackedAssets.count))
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
    
    /// 扫描外接盘同时处理备份操作
    @objc private func scanExternalSSD() {
        // 初始化系统紫檀山并扫描未备份媒体资源
        initializeSystemAlbum()
    }
    
    // 没开自动备份，点击按钮时候的操作
    private func startBackupDirectly() {
        LXPhotoBackupManager.shared.getUnbackedAssets { [weak self] unbackedAssets in
            guard let self = self, !unbackedAssets.isEmpty else {
                print("[startBackupDirectly] No unbacked assets available for backup.")
                return
            }
            
            // 从已扫描的结果中获取 totalSize
            print("[startBackupDirectly] Starting backup with \(unbackedAssets.count).")
            
            // 启动备份
            LXPhotoBackupManager.shared.backupPhotosToSSD_V2(
                unbackedAssets,
                diskPath: self.desUrl,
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
    
    // MARK: - LXAlbumBackupSetupViewDelegate
    
    // Delegate method called when setup is completed
    func setupDidFinishSuccessfully() {
        titleView.backClosure = nil
        titleView.leftBarType = .l_back
        titleView.title = "app_album_photo_backup_title".lx_localized()
        titleView.rightBarType = .r_exit_setting
        
        initialSetupView?.removeFromSuperview()
        initialSetupView = nil
        
        if LXPhotoBackupManager.shared.isBackupedSSDAccessible() {
            // 移除弹出错误view
            backupPhotoListView.ssdMediaListView?.removeNoConnectionView()
        }
        
        // 首次设置完成
        LXPhotoBackupManager.shared.isInitialSetupInProgress = false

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
            self.backupPhotoListView.updateDataSourceForSystemAlbum()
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
                // 确保按钮在页面切换时始终可用
                let isDiskAccessible = LXPhotoBackupManager.shared.isBackupedSSDAccessible()
                
                if isDiskAccessible {
                    self.initialSetupView?.nextButton.isEnabled = true
                } else {
                    self.initialSetupView?.nextButton.isEnabled = false
                }
            case .selectBackupRule:
                self.initialSetupView?.scrollToPage(.selectAlbums)
            }
        }
    }
    
    // MARK: - Blocks && Notifications
    
    /// 备份完成后的回调
    func cleanupAfterBackupCompletion() {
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
        let currentStatus = LXPhotoBackupManager.shared.currentBackupStatus
        if [.backuping, .checking, .scanning].contains(currentStatus) {
            print("[photoLibraryDidChange]--当前状态为 \(currentStatus)，跳过处理 photoLibraryDidChange")
            return
        }
      
        // 重新扫描数据
        scanExternalSSD()
        
//        guard !LXPhotosAccess.shared.assetsFetchResults.isEmpty else { return }
//
//        var hasSignificantChanges = false
//        var insertedAssets: [PHAsset] = []
//        var removedAssets: [PHAsset] = []
//        var seenIdentifiers = Set<String>()
//
//        for (index, fetchResult) in LXPhotosAccess.shared.assetsFetchResults.enumerated() {
//            if let changes = changeInstance.changeDetails(for: fetchResult) {
//                LXPhotosAccess.shared.assetsFetchResults[index] = changes.fetchResultAfterChanges
//
//                if changes.hasIncrementalChanges {
//                    if let insertedIndexes = changes.insertedIndexes {
//                        let newAssets = insertedIndexes.map { fetchResult.object(at: $0) }
//                        let uniqueNewAssets = newAssets.filter {
//                            let identifier = $0.localIdentifier
//                            return !seenIdentifiers.contains(identifier) && !globalInsertedAssets.contains(identifier)
//                        }
//                        seenIdentifiers.formUnion(uniqueNewAssets.map { $0.localIdentifier })
//                        insertedAssets.append(contentsOf: uniqueNewAssets)
//                    }
//
//                    if let removedIndexes = changes.removedIndexes {
//                        let removedItems = removedIndexes.map { fetchResult.object(at: $0) }
//                        removedAssets.append(contentsOf: removedItems)
//                    }
//                } else {
//                    hasSignificantChanges = true
//                }
//            }
//        }
//
//        if hasSignificantChanges {
//            print("[photoLibraryDidChange]--变化过大，需重新加载")
//        } else {
//            if !insertedAssets.isEmpty {
//                let filteredInsertedAssets = insertedAssets.filter {
//                    !globalInsertedAssets.contains($0.localIdentifier)
//                }
//                LXPhotoBackupManager.shared.requestAssetData(filteredInsertedAssets) { availableAssets in
//                    if !availableAssets.isEmpty {
//                        self.handleInsertedAssets(availableAssets)
//                        self.globalInsertedAssets.formUnion(availableAssets.map { $0.localIdentifier })
//                    }
//                }
//            }
//
//            if !removedAssets.isEmpty {
//                handleRemovedAssets(removedAssets)
//            }
//        }
    }
    
    // 处理新增资源
    private func handleInsertedAssets(_ assets: [PHAsset]) {
        print("[photoLibraryDidChange]--新增资源：\(assets)")

        // 1. 退出全屏模式 刷新逻辑已经处理
        // 2. 转换为 MediaItem
        let mediaItems = assets.map { asset in
            MediaItem(
                asset: asset,
                imgUrl: URL(string: "-"),
                creationDate: asset.creationDate ?? Date(),
                mediaItemType: LXPhotosAccess.getAssetType(asset: asset)
            )
        }

        // 3. 通知 LXPhotosAccess 更新结存数据
//        LXPhotosAccess.shared.didSaveMediaItemsAndRefreshSystemAlbum(mediaItems: mediaItems) { results in
//            for (index, result) in results.enumerated() {
//                let mediaItem = mediaItems[index]
//                if result {
//                    print("Added new media item: \(mediaItem)")
//                    // 刷新 UI 或其他处理
//                    DispatchQueue.main.async {
//                        // 通知出去
//                        // Notify LXBackupPhotolistView with the updated media sections
//                        let notificationName = NSNotification.Name.backupPhotolistViewDidUpdate(for: .systemAlbum)
//                        NotificationCenter.default.post(name: notificationName, object: nil, userInfo: [
//                            "mediaSourceType": MediaSourceType.systemAlbum
//                        ])
//                    }
//                } else {
//                    print("Media item already exists: \(mediaItem)")
//                }
//            }
//        }
        
        // 这里试一下全量刷新
        backupPhotoListView.forcerRefreshPhoneData { [weak self] newItems in
            guard let self = self else { return }
            
//            let addedItems =  LXPhotoBackupManager.shared.getPendingBackupAssets()
            LXPhotoBackupManager.shared.addToPendingBackupAssets(newItems)
            // 加入待备份列表，找个时机触发备份任务
            if LXPhotoBackupManager.shared.isBackupedSSDAccessible() {
                self.addToBackupQueue(newItems)
            }
        }
    }

    // 处理移除资源
    private func handleRemovedAssets(_ assets: [PHAsset]) {
        print("[photoLibraryDidChange]--移除资源：\(assets)")

        // 1. 退出全屏模式 刷新逻辑已经处理
        // 2. 转换为 MediaItem
        let mediaItems = assets.map { asset in
            MediaItem(
                asset: asset,
                imgUrl: URL(string: "-"),
                creationDate: asset.creationDate ?? Date(),
                mediaItemType: LXPhotosAccess.getAssetType(asset: asset)
            )
        }

        // 3. 刷新相册列表
        LXPhotosAccess.shared.deletePhotos(mediaItems: mediaItems) { success, error in
            if success {
                print("[handleRemovedAssets]--资源删除成功，需要更新列表")
                // 更新列表逻辑
                // 刷新 UI 或其他处理
                DispatchQueue.main.async {
                    // 通知出去
                    // Notify LXAlbumBackupContainerView with the updated media sections
                    let notificationName = NSNotification.Name.backupPhotolistViewDidUpdate(for: .systemAlbum)
                    NotificationCenter.default.post(name: notificationName, object: nil)
                }
            } else {
                print("[handleRemovedAssets]--资源删除失败，无需更新")
            }
        }
    }
    
    
    // 添加任务
    private func addToBackupQueue(_ mediaItems: [MediaItem]) {
        if LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup() {
            // 支持自动备份，直接执行
            // 检查当前备份状态，如果处于以下三种状态则不处理
            let currentStatus = LXPhotoBackupManager.shared.currentBackupStatus
            if [.backuping, .checking, .scanning].contains(currentStatus) {
                print("[addToBackupQueue] Task added to pending. Pending count: \(pendingTasks.count)")
                pendingTasks.append(contentsOf: mediaItems)
            }
            else
            {
                // 如果没有任务执行，直接执行备份任务
                executeBackupTask(mediaItems)
            }
        } else {
            // 不支持自动备份 加到备份列表里
            LXPhotoBackupManager.shared.syncPendingBackupAssets { [weak self] updatedUnbackedAssets in
                guard let self = self else { return }
                print("Synchronized unbacked assets count: \(updatedUnbackedAssets.count)")
                // 在这里可以刷新UI或触发下一步操作
                DispatchQueue.main.async {
                    self.statusView.configure(with: .pending(remainBackup: updatedUnbackedAssets.count))
                    self.backListVC?.updateBackupStatus(.pending(remainBackup: updatedUnbackedAssets.count))
                }
            }
        }
    }
    
    // 执行备份任务
    private func executeBackupTask(_ tasks: [MediaItem]) {
        guard !tasks.isEmpty else {
            print("[executeBackupTask] No items to backup.")
            return
        }

        // 备份当前 pendingTasks 的所有任务，并立即清空
        let currentTasks = tasks
        pendingTasks.removeAll()
        
        print("[executeBackupTask] Starting backup. Tasks to process: \(currentTasks.count). Pending tasks cleared.")
        
        let progressManager = BackupProgressManager(totalAssets: currentTasks.count)
        // 计算大小 TODO
        
        LXPhotoBackupManager.shared.backupPhotosToSSD_V2(
            currentTasks,
            diskPath: self.desUrl,
//            inputProgressManager: progressManager,
            progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed, remainingTime in
                let totalItems = completedPhotos + remainingAssets
                print(message: "[executeBackupTask] Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(String(format: "%.2f", speed / 1_048_576)) MB/sec, Remaining Time: \(remainingTime)")
                
                DispatchQueue.main.async {
                    self.statusView.configure(with: .backingUp(completed: completedPhotos, total: totalItems, progress: progress, speed: speed, remainingTime: remainingTime))
                    self.backListVC?.updateBackupStatus(.backingUp(completed: completedPhotos, total: totalItems, progress: progress, speed: speed, remainingTime: remainingTime))
                }
            },
            completion: { success, error in
                DispatchQueue.main.async {
                    if success {
                        print("[executeBackupTask] Backup completed successfully!")
                        self.statusView.configure(with: .completed)
                    } else {
                        print("[executeBackupTask] Backup failed: \(error?.localizedDescription ?? "Unknown error")")
                        self.statusView.configure(with: .failed(error: nil))
                    }
                }
            }, 
            sizeCompletion: { totalSize in
                // Handle the total size of the unbacked items
                print("[checkAndPrepareForBackup]--Total size of unbacked items: \(totalSize) bytes")
                DispatchQueue.main.async {
//                    self.pendingProgressManager?.updateTotalSize(totalSize)
                    self.statusView.updateTotalSize(totalSize)
                    self.backListVC?.statusView?.updateTotalSize(totalSize)
                }
            }
        )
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
        
        if LXPhotoBackupManager.shared.isBackupedSSDAccessible() {
            do {
                url = try URL(resolvingBookmarkData: bookmarkData, options: [.withoutImplicitStartAccessing], relativeTo: nil, bookmarkDataIsStale: &isStale)
                if let resolvedUrl = url {
                    desUrl = LXPhotoBackupManager.shared.createOrRetrieveBackupFolderInSSD(usbURL: resolvedUrl)
                } else {
                    print("Failed to resolve the URL from bookmark data")
                    return
                }
                isSSDAccessable = true
            } catch {
                print("Failed to resolve bookmark data: \(error.localizedDescription)")
                return
            }
        }
        
        self.desUrl = desUrl
        self.albums = albums ?? []
        self.isStale = isStale
        self.isBackupSSDAccessible = isSSDAccessable
        self.backupPhotoListView.desUrl = desUrl ?? URL(string: "-")!
        self.backupPhotoListView.loadAllData()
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
        if LXPhotoBackupManager.shared.isCancelled {
            // 处理完最后一部分的问题，不再弹框
            return
        }
        
        if let userInfo = notification.userInfo,
           let failedItems = userInfo["failed"] as? Int,
           let totalItems = userInfo["total"] as? Int {
            if failedItems > 0 {
                statusView.configure(with: .completedWithError(failed: failedItems, total: totalItems))
            }else{
                statusView.configure(with: .completed)
            }
        
            // 备份完成，弹框提示
            let icon = UIImage(named: "backup_alert_success") // 使用自定义的图片
            LXCustomAlertView.showCustomAlert(
                icon: icon!,
                title: "app_album_backup_completed_dialog_title".lx_localized(),
                description: String(format:  "app_album_items_num_backed_up".lx_localized(), totalItems - failedItems),
                buttonText: "OK"
            )
            
            // 检查一下当前是否有新的文件
            scanExternalSSD()
        }
    }

      // 备份失败的处理方法
    @objc private func handleBackupFailure(_ notification: Notification) {
        DispatchQueue.main.async { [self] in
            if let userInfo = notification.userInfo, let error = userInfo["error"] as? Error {
                self.statusView.configure(with: .failed(error: error))
            } else {
                self.statusView.configure(with: .failed(error: nil))
            }
        }
    }
        
    @objc private func handleEnterForegroundNotification() {
        print("[handleEnterForegroundNotification] -- ReChecking.")
        checkExternalDriveDetectionStatus()
    }
    
    @objc private func handleScreenshotNotification() {
        print("[handleScreenshotNotification] -- ReChecking.")
        // 这里是打印日志，新增照片操作交给监听去处理 photoLibraryDidChange, 不再scanExternalSSD()
        // scanExternalSSD()
        // 强制刷新系统相册
        // backupPhotoListView.forcerRefreshPhoneData()
    }
    
    @objc private func handleChangebackupDrive() {
        print("[handleChangebackupDrive]")
        self.showLXAlbumBackupSetupView(pageSource: .initialSetup, isChangeDrive: true)
    }
    
    @objc private func handleStreamErrorNotification(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let errorCode = userInfo["errorCode"] as? Int,
              let errorDescription = userInfo["errorDescription"] as? String else {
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
            // TODO:Comic
            // 再判断一下当前磁盘的连接情况
            if !LXPhotoBackupManager.shared.isBackupedSSDAccessible() {
                self.statusView.configure(with: .noDetectedDrives)
            }
            print("[Photobackup--handleErrorDuringTransfer] Error Code: \(errorCode), Description: \(errorDescription)")

            var topImageName: String = ""
            var title: String = ""
            var description: String = ""
            var allowBtnTitle: String = "ok"
            var cancleBtnTitle: String = ""
            var allowCallBack: LXAlertAllowCallBack = { [weak self] in
                // 确保 self 不为 nil
                guard let self = self else { return }
                
                // 打印日志
                print("Allow button clicked. Resetting the photo backup manager...")
                
                // 调用重置方法
                LXPhotoBackupManager.shared.reset()
                
                // 重置
                self.hasShowErrorAlert = false
            }
            
            var cancleCallBack: LXAlertCancleCallBack = {}
            
            // 根据错误码设置 title 和 description
            switch errorCode {
            case NSFileNoSuchFileError, NSFileReadNoSuchFileError,5,6:
                // 连接错误
                topImageName = "connection_error"
                title = "app_album_connection_error_title"
                description = "app_album_connection_error_dialog_tip"
                allowBtnTitle = "ok"
                cancleBtnTitle = ""
                allowCallBack = allowCallBack
                cancleCallBack = {}
                
            case NSFileWriteOutOfSpaceError:
                // 磁盘空间不足
                topImageName = "common_error"
                title = "app_album_insufficient_drive_space_dialog_tip"
                description = ""
                allowBtnTitle = "ok"
                cancleBtnTitle = ""
                allowCallBack = allowCallBack
                cancleCallBack = {}
                
            case NSFileWriteUnknownError, NSFileWriteNoPermissionError, NSFileWriteInvalidFileNameError, NSFileWriteVolumeReadOnlyError:
                // 写入失败
                topImageName = "connection_error" // 写入失败 error_write // TODO
                title = "写入失败"
                description = "file_manager_backup_fail_other_error"
                allowBtnTitle = "ok"
                cancleBtnTitle = ""
                allowCallBack = allowCallBack
                cancleCallBack = {}
                
            default:
                // 默认者是写入失败
                topImageName = "connection_error" // 写入失败 error_write // TODO
                title = "写入失败"
                description = "file_manager_backup_fail_other_error"
                allowBtnTitle = "ok"
                cancleBtnTitle = ""
                allowCallBack = allowCallBack
                cancleCallBack = {}
            }
            // 显示自定义弹框
            LXAlertView.showLXAlertView(topImageName: topImageName,
                                        title: title,
                                        description: description,
                                        allowBtnTitle: allowBtnTitle,
                                        cancleBtnTitle: cancleBtnTitle,
                                        allowCallback: allowCallBack,
                                        cancleCallBack: cancleCallBack)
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
            self.statusView.configure(with: .checking)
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
        if LXPhotoBackupManager.shared.isBackupedSSDAccessible() {
            self.backupPhotoListView.refreshDiskData()
            self.statusView.configure(with: .checking)
            scanExternalSSD()
        }
    }
    
    @objc private func handleDidReconnectedDrive() {
        print("[handleDidReconnectedDrive]")
        refreshPageWithConnected()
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
        if !LXPhotoBackupManager.shared.isBackupedSSDAccessible() {
            self.isSSDConnected = false
            // 没有连接弹出错误view
            self.statusView.configure(with: .noDetectedDrives)
            // 还要做清理工作 TODO:Comic
//            self.clearManagerResources()
        }
        else
        {
            self.isSSDConnected = true
        }
    }
    
    private func checkAndHandlePhotoLibraryAccess() {
        LXPhotosAccess.requestPhotoLibraryAccess { [weak self] granted in
            guard let self = self else { return }
            if !granted {
                self.showPermissionDeniedView()
            }
        }
    }
    
    private func showPermissionDeniedView() {
        previousBackupStatus = statusView.currentBackupStatus
        statusView.configure(with: .phoneAlbumPermissionDenied)
    }
    
    private func restoreBackupDriveStatus() {
        if statusView.currentBackupStatus == .phoneAlbumPermissionDenied {
            statusView.configure(with: previousBackupStatus)
        }
    }
}

