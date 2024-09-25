//
//  BackupListViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/14.
//

import UIKit

class BackupListViewController: LexarViewController ,UIGestureRecognizerDelegate{
    
    var mediaItems: [MediaItem] = []
    var desUrl: URL = URL(string: "-")!
    
    var backupstatus: BackupState = .unknown

    private var statusView: PhotosBackupStatusView?
    private var mediaListView: LXPhoneMediaListView?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.cancelEdge = true
        createSubViews()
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
        // 确定视图的位置和大小
        mediaListView = LXPhoneMediaListView(frame: CGRectMake(0, self.statusView!.y + self.statusView!.height, self.view.width, self.view.height - self.statusView!.y - self.statusView!.height),viewType: .normal)
        
        if let mediaListView = mediaListView {
            // 添加到视图控制器的视图中
            view.addSubview(mediaListView)
        }
        
        mediaListView?.didSelectItemClosure = { indexPath in
            print(message: "PhotosListViewController.didSelectItemClosure : \(indexPath)")
        }

        // 如果需要改变过滤类型
        mediaListView?.changeFilterType(to: .filter_view_day)
    }
    
    
    /// 设置备份状态栏视图
    private func setupStatusView() {
        let safeInsets = AppDelegate.getSafeAreaInsets()
        statusView = PhotosBackupStatusView(frame:CGRectMake(12, safeInsets!.top + kUIStatusBarHeight , self.view.width - 24, 56))
        
        if let statusView = statusView {
            // 添加到视图控制器的视图中
            view.addSubview(statusView)
        }
        
        let tapStatusViewGesture = UITapGestureRecognizer(target: self, action: #selector(handleTapStatusView(_:)))
        statusView?.isUserInteractionEnabled = true
        statusView?.addGestureRecognizer(tapStatusViewGesture)

        statusView?.statusViewActionClosure = { status in
            print(message: "statusView did clicked")
        }
        
        statusView?.configure(with: .newItemsChecking)
        
    }
    
    @objc func handleTapStatusView(_ sender: UITapGestureRecognizer) {
        print(message: "[BackupListViewController-handleTapStatusView]")
        // TODO:Comic
    }
}

