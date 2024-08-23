//
//  PhotosBackupViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/22.
//

import UIKit
import Photos

class PhotosBackupViewController: LexarViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        
        createUI()
    }
    
    func createUI() {
        titleView.rightBarType = .r_exit_setting
        titleView.leftBarType = .l_back
        titleView.title = "Photos Backup"
        view.addSubview(titleView)
        
        
        let bbb = UIButton()
        bbb.setTitle("p h o t o", for: .normal)
        bbb.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        bbb.addTarget(self, action: #selector(selectPhoto), for: .touchUpInside)
        view.addSubview(bbb)
        bbb.snp.makeConstraints { make in
            make.top.equalTo(titleView.snp.bottom).offset(24)
            make.size.equalTo(CGSize(width: 160, height: 40))
        }
        
        
    }
    
    @objc func selectPhoto() {
        let xxx = AlbumCollectionViewController()
        xxx.modalPresentationStyle = .fullScreen
        self.present(xxx, animated: true)
    }
    
    
}
