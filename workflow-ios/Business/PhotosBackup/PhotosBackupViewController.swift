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

class PhotosBackupViewController: LexarViewController ,LexarDestinationSetControllerDelegate{
    
//    var vc1: PhotosListViewController? // Store vc1 for refreshing later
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
    
    private var slideMenu = ItemsSlideMenu(frame: CGRect(x: 0, y: 0, width: kScreenWidth, height: 34), titles: [], childControllers: [])
    
    private let fileManager = FileManager.default
    
    private lazy var backListVC: BackupListViewController? = {
        let vc = BackupListViewController()
        vc.modalPresentationStyle = .fullScreen
        return vc
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Check if initial setup is done
        checkInitialSetup()
        print(message: "[加载顺序测试] --PhotosBackupViewController--checkInitialSetup")
        
        // Assign the presentControllerClosure in backupPhotoListView
        backupPhotoListView.presentControllerClosure = { [weak self] viewController in
            self?.present(viewController, animated: true) {
                UIView.animate(withDuration: 0.2) {
                    viewController.view.alpha = 1.0
                }
            }
        }
        
        createSubViews()
        
        // Register notification observers for backup status
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupProgress(_:)), name: .backupProgressUpdated, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupCompletion(_:)), name: .backupCompleted, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupFailure(_:)), name: .backupFailed, object: nil)
        
        // Register notifications for foreground and screenshot detection
        NotificationCenter.default.addObserver(self, selector: #selector(scanExternalSSD), name: UIApplication.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleScreenshotNotification), name: UIApplication.userDidTakeScreenshotNotification, object: nil)
        
        
        if LXPhonePhotoBackupManager.shared.isBackupSetupFinished() && !LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible()
        {
            // 没有连接弹出错误view
            showNoExternalSSDDetected()
        }
    }
    
    deinit {
        // Remove observers to avoid memory leaks
        NotificationCenter.default.removeObserver(self)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Log page visit for tracking
        AppStateManager.shared.visitPage(.photoAlbumBackup)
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

    private func createSubViews() {
        titleView.rightBarType = .r_exit_setting
        titleView.leftBarType = .l_back
        titleView.title = "Photos Backup"
        view.addSubview(titleView)
        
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
        // TODO:Comic
//        let tapStatusViewGesture = UITapGestureRecognizer(target: self, action: #selector(handleTapStatusView(_:)))
//        statusContainerView.isUserInteractionEnabled = true
//        statusContainerView.addGestureRecognizer(tapStatusViewGesture)
        
        connectView.addSubview(statusContainerView)
        statusContainerView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(24)
            make.height.equalTo(56)
        }
        
        statusContainerView.addSubview(statusView)
        statusView.statusViewActionClosure = { status in
            print(message: "[PhotosBackupViewController] Status view tapped, current status: \(status)")
            if let backListVC = self.backListVC {
                self.present(backListVC, animated: true) {
                    // Update backListVC status view as needed
                    backListVC.updateBackupStatus(self.statusView.currentBackupStatus)
                }
            }
        }
        statusView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        statusView.configure(with: .checking)
    }
    
//    private func setupConnectView() {
//        connectView.addSubview(bottomContainerView)
//        bottomContainerView.snp.makeConstraints { make in
//            make.left.right.bottom.equalToSuperview()
//            make.top.equalTo(statusContainerView.snp.bottom)
//        }
//        
//        let titles = ["Backup Drive", "Phone"]
//        var controllers: [PhotosListViewController] = []
//        
//        // Assign vc1 for later refreshing
//        vc1 = PhotosListViewController()
//        vc1?.listType = .drive
//        controllers.append(vc1!)
//        
//        let vc2 = PhotosListViewController()
//        vc2.listType = .phone
//        self.addChild(vc2)
//        controllers.append(vc2)
//        
//        // TODI:Comic
//        if let desUrl = desUrl {
//            vc1?.desUrl = desUrl
//        }
//        else
//        {
//            vc1?.desUrl =  URL(string: "-")!
//        }
//        
//        vc2.albums = albums
//        
//        let menuHeight = 34.0
//        slideMenu = ItemsSlideMenu(frame: CGRect(x: 0, y: 0, width: kScreenWidth, height: menuHeight), titles: titles, childControllers: controllers)
//        slideMenu.backgroundColor = getLexarColor(type: .color_background0)
//        slideMenu.titleStyle = .normal
//        slideMenu.indicatorStyle = .followText
//        slideMenu.font = getLexarFont(type: .font_body_semibold1)
//        slideMenu.selectedColor = getLexarColor(type: .color_text0)
//        slideMenu.unSelectedColor = getLexarColor(type: .color_text3)
//        slideMenu.bottomPadding = 4
//        slideMenu.indicatorHeight = 2
//        slideMenu.indicatorView.backgroundColor = getLexarColor(type: .color_primary_default)
//        slideMenu.bodySuperView = bottomContainerView
//        
//        bottomContainerView.addSubview(slideMenu)
//    }
    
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
    
