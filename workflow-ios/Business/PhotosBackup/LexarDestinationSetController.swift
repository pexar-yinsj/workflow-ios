//
//  LexarDestinationSetController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/23.
//

import UIKit
import ProgressHUD
import Photos

enum PageSource {
    case initialSetup
    case settingPage
}

protocol LexarDestinationSetControllerDelegate: AnyObject {
    func setupDidFinishSuccessfully()
}

class LexarDestinationSetController: LexarViewController {
    private var selectedAlbumsWithAssets: [Album] = []
    var pageSource: PageSource = .initialSetup // Default value is InitialSetup
    weak var delegate: LexarDestinationSetControllerDelegate? // Add a delegate for callback
        
    // data
    private var diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
    
    
    // Lazy loaded views
    private lazy var stepper: LexarStepperView = {
        let stepper = LexarStepperView()
        return stepper
    }()
    
    private lazy var selectDrive: LexarSelectDriveView = {
        let selectDrive = LexarSelectDriveView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
        return selectDrive
    }()
    
    private lazy var selectPhotos: LexarSelectPhotosView = {
        let selectPhotos = LexarSelectPhotosView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
        return selectPhotos
    }()
      
    private lazy var backSetupView: LexarBackupSetupView = {
        let setup = LexarBackupSetupView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight), source: self.pageSource)
        return setup
    }()
    

    init(pageSource: PageSource) {
         self.pageSource = pageSource
         super.init(nibName: nil, bundle: nil)
     }
     
     required init?(coder: NSCoder) {
         fatalError("init(coder:) has not been implemented")
     }
    
    override func viewDidLoad() {
        super.viewDidLoad()

        createSubViews()
    }
    
