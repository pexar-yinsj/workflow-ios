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

class LexarDestinationSetController: LexarViewController {
    
   
    private var selectedAlbumsWithAssets: [Album] = []
    var pageSource: PageSource = .initialSetup // Default value is InitialSetup
    
//    private let stepper = LexarStepperView()
//    let selectDrive = LexarSelectDriveView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
//    let selectPhotos = LexarSelectPhotosView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
//    let setup = LexarBackupSetupView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
    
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
    
    private func createSubViews() {
        switch pageSource {
        case .initialSetup:
            // Initialize all views for initial setup
            view.addSubview(stepper)
            view.addSubview(selectDrive)
            view.addSubview(selectPhotos)
            view.addSubview(backSetupView)
            
            // Add constraints or frame setups here
            createInitialSetupViews()
            
            // TODO:Comic
            stepper.frame = CGRect(x: 0, y: 0, width: kScreenWidth, height: 100)
            selectDrive.frame = CGRect(x: 0, y: 100, width: kScreenWidth, height: kScreenHeight/3)
            selectPhotos.frame = CGRect(x: 0, y: kScreenHeight/3 + 100, width: kScreenWidth, height: kScreenHeight/3)
            backSetupView.frame = CGRect(x: 0, y: kScreenHeight/3 * 2 + 100, width: kScreenWidth, height: kScreenHeight/3)
            
        case .settingPage:
            // Only initialize setup view for setting page
            view.addSubview(backSetupView)
            createSettingPageViews()
        }
    }
    

    
    private func createInitialSetupViews() {
        titleView.leftBarType = .l_back_title
        titleView.rightBarType = .r_exit
        titleView.backClosure = { [self] in
            if stepper.getCurrentPage() <= 0 {
                self.dismiss(animated: true)
            } else {
                stepper.backAction()
            }
        }
        
        selectDrive.selectDriveClosure = { [self] in
            pickDocument()
        }
        selectDrive.selectDriveNextClosure = { [self] in
            stepper.nextAction()
        }
        
        selectPhotos.selectPhotosNextClosure = { [self] assets in
            selectedAlbumsWithAssets = assets
            LXPhotosAccess.shared.photosBackupAlbums_save(selectedAlbumsWithAssets) // 保存用户选择备份的相册
            stepper.nextAction()
        }
        
        backSetupView.setRulesClosure = { [self] in
            let ruleSelect = LexarActionSheetViewController()
            ruleSelect.actionSheetType = .backupRules
            ruleSelect.ruleSelectedClosure = { [self] types in
                let mmkv = LexarMMKVManager().MMKV_Module_Files()
                if types.count > 0 {
                    mmkv.set(Int32(types[0]), forKey: Module_FilesManager_keys.k_photos_backup_rules)
                }
//                if types.count > 1 {
//                    mmkv.set(Int32(types[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
//                }
//                if types.count > 2 {
//                    mmkv.set(Int32(types[2]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
//                }
                backSetupView.tableView.reloadData()
            }
            ruleSelect.modalPresentationStyle = .overFullScreen
            self.present(ruleSelect, animated: true) {
            }
        }
        backSetupView.finishClosure = { [self] in
            // 完成初始化设置
            let kv = LexarMMKVManager.shared.MMKV_Module_Files()
            kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
 
            let rootURL = diskInfo.findRootDirectory()
            
            if rootURL.startAccessingSecurityScopedResource(){
                LXPhonePhotoBackupManager.shared.backupAlbumsToSSD(selectedAlbumsWithAssets: selectedAlbumsWithAssets, usbURL: rootURL, progressHandler: { (assetId, completedAssets, progress) in
                    print("Backup progress: \(progress * 100)%")
                }, completion: { success, error in
                    if success {
                        print("Backup completed successfully!")
                    } else {
                        print("Backup failed with error: \(error?.localizedDescription ?? "Unknown error")")
                    }
                })
            }
            
            // 点完Finish,需要立马跳出当前，LXPhonePhotoBackupManager 异步处理备份，
            self.dismiss(animated: true) {
                // TODO:comic
            }
            
        }
        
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
    
    
    private func createSettingPageViews() {
        titleView.leftBarType = .l_back_title
        titleView.title = "Backup Setup"
        titleView.rightBarType = .r_exit
        titleView.backgroundColor = .white
        titleView.backClosure = { [self] in
            if stepper.getCurrentPage() <= 0 {
                self.dismiss(animated: true)
            } else {
                stepper.backAction()
            }
        }
        
        backSetupView.frame = CGRect(x: 0, y: titleView.y + titleView.height, width: self.view.width, height: self.view.height - (titleView.y + titleView.height))
        
        backSetupView.setRulesClosure = { [self] in
            let ruleSelect = LexarActionSheetViewController()
            ruleSelect.actionSheetType = .backupRules
            ruleSelect.ruleSelectedClosure = { [self] types in
                let mmkv = LexarMMKVManager().MMKV_Module_Files()
                if types.count > 0 {
                    mmkv.set(Int32(types[0]), forKey: Module_FilesManager_keys.k_photos_backup_rules)
                }
//                if types.count > 1 {
//                    mmkv.set(Int32(types[1]), forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
//                }
//                if types.count > 2 {
//                    mmkv.set(Int32(types[2]), forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
//                }
                backSetupView.tableView.reloadData()
            }
            ruleSelect.modalPresentationStyle = .overFullScreen
            self.present(ruleSelect, animated: true) {
            }
        }
        backSetupView.finishClosure = { [self] in
            // 完成初始化设置
            let kv = LexarMMKVManager.shared.MMKV_Module_Files()
            kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
 
            let rootURL = diskInfo.findRootDirectory()
            
            if rootURL.startAccessingSecurityScopedResource(){
                LXPhonePhotoBackupManager.shared.backupAlbumsToSSD(selectedAlbumsWithAssets: selectedAlbumsWithAssets, usbURL: rootURL, progressHandler: { (assetId, completedAssets, progress) in
                    print("Backup progress: \(progress * 100)%")
                }, completion: { success, error in
                    if success {
                        print("Backup completed successfully!")
                    } else {
                        print("Backup failed with error: \(error?.localizedDescription ?? "Unknown error")")
                    }
                })
            }
            
            // 点完Finish,需要立马跳出当前，LXPhonePhotoBackupManager 异步处理备份，
            self.dismiss(animated: true) {
                // TODO:comic
            }
            
        }
        backSetupView.selectBackupAlbumClosure = {
            let selectPhotoVC = LXSelectSystemPhotoAlbumsVC()
            selectPhotoVC.modalPresentationStyle = .fullScreen
            self.present(selectPhotoVC, animated: true)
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
            if let diskInfor = loadDiskSize(url: url) {
                diskInfo = diskInfor
                let mmkv = LexarMMKVManager().MMKV_Module_Files()
                do {
                    // TODO:Comic
                    let rootBackupFolerName = LXPhonePhotoBackupManager.shared.generateBackupFolderName()
                    let rootBackupUrl = diskInfo.generateBackupDirectoryPath(subpath: rootBackupFolerName)
                    let bookmarkData = try rootBackupUrl.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
                    mmkv.set(bookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_disk_url)
                    mmkv.set(diskInfo.diskName, forKey: Module_FilesManager_keys.k_photos_backup_disk_name)
                    mmkv.set(rootBackupFolerName, forKey: Module_FilesManager_keys.k_photos_backup_main_folder_name)
                } catch {
                    print(message: "diskinfo encode error : \(error.localizedDescription)")
                }
                selectDrive.updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
            }
        }
    }
}
