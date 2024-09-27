//
//  LexarHomeViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import UIKit
import MobileCoreServices

class LexarHomeViewController: LexarViewController, UIDocumentPickerDelegate {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        initView()
    }
    
    func initView() {
        titleView.rightBarType = .r_none
        titleView.leftBarType = .l_back
        titleView.title = ""
        view.addSubview(titleView)
        
        let img_bg = UIImageView(image: UIImage(named: "homepage_product"))
        img_bg.contentMode = .scaleAspectFill
        view.addSubview(img_bg)
        img_bg.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(titleView.snp.bottom)
            make.bottom.equalTo(0)
        }
        
        let img_lexar = UIImageView(image: UIImage(named: "lexar_home"))
        view.addSubview(img_lexar)
        img_lexar.snp.makeConstraints { make in
            make.left.equalTo(25)
            make.top.equalTo(titleView.snp.bottom)
        }
        
        let ph_button = LexarSupperView()
        ph_button.Lexar_shadow0()
        ph_button.titleString = "Photos Backup"
        ph_button.desString = "Securely back up all phone photos and videos to the external disk"
        ph_button.imgName = "quick_offload"
        view.addSubview(ph_button)
        ph_button.clickClosure = { [self] in
            photosBackupAction()
        }
        ph_button.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-135)
        }
        
        let qk_button = LexarSupperView()
        qk_button.Lexar_shadow0()
        qk_button.titleString = NSLocalizedString("app_filemanager_quick_offload", comment: "")
        qk_button.desString = NSLocalizedString("app_main_function_tip", comment: "")
        qk_button.imgName = "quick_offload"
        view.addSubview(qk_button)
        qk_button.clickClosure = { [self] in
            quickBackAction()
        }
        qk_button.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
//            make.bottom.equalTo(-135)
            make.bottom.equalTo(ph_button.snp.top).offset(-24)
        }
    }
    
    func quickBackAction() {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_local()
        let guide = mmkv.bool(forKey: Module_user_local_keys.k_quick_backup_guide)
        if guide == false {
            let guide = LexarQuickBackGuideController()
            guide.startCompletion = { [self] in
                backupAction()
                mmkv.set(true, forKey: Module_user_local_keys.k_quick_backup_guide)
            }
            guide.modalPresentationStyle = .fullScreen
            self.present(guide, animated: true)
        } else {
            backupAction()
        }
    }
    
    func backupAction() {
        let quickBack = LexarQuickBackController()
        quickBack.modalPresentationStyle = .fullScreen
        self.present(quickBack, animated: true)
    }
    
//    func photosBackupAction() {
//        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//        let finish = kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
//        if finish {// 完成设置
//            let albums = LXPhotosAccess.shared.photosBackupAlbums_get()
//            guard let bookmarkData = kv.data(forKey: Module_FilesManager_keys.k_photos_backup_disk_url) else {
//                return
//            }
//            var url = URL(string: "-")
//            var isStale = false
//            do {
//                url = try URL(resolvingBookmarkData: bookmarkData, options: [.withoutImplicitStartAccessing], relativeTo: nil, bookmarkDataIsStale: &isStale)
//                
//            } catch {
//                // TODO:Comic PhotosBackupNotConnectView
//                print(message: "Failed to resolve bookmark data: \(error.localizedDescription)")
//            }
//            let photoBack = PhotosBackupViewController()
//            photoBack.desUrl = url
//            photoBack.albums = albums ?? []
//            photoBack.isStale = isStale
//            photoBack.modalPresentationStyle = .fullScreen
//            self.present(photoBack, animated: true)
//        } else {// 未设置或者未完成设置
//            let desSet = LexarDestinationSetController(pageSource: .initialSetup)
//            desSet.modalPresentationStyle = .fullScreen
//            self.present(desSet, animated: true)
//        }
//    }
    
    func photosBackupAction() {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        let finish = kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
        
        if finish { // 完成初始设置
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
                    
                    // Safely unwrap 'url' before using it
                    if let resolvedUrl = url {
                        desUrl = LXPhonePhotoBackupManager.shared.generateBackupRootFolderURL(usbURL: resolvedUrl)
                    } else {
                        print("Failed to resolve the URL from bookmark data")
                        return
                    }
                    isSSDAccessable = true
                } catch {
                    // TODO:Comic PhotosBackupNotConnectView
                    print(message: "Failed to resolve bookmark data: \(error.localizedDescription)")
                    return
                }
            }
            
            let photoBack = PhotosBackupViewController()
            photoBack.desUrl = desUrl
            photoBack.albums = albums ?? []
            photoBack.isStale = isStale
            photoBack.isBackupSSDAcessable = isSSDAccessable
            photoBack.modalPresentationStyle = .fullScreen
            self.present(photoBack, animated: true)
            
        
        } else { // 未设置或者未完成设置
            let desSet = LexarDestinationSetController(pageSource: .initialSetup)
            desSet.modalPresentationStyle = .fullScreen
            self.present(desSet, animated: true)
        }
    }
}
