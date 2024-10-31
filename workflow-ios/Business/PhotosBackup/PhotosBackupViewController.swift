//
//  PhotosBackupViewController.swift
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

protocol PhotosBackupViewControllerDelegate: AnyObject {
    func didRequestCleanupPhotosBackup()
}

class PhotosBackupViewController: LexarViewController, LxPhotoBackupInitialSetupViewDelegate{
    
    var initialSetupView: LxPhotoBackupInitialSetupView?
    // 声明 delegate 属性，weak 以避免循环引用
    weak var delegate: PhotosBackupViewControllerDelegate?
    
    var isStale: Bool = false // Whether the stored URL has expired
    var isBackupSSDAccessible: Bool = false // Whether the backup SSD is accessible
    
    var desUrl: URL!
    var albums: [Album] = []
    
    private var isFirstAppearance = true // Track whether this is the first appearance of the view controller
    
    private let connectView = UIView()
    
    private let statusContainerView = UIView()
    private let statusView = PhotosBackupStatusView() // Updated status view
    
    private let bottomContainerView = UIView()
    
    private let backupPhotoListView = LXBackupPhotolistView() // Replacing PhotosListViewController
    
    private let fileManager = FileManager.default
    
    private var backListVC: BackupListViewController?
    
    private var previousBackupStatus: PhotosBackupViewStatus = .idle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        cancelEdge = true
        
        // Check if initial setup is done
        checkInitialSetup()
        
