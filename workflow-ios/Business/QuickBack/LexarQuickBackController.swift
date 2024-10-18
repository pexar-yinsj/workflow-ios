//
//  LexarQuickBackController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/26.
//

import UIKit
import ProgressHUD

private struct cellID {
    static let CellID_disk = "CellID_disk"
}


protocol LexarQuickBackControllerDelegate: AnyObject {
    func didRequestCleanupQuickBackup()
}

class LexarQuickBackController: LexarViewController {
    
    // 声明 delegate 属性，weak 以避免循环引用
    weak var delegate: LexarQuickBackControllerDelegate?
    
    private let sectionTitles = [NSLocalizedString("app_filemanager_source", comment: ""), NSLocalizedString("app_filemanager_destination", comment: "")]
    
    private lazy var infoItems:Array = {
        let diskInfo_s = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
        let diskInfo_d = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: false)
        diskInfo_d.isSourceUrl = false
        let array = [diskInfo_s, diskInfo_d]
        return array
    }()
    
    var tableView: UITableView?
    var startBackUp: UIButton?
    
    private var isSRC_URL = false // 记录src url tmp
    
    private var source_setted = false
    private var destination_setted = false
    
    private var source_cell_isloading = false
    private var destination_cell_isloading = false
    
    private var isDocumentPickerPresented = false

    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
        createUI()
        NotificationCenter.default.addObserver(self, selector: #selector(quickBackReloadView), name: Notification.Name("LexarQuickBackNotification"), object: nil)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // 记录页面访问跟踪
        AppStateManager.shared.visitPage(.quickBackup)
    }
        
    func createUI() {
        titleView.rightBarType = .r_exit_setting
        titleView.leftBarType = .l_back
        titleView.title = NSLocalizedString("app_filemanager_quick_offload", comment: "")
        titleView.dismissClosure = { [weak self] in
            guard let self = self else { return }
            
            // TODO:Comic 增加弹框确认
//            if LXPhonePhotoBackupManager.shared.getCurrentBackupStatus() == .backuping {
//                // Show confirmation alert if a backup is in progress
////                self.showExitConfirmationAlert()
//            } else {
//                // 调用 delegate 来执行清理操作
//                self.clearQuickBackupResources()
//                self.delegate?.didRequestCleanupQuickBackup()
//            }
            
            self.clearQuickBackupResources()
            self.delegate?.didRequestCleanupQuickBackup()
        }
        
        view.addSubview(titleView)
        
        // 初始化并添加 startBackUp 按钮
        startBackUp = getLexarPriaryButton(title: NSLocalizedString("file_manager_backup", comment: ""), sizeType: .s_large)
        startBackUp?.addTarget(self, action: #selector(backupAction), for: .touchUpInside)
        startBackUp?.isEnabled = false
        if let startBackUp = startBackUp {
            view.addSubview(startBackUp)
            startBackUp.snp.makeConstraints { make in
                make.left.equalTo(24)
                make.right.equalTo(-24)
                make.bottom.equalTo(-34)
                make.height.equalTo(52)
            }
        }
        
        // 初始化并添加 tableView
        tableView = UITableView(frame: .zero, style: .grouped)
        tableView?.register(LexarDiskInfoCell.self, forCellReuseIdentifier: cellID.CellID_disk)
        tableView?.backgroundColor = getLexarColor(type: .color_background0)
        tableView?.delegate = self
        tableView?.dataSource = self
        tableView?.separatorStyle = .none
        tableView?.isScrollEnabled = false
        tableView?.estimatedRowHeight = 90
        tableView?.separatorInset = .zero
        if let tableView = tableView {
            view.addSubview(tableView)
            tableView.snp.makeConstraints { make in
                make.left.equalTo(24)
                make.right.equalTo(-57)
                make.top.equalTo(titleView.snp.bottom).offset(0)
                make.bottom.equalTo(startBackUp?.snp.top ?? view.snp.bottom)
            }
        }
        
        let stepImg = UIImageView(image: UIImage(named: "step_icon"))
        view.addSubview(stepImg)
        stepImg.snp.makeConstraints { make in
            make.right.equalTo(-24)
            make.top.equalTo(titleView.snp.bottom).offset(105)
            make.size.equalTo(CGSizeMake(14, 160))
        }
    }
     
    @objc func backupAction() {
        let setname = LexarActionSheetViewController()
        setname.actionSheetType = .setFolderName
        setname.item_from = infoItems[0]
        setname.item_to = infoItems[1]
        setname.modalPresentationStyle = .overFullScreen
       
        // 弹出动体验优化
        setname.view.alpha = 0
        self.present(setname, animated: false) {
            UIView.animate(withDuration: 0.2, delay: 0.0, options: [], animations: {
                setname.view.alpha = 1.0
            }, completion: nil)
        }
        
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: Notification.Name("LexarQuickBackNotification"), object: nil)
        
        print(message: "[LexarQuickBackController]  -- deinit")
    }
    
    func clearQuickBackupResources()
    {
        disconnectView?.removeFromSuperview()
        disconnectView = nil
        
        // 移除 tableView 和 startBackUp 并释放内存
        tableView?.removeFromSuperview()
        tableView = nil

        startBackUp?.removeFromSuperview()
        startBackUp = nil
        
        NotificationCenter.default.removeObserver(self, name: Notification.Name("LexarQuickBackNotification"), object: nil)
    }
}

