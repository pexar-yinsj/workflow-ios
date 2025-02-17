//
//  LexarActionSheetViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/24.
//

import UIKit
import IQKeyboardManager

enum ActionSheetContentType {
    case setFolderName
    case calendarPicker
    case backupRules
    case filterTypes
    case enoughPowerTips
}

typealias StringClosureCallback = (String) -> Void

class LexarActionSheetViewController: UIViewController {
    
    public var item_from: LexarDiskInfo!
    public var item_to: LexarDiskInfo!
    
    var filterData : [ContentItem] = []
    var selectedFilterData : [FilterRuleType] = []
    
    var nextStepClosure: StringClosureCallback?
    var ruleSelectedClosure: (([Int]) -> Void)?
    var powerTipsClosure:  ((Bool) -> Void)?
    
    public var actionSheetType : ActionSheetContentType = .setFolderName
    var listType: PhotosListType = .drive  // New parameter to differentiate drive and phone
    
    private var currentContentView: UIView?
    
    private var isCheckingName = false  // 标志位，防止多次点击
    
    private lazy var setNameView: LexarSetNameView = {
        let view = LexarSetNameView()
        return view
    }()
    
    private lazy var backupRules: LXBackupRulesSelectView = {
        let view = LXBackupRulesSelectView()
        return view
    }()
    
    private lazy var enoughPower: LexarEnoughPowerView = {
        let view = LexarEnoughPowerView()
        return view
    }()
    
    private lazy var calendarBottomView: UIView = {
        let containerView = UIView(frame: CGRectMake(0, 0, kScreenWidth, 391))
        containerView.backgroundColor = .clear
        
        let view = UIView(frame: CGRectMake((containerView.width - 356)/2, 0, 356, 391))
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
        
        containerView.addSubview(view)
        return containerView
    }()
    
    private var folderName: String = ""
    var backClosure: StringClosureCallback?

    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = getLexarColor(type: .color_view_clear)
        
        if (actionSheetType == .setFolderName) {
            IQKeyboardManager.shared().keyboardDistanceFromTextField = 120.0
        }
        
        initView()
    }
        
    override func viewDidAppear(_ animated: Bool) {
        UIView.animate(withDuration: 0.3, delay: 0.0, options: [], animations: {
            self.view.backgroundColor = getLexarColor(type:.color_view_clear)
        }, completion: { _ in
            print(message: "[LexarActionSheetViewController] viewDidAppear")
        })
        
        switch actionSheetType {
        case .calendarPicker:
            // 日历
            calendarPicker()
        case .setFolderName:
            // 文夹名选择
            setFolderName()
        case .enoughPowerTips:
            setEnoughTips()
        case .backupRules:
            // 备份规则
            backupRulesSet()
            let item = ContentItem(sectionTitle: "", itemTitles: ["app_album_back_up_photos_and_videos".lx_localized(), "app_album_backup_photos".lx_localized(), "app_album_back_up_videos".lx_localized()], itemTypes: [.rule_photo_video, .rule_photo, .rule_video])
            backupRules.configDataSource(items: [item], acType: .backupRules,listType: listType,selectedFilterData: [])
        case .filterTypes:
                  backupRulesSet()
                  backupRules.configDataSource(items: filterData, acType: .filterTypes,listType: listType,selectedFilterData: selectedFilterData)
        default:
            print(message: "Unknow actionSheetType")
        }
        
    }
    
    func initView() {
        if actionSheetType == .backupRules {
            backupRulesSet()
        }
    }
    
    func dismissPresentVC(animated flag: Bool) {
        guard let currentContentView = currentContentView else {
            self.dismiss(animated: false, completion: nil)
            return
        }
        
        UIView.animate(withDuration: 0.3, delay: 0, options: [], animations: { [weak self] in
            guard let self = self else { return }
            
            // Move the current content view down off the screen
            currentContentView.frame.origin.y = self.view.frame.height
            
            // Fade out the view's background color
            self.view.alpha = 0.0
        }, completion: { [weak self] _ in
            guard let self = self else { return }
            
            // Clear currentContentView and dismiss the view controller
            self.currentContentView = nil
            self.dismiss(animated: false, completion: nil)
        })
    }
    
    func setEnoughTips() {
        enoughPower.dismissClosure = { notshow in
            print(message: "[enoughPowerTipsView] enoughPower = \(notshow)")
            self.dismiss(animated: true)
            if let tips = self.powerTipsClosure {
                tips(notshow)
            }
        }
        
        let epView = UIView()
        epView.backgroundColor = getLexarColor(type: .color_card0)
        epView.layer.cornerRadius = 16
        epView.layer.masksToBounds = true
        epView.addSubview(enoughPower)
        view.addSubview(epView)
        epView.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
            make.center.equalTo(view.snp.center)
        }
        enoughPower.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        epView.y = self.view.height
        // 名称选择器
        UIView.animate(withDuration: 0.5, delay: 0.0, options: [], animations: {
            epView.y = (self.view.height - epView.height) / 2
        }, completion: { _ in
            print(message: "[enoughPowerView] show enoughPowerView animation complete")
        })
    }
    
    func setFolderName() {
        view.addSubview(setNameView)
        setNameView.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.bottom.equalTo(0)
        }
        
        currentContentView = setNameView  // Set currentContentView
        
        setNameView.dismissClosure = {
            self.dismissPresentVC(animated: true)
        }
        
        setNameView.datePickerClosure = { [self] in
            let pick = LexarActionSheetViewController()
            pick.actionSheetType = .calendarPicker
            pick.item_from = item_from
            pick.item_to = item_to
            pick.modalPresentationStyle = .overFullScreen
            self.present(pick, animated: false)
            pick.backClosure = { [self] (name: String) -> Void in
                folderName = name
                print(message: folderName)
                // 名称要拼接上去
                self.setNameView.folderName = self.setNameView.folderName + folderName
            }
        }
        
        // 防止快速点击，出现弹出两次LXQuickBackProgressVC_V2
        setNameView.nextClosure = { [weak self] (name) in
            guard let self = self else { return }
            // 防止多次点击
            guard !self.isCheckingName else { return }
            self.isCheckingName = true  // 设置标志位
            
            let nameValid = self.checkName(name: name)
            if nameValid {
                LXLocalNotificationService.checkNotificationAccess { granted in
                    self.checkFolder(name: name)
                }
//                self.checkNotificationAccess(name)
            } else {
                LexarAlertController.alert("", message: NSLocalizedString("file_manager_backup_folder_name_rules", comment: ""), buttons: [NSLocalizedString("ok", comment: "")]) { action, index in
                    // 重置标志位，允许再次点击
                    self.isCheckingName = false
                }
            }
        }
                
        self.setNameView.y = self.view.height
        // 名称选择器
        UIView.animate(withDuration: 0.1, delay: 0.0, options: [], animations: {
            self.setNameView.y = self.view.height - self.setNameView.height
        }, completion: { _ in
            print(message: "[setFolderName] show nameView animation complete")
        })
    
    }
    