        // Assign the presentControllerClosure in backupPhotoListView
        backupPhotoListView.presentControllerClosure = { [weak self] viewController in
            guard let self = self else { return }
            self.present(viewController, animated: true) {
                UIView.animate(withDuration: 0.2) {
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
        
        createSubViews()
        
        // Register notification observers for backup status
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupProgress(_:)), name: .backupProgressUpdated, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupCompletion(_:)), name: .backupCompleted, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupFailure(_:)), name: .backupFailed, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handlePreBackupSSDMediaUpdate(_:)), name: .preBackupCompletionUpdated, object: nil)
        
        // Register notifications for foreground and screenshot detection
        NotificationCenter.default.addObserver(self, selector: #selector(handleEnterForegroundNotification), name: UIApplication.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleScreenshotNotification), name: UIApplication.userDidTakeScreenshotNotification, object: nil)
        
        NotificationCenter.default.addObserver(self, selector: #selector(handleChangebackupDrive), name: .changebackupDrive, object: nil)
        
        NotificationCenter.default.addObserver(self, selector: #selector(handleDidReconnectedDrive), name: .didReconnectedDrive, object: nil)
        
        // TODO:Comic 待删除
//        if LXPhonePhotoBackupManager.shared.isBackupSetupFinished() && !LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible()
//        {
//            // TODO:Comic
//            // 没有连接弹出错误view
////            showNoExternalSSDDetected()
//        }
    }
    
    deinit {
        print(message: "[PhotosBackupViewController] --deinit")

        clearPhotobackupResources()
        // Remove observers to avoid memory leaks
        NotificationCenter.default.removeObserver(self)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Log page visit for tracking
        AppStateManager.shared.visitPage(.photoAlbumBackup)
        
        // TODO:Comic 移除LexarDestinationSetController
        // Check if the backup setup is finished
        if !LXPhonePhotoBackupManager.shared.isBackupSetupFinished() {
            // Initialize and add the setup view
            self.showLxPhotoBackupInitialSetupView(pageSource: .initialSetup)
        }
        else
        {
            // 已经设置过的才需要检查drive的detection
            checkExternalDriveDetectionStatus()
        }
        
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Call scanExternalSSD only on the first appearance
        if isFirstAppearance {
            isFirstAppearance = false
            if LXPhonePhotoBackupManager.shared.isBackupSetupFinished() && LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible() {
                scanExternalSSD()
            }
        }
    }
    
    override func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
        print("[PhotosBackupViewController]-- Dismiss triggered for \(self)")
        super.dismiss(animated: flag, completion: completion)
    }

    private func createSubViews() {
        titleView.rightBarType = .r_exit_setting
        titleView.leftBarType = .l_back
        titleView.title = "Photos Backup"
        view.addSubview(titleView)
        
        titleView.dismissClosure = { [weak self] in
            guard let self = self else { return }
            // TODO:Comic 先加到这里，待优化
            
            if LXPhonePhotoBackupManager.shared.getCurrentBackupStatus() == .backuping {
                // Show confirmation alert if a backup is in progress
                self.showExitConfirmationAlert()
            } else {
                // 调用 delegate 来执行清理操作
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
        setupConnectView()
        connectStatusChange(isStale: isStale)
    }
    
    /// Set up backup status view
    private func setupStatusView() {
        connectView.addSubview(statusContainerView)
        statusContainerView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(24)
            make.height.equalTo(66)
        }
        
        statusContainerView.addSubview(statusView)
        statusView.statusViewActionClosure = { [weak self] status in
            print(message: "[PhotosBackupViewController] Status view tapped, current status: \(status)")
            if self?.backListVC == nil {
                self?.backListVC = BackupListViewController()
                self?.backListVC?.modalPresentationStyle = .fullScreen
            }
            if let backListVC = self?.backListVC {
                self?.present(backListVC, animated: true) {
                    backListVC.updateBackupStatus(self?.statusView.currentBackupStatus ?? .idle)
                }
            }
        }
        statusView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        statusView.configure(with: .checking)
    }
    
    private func setupConnectView() {
        connectView.addSubview(bottomContainerView)
        bottomContainerView.snp.makeConstraints { make in
            make.left.right.bottom.equalToSuperview()
            make.top.equalTo(statusContainerView.snp.bottom)
        }
        
        // Set up LXBackupPhotolistView
        connectView.addSubview(backupPhotoListView)
        backupPhotoListView.snp.makeConstraints { make in
            make.top.equalTo(statusContainerView.snp.bottom).offset(8)
            make.left.right.bottom.equalToSuperview()
        }
    }
    
    private func connectStatusChange(isStale: Bool) {
//        // Check if the backup setup is finished
//        if !LXPhonePhotoBackupManager.shared.isBackupSetupFinished() {
//            disconnectView?.removeFromSuperview()
//            return
//        }
//        
//        // If backup setup is not finished, check if the URL is valid and SSD is accessible
//        if !isStale && isBackupSSDAccessible {
//            disconnectView?.removeFromSuperview() // SSD is accessible
//        } else {
//            setupDisconnectView() // SSD is not accessible or URL is stale
//        }
    }
    
    // TODO:Comic 没有外接磁盘的时候，不要扫描
    /// Scan the external SSD and handle backup
    @objc func scanExternalSSD() {
        // Only scan if there is no external disk issue
        if !LXPhonePhotoBackupManager.shared.isBackupSetupFinished() || !LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible() {
            self.statusView.configure(with: .noDetectedDrives)
            return
        }
        
//        LXPhonePhotoBackupManager.shared.checkAndScanForUnbackedAssets_V2(ssdURL: desUrl) { (unbackedAssets, totalSize, estimatedTime) in
//            if unbackedAssets.isEmpty {
//                print("[checkAndScanForUnbackedAssets]-- No unbacked assets found.")
//                self.statusView.configure(with: .pending(remainBackup: 0))
//                return
//            }
//            
//            print("[checkAndScanForUnbackedAssets]-- Found \(unbackedAssets.count) unbacked assets.")
//            print("[checkAndScanForUnbackedAssets]-- Total size of unbacked assets: \(totalSize) bytes.")
//            print("[checkAndScanForUnbackedAssets]-- Estimated time to backup: \(estimatedTime) seconds.")
//            
//            if self.isSupportAutoBackup() {
//                print("[checkAndScanForUnbackedAssets]-- Starting automatic backup")
//                
//                // TODO:Comic 初始化
//                self.statusView.configure(with: .backingUp(completed: 0, total: unbackedAssets.count, speed: 0))
//                self.backListVC?.updateBackupStatus(.backingUp(completed: 0, total: unbackedAssets.count, speed: 0)) // Update backListVC's statusView
//                
//                // Start backup
//                LXPhonePhotoBackupManager.shared.backupPhotosToSSD_V2(
//                    unbackedAssets,
//                    diskPath: self.desUrl,
//                    progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed, averageSpeed in
//                        let totalItems = completedPhotos + remainingAssets
//                        print("[checkAndScanForUnbackedAssets]-- Backing up asset \(assetId) - Progress: \(progress * 100)%")
//                        print("[checkAndScanForUnbackedAssets]-- Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(averageSpeed) bytes/sec")
//                    },
//                    preBackupCompletion: { backedUpPhotos in
//                        print("[checkAndScanForUnbackedAssets]-- Pre-backup completion reached: \(backedUpPhotos.count) assets backed up")
//                    },
//                    completion: { success, error in
//                        if success {
//                            print("[checkAndScanForUnbackedAssets]-- Backup completed successfully!")
//                        } else {
//                            print("[checkAndScanForUnbackedAssets]-- Backup failed: \(error?.localizedDescription ?? "Unknown error")")
//                        }
//                    }
//                )
//                
//            } else {
//                print("[checkAndScanForUnbackedAssets]-- Non-automatic backup mode")
//                self.statusView.configure(with: .pending(remainBackup: unbackedAssets.count))
//                self.backListVC?.updateBackupStatus(.pending(remainBackup: unbackedAssets.count)) // Update backListVC's statusView
//            }
//        }
        
        LXPhonePhotoBackupManager.shared.checkAndScanForUnbackedAssets_V2(ssdURL: desUrl, completion: { (unbackedAssets, initialTotalSize, initialEstimatedTime) in
            // Initial completion handler is triggered immediately for starting the backup process
            if unbackedAssets.isEmpty {
                print("[checkAndScanForUnbackedAssets]-- No unbacked assets found.")
                self.statusView.configure(with: .pending(remainBackup: 0))
                return
            }
            
            print("[checkAndScanForUnbackedAssets]-- Found \(unbackedAssets.count) unbacked assets.")
            print("[checkAndScanForUnbackedAssets]-- Starting backup with preliminary size: \(initialTotalSize) bytes, estimated time: \(initialEstimatedTime) seconds.")
            
            if self.isSupportAutoBackup() {
                print("[checkAndScanForUnbackedAssets]-- Starting automatic backup")
                
                // Configure status view initially
                self.statusView.configure(with: .backingUp(completed: 0, total: unbackedAssets.count, speed: 0))
                self.backListVC?.updateBackupStatus(.backingUp(completed: 0, total: unbackedAssets.count, speed: 0))
                
                // Start backup
                LXPhonePhotoBackupManager.shared.backupPhotosToSSD_V2(
                    unbackedAssets,
                    diskPath: self.desUrl,
                    progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed, averageSpeed in
                        let totalItems = completedPhotos + remainingAssets
                        print("[checkAndScanForUnbackedAssets]-- Backing up asset \(assetId) - Progress: \(progress * 100)%")
                        print("[checkAndScanForUnbackedAssets]-- Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(averageSpeed) bytes/sec")
                        
                        // Optionally, update the UI with real-time progress data
                        self.statusView.configure(with: .backingUp(completed: completedPhotos, total: totalItems, speed: averageSpeed))
                        self.backListVC?.updateBackupStatus(.backingUp(completed: completedPhotos, total: totalItems, speed: averageSpeed))
                    },
                    preBackupCompletion: { backedUpPhotos in
                        print("[checkAndScanForUnbackedAssets]-- Pre-backup completion reached: \(backedUpPhotos.count) assets backed up")
                    },
                    completion: { success, error in
                        if success {
                            print("[checkAndScanForUnbackedAssets]-- Backup completed successfully!")
                            self.statusView.configure(with: .completed)
                        } else {
                            print("[checkAndScanForUnbackedAssets]-- Backup failed: \(error?.localizedDescription ?? "Unknown error")")
//                            self.statusView.configure(with: .failed)
                        }
                    }
                )
                
            } else {
                print("[checkAndScanForUnbackedAssets]-- Non-automatic backup mode")
                self.statusView.configure(with: .pending(remainBackup: unbackedAssets.count))
                self.backListVC?.updateBackupStatus(.pending(remainBackup: unbackedAssets.count))
            }
        }, sizeCompletion: { totalSize, estimatedTime in
            // This will be called asynchronously once the actual size and estimated time are calculated
            print("[checkAndScanForUnbackedAssets]-- Asynchronously calculated total size: \(totalSize) bytes.")
            print("[checkAndScanForUnbackedAssets]-- Asynchronously estimated time to backup: \(estimatedTime) seconds.")
            
            // Update UI or other components with the accurate size and time information
//            self.statusView.updateTotalSizeAndTime(totalSize: totalSize, estimatedTime: estimatedTime)
        })
    }
    
    private func isSupportAutoBackup() -> Bool {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
    }
    
    // Delegate method called when setup is completed
    func setupDidFinishSuccessfully() {
        titleView.backClosure = nil
        titleView.leftBarType = .l_back
        titleView.title = "Photos Backup"
        titleView.rightBarType = .r_exit_setting
        
        initialSetupView?.removeFromSuperview()
        initialSetupView = nil
        
        if LXPhonePhotoBackupManager.shared.isBackupSetupFinished() && LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible()
        {
            // 移除弹出错误view
            backupPhotoListView.ssdMediaListView?.removeNoConnectionView()
        }
        
        // Re-check setup status and proceed with the backup
        checkInitialSetup()
        // 通知PhotoBackupViewController刷新就行了，把LexarDestinationSetController 给dismiss 就行了
    }
    
    func didChangePage(to page: PageType) {
        switch page {
        case .selectDrive:
            titleView.leftBarType = .l_back // Do not show back button
            titleView.title = "Photos Backup"
        case .selectAlbums, .setupBackup:
            titleView.leftBarType = .l_back_title // Show back button
            titleView.title = "Photos Backup"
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
            case .setupBackup:
                self.initialSetupView?.scrollToPage(.selectAlbums)
            }
        }
    }
    
    // Updated method to show LxPhotoBackupInitialSetupView below the titleView
    func showLxPhotoBackupInitialSetupView(pageSource: PageSource) {
        // Check if the initialSetupView is already displayed
        if initialSetupView != nil {
            print("Initial setup view is already displayed, skipping.")
            return
        }
        
        initialSetupView = LxPhotoBackupInitialSetupView(pageSource: pageSource)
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
            titleView.rightBarType = .r_exit
            titleView.backClosure = { [weak self] in
                guard let self = self, let page = self.initialSetupView?.currentPage else { return }
                
                switch page {
                case .selectDrive:
                    // 第一页无返回操作
                    break
                case .selectAlbums:
                    // 从第二页返回第一页
                    self.initialSetupView?.scrollToPage(.selectDrive)
                case .setupBackup:
                    // 从第三页返回第二页
                    self.initialSetupView?.scrollToPage(.selectAlbums)
                }
            }
        }
    }
    
    // Show exit confirmation alert if backup is in progress
    func showExitConfirmationAlert() {
        // Dismiss any currently presented alert
        if let topController = getTopMostViewController(), topController is UIAlertController {
            topController.dismiss(animated: false, completion: nil)
        }
        
        let alertController = UIAlertController(
            title: "Alert",
            message: "Backup in progress. Are you sure you want to exit?",
            preferredStyle: .alert
        )

        // "No" button, dismiss the alert and continue backup
        let noAction = UIAlertAction(title: "No", style: .cancel, handler: nil)

        // "Yes" button, stop backup and dismiss to initial view controller
        let yesAction = UIAlertAction(title: "Yes", style: .destructive) { _ in
            // User confirmed exit, stop backup and dismiss
            self.clearPhotobackupResources()
            self.delegate?.didRequestCleanupPhotosBackup()
        }

        alertController.addAction(noAction)
        alertController.addAction(yesAction)

        // Present the alert
        present(alertController, animated: true, completion: nil)
    }
    
    @objc func clearPhotobackupResources() {
        // TODO:Comic
        
        // Remove and release all views and resources that are no longer needed
        backupPhotoListView.removeFromSuperview()
        disconnectView?.removeFromSuperview()
        disconnectView = nil
        backListVC = nil
        
        LXExternalSSDMediaAccess.shared.clearSSDMediaAccess()
        LXPhotosAccess.shared.clearCache()
        LXPhonePhotoBackupManager.shared.clearCache()
    }
    
    func cleanupAfterBackupCompletion() {
        // 先dismiss BackupListViewController
        if let backListVC = backListVC {
            backListVC.dismiss(animated: false, completion: {
                // 清理backListVC，并释放相关资源
                self.backListVC = nil
                print("BackupListViewController 已经被释放")
            })
        }
    }
    
    // MARK:--Monitor
    func startMonitor()
    {
        let backupDiskURL = LXExternalSSDMediaAccess.shared.getBackupSSDUrl()
        let isResourceAccessible = backupDiskURL?.startAccessingSecurityScopedResource() ?? false
        
        guard isResourceAccessible else {
            print("[startMonitor] Failed to access the resource.")
            return
        }
        
        // 获取备份的路径
        if let rootBackupPath = self.desUrl?.path {
            LXExternalSSDMediaAccess.shared.startMonitoring(directoryPath: rootBackupPath)
        } else {
            print("Error: [startMonitor] Failed to get backup SSD URL.")
        }
    }
}

