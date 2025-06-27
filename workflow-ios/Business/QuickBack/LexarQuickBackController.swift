//
//  LexarQuickBackController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/26.
//

import UIKit

private struct cellID {
    static let CellID_disk = "CellID_disk"
}

protocol LexarQuickBackControllerDelegate: AnyObject {
    func didRequestCleanupQuickBackup()
}

class LexarQuickBackController: LXBaseViewController {
    
    // 声明 delegate 属性，weak 以避免循环引用
    weak var delegate: LexarQuickBackControllerDelegate?
    
    private let sectionTitles = [NSLocalizedString("app_filemanager_source", comment: ""), NSLocalizedString("app_filemanager_destination", comment: "")]
    
    private let disk_none_path = URL(string: "-")!
    
    private lazy var infoItems:Array = {
        let diskInfo_s = LXDiskInfo(diskId: NSObject(), diskName: "", name: "", path: disk_none_path, format: "", total: 0, available: 0, isSourceUrl: true)
        let diskInfo_d = LXDiskInfo(diskId: NSObject(), diskName: "", name: "", path: disk_none_path, format: "", total: 0, available: 0, isSourceUrl: false)
        diskInfo_d.isSourceUrl = false
        let array = [diskInfo_s, diskInfo_d]
        return array
    }()
    
    var tableView: UITableView?
    var startBackUp: UIButton?
    
    private var isSRC_URL = false // 记录src url tmp
    
    private var source_setted = false
    private var destination_setted = false
    