extension LexarQuickBackController: UITableViewDelegate,UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 1
    }
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 2
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        let cell = tableView.dequeueReusableCell(withIdentifier: cellID.CellID_disk) as! LexarDiskInfoCell
        cell.selectionStyle = .none
        cell.setDiskInfo(diskInfo: infoItems[indexPath.section])
        
        // 刷新table view , 展示loading动画或停止
        let isLoading = (indexPath.section == 0) ? source_cell_isloading : destination_cell_isloading
        isLoading ? cell.startLoadingAnimation() : cell.stopLoadingAnimation()
        
        cell.onOpenFilesClosure = { [weak self] in
            guard let self = self else { return }
            if isDocumentPickerPresented {
                print("[LexarQuickBackController] -- onOpenFilesClosure: Picker is already presented.")
                return
            }
            
            isSRC_URL = indexPath.section == 0
            let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
            documentPicker.isModalInPresentation = true
            documentPicker.presentationController?.delegate = self
            documentPicker.delegate = self
            
            // 设置loading 状态
            isSRC_URL ? (source_cell_isloading = true) : (destination_cell_isloading = true)
            print(message: "[LexarQuickBackController] -- onOpenFilesClosure: isSRC_URL:\(isSRC_URL)")
            
            // 弹出Picker之后，再刷启动loading动画
            isDocumentPickerPresented = true
            self.present(documentPicker, animated: true) { [weak self] in
                self?.tableView?.reloadData()
                print("[UIDocumentPickerViewController] begin.........")
            }
            
        }
            
        cell.onClearFilesClosure = { [weak self] in
            guard let self = self else { return }
            
            if isDocumentPickerPresented {
                print("[LexarQuickBackController] -- onClearFilesClosure: Picker is already presented.")
                return
            }
            
            isSRC_URL = indexPath.section == 0
            let info = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: isSRC_URL)
            replaceItem(in: &infoItems, at: indexPath.section, with: info)
            if isSRC_URL == true {
                changeBackupButtonStatus(source: false, des: destination_setted)
            } else {
                changeBackupButtonStatus(source: source_setted, des: false)
            }
        
            // 设置loading 状态
            isSRC_URL ? (source_cell_isloading = false) : (destination_cell_isloading = false)
            
            print(message: "[LexarQuickBackController] -- onClearFilesClosure: isSRC_URL:\(isSRC_URL)")
        }
        
        cell.contentView.Lexar_shadow0()
        cell.layer.cornerRadius = 6
        
        return cell

    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let header = UIView()
        header.backgroundColor = getLexarColor(type: .color_background0)
        let title = UILabel()
        title.text = sectionTitles[section]
        title.textColor = getLexarColor(type: .color_text0)
        title.font = getLexarFont(type: .font_body_semibold2)
        header.addSubview(title)
        title.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.bottom.equalTo(0)
        }
        return header
    }
    
    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        return nil
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return 60
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 0
    }
    
    func changeBackupButtonStatus(source: Bool, des: Bool) {
        source_setted = source
        destination_setted = des
        
        let isSameVolume = (infoItems.first?.diskId.isEqual(infoItems.last?.diskId) == true)

        if source_setted == true && destination_setted == true && isSameVolume == true
        {
            print(message: "[目标盘与源盘] 相同")
            LexarAlertController.alert("", message: NSLocalizedString("file_manager_backup_source_destination_same_disk_check", comment: "")
            )
        }
        
        startBackUp?.isEnabled = source_setted && destination_setted && !(isSameVolume)
    }
}

