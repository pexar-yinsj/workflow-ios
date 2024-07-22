//
//  LexarQuickBackController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/26.
//

import UIKit

private struct cellID {
    static let CellID_disk = "CellID_disk"
    static let CellID_check = "CellID_check"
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
    var backUp = UIButton()
    
    private var isSRC_URL = false // 记录src url tmp

    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
        createUI()
        
    }
    
    func createUI() {
        view.backgroundColor = getLexarColor(type: .color_background1)
        
        titleView = LexarMiniTitleView.init(frame:CGRect(x: 0, y: kUIStatusBarHeight, width: kScreenWidth, height: 40))
        titleView.title = "Quick Backup"
        titleView.rightBarType = .r_exit_setting
        view.addSubview(titleView)
        titleView.dismissClosure = {
            self.dismiss(animated: true)
        }
        titleView.settingClosure = {
            // 设置页面
            
        }
        
        
        
        backUp = UIButton()
        backUp.setTitle("Backup", for: .normal)
        backUp.titleLabel?.font = kFontBoldSize(16)
        backUp.titleLabel?.textColor = .black
//        backUp.isEnabled = infoItems.count >= 2
        backUp.addTarget(self, action: #selector(backupAction), for: .touchUpInside)
        backUp.backgroundColor = kColor_f1f1f1
        backUp.layer.cornerRadius = 23
        backUp.layer.masksToBounds = true
        view.addSubview(backUp)
        backUp.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.right.equalTo(-12)
            make.bottom.equalTo(-40)
            make.height.equalTo(46)
        }
        
        tableView = UITableView(frame: CGRectZero, style: .grouped)
        tableView.register(LexarDiskInfoCell.self, forCellReuseIdentifier: cellID.CellID_disk)
        tableView.register(LexarDiskCheckCell.self, forCellReuseIdentifier: cellID.CellID_check)
        tableView.backgroundColor = .white
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.estimatedRowHeight = 86
        tableView.separatorInset = .zero
        view.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.left.equalTo(0)
            make.right.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(0)
            make.bottom.equalTo(backUp.snp.top)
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
        if section == 0 {
            return 1
        } else {
            return 3
        }
    }
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 2
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        if indexPath.row == 0 {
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
                replaceItem(in: &infoItems, at: 0, with: info)
            }
            
            return cell
        } else {
            let cell = tableView.dequeueReusableCell(withIdentifier: cellID.CellID_check) as! LexarDiskCheckCell
            let aaa = cellContentTitles[indexPath.row - 1]
            cell.selectionStyle = .none
            cell.setContent(title: aaa[0] as! String, des: aaa[1] as! String, select: aaa[2] as! Bool)
            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let header = UIView()
        header.backgroundColor = .white
        let title = UILabel()
        title.text = sectionTitles[section]
        title.textColor = kColor_000000
        title.font = kFontBoldSize(16)
        header.addSubview(title)
        title.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.bottom.equalTo(0)
            make.right.equalTo(-12)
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
        if isSRC_URL == true {
            replaceItem(in: &infoItems, at: 0, with: info)
        } else {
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