//    // 检查是否允许通知
//    @objc func checkNotificationAccess (_ name: String) {
//        DispatchQueue.main.async { [self] in
//            let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
//            let accept = mmkv.bool(forKey: Module_private_keys.k_notificationPopupShowStatus)
//            if accept == true {
//                self.checkFolder(name: name)
//            } else {
//                self.showNotificationAccessAlert(name)
//            }
//        }
//    }
//    
//    // 展示通知权限的弹窗
//    private func showNotificationAccessAlert (_ name: String) {
//        DispatchQueue.main.async { [self] in
//            let alertView = LXAlertView()
//            let contentView = LXNotificationAlertView.init(frame:CGRect(x: 0, y: 0, width: 328, height: 370))
//            contentView.allowClosure = {
//                let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
//                mmkv.set(true, forKey: Module_private_keys.k_notificationAcceptStatus)
//                alertView.dismissCustomContentAlertView()
//                LXLocalNotificationService.requestNotificationAuthorizationWithCompletion {[self] granted in
//                    self.checkFolder(name: name)
//                }
//            }
//            contentView.cancleClosure = {[self] in
//                let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
//                mmkv.set(false, forKey: Module_private_keys.k_notificationAcceptStatus)
//                alertView.dismissCustomContentAlertView()
//                self.checkFolder(name: name)
//            }
//            
//            alertView.showCustomContentAlertView(contentView)
//        }
//        let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
//        mmkv.set(true, forKey: Module_private_keys.k_notificationPopupShowStatus)
//    }
    
    
    func checkFolder(name: String) {
        let des = getLexarFileUrl(sourceUrl: item_to.path.absoluteString, item: name)
        
        guard let desUrl = URL(string: des) else {
            print(message: "Failed to create url: \(des)")
            return
        }
        let safePath = desUrl.path()
        let safePath1 = desUrl.safeURL()?.path() ?? desUrl.path()
        let safePath2 = desUrl.normalizedSafeURL()?.path() ?? desUrl.path()
        let safePath3 = desUrl.normalizedPath()
        let fileManager = FileManager.default
        
        if fileManager.fileExists(atPath: safePath) ||
            fileManager.fileExists(atPath: safePath1) ||
            fileManager.fileExists(atPath: safePath2) ||
            fileManager.fileExists(atPath: safePath3) {
            // 目录已存在
            DispatchQueue.main.async { [self] in
                let msg = String(format: NSLocalizedString("file_manager_backup_destinational_already_exist", comment: ""), name)
                LexarAlertController.alert("", message: msg,
                                           buttons: [NSLocalizedString("no", comment: ""), NSLocalizedString("yes", comment: "Yes")]) { [self] action, idx in
                    if idx == 1 {
                        checkDiskSize(name: name)
                    } else {
                        // 重置标志位，允许再次点击
                        self.isCheckingName = false
                    }
                }
            }
        } else {
            if item_from.path.startAccessingSecurityScopedResource() &&
                item_to.path.startAccessingSecurityScopedResource() {
                checkDiskSize(name: name)
            }
        }
    }
    
    func checkDiskSize(name: String) {
        let item_fsize = item_from.total
        let item_tsize = item_to.available
        if item_tsize < item_fsize {
            LexarAlertController.alert("", message: NSLocalizedString("app_filemanager_destination_no_enough_space", comment: ""), buttons: [NSLocalizedString("ok", comment: "")]) { action, index in
                // 重置标志位，允许再次点击
                self.isCheckingName = false
            }
        } else {
            // 检查源文件是否大于0
            let hasFilesToTransfer = item_fsize > 0

            // 检查目标位置是否有不足1.1倍文件大小的空间
            let isSpaceInsufficient = Double(item_tsize) < 1.1 * Double(item_fsize)

            if hasFilesToTransfer && isSpaceInsufficient{
                let msg = NSLocalizedString("app_filemanager_ten_percent_more_space_tip", comment: "")
                LexarAlertController.alert("", message: msg, buttons: [NSLocalizedString("no", comment: ""), NSLocalizedString("yes", comment: "Yes")]) { action, index in
                    if index == 1 {
//                        let quickStatus = LexarQuickBackProgressController()
                        // TODO:Comic 替换新类
                        DispatchQueue.main.async { [self] in
                            let quickStatus = LXQuickBackProgressVC_V2()
                            quickStatus.modalPresentationStyle = .fullScreen
                            quickStatus.item_from = self.item_from
                            quickStatus.item_to = self.item_to
                            quickStatus.folderName = name
                            self.present(quickStatus, animated: true)
                        }
                    } else {
                        // 重置标志位，允许再次点击
                        self.isCheckingName = false
                    }
                }
            } else {
//                let quickStatus = LexarQuickBackProgressController()
                // TODO:Comic 替换新类
                DispatchQueue.main.async { [self] in
                    let quickStatus = LXQuickBackProgressVC_V2()
                    quickStatus.modalPresentationStyle = .fullScreen
                    quickStatus.item_from = self.item_from
                    quickStatus.item_to = self.item_to
                    quickStatus.folderName = name
                    self.present(quickStatus, animated: true)
                }
            }
        }
    }
    
    func calendarPicker() {
        view.addSubview(calendarBottomView)
        currentContentView = calendarBottomView  // Set currentContentView
        
        let picker = UIDatePicker()
        picker.datePickerMode = .date
        picker.date = Date()
        picker.preferredDatePickerStyle = .inline
        picker.addTarget(self, action: #selector(datePickerValueChanged(_:)), for: .valueChanged)
        calendarBottomView.addSubview(picker)
                
        calendarBottomView.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(kScreenWidth, 391))
            make.center.equalTo(view.snp.center)
        }

        picker.snp.makeConstraints { make in
            make.size.equalTo(CGSize(width: 356, height: 320))
            make.centerX.equalTo(calendarBottomView.snp.centerX)
            make.top.equalTo(12)
        }
        
        // 动画显示日期选择器
        calendarBottomView.y = self.view.height;
        UIView.animate(withDuration: 0.3, delay: 0, options: [], animations: {
            self.calendarBottomView.y = (self.view.height - self.calendarBottomView.height)/2
        }, completion: { _ in
            print(message: "[calendarPicker] show datepicker animation complete")
        })
    }
    
    func backupRulesSet() {
        view.addSubview(backupRules)
        backupRules.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.bottom.equalTo(0)
        }
        
        currentContentView = backupRules  // Set currentContentView
        
        backupRules.dismissClosure = {
            self.dismissPresentVC(animated: true)
        }
        
        backupRules.selectRuleClosure = {[self] type in
            if let selected = ruleSelectedClosure {
                selected(type)
                if actionSheetType == .backupRules ||  actionSheetType == .filterTypes{
                    // [产品体验] 用户点击关闭退出的时候再根据选项展示文件，而不是选一个就自动关闭filter窗让用户直接看到新的展示
                    //                    self.dismissPresentVC(animated: true)
                }
            }
        }
        // 动画显示日期选择器
        backupRules.y = self.view.height;
        UIView.animate(withDuration: 0.3, delay: 0, options: [], animations: {
            self.backupRules.y = (self.view.height - self.backupRules.height)/2
        }, completion: { _ in
            print(message: "[BackupRules] show BackupRules animation complete")
        })
    }
    
    @objc func topTapped() {
        self.dismissPresentVC(animated: true)
    }
    
    @objc func dateSelect() {
        if folderName.count <= 0 {
            folderName = Date().toString(format: .custom("YYYY-MM-dd")) ?? ""
        }
        if backClosure != nil {
            backClosure!(folderName)
        }
        self.dismissPresentVC(animated: true)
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
        
        let pattern = "^[^ .].*$"
        let regex = try! NSRegularExpression(pattern: pattern, options: [])
        
        // ensures the first character is neither a space ( ) nor a period (.).
        let range = NSRange(location: 0, length: name.utf16.count)
        if regex.firstMatch(in: name, options: [], range: range) != nil {
            // The string does not start with a space or period
            let array = ["?", "、", "/", "\\", "*", "<", ">", "|", ":", "\"", "#"]
            for item in array {
                if name.contains(item) {
                    return false
                }
            }
        }
        
        return true
    }
    
    
}
