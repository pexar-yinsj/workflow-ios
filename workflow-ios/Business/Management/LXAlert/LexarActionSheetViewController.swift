//
//  LexarActionSheetViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/24.
//

import UIKit

enum ActionSheetContentType {
    case setFolderName
    case calendarPicker
    case backupRules
    case filterTypes
}

typealias StringClosureCallback = (String) -> Void

class LexarActionSheetViewController: UIViewController {
    
    public var item_from: LexarDiskInfo!
    public var item_to: LexarDiskInfo!
    
    var filterData : [ContentItem] = []
    
    var nextStepClosure: StringClosureCallback?
    var ruleSelectedClosure: (([Int]) -> Void)?
    
    public var actionSheetType : ActionSheetContentType = .setFolderName
    
    private lazy var setNameView: LexarSetNameView = {
        let view = LexarSetNameView()
        return view
    }()
    
    private lazy var backupRules: BackupRulesSelectView = {
        let view = BackupRulesSelectView()
        return view
    }()
    
    private lazy var calendarBottomView: UIView = {
        let view = UIView(frame: CGRectMake(0, 0, 356, 391))
        view.backgroundColor = getLexarColor(type: .color_card0)
        view.layer.cornerRadius = 6
        view.layer.masksToBounds = true
        var confirm = getLexarPriaryButton(title: NSLocalizedString("confirm", comment: ""), sizeType: .s_medium)
        confirm.addTarget(self, action: #selector(dateSelect), for: .touchUpInside)
        view.addSubview(confirm)
        confirm.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.bottom.equalTo(-12)
            make.height.equalTo(40)
            make.width.equalTo(82)
        }
        var cancel = getLexarSecondaryButton(title: NSLocalizedString("cancel", comment: ""), sizeType: .s_medium)
        cancel.addTarget(self, action: #selector(topTapped), for: .touchUpInside)
        view.addSubview(cancel)
        cancel.snp.makeConstraints { make in
            make.right.equalTo(confirm.snp.left).offset(-12)
            make.bottom.equalTo(-12)
            make.height.equalTo(40)
            make.width.equalTo(82)
        }
        
        return view
    }()
    
    private var folderName: String = ""
    var backClosure: StringClosureCallback?

    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = getLexarColor(type: .color_view_clear)
        
        initView()
    }
    