    // 添加两个布尔变量
    private var isSrcCalculating: Bool = false
    
    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
        createUI()
        NotificationCenter.default.addObserver(self, selector: #selector(quickBackReloadView), name: Notification.Name("LexarQuickBackNotification"), object: nil)
        // 注册前台通知
        NotificationCenter.default.addObserver(self, selector: #selector(handleEnterForeground), name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    @objc private func handleEnterForeground() {
        if let diskInfo_s = infoItems.first {
            if let rawSourcePath = diskInfo_s.path.safeURL()?.path {
                let sourceExists = diskInfo_s.isRemovable ? FileManager.default.fileExists(atPath: rawSourcePath) : true
                if sourceExists && diskInfo_s.path.startAccessingSecurityScopedResource() {
                    calculateFolderSizeAsync(at: diskInfo_s.path) { folderSize in
                        diskInfo_s.total = folderSize
                        print("[handleEnterForeground] folderSize \(folderSize)")
                        if let diskInfo_s1 = self.infoItems.first {
                            if diskInfo_s1.path != self.disk_none_path { // 确认盘当前状态是否被删除
                                self.replaceItem(in: &self.infoItems, at: 0, with: diskInfo_s)
                                self.tableView?.reloadData()
                                self.source_setted = true
                            } else {
                                self.source_setted = false
                                print(message: "[handleEnterForeground] source deleted diskInfo_s1.path \(diskInfo_s1.path)")
                            }
                            self.changeBackupButtonStatus(source: self.source_setted, des: self.destination_setted)
                        }
                    }
                } else {
                    print("[handleEnterForeground]--[source] diskInfo_s.path:\(diskInfo_s.path) Failed to access security-scoped resource for source disk. sourceExists: \(sourceExists)")
                }
            }
        }
        
        if let diskInfo_d = infoItems.last {
            if let rawDestinationPath = diskInfo_d.path.safeURL()?.path {
                let destinationExists = diskInfo_d.isRemovable ? FileManager.default.fileExists(atPath: rawDestinationPath) : true
                if destinationExists && diskInfo_d.path.startAccessingSecurityScopedResource() {
                    do {
                        var available: Int64 = 0
                        let resourceValues = try diskInfo_d.path.resourceValues(forKeys: [.volumeAvailableCapacityKey,])
                        
                        if let availableCapacity = resourceValues.volumeAvailableCapacity {
                            available = Int64(availableCapacity)
                        }
                        
                        diskInfo_d.available = available
                        if let diskInfo_d2 = self.infoItems.last {
                            if diskInfo_d2.path != self.disk_none_path { // 确认盘当前状态是否被删除
                                replaceItem(in: &infoItems, at: 1, with: diskInfo_d)
                                tableView?.reloadData()
                                destination_setted = true
                            } else {
                                destination_setted = false
                                print(message: "[handleEnterForeground] source deleted diskInfo_s1.path \(diskInfo_d2.path)")
                            }
                            changeBackupButtonStatus(source: source_setted, des: destination_setted)
                        }
                    } catch {
                        print("[handleEnterForeground] error \(error.localizedDescription)")
                    }
                } else {
                    print("[handleEnterForeground]--[destination] diskInfo_d.path:\(diskInfo_d.path) Failed to access security-scoped resource for source disk.  destinationExists: \(destinationExists)")
                }
            }
        }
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
            
            self.clearQuickBackupResources()
            self.delegate?.didRequestCleanupQuickBackup()
        }
            
        view.addSubview(titleView)
        
        // 初始化并添加 startBackUp 按钮
        startBackUp = getLexarPriaryButton(title: NSLocalizedString("file_manager_backup", comment: ""), sizeType: .s_large)
        startBackUp?.addTarget(self, action: #selector(checkPowerStatus), for: .touchUpInside)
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
        let setname = LXBackupActionSheetVC()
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
    
    @objc func checkPowerStatus () {
        let mmkv = LXMMKVManager.shared.MMKV_Module_local()
        let enoughPowerTips = mmkv.bool(forKey: Module_user_local_keys.k_enough_power)
        DispatchQueue.main.async {
            if enoughPowerTips == false {
                let enoughPower = LXBackupActionSheetVC()
                enoughPower.powerTipsClosure = { notShow in
                    self.backupAction()
                    mmkv.set(notShow, forKey: Module_user_local_keys.k_enough_power)
                }
                enoughPower.actionSheetType = .enoughPowerTips
                enoughPower.modalPresentationStyle = .overFullScreen
                self.present(enoughPower, animated: false)
            } else {
                self.backupAction()
            }
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: Notification.Name("LexarQuickBackNotification"), object: nil)
        NotificationCenter.default.removeObserver(self, name: UIApplication.willEnterForegroundNotification, object: nil)
        
        print(message: "[LexarQuickBackController]  -- deinit")
    }
    
    func clearQuickBackupResources()
    {        
        // 移除 tableView 和 startBackUp 并释放内存
        tableView?.removeFromSuperview()
        tableView = nil

        startBackUp?.removeFromSuperview()
        startBackUp = nil
        
        NotificationCenter.default.removeObserver(self, name: Notification.Name("LexarQuickBackNotification"), object: nil)
        NotificationCenter.default.removeObserver(self, name: UIApplication.willEnterForegroundNotification, object: nil)
    }
    
    // MARK: - DocumentPickerTipView
    // 显示 TipView
    private func showTipViewOnDocumentPicker() {
        guard let window = UIWindow.getTopMostWindow() else { return }

        // 避免重复添加
        if window.viewWithTag(kDocumentPickerTipTag) != nil {
            return
        }

        let tipView = LXDocumentPickerTipView()
        tipView.tag = kDocumentPickerTipTag
        window.addSubview(tipView)

        // 屏幕宽度，左右间距 17
        let maxWidth = UIScreen.main.bounds.width - 34

        // 获取底部安全区域
        let bottomSafeInset = window.safeAreaInsets.bottom
        let barHeight: CGFloat = 42 // Document Picker 工具栏估算高度
        let bottomOffset: CGFloat = 24 + bottomSafeInset + barHeight

        tipView.snp.makeConstraints { make in
            make.right.equalToSuperview().inset(17)
            make.left.greaterThanOrEqualToSuperview().inset(17)
            make.bottom.equalToSuperview().inset(bottomOffset)
            make.width.lessThanOrEqualTo(maxWidth)
        }
    }

    // 移除 TipView
    private func removeTipViewOnDocumentPicker() {
        if let window = UIWindow.getTopMostWindow(),
           let tipView = window.viewWithTag(kDocumentPickerTipTag) {
            tipView.removeFromSuperview()
        }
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
                
        cell.onOpenFilesClosure = { [self] in
            if let presentedVC = self.presentedViewController, presentedVC is UIDocumentPickerViewController {
                print("[LexarQuickBackController] -- onOpenFilesClosure: Picker is already presented.")
                return
            }
            
            isSRC_URL = indexPath.section == 0
            let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
            documentPicker.isModalInPresentation = true
            documentPicker.presentationController?.delegate = self
            documentPicker.delegate = self
            
            // 设置loading 状态
            print(message: "[LexarQuickBackController] -- onOpenFilesClosure: isSRC_URL:\(isSRC_URL)")
            
            // 弹出Picker之后，再刷启动loading动画
            self.present(documentPicker, animated: true) { [weak self] in
                self?.tableView?.reloadData()
                print("[UIDocumentPickerViewController] begin.........")
                
                // 拉起TipView
                self?.showTipViewOnDocumentPicker()
            }
            
        }
            
        cell.onClearFilesClosure = { [self] in
            if let presentedVC = self.presentedViewController, presentedVC is UIDocumentPickerViewController {
                print("[LexarQuickBackController] -- onClearFilesClosure: Picker is already presented.")
                return
            }
            
            isSRC_URL = indexPath.section == 0
            let info = LXDiskInfo(diskId: NSObject(), diskName: "", name: "", path: disk_none_path, format: "", total: 0, available: 0, isSourceUrl: isSRC_URL)
            replaceItem(in: &infoItems, at: indexPath.section, with: info)
            if isSRC_URL == true {
                changeBackupButtonStatus(source: false, des: destination_setted)
            } else {
                changeBackupButtonStatus(source: source_setted, des: false)
            }
                    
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
//            LexarAlertController.alert("", message: NSLocalizedString("file_manager_backup_source_destination_same_disk_check", comment: ""))
            let msg = NSLocalizedString("file_manager_backup_source_destination_same_disk_check", comment: "")
            LexarAlertController.alert("", message: msg, buttons: [NSLocalizedString("ok", comment: "")]) { action, idx in
                let diskInfo = LXDiskInfo(diskId: NSObject(), diskName: "", name: "", path: self.disk_none_path, format: "", total: 0, available: 0, isSourceUrl: self.isSRC_URL)
                if self.isSRC_URL {
                    self.source_setted = false
                    self.replaceItem(in: &self.infoItems, at: 0, with: diskInfo)
                } else {
                    self.destination_setted = false
                    self.replaceItem(in: &self.infoItems, at: 1, with: diskInfo)
                }
                self.tableView?.reloadData()
            }
        }
        
        startBackUp?.isEnabled = source_setted && destination_setted && !(isSameVolume) && !(self.isSrcCalculating)
    }
}

extension LexarQuickBackController: UIDocumentPickerDelegate ,UIAdaptivePresentationControllerDelegate{
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        print(message: "[LexarQuickBackController] -- didPickDocumentsAt")
        
        guard let url = urls.first else { return }
        fixItemsSize(url: url)
       
        // [UIDocumentPickerViewController] End.........
        tableView?.reloadData()
        
        self.removeTipViewOnDocumentPicker()
    }
    
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        print(message: "[LexarQuickBackController] -- documentPickerWasCancelled")
        
        // [UIDocumentPickerViewController] End.........
        tableView?.reloadData()
        
        self.removeTipViewOnDocumentPicker()
    }
    
