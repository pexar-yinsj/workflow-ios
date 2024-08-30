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
    private var diskInfo = LexarDiskInfo(name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)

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
            photosBackupAlbums_save(selectedAlbumsWithAssets) // 保存用户选择备份的相册
            stepper.nextAction()
        }
        
        setup.setRulesClosure = { [self] in
            let ruleSelect = LexarActionSheetViewController()
            ruleSelect.actionSheetType = .backupRules
            ruleSelect.ruleSelectedClosure = { [self] type in
                let mmkv = LexarMMKVManager().MMKV_Module_Files()
                mmkv.set(type.rawValue, forKey: Module_FilesManager_keys.k_photos_backup_rules)
                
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
            for item in selectedAlbumsWithAssets {
                print(message: item.localIdentifier)
                
                if let album = fetchAlbum(with: item.localIdentifier) {
                    print("找到相册: \(album.localizedTitle ?? "未知相册")")
                    
                    let newPhotos = fetchNewPhotos(from: album)
                    print("新增照片数量: \(newPhotos.count)")
                    // 在这里对 newPhotos 进行操作，例如备份到 U 盘
                    backupPhotosToUSB(newPhotos, forAlbum: album)
                } else {
                    print("未找到指定的相册")
                }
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
    
    
    
    // 获取相册中新增加的照片
    func fetchNewPhotos(from album: PHAssetCollection) -> [PHAsset] {
        let fetchOptions = PHFetchOptions()
        
        // 设置时间过滤条件，从上次备份的时间开始
        if let lastBackupDate = UserDefaults.standard.object(forKey: "lastBackupDate") as? Date {
            fetchOptions.predicate = NSPredicate(format: "creationDate > %@", lastBackupDate as NSDate)
        }
        
        // 获取相册中的新照片
        let assets = PHAsset.fetchAssets(in: album, options: fetchOptions)
        return assets.objects(at: IndexSet(0..<assets.count))
    }
    
    // 备份照片到指定的U盘路径
    func backupPhotosToUSB(_ photos: [PHAsset], forAlbum album: PHAssetCollection) {
        if diskInfo.path.startAccessingSecurityScopedResource() {
            let fileManager = FileManager.default
            
            for asset in photos {
                let resourceManager = PHAssetResourceManager.default()
                let options = PHAssetResourceRequestOptions()
                options.isNetworkAccessAllowed = true
                
                let resources = PHAssetResource.assetResources(for: asset)
                for resource in resources {
                    let fileURL = diskInfo.path.appendingPathComponent("\(album.localizedTitle ?? "Unknown Album")/\(resource.originalFilename)")
                    let directoryURL = fileURL.deletingLastPathComponent()
                    
                    // Ensure directory exists
                    if !fileManager.fileExists(atPath: directoryURL.path) {
                        do {
                            try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true, attributes: nil)
                        } catch {
                            print("创建目录失败: \(error)")
                            continue
                        }
                    }
                    
                    // 使用 iostream 进行数据传输
                    resourceManager.requestData(for: resource, options: options) { data in
                        guard let outputStream = OutputStream(url: fileURL, append: false) else {
                            print("无法创建输出流：\(fileURL.path)")
                            return
                        }

                        outputStream.open()
                        let bytesWritten = data.withUnsafeBytes { (unsafeBufferPointer: UnsafeRawBufferPointer) -> Int in
                            guard let baseAddress = unsafeBufferPointer.baseAddress else {
                                return -1
                            }
                            let pointer = baseAddress.assumingMemoryBound(to: UInt8.self)
                            return outputStream.write(pointer, maxLength: data.count)
                        }
                        
                        outputStream.close()

                        if bytesWritten < 0 {
                            print(message: "备份失败：\(outputStream.streamError?.localizedDescription ?? "未知错误")")
                        } else {
                            print(message: "备份成功: \(fileURL.path)")
                        }
                    } completionHandler: { error in
                        print(message: "completionHandler: \(String(describing: error?.localizedDescription))")
                    }

                }
            }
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
        ProgressHUD.animate()
        fixItemsSize(url: url)
        ProgressHUD.dismiss()
    }
    
    func fixItemsSize(url: URL) {
        var name: String = "", format: String = "", total: Int64 = 0, available: Int64 = 0
        do {
            let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey,
                                                                  .volumeTypeNameKey,
                                                                  .volumeTotalCapacityKey,
                                                                  .volumeAvailableCapacityKey])
            if let volumeName = resourceValues.localizedName {
                name = volumeName
            }
            if let volumeTypeName = resourceValues.volumeTypeName {
                format = volumeTypeName
            }
            if let totalCapacity = resourceValues.volumeTotalCapacity {
                total = Int64(totalCapacity)
            }
            if let availableCapacity = resourceValues.volumeAvailableCapacity {
                available = Int64(availableCapacity)
            }
        } catch {
            print(message: "获取资源值出错：\(error.localizedDescription)")
            LexarAlertController.alert("", message: NSLocalizedString("do_not_select_icloud", comment: ""))
            return
        }
        
        if format.lowercased() == "ntfs" {
            LexarAlertController.alert("", message: "Unsupported file system, Please use FAT32 or exFAT.")
            return
        }
        
        diskInfo = LexarDiskInfo(name: name, path: url, format: format, total: total, available: available, isSourceUrl: false)
        
        let mmkv = LexarMMKVManager().MMKV_Module_Files()
        mmkv.set(diskInfo.path.absoluteString, forKey: Module_FilesManager_keys.k_photos_backup_disk_url)
        selectDrive.configNextButtonStatus(enable: true)
    }
}
