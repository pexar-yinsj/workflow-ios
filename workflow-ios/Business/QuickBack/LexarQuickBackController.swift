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

class LexarQuickBackController: LexarViewController {
        
    private let sectionTitles = ["Source", "Destination"]
    private let cellContentTitles = [["Set Backup Destination as Default", "Set the current %@ Backup Destination as default to use it for future backups.", true]
                                     ,["File Integrity Check", "Turning on File Integrity Check will verify the file's hash to ensure consistency and prevent damage during transfer. Note that this will increase transfer time by 30%.", false]]
    
    private lazy var infoItems:Array = {
        let diskInfo_s = LexarDiskInfo(name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
        let diskInfo_d = LexarDiskInfo(name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: false)
        diskInfo_d.isSourceUrl = false
        let array = [diskInfo_s, diskInfo_d]
        return array
    }()
    
    var tableView = UITableView()
    var startBackUp = UIButton()
    
    private var isSRC_URL = false // 记录src url tmp
    
    private var source_setted = false
    private var destination_setted = false

    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
        createUI()
        
    }
    
    func createUI() {
        titleView.rightBarType = .r_exit_setting
        titleView.leftBarType = .l_back
        titleView.title = "Quick Offload"
        view.addSubview(titleView)
        
        startBackUp = getLexarPriaryButton(title: "Start", sizeType: .s_large)
        startBackUp.addTarget(self, action: #selector(backupAction), for: .touchUpInside)
        startBackUp.isEnabled = false
        view.addSubview(startBackUp)
        startBackUp.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-34)
            make.height.equalTo(52)
        }
        
        tableView = UITableView(frame: CGRectZero, style: .grouped)
        tableView.register(LexarDiskInfoCell.self, forCellReuseIdentifier: cellID.CellID_disk)
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = false
        tableView.estimatedRowHeight = 90
        tableView.separatorInset = .zero
        view.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-57)
            make.top.equalTo(titleView.snp.bottom).offset(0)
            make.bottom.equalTo(startBackUp.snp.top)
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
        self.present(setname, animated: true) {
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
            isSRC_URL = indexPath.section == 0
            let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
            documentPicker.delegate = self
            self.present(documentPicker, animated: true, completion: nil)
        }
            
        cell.onClearFilesClosure = { [self] in
            isSRC_URL = indexPath.section == 0
            let info = LexarDiskInfo(name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: isSRC_URL)
            replaceItem(in: &infoItems, at: indexPath.section, with: info)
            if isSRC_URL == true {
                changeBackupButtonStatus(source: false, des: destination_setted)
            } else {
                changeBackupButtonStatus(source: source_setted, des: false)
            }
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
        startBackUp.isEnabled = source_setted == true && destination_setted == true && infoItems.first?.path != infoItems.last?.path
        if source_setted == true && destination_setted == true && infoItems.first?.path == infoItems.last?.path {
            LexarAlertController.alert("", message: "目标盘与源盘不能选择同一个")
        }
    }
}

extension LexarQuickBackController: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        ProgressHUD.animate()
        fixItemsSize(url: url)
        tableView.reloadData()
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
            LexarAlertController.alert("", message: "Operation not permitted")
            return
        }
        
        if format.lowercased() == "ntfs" {
            LexarAlertController.alert("", message: "Unsupported file system, Please use FAT32 or exFAT.")
            return
        }
        
        let info = LexarDiskInfo(name: name, path: url, format: format, total: total, available: available, isSourceUrl: isSRC_URL)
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
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if source_setted && destination_setted {
            fixItemsSize(url: infoItems.first!.path)
            fixItemsSize(url: infoItems.last!.path)
            tableView.reloadData()
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if source_setted && destination_setted {
            fixItemsSize(url: infoItems.first!.path)
            fixItemsSize(url: infoItems.last!.path)
            tableView.reloadData()
        }
        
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