//    private func createSubViews() {
//        switch pageSource {
//        case .initialSetup:
//            // Initialize all views for initial setup
//            view.addSubview(stepper)
//            view.addSubview(selectDrive)
//            view.addSubview(selectPhotos)
//            view.addSubview(backSetupView)
//            
//            // Add constraints or frame setups here
//            createInitialSetupViews()
//            
//            // TODO:Comic
//            stepper.frame = CGRect(x: 0, y: 0, width: kScreenWidth, height: 100)
//            selectDrive.frame = CGRect(x: 0, y: 100, width: kScreenWidth, height: kScreenHeight/3)
//            selectPhotos.frame = CGRect(x: 0, y: kScreenHeight/3 + 100, width: kScreenWidth, height: kScreenHeight/3)
//            backSetupView.frame = CGRect(x: 0, y: kScreenHeight/3 * 2 + 100, width: kScreenWidth, height: kScreenHeight/3)
//            
//        case .settingPage:
//            // Only initialize setup view for setting page
//            view.addSubview(backSetupView)
//            createSettingPageViews()
//        }
//    }
//    
//    private func createInitialSetupViews() {
//        titleView.leftBarType = .l_back_title
//        titleView.rightBarType = .r_exit
//        titleView.backClosure = { [self] in
//            if stepper.getCurrentPage() <= 0 {
//                self.dismiss(animated: true)
//            } else {
//                stepper.backAction()
//            }
//        }
//        
//        selectDrive.selectDriveClosure = { [self] in
//            pickDocument()
//        }
//        selectDrive.selectDriveNextClosure = { [self] in
//            stepper.nextAction()
//        }
//        
//        selectPhotos.selectPhotosNextClosure = { [self] assets in
//            selectedAlbumsWithAssets = assets
//            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(selectedAlbumsWithAssets) // 保存用户选择备份的相册
//            stepper.nextAction()
//        }
//        
//        backSetupView.setRulesClosure = { [self] in
//            let ruleSelect = LexarActionSheetViewController()
//            ruleSelect.actionSheetType = .backupRules
//            ruleSelect.ruleSelectedClosure = { [self] types in
//                let mmkv = LexarMMKVManager().MMKV_Module_Files()
//                if types.count > 0 {
//                    mmkv.set(Int32(types[0]), forKey: Module_FilesManager_keys.k_photos_backup_rules)
//                }
////                if types.count > 1 {
////                    mmkv.set(Int32(types[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
////                }
////                if types.count > 2 {
////                    mmkv.set(Int32(types[2]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
////                }
//                backSetupView.tableView.reloadData()
//            }
//            ruleSelect.modalPresentationStyle = .overFullScreen
//         
//            // TODO:Comic 待重构，抽成通用方法
//            self.present(ruleSelect, animated: false) {
//                UIView.animate(withDuration: 0.2, delay: 0.0, options: [], animations: {
//                    ruleSelect.view.alpha = 1.0
//                }, completion: nil)
//            }
//            
//        }
//        backSetupView.finishClosure = { [self] in
//            // 完成初始化设置
//            let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//            kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
//            let rootURL = diskInfo.findRootDirectory()
//            if rootURL.startAccessingSecurityScopedResource(){
//                LXPhonePhotoBackupManager.shared.backupAlbumsToSSD_V2(selectedAlbumsWithAssets: selectedAlbumsWithAssets, usbURL: rootURL, progressHandler: { assetId, overallProgress, backedUp, remaining, speed in
//                    print("[backupAlbumsToSSD] Backing up asset \(assetId)")
//                    print("[backupAlbumsToSSD] Overall Progress: \(overallProgress * 100)%")
//                    print("[backupAlbumsToSSD] Backed up files: \(backedUp)")
//                    print("[backupAlbumsToSSD] Remaining files: \(remaining)")
//                    print("[backupAlbumsToSSD] Real-time copy speed: \(speed) bytes/second")
//                    
//                }) { success, error in
//                    if success {
//                        print("[backupAlbumsToSSD] All albums backed up successfully!")
//                    } else {
//                        print("[backupAlbumsToSSD] Backup failed with error: \(String(describing: error?.localizedDescription))")
//                    }
//                }
//            }
//            
//            // 点完Finish,需要立马跳出当前，LXPhonePhotoBackupManager 异步处理备份，
//            self.dismiss(animated: true) {
//                // TODO:comic
//            }
//            
//        }
//        
//        view.addSubview(stepper)
//        stepper.snp.makeConstraints { make in
//            make.left.right.bottom.equalTo(0)
//            make.top.equalTo(titleView.snp.bottom).offset(32)
//        }
//        
//        stepper.titleChangedClosure = { title in
//            self.titleView.title = title
//        }
//        
//        stepper.configureScrollView(with: [selectDrive, selectPhotos, backSetupView], titles: ["Backup Destination", "Select Phone Albums", "Backup Setup"])
//    }
//    
//    
//    private func createSettingPageViews() {
//        titleView.leftBarType = .l_back_title
//        titleView.title = "Backup Setup"
//        titleView.rightBarType = .r_exit
//        titleView.backgroundColor = .white
//        titleView.backClosure = { [self] in
//            if stepper.getCurrentPage() <= 0 {
//                self.dismiss(animated: true)
//            } else {
//                stepper.backAction()
//            }
//        }
//        
//        backSetupView.frame = CGRect(x: 0, y: titleView.y + titleView.height, width: self.view.width, height: self.view.height - (titleView.y + titleView.height))
//        
//        backSetupView.setRulesClosure = { [self] in
//            let ruleSelect = LexarActionSheetViewController()
//            ruleSelect.actionSheetType = .backupRules
//            ruleSelect.ruleSelectedClosure = { [self] types in
//                let mmkv = LexarMMKVManager().MMKV_Module_Files()
//                if types.count > 0 {
//                    mmkv.set(Int32(types[0]), forKey: Module_FilesManager_keys.k_photos_backup_rules)
//                }
////                if types.count > 1 {
////                    mmkv.set(Int32(types[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
////                }
////                if types.count > 2 {
////                    mmkv.set(Int32(types[2]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
////                }
//                backSetupView.tableView.reloadData()
//            }
//            ruleSelect.modalPresentationStyle = .overFullScreen
//            self.present(ruleSelect, animated: false) {
//                UIView.animate(withDuration: 0.2, delay: 0.0, options: [], animations: {
//                    ruleSelect.view.alpha = 1.0
//                }, completion: nil)
//            }
//        }
//        backSetupView.finishClosure = { [self] in
//            // 完成初始化设置
//            let kv = LexarMMKVManager.shared.MMKV_Module_Files()
//            kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
// 
//            let rootURL = diskInfo.findRootDirectory()
//            if rootURL.startAccessingSecurityScopedResource(){
//                LXPhonePhotoBackupManager.shared.backupAlbumsToSSD_V2(selectedAlbumsWithAssets: selectedAlbumsWithAssets, usbURL: rootURL, progressHandler: { assetId, overallProgress, backedUp, remaining, speed in
//                    print("[backupAlbumsToSSD] Backing up asset \(assetId)")
//                    print("[backupAlbumsToSSD] Overall Progress: \(overallProgress * 100)%")
//                    print("[backupAlbumsToSSD] Backed up files: \(backedUp)")
//                    print("[backupAlbumsToSSD] Remaining files: \(remaining)")
//                    print("[backupAlbumsToSSD] Real-time copy speed: \(speed) bytes/second")
//                    
//                }) { success, error in
//                    if success {
//                        print("[backupAlbumsToSSD] All albums backed up successfully!")
//                    } else {
//                        print("[backupAlbumsToSSD] Backup failed with error: \(String(describing: error?.localizedDescription))")
//                    }
//                }
//            }
//            
//            // 点完Finish,需要立马跳出当前，LXPhonePhotoBackupManager 异步处理备份，
//            self.dismiss(animated: true) {
//                // TODO:comic
//            }
//            
//        }
//        backSetupView.selectBackupAlbumClosure = {
//            let selectPhotoVC = LXSelectSystemPhotoAlbumsVC()
//            selectPhotoVC.modalPresentationStyle = .fullScreen
//            selectPhotoVC.selectAlbumsClosure = {
//                self.backSetupView.tableView.reloadData()
//            }
//            self.present(selectPhotoVC, animated: true)
//        }
//        
//    }
    
    private func createSubViews() {
        switch pageSource {
        case .initialSetup:
            view.addSubview(stepper)
            view.addSubview(selectDrive)
            view.addSubview(selectPhotos)
            view.addSubview(backSetupView)
            setupStepper()
            configureStepperViews()
        case .settingPage:
            view.addSubview(backSetupView)
            configureBackSetupView()
        }
    }
    
    private func setupStepper() {
        titleView.leftBarType = .l_back_title
        titleView.rightBarType = .r_exit
        
        titleView.backClosure = { [self] in
            if stepper.getCurrentPage() <= 0 {
                self.dismiss(animated: true)
            } else {
                stepper.backAction()
            }
        }
    }
    
    private func configureStepperViews() {
        configureStepperActions()
        configureBackSetupViewActions()
        
        view.addSubview(stepper)
        stepper.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(32)
        }
        
        stepper.titleChangedClosure = { title in
            self.titleView.title = title
        }
        
        stepper.configureScrollView(with: [selectDrive, selectPhotos, backSetupView], titles: ["Backup Destination", "Select Phone Albums", "Backup Setup"])
    }
    
    private func configureBackSetupView() {
        configureBackSetupViewActions()
        backSetupView.frame = CGRect(x: 0, y: titleView.y + titleView.height, width: self.view.width, height: self.view.height - (titleView.y + titleView.height))
    }
    
    // Extract common logic for configuring stepper actions
    private func configureStepperActions() {
        selectDrive.selectDriveClosure = { [self] in
            pickDocument()
        }
        
        selectDrive.selectDriveNextClosure = { [self] in
            stepper.nextAction()
        }
        
        selectPhotos.selectPhotosNextClosure = { [self] assets in
            selectedAlbumsWithAssets = assets
            LXPhonePhotoBackupManager.shared.storeUserSelectedPhotosBackupAlbums(selectedAlbumsWithAssets) // 保存用户选择备份的相册
            stepper.nextAction()
        }
    }

    // Extract common logic for backSetupView's actions
    private func configureBackSetupViewActions() {
        backSetupView.setRulesClosure = { [self] in
            presentRuleSelection()
        }
        
        backSetupView.finishClosure = { [self] in
            handleFinishSetup()
        }
        
        backSetupView.selectBackupAlbumClosure = {
            let selectPhotoVC = LXSelectSystemPhotoAlbumsVC()
            selectPhotoVC.modalPresentationStyle = .fullScreen
            selectPhotoVC.selectAlbumsClosure = {
                self.backSetupView.tableView.reloadData()
            }
            self.present(selectPhotoVC, animated: true)
        }
    }
    
    // Public method to handle the finish setup logic
    private func handleFinishSetup() {
        // 完成初始化设置
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
        print(message: "[加载顺序测试] --handleFinishSetup--k_photos_backup_setFinish == true")
       
        // 设置完成 TODO:Comic
        self.delegate?.setupDidFinishSuccessfully()
        
        let rootURL = diskInfo.findRootDirectory()
        if rootURL.startAccessingSecurityScopedResource() {
            LXPhonePhotoBackupManager.shared.backupAlbumsToSSD_V2(
                selectedAlbumsWithAssets: selectedAlbumsWithAssets,
                usbURL: rootURL,
                progressHandler: { assetId, overallProgress, backedUp, remaining, speed in
                    print("[backupAlbumsToSSD] Backing up asset \(assetId)")
                    print("[backupAlbumsToSSD] Overall Progress: \(overallProgress * 100)%  backuped:\(backedUp) remaining:\(remaining)")
                    
                    // Post progress update notification
                    NotificationCenter.default.post(name: .backupProgressUpdated, object: nil, userInfo: [
                        "overallProgress": overallProgress,
                        "backedUp": backedUp,
                        "remaining": remaining,
                        "speed": speed
                    ])
                    
                }, completion: { success, error in
                    if success {
                        print("[backupAlbumsToSSD] All albums backed up successfully!")
                        NotificationCenter.default.post(name: .backupCompleted, object: nil)
                    } else {
                        print("[backupAlbumsToSSD] Backup failed with error: \(String(describing: error?.localizedDescription))")
                        NotificationCenter.default.post(name: .backupFailed, object: error)
                    }
                }
            )
        }

        self.dismiss(animated: true) {
            // Notify delegate
//            self.delegate?.setupDidFinishSuccessfully()
        }
    }
    
    // Present rule selection sheet
    private func presentRuleSelection() {
        let ruleSelect = LexarActionSheetViewController()
        ruleSelect.actionSheetType = .backupRules
        ruleSelect.ruleSelectedClosure = { [self] types in
            let mmkv = LexarMMKVManager().MMKV_Module_Files()
            if types.count > 0 {
                mmkv.set(Int32(types[0]), forKey: Module_FilesManager_keys.k_photos_backup_rules)
            }
            backSetupView.tableView.reloadData()
        }
        ruleSelect.modalPresentationStyle = .overFullScreen
        self.present(ruleSelect, animated: false) {
            UIView.animate(withDuration: 0.2, delay: 0.0, options: [], animations: {
                ruleSelect.view.alpha = 1.0
            }, completion: nil)
        }
    }
}

