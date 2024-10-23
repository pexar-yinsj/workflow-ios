//
//  LexarBackupSetupView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/27.
//

import UIKit

class LexarBackupSetupView: LXBaseView, UITableViewDelegate, UITableViewDataSource {
    
    var setRulesClosure: (() -> Void)?
    var finishClosure: (() -> Void)?
    var selectBackupAlbumClosure: (() -> Void)?
    
    var pageSource: PageSource // Add PageSource property
    
    lazy var tableView: UITableView = {
        let tableView = UITableView(frame: CGRectZero, style: .plain)
        tableView.register(LXAutoBackupSetupCell.self, forCellReuseIdentifier: "LXAutoBackupSetupCell")
        tableView.register(LXAutoBackupSetupRuleCell.self, forCellReuseIdentifier: "LXAutoBackupSetupRuleCell")
        tableView.register(LXBackupSetupDriveCell.self, forCellReuseIdentifier: "LXBackupSetupDriveCell")
        tableView.register(LXBackupSetupAlbumsCell.self, forCellReuseIdentifier: "LXBackupSetupAlbumsCell")
        
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = false
//        tableView.estimatedRowHeight = 78
        tableView.separatorInset = .zero
        return tableView
    }()
    
//    lazy var finishButton: UIButton = {
//        let btn = getLexarPriaryButton(title: "Finish", sizeType: .s_large)
//        btn.isEnabled = true
//        btn.addTarget(self, action: #selector(finishAction), for: .touchUpInside)
//        return btn
//    }()

    // Initialize with PageSource
    init(frame: CGRect, source: PageSource) {
        self.pageSource = source // Initialize the property first
        super.init(frame: frame)  // Then call the superclass initializer
        createSubViews()
    }
    
    required init?(coder: NSCoder) {
        self.pageSource = .settingPage // Provide a default value, or handle this according to your logic
        super.init(coder: coder)
        createSubViews()
    }
        
