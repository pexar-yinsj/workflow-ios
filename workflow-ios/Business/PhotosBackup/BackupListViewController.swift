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

    var mediaItems: [MediaItem] = []
    var desUrl: URL = URL(string: "-")!
    
    var backupStatus: PhotosBackupViewStatus = .idle
    
    private var lastUpdateTime: Date = Date() // To track last refresh time
    private let minUpdateInterval: TimeInterval = 0.5 // Set an interval between refreshes (500ms)
    
    private var previousMediaItems: [MediaItem] = [] // To store the previous state of mediaItems for compariso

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
        // TODO:Comic
//        mediaListView?.loadMedia()
        refreshMediaListView(animated: false)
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
        mediaListView = LXPhoneMediaListView(frame: CGRectMake(0, self.statusView!.y + self.statusView!.height, self.view.width, self.view.height - self.statusView!.y - self.statusView!.height), viewType: .normal,ssdUrl: desUrl, pageSource: .backupListStatusView)
        
        if let mediaListView = mediaListView {
            // Add to the view controller's view
            view.addSubview(mediaListView)
            mediaListView.filterView.isHidden = true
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

    // TODO:Comic 这个方法，应该不用了，待确认删除
    /// Function to update the status view based on the backup status
    func updateBackupStatus(_ newStatus: PhotosBackupViewStatus) {
        backupStatus = newStatus
        statusView?.configure(with: newStatus)
    }
    
    /// Method to refresh the media list view with optional animation.
    private func refreshMediaListView(animated: Bool = true) {
//        let now = Date()
//        if now.timeIntervalSince(lastUpdateTime) < minUpdateInterval {
//            return // Skip refresh if it's too soon after the last one
//        }
//        lastUpdateTime = now
//        
//        let isDataSignificantlyChanged = isDataSourceChangedSignificantly()
//        
//        // If data has changed a lot, skip animation for immediate refresh
//        let useAnimation = animated && !isDataSignificantlyChanged
//        mediaListView?.updateCollectionView(animated: useAnimation)
//        print(message: "[BackupListViewController] Media List refreshed")
//        
//        // Update the previous media items after the refresh
//        previousMediaItems = mediaItems
        
        mediaListView?.loadMedia()
    }
    
    /// Helper function to check if the data source has changed significantly
    private func isDataSourceChangedSignificantly() -> Bool {
        let oldItemsCount = previousMediaItems.count
        let newItemsCount = mediaItems.count
        
        // If the change exceeds 20% of the total count, consider it significant
        let threshold = Int(Double(max(oldItemsCount, newItemsCount)) * 0.2)
        
        // Check if the item counts differ by more than the threshold
        if abs(oldItemsCount - newItemsCount) > threshold {
            return true
        }
        
        // Optionally, you could add logic to check for individual item differences
        // For example, compare individual media items to see if their backup status or other properties have changed
        
        return false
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
           print(message: "[BackupListViewController] handleBackupProgress")
                      
           refreshMediaListView()
       }

       // Handle backup completion notification
       @objc private func handleBackupCompletion(_ notification: Notification) {
           print(message: "[BackupListViewController] handleBackupCompletion")
           
           if let userInfo = notification.userInfo,
              let failedItems = userInfo["failed"] as? Int,
              let totalItems = userInfo["total"] as? Int {
               if failedItems > 0 {
                   statusView?.configure(with: .completedWithError(failed: failedItems, total: totalItems))
               }else{
                   statusView?.configure(with: .completed)
               }
           }
    
           // Optionally refresh media list
           refreshMediaListView()
       }

       // Handle backup failure notification
       @objc private func handleBackupFailure(_ notification: Notification) {
           print(message: "[BackupListViewController] handleBackupFailure")
           guard let error = notification.object as? Error else { return }
           statusView?.configure(with: .failed(error: error))
       }
        
}
