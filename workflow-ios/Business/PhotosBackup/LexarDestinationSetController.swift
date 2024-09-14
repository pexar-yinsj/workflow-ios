//
//  LexarDestinationSetController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/23.
//

import UIKit
import ProgressHUD

class LexarDestinationSetController: LexarViewController {
    
    private let stepper = LexarStepperView()
    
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
        
        selectPhotos.selectPhotosNextClosure = { [self] in
            stepper.nextAction()
        }
        
        setup.setRulesClosure = { [self] in
            AlertAction()
        }
        setup.finishClosure = { [self] in
            stepper.nextAction()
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
    
    private func AlertAction() {
        let ruleSelect = LexarActionSheetViewController()
        ruleSelect.actionSheetType = .backupRules
        ruleSelect.ruleSelectedClosure = { [self] type in
            setup.tableView.reloadData()
        }
        ruleSelect.modalPresentationStyle = .overFullScreen
        self.present(ruleSelect, animated: true) {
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
        var volumeId: NSObject?
        var mainVolumeName: String = "", name: String = "", format: String = "", total: Int64 = 0, available: Int64 = 0
        do {
            let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey,
                                                                  .volumeTypeNameKey,
                                                                  .volumeTotalCapacityKey,
                                                                  .volumeAvailableCapacityKey,
                                                                  .volumeNameKey,
                                                                  .volumeIdentifierKey,
                                                                  .volumeIsRemovableKey])
           
            if let volumeIdentifier: NSObject = resourceValues.volumeIdentifier as? NSObject {
                volumeId = volumeIdentifier
            }
            
            if let volumeName = resourceValues.volumeName {
                mainVolumeName = volumeName
            }
            
            if let localizedName = resourceValues.localizedName {
                name = localizedName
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
            
            // 检查是否为可移除卷，并且没有父目录，即为根目录
            if let isRemovable = resourceValues.volumeIsRemovable,!isRemovable {
                print(message: "选择了非外接硬盘")
                LexarAlertController.alert("", message: "Unsupported Volume, Please choose external drive.")
                return
            }
            print(message: "[DestinationSet] 磁盘信息：volumeName:\(mainVolumeName) localizedName:\(name)")
            
        } catch {
            print(message: "获取资源值出错：\(error.localizedDescription)")
            LexarAlertController.alert("", message: NSLocalizedString("do_not_select_icloud", comment: ""))
            return
        }
        
        if format.lowercased() == "ntfs" {
            LexarAlertController.alert("", message: NSLocalizedString("file_manager_backup_drive_unsupported", comment: ""))
            return
        }
        
        diskInfo = LexarDiskInfo(diskId: volumeId ?? NSObject(), diskName: mainVolumeName, name: name, path: url, format: format, total: total, available: available, isSourceUrl: false)
        print(message: diskInfo)
    }
}
