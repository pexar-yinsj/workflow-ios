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

class LexarQuickBackController: LexarViewController {
        
    private let sectionTitles = ["Source", "Destination"]
    private let cellContentTitles = [["Set Backup Destination as Default", "Set the current %S Backup Destination as default to use it for future backups.", true]
                                     ,["File Integrity Check", "Turning on File Integrity Check will verify the file's hash to ensure consistency and prevent damage during transfer. Note that this will increase transfer time by 30%.", false]]
    
    private lazy var infoItems:Array = {
        let diskInfo_s = LexarDiskInfo()
        diskInfo_s.isSourceUrl = true
        let diskInfo_d = LexarDiskInfo()
        diskInfo_d.isSourceUrl = false
        let array = [diskInfo_s, diskInfo_d]
        return array
    }()
    
    
    var titleView = LexarMiniTitleView()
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
        view.backgroundColor = getLexarColor(type: .color_background1)
        
        titleView = LexarMiniTitleView.init(frame:CGRect(x: 0, y: kUIStatusBarHeight, width: kScreenWidth, height: 40))
        titleView.title = "Quick Offload"
        titleView.rightBarType = .r_exit_setting
        view.addSubview(titleView)
        titleView.dismissClosure = {
            self.dismiss(animated: true)
        }
        titleView.settingClosure = {
            // 设置页面
            
        }
        
        startBackUp = LexarModelButton() // getLexarStandardButton(title: "Start", sizeType: .s_large)
        startBackUp.setTitle("Start", for: .normal)
        startBackUp.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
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
        tableView.backgroundColor = getLexarColor(type: .color_background1)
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
        
        let ca = LexarCalendarView(frame: CGRectMake(20, 200, kScreenWidth-40, 300))
        view.addSubview(ca)
        
        
        print(message: "backupAction")
        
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
            let info = LexarDiskInfo()
            info.isSourceUrl = isSRC_URL
            replaceItem(in: &infoItems, at: indexPath.section, with: info)
            if isSRC_URL == true {
                changeBackupButtonStatus(source: false, des: destination_setted)
            } else {
                changeBackupButtonStatus(source: source_setted, des: false)
            }
        }
        return cell

    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let header = UIView()
        header.backgroundColor = getLexarColor(type: .color_background1)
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
        startBackUp.isEnabled = source_setted == true && destination_setted == true
    }
}

extension LexarQuickBackController: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        let info = LexarDiskInfo()
        info.path = url as URL
        do {
            let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey,
                                                                  .volumeTypeNameKey,
                                                                  .volumeTotalCapacityKey,
                                                                  .volumeAvailableCapacityKey])
            if let volumeName = resourceValues.localizedName {
                info.name = volumeName
            }
            if let volumeTypeName = resourceValues.volumeTypeName {
                info.format = volumeTypeName
            }
            if let totalCapacity = resourceValues.volumeTotalCapacity {
                info.totalCapacity = String(totalCapacity)
            }
            if let availableCapacity = resourceValues.volumeAvailableCapacity {
                info.availableCapacity = String(availableCapacity)
            }
        } catch {
            print(message: "获取资源值出错：\(error)")
        }
        info.isSourceUrl = isSRC_URL
        if isSRC_URL == true {
            changeBackupButtonStatus(source: true, des: destination_setted)
            replaceItem(in: &infoItems, at: 0, with: info)
        } else {
            changeBackupButtonStatus(source: source_setted, des: true)
            replaceItem(in: &infoItems, at: 1, with: info)
        }
        
        tableView.reloadData()
    }
    
    func replaceItem<T>(in array: inout [T], at index: Int, with newValue: T) {
        if index >= 0 && index < array.count {
            array[index] = newValue
        } else {
            print("Index out of range")
        }
    }
}
