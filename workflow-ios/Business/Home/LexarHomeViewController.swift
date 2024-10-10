//
//  LexarHomeViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import UIKit
import MobileCoreServices

extension Notification.Name {
    static let backupProgressUpdated = Notification.Name("backupProgressUpdated")
    static let backupCompleted = Notification.Name("backupCompleted")
    static let backupFailed = Notification.Name("backupFailed")
    static let LXSSDMediaUpdated = Notification.Name("LXSSDMediaUpdated")
    static let LXPhoneMediaUpdated = Notification.Name("LXPhoneMediaUpdated")
}

class LexarHomeViewController: LexarViewController, UIDocumentPickerDelegate {
    // Make `photoBack` a property of LexarHomeViewController
    var photoBack: PhotosBackupViewController?
    private var isPresentingPhotoBack: Bool = false // Track if the photoBack is already being presented

    override func viewDidLoad() {
        super.viewDidLoad()
        initView()
        
        // Initialize the photoBack instance at startup
        photoBack = PhotosBackupViewController()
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
    
    func photosBackupAction() {
        guard let photoBack = photoBack, !isPresentingPhotoBack else {
            print("photoBack instance is nil or already being presented")
            return
        }
        
        // Set the flag to true to avoid presenting multiple times
        isPresentingPhotoBack = true
        
        // Present the PhotosBackupViewController
        photoBack.modalPresentationStyle = .fullScreen
        self.present(photoBack, animated: true, completion: {
            // Reset the flag after presentation is completed
            self.isPresentingPhotoBack = false
            
            // After PhotosBackupViewController has been presented, check if initial setup is required
            if !LXPhonePhotoBackupManager.shared.isBackupSetupFinished() {
                let desSet = LexarDestinationSetController(pageSource: .initialSetup)
                desSet.delegate = photoBack // Set the delegate to photoBack for setup completion handling
                desSet.modalPresentationStyle = .fullScreen
                photoBack.present(desSet, animated: true, completion: nil)
            }
        })
    }
    
//    /// Show PhotosBackupNotConnectView directly on the top-most window
//    func showNoExternalSSDDetected() {
//        // Get the active window scene
//        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
//           let topWindow = windowScene.windows.last {
//            
//            // Create the disconnect view
//            let disconnectView = PhotosBackupNotConnectView()
//            
//            disconnectView.diskConnectedClosure = {
//                print("Disk connected, removing disconnect view.")
//                disconnectView.removeFromSuperview() // Remove the view when the disk is connected
//            }
//            
//            disconnectView.refreshClosure = {
//                print("Refreshing external disk detection...")
//                if LXPhonePhotoBackupManager.shared.isBackupedSSDAccessible() {
//                    print("External SSD is accessible, removing disconnect view.")
//                    disconnectView.removeFromSuperview() // Remove the view if SSD becomes accessible
//                } else {
//                    print("Failed to access SSD")
//                }
//            }
//            
//            disconnectView.changeDriveClosure = {
//                print("Changing drive...")
//                let desSet = LexarDestinationSetController(pageSource: .initialSetup)
//                desSet.modalPresentationStyle = .fullScreen
//                topWindow.rootViewController?.present(desSet, animated: true)
//            }
//            
//            // Add the disconnect view to the top-most window and set constraints
//            topWindow.addSubview(disconnectView)
//            disconnectView.snp.makeConstraints { make in
//                make.left.right.bottom.equalToSuperview()
//                make.top.equalTo(topWindow.safeAreaLayoutGuide.snp.top)
//            }
//        } else {
//            print("Unable to find an active window scene or top window.")
//        }
//    }
}
