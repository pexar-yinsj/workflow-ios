//
//  PhotosBackupViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/22.
//

import UIKit
import Photos

class PhotosBackupViewController: LexarViewController {
    
    var isStale: Bool = false // 存储的 url 是否过期
    var isBackupSSDAcessable: Bool = false // 备份的 SSD是否能访问
    
    var desUrl: URL!
    var albums: [Album] = []
        
    var disconnectView: PhotosBackupNotConnectView?
    
    private let connectView = UIView()
    
    private let statusContainerView = UIView()
    private let statusView = PhotosBackupStatusView()
    
    private let bottomContainerView = UIView()
    private var slideMenu = ItemsSlideMenu(frame: CGRect(x:0, y: 0, width:kScreenWidth, height: 34), titles:[], childControllers:[])
    
    
    private let itemSize = floor((kScreenWidth - (22 + 24) * 2 ) / 3)
    
    private let fileManager = FileManager.default

    override func viewDidLoad() {
        super.viewDidLoad()
        
        createSubViews()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // 记录页面访问跟踪
        AppStateManager.shared.visitPage(.photoAlbumBackup)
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
    /// 设置备份状态栏视图
    private func setupStatusView() {
        let tapStatusViewGesture = UITapGestureRecognizer(target: self, action: #selector(handleTapStatusView(_:)))
        statusContainerView.isUserInteractionEnabled = true
        statusContainerView.addGestureRecognizer(tapStatusViewGesture)
        
        connectView.addSubview(statusContainerView)
        statusContainerView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(24)
        }
        
        statusContainerView.addSubview(statusView)
        statusView.statusViewActionClosure = { status in
            print(message: "statusView did clicked")
        }
        statusView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        statusView.configure(with: .newItemsChecking)
    }
    
    private func setupConnectView() {
        connectView.addSubview(bottomContainerView)
        bottomContainerView.snp.makeConstraints { make in
            make.left.right.bottom.equalToSuperview()
            make.top.equalTo(statusContainerView.snp.bottom)
        }
        
        let titles = ["Backup Drive","Phone"]
        var arr:Array<PhotosListViewController> = []
        
        let vc1 = PhotosListViewController()
        vc1.listType = .drive
        arr.append(vc1)
        
        let vc2 = PhotosListViewController()
        vc2.listType = .phone
        self.addChild(vc2)
        arr.append(vc2)
        
        vc1.desUrl = desUrl
        vc2.albums = albums
        
        let menu_height = 34.0
        slideMenu = ItemsSlideMenu(frame: CGRect(x:0, y: 0, width:kScreenWidth, height: menu_height), titles:titles, childControllers:arr)
        slideMenu.backgroundColor = getLexarColor(type: .color_background0)
        slideMenu.titleStyle = .normal
        slideMenu.indicatorStyle = .followText
        slideMenu.font = getLexarFont(type: .font_body_semibold1)
        slideMenu.selectedColor = getLexarColor(type: .color_text0)
        slideMenu.unSelectedColor = getLexarColor(type: .color_text3)
        slideMenu.bottomPadding = 4
        slideMenu.indicatorHeight = 2
        slideMenu.indicatorView.backgroundColor = getLexarColor(type: .color_primary_default)
        slideMenu.bodySuperView = bottomContainerView
//        slideMenu.bodyFrame = CGRect.init(x: 0, y: menu_height , width: kScreenWidth, height: kScreenHeight - menu_height)
        bottomContainerView.addSubview(slideMenu)
    }
    
    private func setupDisconnectView()
    {
        disconnectView = PhotosBackupNotConnectView()
        if let disconnectView = disconnectView {
            view.addSubview(disconnectView)
            
            disconnectView.diskConnectedClosure = {
                // TODO: Handle disk connected action
                disconnectView.removeFromSuperview()
            }
            
            disconnectView.refreshClosure = {
                let kv = LexarMMKVManager.shared.MMKV_Module_Files()
                guard let bookmarkData = kv.data(forKey: Module_FilesManager_keys.k_photos_backup_disk_url) else {
                    return
                }
                // 重新扫描一下 Check if the SSD is accessible
                // TODO:Comic
                if LXExternalSSDMediaAccess.shared.isSSDAccessible(bookmarkData: bookmarkData) {
                    disconnectView.removeFromSuperview()
                }
                else
                {
                    print(message: "Failed to Access SSDAccessible")
                }
            }
            
            disconnectView.changeDriveClosure = {
                //  重新扫描一下
                let desSet = LexarDestinationSetController(pageSource: .initialSetup)
                desSet.modalPresentationStyle = .fullScreen
                self.present(desSet, animated: true)
            }
            
            disconnectView.snp.makeConstraints { make in
                make.left.right.bottom.equalTo(0)
                make.top.equalTo(titleView.snp.bottom).offset(0)
            }
        }
        
    }

    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        slideMenu.bodyFrame = CGRect.init(x: 0, y: 34 , width: kScreenWidth, height: bottomContainerView.height)
    }
    
    private func connectStatusChange(isStale: Bool) {
        if !isStale && isBackupSSDAcessable {
            disconnectView?.removeFromSuperview() // URL没有过期，SSD可以访问，移除连接失败页
        } else {
            // 添加断开连接视图
            setupDisconnectView()
        }
    }
    
    @objc func handleTapStatusView(_ sender: UITapGestureRecognizer) {
        print(message: "[handleTapStatusView]")
        // 视图控制器内的逻辑，例如呈现一个新的视图控制器
        let backListVC = BackupListViewController()
        backListVC.modalPresentationStyle = .fullScreen
        self.present(backListVC, animated: true)
    }
    
}