//    override func viewDidLayoutSubviews() {
//        super.viewDidLayoutSubviews()
//        slideMenu.bodyFrame = CGRect.init(x: 0, y: 34, width: kScreenWidth, height: bottomContainerView.height)
//    }
    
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
        
//    @objc func handleTapStatusView(_ sender: UITapGestureRecognizer) {
//        // Present the backListVC only when it's tapped
//        if let backListVC = backListVC {
//            self.present(backListVC, animated: true) {
//                // Update backListVC status view as needed
//                backListVC.updateBackupStatus(self.statusView.currentBackupStatus)
//            }
//        }
//    }

    // TODO:Comic 没有外接磁盘的时候，不要扫描
    /// Scan the external SSD and handle backup
    @objc func scanExternalSSD() {
        // Only scan if there is no external disk issue
        if !LXPhonePhotoBackupManager.shared.isBackupSetupFinished() || !LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible() {
            return
        }
        
        LXPhonePhotoBackupManager.shared.checkAndScanForUnbackedAssets(ssdURL: desUrl) { (unbackedAssets, totalSize, estimatedTime) in
            if unbackedAssets.isEmpty {
                print("[checkAndScanForUnbackedAssets]-- No unbacked assets found.")
                self.statusView.configure(with: .pending(remainBackup: 0))
                return
            }
            
            print("[checkAndScanForUnbackedAssets]-- Found \(unbackedAssets.count) unbacked assets.")
            print("[checkAndScanForUnbackedAssets]-- Total size of unbacked assets: \(totalSize) bytes.")
            print("[checkAndScanForUnbackedAssets]-- Estimated time to backup: \(estimatedTime) seconds.")
            
            if self.isSupportAutoBackup() {
                print("[checkAndScanForUnbackedAssets]-- Starting automatic backup")
                
                // TODO:Comic 初始化
                self.statusView.configure(with: .backingUp(completed: 0, total: unbackedAssets.count, speed: 0))
                self.backListVC?.updateBackupStatus(.backingUp(completed: 0, total: unbackedAssets.count, speed: 0)) // Update backListVC's statusView
                
                // Start backup
                LXPhonePhotoBackupManager.shared.backupPhotosToSSD_V2(unbackedAssets, diskPath: self.desUrl, progressHandler: { assetId, progress, completedPhotos, remainingAssets, speed in
                    let totalItems = completedPhotos + remainingAssets
                    print("[checkAndScanForUnbackedAssets]-- Backing up asset \(assetId) - Progress: \(progress * 100)%")
                    print("[checkAndScanForUnbackedAssets]-- Completed: \(completedPhotos), Remaining: \(remainingAssets), Speed: \(speed) bytes/sec")
                    
                    
                    // TODO:Comic 放到通知里更新
                    // Update the status view with real-time progress and speed
//                    self.statusView.configure(with: .backingUp(completed: completedPhotos, total: totalItems, speed: speed))
//                    self.backListVC?.updateBackupStatus(.backingUp(completed: completedPhotos, total: totalItems, speed: speed)) // Update backListVC's statusView
                                        
                    
                }, completion: { success, error in
                    if success {
                        print("[checkAndScanForUnbackedAssets]-- Backup completed successfully!")
                        // TODO:Comic 放到通知里更新
//                        self.statusView.configure(with: .completed)
//                        self.backListVC?.updateBackupStatus(.completed) // Update backListVC's statusView
                        // TODO:Comic  switched to LXBackupPhotolistView
//                        self.vc1?.refreshData()
//                        self.backupPhotoListView.refreshDiskData()
                    } else {
                        print("[checkAndScanForUnbackedAssets]-- Backup failed.")
                        // TODO:Comic 放到通知里更新
//                        self.statusView.configure(with: .failed(error: error))
//                        self.backListVC?.updateBackupStatus(.failed(error: error)) // Update backListVC's statusView
                    }
                })
            } else {
                print("[checkAndScanForUnbackedAssets]-- Non-automatic backup mode")
                self.statusView.configure(with: .pending(remainBackup: unbackedAssets.count))
                self.backListVC?.updateBackupStatus(.pending(remainBackup: unbackedAssets.count)) // Update backListVC's statusView
            }
        }
    }
    
    private func isSupportAutoBackup() -> Bool {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
    }
}


