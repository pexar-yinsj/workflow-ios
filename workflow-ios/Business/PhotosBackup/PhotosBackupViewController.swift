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
    
    var desUrl: URL!
    var albums: [Album] = []
    
    var disconnectView = PhotosBackupNotConnectView()
    
    let connectView = UIView()
    
    let statusView = PhotosBackupStatusView()
    
    
    private let itemSize = floor((kScreenWidth - (22 + 24) * 2 ) / 3)
    
    let fileManager = FileManager.default

    override func viewDidLoad() {
        super.viewDidLoad()
        
        createSubViews()
    }
    
    private func createSubViews() {
        titleView.rightBarType = .r_exit_setting
        titleView.leftBarType = .l_back
        titleView.title = "Photos Backup"
        view.addSubview(titleView)
        
        view.addSubview(disconnectView)
        disconnectView.diskConnectedClosure = { 
            // TODO
        }
        disconnectView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(0)
        }
        
        view.addSubview(connectView)
        connectView.backgroundColor = getLexarColor(type: .color_background0)
        connectView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(0)
        }
        
        setupStatusView()
        
        connectStatusChange(isStale: isStale)
    }
    /// 设置备份状态栏视图
    private func setupStatusView() {
        let statusContainerView = UIView()
        connectView.addSubview(statusContainerView)
        statusContainerView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(24)
        }
        
        statusContainerView.addSubview(statusView)
        statusView.statusViewActionClosure = { status in
            if status == .noNewItems {
                UIView.animate(withDuration: 2, delay: 2) {
                    self.statusView.removeFromSuperview()
                    statusContainerView.snp.updateConstraints { make in
                        make.top.equalTo(0)
                    }
                }
            }
        }
        statusView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        statusView.configure(with: .newItemsChecking)
        
        let titles = ["Backup Drive","Phone"]
        var arr:Array<PhotosListViewController> = []
        
        let vc1 = PhotosListViewController()
        vc1.listType = .drive
        self.addChild(vc1)
        arr.append(vc1)
        
        let vc2 = PhotosListViewController()
        vc2.listType = .phone
        self.addChild(vc2)
        arr.append(vc2)
        
        vc1.desUrl = desUrl
        vc2.albums = albums
        
        let menu_height = 34.0
        let menu_startY = statusContainerView.frame.height > 0 ? statusContainerView.frame.maxY : 100
        let slideMenu = ItemsSlideMenu(frame: CGRect(x:0, y: 0, width:kScreenWidth, height: menu_height), titles:titles, childControllers:arr)
        slideMenu.backgroundColor = getLexarColor(type: .color_background0)
        slideMenu.titleStyle = .normal
        slideMenu.indicatorStyle = .followText
        slideMenu.font = getLexarFont(type: .font_body_semibold1)
        slideMenu.selectedColor = getLexarColor(type: .color_text0)
        slideMenu.unSelectedColor = getLexarColor(type: .color_text3)
        slideMenu.bottomPadding = 4
        slideMenu.indicatorHeight = 2
        slideMenu.indicatorView.backgroundColor = getLexarColor(type: .color_primary_default)
        slideMenu.bodySuperView = connectView
        slideMenu.bodyFrame = CGRect.init(x: 0, y: menu_height , width: kScreenWidth, height: kScreenHeight/* - (menu_startY + menu_height + titleView.frame.maxY)*/)
        connectView.addSubview(slideMenu)
        slideMenu.tabScrollView.snp.makeConstraints { make in
            make.top.equalTo(slideMenu.indicatorView.snp.bottom)
            make.left.right.bottom.equalTo(0)
        }
    }
    
    private func connectStatusChange(isStale: Bool) {
        if isStale {
            view.bringSubviewToFront(disconnectView)
        } else {
            view.bringSubviewToFront(connectView)
        }
    }
    
}


