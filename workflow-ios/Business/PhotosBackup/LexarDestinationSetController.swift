//
//  LexarDestinationSetController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/23.
//

import UIKit
import ProgressHUD
import Photos

class LexarDestinationSetController: LexarViewController {
    
    private let stepper = LexarStepperView()
    private var selectedAlbumsWithAssets: [Album] = []
    
    let selectDrive = LexarSelectDriveView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
    let selectPhotos = LexarSelectPhotosView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
    let setup = LexarBackupSetupView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
    
    // data
    private var diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)

    override func viewDidLoad() {
        super.viewDidLoad()

        createSubViews()
    }
    
    private func createSubViews() {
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
        
        setup.setRulesClosure = { [self] in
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
                setup.tableView.reloadData()
            }
            ruleSelect.modalPresentationStyle = .overFullScreen
            self.present(ruleSelect, animated: true) {
            }
        }
        setup.finishClosure = { [self] in
            // 完成初始化设置
            let kv = LexarMMKVManager.shared.MMKV_Module_Files()
            kv.set(true, forKey: Module_FilesManager_keys.k_photos_backup_setFinish)
            // TODO
            /*
             存储 盘url
             存储 选中的相册
             */
//            for item in selectedAlbumsWithAssets {
//                print(message: item.localIdentifier)
//                autoreleasepool {
//                    if let album = LXPhotosAccess.shared.fetchAlbum(with: item.localIdentifier) {
//                        print("找到相册: \(album.localizedTitle ?? "未知相册")")
//                        
//                        let newPhotos = PhotosBackupActions().fetchNewPhotos(from: album)
//                        //                    PhotosBackupActions().backupPhotosToUSB(newPhotos, forAlbum: album, diskPath: diskInfo.path)
//                        if diskInfo.path.startAccessingSecurityScopedResource() {
//                            PhotosBackupActions().backupAlbumToUSB(album: album, usbURL: diskInfo.path) { filename, single, all in
//                                print(message: "filename: \(filename), single:\(single), all : \(all)")
//                            } completion: { complete, error in
//                                if !complete {
//                                    print(message: "complete With error \(String(describing: error?.localizedDescription))")
//                                } else {
//                                    print(message: complete)
//                                }
//                            }
//                        }
//                        
//                    } else {
//                        print("未找到指定的相册")
//                    }
//                }
//            }
            
//            for item in selectedAlbumsWithAssets
//            {
//                print(message: item.localIdentifier)
//                if let album = LXPhotosAccess.shared.fetchAlbum(with: item.localIdentifier) {
//                    let rootURL = diskInfo.findRootDirectory()
//                    
//                    // TODO:Comic
//                    if rootURL.startAccessingSecurityScopedResource() {
//                        LXPhonePhotoBackupManager.shared.backupAlbumToSSD(album: album, usbURL: rootURL,
//                                                                          progressHandler: { file, progress, total in
//                            print("Backing up \(file): \(progress * 100)% complete of \(total) items")
//                            // Update a progress bar or other UI elements here
//                            // 更新进度
//                        },
//                                                                          completion: { success, error in
//                            if let error = error {
//                                print("Backup failed with error: \(error)")
//                            } else if success {
//                                print("Backup completed successfully")
//                                // Update the UI to reflect the backup is complete
//                            }
//                        })
//                    }
//                    else
//                    {
//                        
//                    }
//                    
//                }
//            }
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
        
        stepper.configureScrollView(with: [selectDrive, selectPhotos, setup], titles: ["Backup Destination", "Select Phone Albums", "Backup Setup"])
        
        print(message: "")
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
                    let rootBackupUrl = diskInfo.generateBackupDirectoryPath(subpath: "Lexar Photos Backup/iPhone15")
                    let bookmarkData = try rootBackupUrl.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
                    mmkv.set(bookmarkData, forKey: Module_FilesManager_keys.k_photos_backup_disk_url)
                    mmkv.set(diskInfo.diskName, forKey: Module_FilesManager_keys.k_photos_backup_disk_name)
                } catch {
                    print(message: "diskinfo encode error : \(error.localizedDescription)")
                }
//                selectDrive.configNextButtonStatus(enable: true)
                selectDrive.updateSelectDriveButton(title: diskInfo.diskName, enabled: true)
            }
        }
    }
}