    private func createSubViews() {
//        addSubview(finishButton)
        addSubview(tableView)
        
        self.backgroundColor = .white
        
//        finishButton.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.bottom.equalTo(-34)
//            make.height.equalTo(52)
//        }
        
        tableView.snp.makeConstraints { make in
            make.top.equalTo(0)
            make.left.right.equalTo(0)
            make.bottom.equalTo(-20)
        }
    }
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        let autoBackupSupport = isSupportAutoBackup() ? 1 : 0
        switch self.pageSource {
        case .settingPage:
            return 3 + autoBackupSupport
        case .initialSetup:
            return 1 + autoBackupSupport
        default:
            return 0
        }
    }
    
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        var cellHeight: CGFloat = 0.0
        if self.pageSource == .settingPage {
                switch indexPath.row {
                case 0:
                    cellHeight = 78
                case 1:
                    // Handle Backup Albums selection
                    cellHeight = 104
                case 2:
                    cellHeight = 78
                case 3:
                    cellHeight = 36
                default:
                    break
                }
            } else if self.pageSource == .initialSetup {
                switch indexPath.row {
                case 0:
                    cellHeight = 78
                case 1:
                    cellHeight = 36
                default:
                    break
                }
            }
        
            return cellHeight
        }
        
    private func generateBackupAlbumsDescription() -> String {
        // Retrieve the selected albums
        let selectedAlbums = LXPhonePhotoBackupManager.shared.retriveUserSelectedPhotosBackupAlbums()
        
        // Use nil-coalescing to handle the optional and provide default values
        let albumCount = selectedAlbums?.count ?? 0
        
        // Return the appropriate description based on the album count
        return albumCount > 0 ? "Selected \(albumCount) albums" : "No albums selected"
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if self.pageSource == .settingPage {
            switch indexPath.row {
            case 0:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXBackupSetupDriveCell", for: indexPath) as! LXBackupSetupDriveCell
                cell.selectionStyle = .none
                
                if let rootBackupFolerName = getBackupMainFolderName() {
                    cell.configContainView(title: "Backup Drive", des: "Your photos and videos will back up to \(rootBackupFolerName)")
                } else {
                    // TODO:Comic
                    cell.configContainView(title: "Backup Drive", des: "Your photos and videos will back up to Default Folder")
                }

                return cell
            case 1:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXBackupSetupAlbumsCell", for: indexPath) as! LXBackupSetupAlbumsCell
                cell.selectionStyle = .none
               
                let desc = generateBackupAlbumsDescription()
                cell.configContainView(title: "Select Albums", des: desc)
                return cell
            case 2:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXAutoBackupSetupCell", for: indexPath) as! LXAutoBackupSetupCell
                cell.selectionStyle = .none
                cell.configContainView(title: "Automatically Backup", des: "Automatically back up items when connected your device and open the App immediately")
                cell.switchAutoBackupClosure = {
                    self.switchSupportAutoBackup()
                }
                return cell
            case 3:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXAutoBackupSetupRuleCell", for: indexPath) as! LXAutoBackupSetupRuleCell
                cell.selectionStyle = .none
                let ruleDesc = getBackupPhotosBackupRule()
                cell.configContainView(title: ruleDesc)
                return cell
            default:
                fatalError("Invalid row in Initial Setup")
            }
        } else if self.pageSource == .initialSetup {
            switch indexPath.row {
            case 0:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXAutoBackupSetupCell", for: indexPath) as! LXAutoBackupSetupCell
                cell.selectionStyle = .none
                cell.configContainView(title: "Automatically Backup", des: "Automatically back up items when connected your device and open the App immediately")
                return cell
            case 1:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXAutoBackupSetupRuleCell", for: indexPath) as! LXAutoBackupSetupRuleCell
                cell.selectionStyle = .none
                let ruleDesc = getBackupPhotosBackupRule()
                cell.configContainView(title: "\(String(describing: ruleDesc))")
                return cell
            default:
                fatalError("Invalid row in Setting Page")
            }
        }
        fatalError("Unexpected pageSource")
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if self.pageSource == .settingPage {
            switch indexPath.row {
            case 0:
                // Handle Backup Drive selection
                print("Backup Drive selected")
            case 1:
                // Handle Backup Albums selection
                print("Backup Albums selected")
//                if let selectBackupAlbum = selectBackupAlbumClosure {
//                    selectBackupAlbum()
//                }
                
                presentSelectBackupAlbums()
            case 2:
                // Handle Backup Albums selection
                print("Backup Albums selected")
            case 3:
                // Handle Backup Rules selection
//                if let setRules = setRulesClosure {
//                    setRules()
//                }
                presentRuleSelection()
            default:
                break
            }
        } else if self.pageSource == .initialSetup {
            switch indexPath.row {
            case 0:
                // Handle Automatically Backup option
                print("Automatically Backup option selected")
            case 1:
                // Handle Backup Rules
//                if let setRules = setRulesClosure {
//                    setRules()
//                }
                
                presentRuleSelection()
            default:
                break
            }
        }
    }

    func isSupportAutoBackup()-> Bool{
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        return kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
    }
    
    func getBackupMainFolderName()-> String?{
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        return kv.string(forKey: Module_FilesManager_keys.k_photos_backup_main_folder_name)
    }
    
    func getBackupPhotosBackupRule() -> String{
        let mmkv = LexarMMKVManager().MMKV_Module_Files()
        let ruleValue = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_rules,defaultValue: FilterRuleType.rule_photo_video.rawValue)
        
        // Safely convert the rule value to filterRuleType
        if let rule = FilterRuleType(rawValue: ruleValue) {
            let ruleDesc = titleFromRuleType(type: rule.rawValue)
            return ruleDesc
        } else {
            // Handle the case where the rule value is not a valid filterRuleType
            // TODO:Comic 异常处理
            return "Unknown Backup Rule"
        }
    }
    
    func switchSupportAutoBackup(){
        self.tableView.reloadData()
    }
    
    func desFrom(type: FilterRuleType) -> String {
        var desString = ""
        switch type {
            case .rule_photo:
            desString = "Back up photos only"
            break
            case .rule_video:
            desString = "Back up videos only"
            break
            default:
            desString = "Back up all photos and videos "
            break
        }
        return desString
    }

    // 外部调用
    func finishAction() {
        if let finish = finishClosure {
            finish()
        }
    }
    
    
    //    private func configureBackSetupViewActions() {
    //        backSetupView.setRulesClosure = { [self] in
    //            presentRuleSelection()
    //        }
    //
    //        backSetupView.finishClosure = { [self] in
    //            handleFinishSetup()
    //        }
    //
    //        backSetupView.selectBackupAlbumClosure = {
    //            let selectPhotoVC = LXSelectSystemPhotoAlbumsVC()
    //            selectPhotoVC.modalPresentationStyle = .fullScreen
    //            selectPhotoVC.selectAlbumsClosure = {
    //                self.backSetupView.tableView.reloadData()
    //            }
    //
    //            if let topController = self.getTopMostViewController() {
    //                topController.present(selectPhotoVC, animated: true)
    //            }
    //        }
    //    }
    
    private func presentRuleSelection() {
        let ruleSelect = LexarActionSheetViewController()
        ruleSelect.actionSheetType = .backupRules
        ruleSelect.ruleSelectedClosure = { [self] types in
            let mmkv = LexarMMKVManager().MMKV_Module_Files()
            if let firstType = types.first {
                mmkv.set(Int32(firstType), forKey: Module_FilesManager_keys.k_photos_backup_rules)
            }
            self.tableView.reloadData()
        }
        ruleSelect.modalPresentationStyle = .overFullScreen
        if let topController = getTopMostViewController() {
            topController.present(ruleSelect, animated: false)
        }
    }
    
    private func presentSelectBackupAlbums() {
        let selectPhotoVC = LXSelectSystemPhotoAlbumsVC()
        selectPhotoVC.modalPresentationStyle = .fullScreen
        selectPhotoVC.selectAlbumsClosure = {
            self.tableView.reloadData()
        }
        
        if let topController = self.getTopMostViewController() {
            topController.present(selectPhotoVC, animated: true)
        }
    }

}