    func initView() {
        let topButton = UIButton()
        topButton.addTarget(self, action: #selector(topTapped), for: .touchUpInside)
        view.addSubview(topButton)
        topButton.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        if actionSheetType == .setFolderName {
            setFolderName()
        }
        
        if actionSheetType == .calendarPicker {
            calendarPicker()
        }
        
        if actionSheetType == .backupRules {
            backupRulesSet()
            let item = ContentItem(sectionTitle: "", itemTitles: ["Back up all photos and videos", "Back up photos only", "Back up videos only"], itemTypes: [.rule_photo_video, .rule_photo, .rule_video])
            backupRules.configDataSource(items: [item], acType: .backupRules)
        }
        
        if actionSheetType == .filterTypes {
            let mmkv = LexarMMKVManager().MMKV_Module_Files()
            let rule = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_rules)
            let view = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_filter_view)
            let type = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
            
            backupRulesSet()
            
            backupRules.configDataSource(items: filterData, acType: .filterTypes)
        }
    }
    
    func setFolderName() {
        view.addSubview(setNameView)
        setNameView.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.bottom.equalTo(0)
        }
        
        setNameView.dismissClosure = {
            self.dismiss(animated: true)
        }
        
        setNameView.datePickerClosure = { [self] in
            let pick = LexarActionSheetViewController()
            pick.actionSheetType = .calendarPicker
            pick.item_from = item_from
            pick.item_to = item_to
            pick.modalPresentationStyle = .overFullScreen
            self.present(pick, animated: true)
            pick.backClosure = { [self] (name: String) -> Void in
                folderName = name
                print(message: folderName)
                self.setNameView.folderName = self.setNameView.folderName + folderName
            }
        }
        
        setNameView.nextClosure = { [self] (name) in
            let nameValid = checkName(name: name)
            if nameValid {
                checkFolder(name: name)
            } else {
                LexarAlertController.alert("", message: NSLocalizedString("file_manager_backup_folder_name_rules", comment: ""), buttons: [NSLocalizedString("ok", comment: "")]) { action, index in
                    
                }
            }
        }
    }
    
    func checkFolder(name: String) {
        let des = getLexarFileUrl(sourceUrl: item_to.path.absoluteString, item: name)
        
        let desUrl = URL(string: des)
        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: desUrl!.path) {
            if item_from.path.startAccessingSecurityScopedResource() &&
                item_to.path.startAccessingSecurityScopedResource() {
                checkDiskSize(name: name)
            }
        } else {
            // 目录已存在
            let msg = String(format: NSLocalizedString("file_manager_backup_destinational_already_exist", comment: ""), folderName)
            LexarAlertController.alert("", message: msg,
                                       buttons: [NSLocalizedString("no", comment: ""), NSLocalizedString("yes", comment: "Yes")]) { [self] action, idx in
                if idx == 1 {
                    checkDiskSize(name: name)
                }
            }
        }
    }
    
    func checkDiskSize(name: String) {
        var item_fsize: Int64 = 0
        if item_from.path.startAccessingSecurityScopedResource() {
            item_fsize = folderSize(at: item_from.path)
        }
        let item_tsize = item_to.available
        if item_tsize < item_fsize {
            LexarAlertController.alert("", message: NSLocalizedString("app_filemanager_destination_no_enough_space", comment: ""), buttons: [NSLocalizedString("ok", comment: "")]) { action, index in
                
            }
        } else {
            if item_fsize > 0 && Double(item_tsize) < 1.1 * Double(item_fsize) {
                let msg = NSLocalizedString("app_filemanager_ten_percent_more_space_tip", comment: "")
                LexarAlertController.alert("", message: msg, buttons: [NSLocalizedString("no", comment: ""), NSLocalizedString("yes", comment: "Yes")]) { action, index in
                    if index == 1 {
                        let quickStatus = LexarQuickBackProgressController()
                        quickStatus.modalPresentationStyle = .fullScreen
                        quickStatus.item_from = self.item_from
                        quickStatus.item_to = self.item_to
                        quickStatus.folderName = name
                        self.present(quickStatus, animated: true)
                    }
                }
            } else {
                let quickStatus = LexarQuickBackProgressController()
                quickStatus.modalPresentationStyle = .fullScreen
                quickStatus.item_from = self.item_from
                quickStatus.item_to = self.item_to
                quickStatus.folderName = name
                self.present(quickStatus, animated: true)
            }
        }
    }
    
    func calendarPicker() {
        view.addSubview(calendarBottomView)
        let picker = UIDatePicker()
        picker.datePickerMode = .date
        picker.date = Date()
        picker.preferredDatePickerStyle = .inline
        picker.addTarget(self, action: #selector(datePickerValueChanged(_:)), for: .valueChanged)
        calendarBottomView.addSubview(picker)
                
        calendarBottomView.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(356, 391))
            make.center.equalTo(view.snp.center)
        }

        picker.snp.makeConstraints { make in
            make.size.equalTo(CGSize(width: 356, height: 320))
            make.centerX.equalTo(calendarBottomView.snp.centerX)
            make.top.equalTo(12)
        }
        
    }
    
    func backupRulesSet() {
        view.addSubview(backupRules)
        backupRules.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.bottom.equalTo(0)
        }
        
        backupRules.dismissClosure = {
            self.dismiss(animated: true)
        }
        
        backupRules.selectRuleClosure = {[self] type in
            if let selected = ruleSelectedClosure {
                selected(type)
                if actionSheetType == .backupRules {
                    self.dismiss(animated: true)
                }
            }
        }
    }
    
    @objc func topTapped() {
        self.dismiss(animated: true)
    }
    
    @objc func dateSelect() {
        if folderName.count <= 0 {
            folderName = Date().toString(format: .custom("YYYY-MM-dd")) ?? ""
        }
        if backClosure != nil {
            backClosure!(folderName)
        }
        self.dismiss(animated: true)
    }
    
    @objc func datePickerValueChanged(_ sender: UIDatePicker) {
        folderName = sender.date.toString(format: .custom("YYYY-MM-dd")) ?? ""
    }
    
}

extension LexarActionSheetViewController {
    func checkName(name : String) -> Bool {
        if name.count >= 255 {
            return false
        }
        
        let array = ["?", ".", "/", "╲", "*", "<", ">", "|", " "]
        for item in array {
            if name.contains(item) {
                return false
            }
        }
        
        return true
    }
    
    
}