extension LexarDestinationSetController: UIDocumentPickerDelegate {
    private func pickDocument() {
        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
        documentPicker.delegate = self
        self.present(documentPicker, animated: true, completion: nil)
    }
    
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        
        if url.startAccessingSecurityScopedResource() {
            defer {
                url.stopAccessingSecurityScopedResource()
            }
            
            // Try to access the SSD and check if it's accessible using the bookmark data
            let mmkv = LexarMMKVManager().MMKV_Module_Files()
            do {
                if let diskInfo = loadDiskSize(url: url) {
                    self.diskInfo = diskInfo
                    
                    let rootBackupFolderName = LXPhonePhotoBackupManager.shared.generateBackupFolderName()
                    let backupDiskURL = diskInfo.findRootDirectory()
                    let backupRootURLbackupRootURL = LXPhonePhotoBackupManager.shared.createOrRetrieveBackupFolderInSSD(usbURL: backupDiskURL)
                    
                    // Create bookmark data for the selected SSD path
                    let backupDiskBookmarkData = try backupDiskURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
                    
                    let backupRootURLBookmarkData = try backupRootURLbackupRootURL.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
                    
                    // Check if SSD is accessible using the bookmark data
                    if LXExternalSSDMediaAccess.shared.isSSDAccessible(bookmarkData: backupDiskBookmarkData) {
                        // Save the bookmark data and disk info
                        mmkv.set(backupDiskBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_disk_url)
                        mmkv.set(backupRootURLBookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_root_url)
                        mmkv.set(diskInfo.diskName, forKey: Module_FilesManager_keys.k_photos_backup_disk_name)
                        mmkv.set(rootBackupFolderName, forKey: Module_FilesManager_keys.k_photos_backup_main_folder_name)
                        
                        // Update the drive selection button
                        selectDrive.updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
                    } else {
                        print("SSD is not accessible.")
                        // You may want to show an alert or handle this error
                    }
                }
            } catch {
                print("Error creating bookmark data or loading disk info: \(error.localizedDescription)")
            }
        }
    }
}