extension LexarQuickBackController: UIDocumentPickerDelegate ,UIAdaptivePresentationControllerDelegate{
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        
        print(message: "[LexarQuickBackController] -- didPickDocumentsAt")
        guard let url = urls.first else { return }
        fixItemsSize(url: url)
        // 设置loading 状态
        isSRC_URL ? (source_cell_isloading = false) : (destination_cell_isloading = false)
       
        // [UIDocumentPickerViewController] End.........
        self.isDocumentPickerPresented = false
        tableView?.reloadData()
    }
    
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        print(message: "[LexarQuickBackController] -- documentPickerWasCancelled")
        // 设置loading 状态
        isSRC_URL ? (source_cell_isloading = false) : (destination_cell_isloading = false)
        
        // [UIDocumentPickerViewController] End.........
        self.isDocumentPickerPresented = false
        tableView?.reloadData()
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
                                                                  .volumeIdentifierKey])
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
            
            print(message: "[QuickBack] 磁盘信息：volumeName:\(mainVolumeName) localizedName:\(name)")
        } catch {
            print(message: "获取资源值出错：\(error.localizedDescription)")
            LexarAlertController.alert("", message: NSLocalizedString("do_not_select_icloud", comment: ""))
            return
        }
        
        if format.lowercased() == "ntfs" {
            LexarAlertController.alert("", message: NSLocalizedString("file_manager_backup_drive_unsupported", comment: ""))
            return
        }
        
        let info = LexarDiskInfo(diskId: volumeId ?? NSObject(), diskName: mainVolumeName, name: name, path: url, format: format, total: total, available: available, isSourceUrl: isSRC_URL)
        
        if isSRC_URL == true {
            // 再次fix 文件夹大小
            if info.path.startAccessingSecurityScopedResource() {
                info.total = folderSize(at: info.path)
            }
            replaceItem(in: &infoItems, at: 0, with: info)
            changeBackupButtonStatus(source: true, des: destination_setted)
        } else {
            replaceItem(in: &infoItems, at: 1, with: info)
            changeBackupButtonStatus(source: source_setted, des: true)
        }
        storeSelectDisks(info: info, src: isSRC_URL)
    }
    
    func replaceItem<T>(in array: inout [T], at index: Int, with newValue: T) {
        if index >= 0 && index < array.count {
            array[index] = newValue
        } else {
            print("Index out of range")
        }
    }
    
    @objc public func quickBackReloadView() {
        if source_setted && destination_setted {
            isSRC_URL = false
            fixItemsSize(url: infoItems.last!.path)
            tableView?.reloadData()
        }
        changeBackupButtonStatus(source: source_setted, des: destination_setted)
    }
}
// 暂存 disks
extension LexarQuickBackController {
    func storeSelectDisks(info: LexarDiskInfo, src: Bool) {
        var info_key = Module_FilesManager_keys.k_last_selectDisks_DES_URL
        if src == true {
            info_key = Module_FilesManager_keys.k_last_selectDisks_SRC_URL
        }
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        kv.set(info.path.absoluteString, forKey: info_key)
    }
    
}