extension PhotosBackupViewController {
    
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
        }
    }
    
    // Delegate method called when setup is completed
    func setupDidFinishSuccessfully() {
        // Re-check setup status and proceed with the backup
        // TODO:Comic
        print(message: "[加载顺序测试] --setupDidFinishSuccessfully--checkInitialSetup")
        checkInitialSetup()
        // 通知PhotoBackupViewController刷新就行了，把LexarDestinationSetController 给dismiss 就行了
        
    }
    
    @objc private func handleBackupProgress(_ notification: Notification) {
          guard let userInfo = notification.userInfo,
                let overallProgress = userInfo["overallProgress"] as? Double,
                let backedUp = userInfo["backedUp"] as? Int,
                let remaining = userInfo["remaining"] as? Int,
                let speed = userInfo["speed"] as? Double else { return }

          // Update the status view with progress
          let totalItems = backedUp + remaining
          statusView.configure(with: .backingUp(completed: backedUp, total: totalItems, speed: speed))
          
          // Refresh the PhotosListViewController
        // TODO:Comic
//          vc1?.loadData()
        // TODO:Comic 一边存一边加载SSD数据
//        self.vc1?.loadData()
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
          guard let error = notification.object as? Error else { return }
          print(message: "[PhotosBackupViewController] handleBackupFailure")
          statusView.configure(with: .failed(error: error))
      }
    
    @objc private func handleScreenshotNotification() {
        print("[handleScreenshotNotification] -- User took a screenshot.")
        
        // TODO:Comic reload photos from photo system albums
        // Optional: Trigger any special behavior on screenshot (e.g., start a backup, log an event, etc.)
    }
}


extension PhotosBackupViewController{
    /// Show PhotosBackupNotConnectView directly on the top-most window
    func showNoExternalSSDDetected() {
        // Create the disconnect view if it hasn't been created or is removed from the view hierarchy
        if disconnectView == nil {
            disconnectView = PhotosBackupNotConnectView()
        }
        
        // Ensure the disconnect view is not already in the view hierarchy
        if disconnectView?.superview == nil {
            disconnectView?.diskConnectedClosure = {
                print("Disk connected, removing disconnect view.")
                self.disconnectView?.removeFromSuperview() // Remove the view when the disk is connected
                self.disconnectView = nil // Reset the disconnect view reference
            }
            
            disconnectView?.refreshClosure = {
                print("Refreshing external disk detection...")
                if LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible() {
                    print("External SSD is accessible, removing disconnect view.")
                    self.disconnectView?.removeFromSuperview() // Remove the view if SSD becomes accessible
                    self.disconnectView = nil // Reset the disconnect view reference
                } else {
                    print("Failed to access SSD")
                }
            }
            
            disconnectView?.changeDriveClosure = {
                print("Changing drive...")
                let desSet = LexarDestinationSetController(pageSource: .initialSetup)
                desSet.modalPresentationStyle = .fullScreen
                if let topController = self.getTopMostViewController() {
                    topController.present(desSet, animated: true)
                }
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
}