    func fixItemsSize(url: URL) {
        var volumeId: NSObject?
        var mainVolumeName: String = "", name: String = "", format: String = "", total: Int64 = 0, available: Int64 = 0, isRemovable = false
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
            
            if let isVolumeRemovable = resourceValues.volumeIsRemovable {
                isRemovable = isVolumeRemovable
            }
            
            print(message: "[QuickBack] 磁盘信息：volumeName:\(mainVolumeName) localizedName:\(name)")
        } catch {
            print(message: "获取资源值出错：\(error.localizedDescription)")
            LexarAlertController.alert("", message: NSLocalizedString("do_not_support", comment: ""))
            return
        }
        
        if format.lowercased() == "ntfs" && isSRC_URL == false {
            LexarAlertController.alert("", message: NSLocalizedString("file_manager_backup_drive_unsupported", comment: ""))
            return
        }
        
        let info = LXDiskInfo(diskId: volumeId ?? NSObject(), diskName: mainVolumeName, name: name, path: url, format: format, total: total, available: available, isSourceUrl: isSRC_URL)
        info.isRemovable = isRemovable
        
        if isSRC_URL == true {
            // 设置正在计算标志
            isSrcCalculating = true
            // 再次fix 文件夹大小
            if info.path.startAccessingSecurityScopedResource() {
//                info.total = folderSize(at: info.path)
                info.total = -1 // 设置初始值 计算成功后,再进行刷新页面
                calculateFolderSizeAsync(at: info.path) { folderSize in
                    info.total = folderSize
                    self.isSrcCalculating = false
                    if let diskInfo_s1 = self.infoItems.first {
                        if diskInfo_s1.path != self.disk_none_path { // 确认盘当前状态是否被删除
                            self.source_setted = true
                            self.tableView?.reloadData()
                        } else {
                            self.source_setted = false
                            print(message: "[calculateFolderSizeAsync]  source deleted diskInfo_s1.path : \(diskInfo_s1.path)")
                        }
                    }
                    self.changeBackupButtonStatus(source: self.source_setted, des: self.destination_setted)
                    print(" [calculateFolderSizeAsync]--Folder size: \(folderSize / (1024 * 1024)) MB")
                    
                }
            }
            else
            {
                // 兜底，不能访问文件
                print(" [startAccessingSecurityScopedResource]==false")
            }
            replaceItem(in: &infoItems, at: 0, with: info)
           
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
        handleEnterForeground()
        changeBackupButtonStatus(source: source_setted, des: destination_setted)
    }
}
// 暂存 disks
extension LexarQuickBackController {
    func storeSelectDisks(info: LXDiskInfo, src: Bool) {
        var info_key = Module_FilesManager_keys.k_last_selectDisks_DES_URL
        if src == true {
            info_key = Module_FilesManager_keys.k_last_selectDisks_SRC_URL
        }
        let kv = LXMMKVManager.shared.MMKV_Module_Files()
        kv.set(info.path.absoluteString, forKey: info_key)
    }
    
}
