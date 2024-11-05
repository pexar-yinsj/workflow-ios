//
//  BackupListViewController.swift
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

class BackupListViewController: LexarViewController, UIGestureRecognizerDelegate {

    var desUrl: URL = URL(string: "-")!
    
    var backupStatus: PhotosBackupViewStatus = .idle

    private var statusView: PhotosBackupStatusView?
    private var mediaListView: LXPhoneMediaListView?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        createSubViews()
        
        // Register notification observers
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupProgress(_:)), name: .backupProgressUpdated, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupCompletion(_:)), name: .backupCompleted, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBackupFailure(_:)), name: .backupFailed, object: nil)
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        refreshMediaListView(animated: false)
    }
    
    deinit {
        print(message: "[BackupListViewController] -- deinit")
        // Remove observers to avoid memory leaks
        NotificationCenter.default.removeObserver(self, name: .backupProgressUpdated, object: nil)
        NotificationCenter.default.removeObserver(self, name: .backupCompleted, object: nil)
        NotificationCenter.default.removeObserver(self, name: .backupFailed, object: nil)
    }
    
    private func createSubViews() {
        titleView.leftBarType = .l_back_title
        titleView.title = "Backup List"
        titleView.rightBarType = .r_none
        titleView.backClosure = { [weak self] in
            guard let self = self else { return }
            
            // 通过父视图控制器 PhotosBackupViewController 进行清理
            if let parentVC = self.presentingViewController as? PhotosBackupViewController {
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
        
        if let mediaListView = mediaListView {
            // Add to the view controller's view
            view.addSubview(mediaListView)
            mediaListView.filterView.isHidden = true
        }
        
        mediaListView?.didSelectItemClosure = { [weak self] indexPath in
            guard self != nil else { return }
            print(message: "BackupListViewController.didSelectItemClosure: \(indexPath)")
        }
        
        let mmkv = LexarMMKVManager().MMKV_Module_Files()
        let rule = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_rules, defaultValue: FilterRuleType.rule_photo_video.rawValue)
        
        // Determine mediaType based on the rule
        let mediaType: FilterRuleType
        switch rule {
        case FilterRuleType.rule_photo_video.rawValue:
            mediaType = .filter_type_all
        case FilterRuleType.rule_photo.rawValue:
            mediaType = .filter_type_photo
        case FilterRuleType.rule_video.rawValue:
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
        statusView = PhotosBackupStatusView(frame: CGRectMake(12, safeInsets!.top + kUIStatusBarHeight, self.view.width - 24, 66),source: .backupList)
        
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
        
        // Initially configure the status view to show new items checking
        statusView?.configure(with: .checking)
    }
    
    @objc func handleTapStatusView(_ sender: UITapGestureRecognizer) {
        print(message: "[BackupListViewController-handleTapStatusView]")
        // Handle the logic for tapping the status view (e.g., open a backup detail view)
    }

    // TODO:Comic 这个方法，应该不用了，待确认删除
    /// Function to update the status view based on the backup status
    func updateBackupStatus(_ newStatus: PhotosBackupViewStatus) {
        backupStatus = newStatus
        statusView?.configure(with: newStatus)
    }
    
    /// Method to refresh the media list view with optional animation.
    private func refreshMediaListView(animated: Bool = true) {
        // 跳过动画堆积问题，如果动画正在进行，则直接跳过
        // 直接调用 loadPhoneMedias 更新数据源
        mediaListView?.loadPhoneMedias(animated: animated)
    }
}

extension BackupListViewController{
    // Handle backup progress notification
       @objc private func handleBackupProgress(_ notification: Notification) {
           guard let userInfo = notification.userInfo,
                 let overallProgress = userInfo["overallProgress"] as? Double,
                 let backedUp = userInfo["backedUp"] as? Int,
                 let remaining = userInfo["remaining"] as? Int,
                 let realTimeSpeed = userInfo["realTimeSpeed"] as? Double,
                 let averageSpeed = userInfo["averageSpeed"] as? Double,
                 let identifier = userInfo["identifier"] as? String else { return } // Added identifier
           
//           let totalItems = backedUp + remaining
//           statusView?.configure(with: .backingUp(completed: backedUp, total: totalItems, progress: overallProgress, speed: realTimeSpeed))
//           statusView?.setBackingUpIcon(localIdentifier: identifier)
//           
//           // Optionally refresh the list of media item
//           refreshMediaListView(animated: true)
           
           
           DispatchQueue.main.async {
               let totalItems = backedUp + remaining
               self.statusView?.configure(with: .backingUp(completed: backedUp, total: totalItems, progress: overallProgress, speed: realTimeSpeed))
               self.statusView?.setBackingUpIcon(localIdentifier: identifier)
               self.refreshMediaListView(animated: true)
           }
       }

       // Handle backup completion notification
    @objc private func handleBackupCompletion(_ notification: Notification) {
        print(message: "[BackupListViewController] handleBackupCompletion")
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
            // Optionally refresh media list
            self.refreshMediaListView(animated: false)
            
            // 这里通知 PhotosBackupViewController 来进行 dismiss 和清理操作
            if let parentVC = self.presentingViewController as? PhotosBackupViewController {
                parentVC.cleanupAfterBackupCompletion()
            }
        }
    }

       // Handle backup failure notification
    @objc private func handleBackupFailure(_ notification: Notification) {
        print(message: "[BackupListViewController] handleBackupFailure")
        guard let error = notification.object as? Error else { return }
        
        DispatchQueue.main.async {
            self.statusView?.configure(with: .failed(error: error))
        }
    }
        
}
