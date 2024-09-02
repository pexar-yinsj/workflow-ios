//
//  PhotosBackupViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/22.
//

import UIKit
import Photos

class PhotosBackupViewController: LexarViewController {
    
    var desUrl: URL!
    var albums: [Album] = []
    
    var disconnectView = PhotosBackupNotConnectView()

    override func viewDidLoad() {
        super.viewDidLoad()
        
        createUI()
    }
    
    func createUI() {
        titleView.rightBarType = .r_exit_setting
        titleView.leftBarType = .l_back
        titleView.title = "Photos Backup"
        view.addSubview(titleView)
        
        if desUrl.startAccessingSecurityScopedResource() {
            
        } else {
            
        }
        
    }
    
    
}

extension PhotosBackupViewController {
    
}