extension PhotosBackupViewController{
    /// Check if initial setup is completed
    private func checkInitialSetup() {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        let finish = LXPhonePhotoBackupManager.shared.isBackupSetupFinished()
        
        if finish {
            // Proceed with backup process
            let albums = LXPhonePhotoBackupManager.shared.retriveUserSelectedPhotosBackupAlbums()
            guard let bookmarkData = kv.data(forKey: Module_FilesManager_keys.k_photos_backup_disk_url) else {
                return
            }
            
            // Check if the SSD is accessible
            var isStale = true
            var isSSDAccessable = false
            var url = URL(string: "-")
            var desUrl = URL(string: "-")
            
            if LXExternalSSDMediaAccess.shared.isSSDAccessible(bookmarkData: bookmarkData) {
                do {
                    url = try URL(resolvingBookmarkData: bookmarkData, options: [.withoutImplicitStartAccessing], relativeTo: nil, bookmarkDataIsStale: &isStale)
                    if let resolvedUrl = url {
                        desUrl = LXPhonePhotoBackupManager.shared.createOrRetrieveBackupFolderInSSD(usbURL: resolvedUrl)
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
//            self.vc1?.desUrl = desUrl ?? URL(string: "-")!
            // TODO:Comic switch to LXBackupPhotolistView
            self.backupPhotoListView.desUrl = desUrl ?? URL(string: "-")!
            self.backupPhotoListView.loadAllData()
//            // Refresh the UI with the newly loaded data
//            self.vc1?.loadData()
            
            // 开启文件夹监听
            startMonitor()
        }
    }
    
    @objc private func handleBackupProgress(_ notification: Notification) {
          guard let userInfo = notification.userInfo,
                let overallProgress = userInfo["overallProgress"] as? Double,
                let backedUp = userInfo["backedUp"] as? Int,
                let remaining = userInfo["remaining"] as? Int,
                let realTimeSpeed = userInfo["realTimeSpeed"] as? Double,
                let averageSpeed = userInfo["averageSpeed"] as? Double,
                let identifier = userInfo["identifier"] as? String else { return } // Added identifier

        print(message: "[PhotosBackupViewController--handleBackupProgress] backedUp:\(backedUp) remaining:\(remaining)")
        
          // Update the status view with progress
          let totalItems = backedUp + remaining
          statusView.configure(with: .backingUp(completed: backedUp, total: totalItems, speed: averageSpeed))
          statusView.setBackingUpIcon(localIdentifier: identifier)
      }

      // Handle backup completion notification
      @objc private func handleBackupCompletion(_ notification: Notification) {
          print(message: "[PhotosBackupViewController] handleBackupCompletion")
          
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
                  title: "Backup Completed",
                  description: "\(totalItems) items backed up",
                  buttonText: "OK"
              )
          }
          self.backupPhotoListView.refreshDiskData()
      }

      // Handle backup failure notification
      @objc private func handleBackupFailure(_ notification: Notification) {
          print(message: "[PhotosBackupViewController] handleBackupFailure")
          
          if let userInfo = notification.userInfo, let error = userInfo["error"] as? Error {
              statusView.configure(with: .failed(error: error))
          } else {
              statusView.configure(with: .failed(error: nil))
          }
      }
    
    @objc private func handlePreBackupSSDMediaUpdate(_ notification: Notification) {
        if let batchBackupItems = notification.userInfo?["batchBackupItems"] as? [MediaItem] {
            // Refresh the SSD media list with the updated batchBackupItems
            backupPhotoListView.updateSSDMediaListWithExternalPrebackupedMediaItems(batchBackupItems)
        }
    }
    
    @objc private func handleEnterForegroundNotification() {
        print("[handleEnterForegroundNotification] -- ReChecking.")
        checkExternalDriveDetectionStatus()
        scanExternalSSD()
        // 后台切换,强制刷新系统相册
        backupPhotoListView.forcerRefreshPhoneData()
    }
    
    @objc private func handleScreenshotNotification() {
        print("[handleScreenshotNotification] -- ReChecking.")
        scanExternalSSD()
        // 强制刷新系统相册
        backupPhotoListView.forcerRefreshPhoneData()
    }
    
    @objc private func handleChangebackupDrive() {
        print("[handleChangebackupDrive]")
        self.showLxPhotoBackupInitialSetupView(pageSource: .initialSetup)
    }
    
    @objc private func handleDidReconnectedDrive() {
        print("[handleDidReconnectedDrive]")
       // TODO:Comic 生新检查
        checkInitialSetup()
        
        if LXPhonePhotoBackupManager.shared.isBackupSetupFinished() && LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible() {
            scanExternalSSD()
        }
    }
    
    
    /// Show PhotosBackupNotConnectView directly on the top-most window
    func showNoExternalSSDDetected() {
        // Create the disconnect view if it hasn't been created or is removed from the view hierarchy
        if disconnectView == nil {
            disconnectView = PhotosBackupNotConnectView()
        }
        
        // Ensure the disconnect view is not already in the view hierarchy
        if disconnectView?.superview == nil {
            disconnectView?.diskConnectedClosure = { [weak self] in
                print("Disk connected, removing disconnect view.")
                self?.disconnectView?.removeFromSuperview() // Remove the view when the disk is connected
                self?.disconnectView = nil // Reset the disconnect view reference
            }
            
            disconnectView?.refreshClosure = {[weak self] in
                print("Refreshing external disk detection...")
                if LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible() {
                    print("External SSD is accessible, removing disconnect view.")
                    self?.disconnectView?.removeFromSuperview() // Remove the view if SSD becomes accessible
                    self?.disconnectView = nil // Reset the disconnect view reference
                } else {
                    print("Failed to access SSD")
                }
            }
            
            disconnectView?.changeDriveClosure = { [weak self] in
                print("Changing drive...")
                // Use the new method from the base class to show the setup view below the titleView
                self?.showLxPhotoBackupInitialSetupView(pageSource: .initialSetup)
            }
            
            // Add the disconnect view to the top-most window and set constraints
            self.view.addSubview(disconnectView!)
            disconnectView?.snp.makeConstraints { make in
                make.left.right.bottom.equalToSuperview()
                make.top.equalTo(0)
            }
        } else {
            print("Disconnect view is already shown.")
        }
        
    }
    
    // 检查当前备份drive是否连接
    func checkExternalDriveDetectionStatus() {
        if LXPhonePhotoBackupManager.shared.isBackupSetupFinished() && !LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible()
        {
            // 没有连接弹出错误view
            self.statusView.configure(with: .noDetectedDrives)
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

