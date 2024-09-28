//
//  BackupListViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/14.
//

import UIKit

//class BackupListViewController: LexarViewController ,UIGestureRecognizerDelegate{
//    
//    var mediaItems: [MediaItem] = []
//    var desUrl: URL = URL(string: "-")!
//    
//    var backupstatus:  = .unknown
//
//    private var statusView: PhotosBackupStatusView?
//    private var mediaListView: LXPhoneMediaListView?
//    
//    override func viewDidLoad() {
//        super.viewDidLoad()
//        self.cancelEdge = true
//        createSubViews()
//    }
//    
//    private func createSubViews() {
//        titleView.leftBarType = .l_back_title
//        titleView.title = "Backup List"
//        view.addSubview(titleView)
//        self.view.isUserInteractionEnabled = true
//        
//        setupStatusView()
//        
//        setupMediaListView()
//    }
//
//    private func setupMediaListView() {
//        // 确定视图的位置和大小
//        mediaListView = LXPhoneMediaListView(frame: CGRectMake(0, self.statusView!.y + self.statusView!.height, self.view.width, self.view.height - self.statusView!.y - self.statusView!.height),viewType: .normal)
//        
//        if let mediaListView = mediaListView {
//            // 添加到视图控制器的视图中
//            view.addSubview(mediaListView)
//        }
//        
//        mediaListView?.didSelectItemClosure = { indexPath in
//            print(message: "PhotosListViewController.didSelectItemClosure : \(indexPath)")
//        }
//
//        // 如果需要改变过滤类型
//        mediaListView?.changeFilterType(to: .filter_view_day)
//    }
//    
//    
//    /// 设置备份状态栏视图
//    private func setupStatusView() {
//        let safeInsets = AppDelegate.getSafeAreaInsets()
//        statusView = PhotosBackupStatusView(frame:CGRectMake(12, safeInsets!.top + kUIStatusBarHeight , self.view.width - 24, 56))
//        
//        if let statusView = statusView {
//            // 添加到视图控制器的视图中
//            view.addSubview(statusView)
//        }
//        
//        let tapStatusViewGesture = UITapGestureRecognizer(target: self, action: #selector(handleTapStatusView(_:)))
//        statusView?.isUserInteractionEnabled = true
//        statusView?.addGestureRecognizer(tapStatusViewGesture)
//
//        statusView?.statusViewActionClosure = { status in
//            print(message: "statusView did clicked")
//        }
//        
//        statusView?.configure(with: .newItemsChecking)
//        
//    }
//    
//    @objc func handleTapStatusView(_ sender: UITapGestureRecognizer) {
//        print(message: "[BackupListViewController-handleTapStatusView]")
//        // TODO:Comic
//    }
//}

class BackupListViewController: LexarViewController, UIGestureRecognizerDelegate {

    var mediaItems: [MediaItem] = []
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
    
    deinit {
        // Remove observers to avoid memory leaks
        NotificationCenter.default.removeObserver(self, name: .backupProgressUpdated, object: nil)
        NotificationCenter.default.removeObserver(self, name: .backupCompleted, object: nil)
        NotificationCenter.default.removeObserver(self, name: .backupFailed, object: nil)
    }
    
    private func createSubViews() {
        titleView.leftBarType = .l_back_title
        titleView.title = "Backup List"
        view.addSubview(titleView)
        self.view.isUserInteractionEnabled = true
        
        setupStatusView()
        setupMediaListView()
    }

    private func setupMediaListView() {
        // Setup the media list view positioning below the status view
        mediaListView = LXPhoneMediaListView(frame: CGRectMake(0, self.statusView!.y + self.statusView!.height, self.view.width, self.view.height - self.statusView!.y - self.statusView!.height), viewType: .normal)
        
        if let mediaListView = mediaListView {
            // Add to the view controller's view
            view.addSubview(mediaListView)
        }
        
        mediaListView?.didSelectItemClosure = { indexPath in
            print(message: "PhotosListViewController.didSelectItemClosure: \(indexPath)")
        }

        // If the filter type needs to be changed
        mediaListView?.changeFilterType(to: .filter_view_day)
    }
    
    /// Setup the backup status view
    private func setupStatusView() {
        let safeInsets = AppDelegate.getSafeAreaInsets()
        statusView = PhotosBackupStatusView(frame: CGRectMake(12, safeInsets!.top + kUIStatusBarHeight, self.view.width - 24, 56))
        
        if let statusView = statusView {
            // Add to the view controller's view
            view.addSubview(statusView)
        }
        
        // Add gesture recognizer for tapping the status view
        let tapStatusViewGesture = UITapGestureRecognizer(target: self, action: #selector(handleTapStatusView(_:)))
        statusView?.isUserInteractionEnabled = true
        statusView?.addGestureRecognizer(tapStatusViewGesture)

        // Define action when the status view is tapped
        statusView?.statusViewActionClosure = { status in
            print(message: "Status view clicked, current status: \(status)")
        }
        
        // Initially configure the status view to show new items checking
        statusView?.configure(with: .checking)
    }
    
    @objc func handleTapStatusView(_ sender: UITapGestureRecognizer) {
        print(message: "[BackupListViewController-handleTapStatusView]")
        // Handle the logic for tapping the status view (e.g., open a backup detail view)
    }

    /// Function to update the status view based on the backup status
    func updateBackupStatus(_ newStatus: PhotosBackupViewStatus) {
        backupStatus = newStatus
        statusView?.configure(with: newStatus)
    }
}

extension BackupListViewController{
    // Handle backup progress notification
       @objc private func handleBackupProgress(_ notification: Notification) {
           guard let userInfo = notification.userInfo,
                 let overallProgress = userInfo["overallProgress"] as? Double,
                 let backedUp = userInfo["backedUp"] as? Int,
                 let remaining = userInfo["remaining"] as? Int,
                 let speed = userInfo["speed"] as? Double else { return }

           let totalItems = backedUp + remaining
           statusView?.configure(with: .backingUp(completed: backedUp, total: totalItems, speed: speed))
           
           // Optionally refresh the list of media items
           // If mediaListView exists, update its contents
       }

       // Handle backup completion notification
       @objc private func handleBackupCompletion(_ notification: Notification) {
           print(message: "[BackupListViewController] handleBackupCompletion")
           statusView?.configure(with: .completed)
           // Optionally refresh media list
       }

       // Handle backup failure notification
       @objc private func handleBackupFailure(_ notification: Notification) {
           print(message: "[BackupListViewController] handleBackupFailure")
           guard let error = notification.object as? Error else { return }
           statusView?.configure(with: .failed(error: error))
       }
}
