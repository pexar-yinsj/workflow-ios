//
//  LXSelectBackupRuleView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/27.
//

import UIKit

class LXSelectBackupRuleView: LXBaseView, UITableViewDelegate, UITableViewDataSource {
    
    var setRulesClosure: (() -> Void)?
    var finishClosure: (() -> Void)?
    var selectBackupAlbumClosure: (() -> Void)?
    private var selectAlbumCount: Int = 0
    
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
        tableView.separatorInset = .zero
        return tableView
    }()
    
    // Initialize with PageSource
    init(frame: CGRect, source: PageSource) {
        self.pageSource = source // Initialize the property first
        super.init(frame: frame)  // Then call the superclass initializer
        createSubViews()
        checkSystemAlbumAccess()
        NotificationCenter.default.addObserver(self, selector: #selector(checkSystemAlbumAccess), name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    
    required init?(coder: NSCoder) {
        self.pageSource = .settingPage // Provide a default value, or handle this according to your logic
        super.init(coder: coder)
        createSubViews()
    }
    
    public func refreshBackupRuleView () {
        self.tableView.reloadData()
    }
    
    private func createSubViews() {
        addSubview(tableView)
        self.backgroundColor = getLexarColor(type: .color_background0)
        tableView.snp.makeConstraints { make in
            make.top.equalTo(0)
            make.left.right.equalTo(0)
            make.bottom.equalTo(-20)
        }
        setupTableFooterView()
    }
    
    
    private func setupTableFooterView() {
        // Create the footer view
        let footerView = UIView(frame: CGRect(x: 0, y: 0, width: tableView.frame.width, height: 1))
        footerView.backgroundColor = .clear // Make the footer background clear
        
        // Create the line view
        let line = UIView()
        line.backgroundColor = getLexarColor(type: .color_boarder0)
        footerView.addSubview(line)
        
        // Set constraints for the line inside the footer
        line.snp.makeConstraints { make in
            make.left.equalTo(20)
            make.right.equalTo(-24)
            make.top.equalTo(24)
            make.height.equalTo(1) // Line height of 1 pixel
        }
        
        // Set the footerView as the tableFooterView of the tableView
        tableView.tableFooterView = footerView
    }
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        let autoBackupSupport = LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup() ? 1 : 0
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
                cellHeight = 84 + 22
            default:
                break
            }
        } else if self.pageSource == .initialSetup {
            switch indexPath.row {
            case 0:
                cellHeight = 78
            case 1:
                cellHeight = 84 + 22
            default:
                break
            }
        }
        return cellHeight
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if self.pageSource == .settingPage {
            switch indexPath.row {
            case 0:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXBackupSetupDriveCell", for: indexPath) as! LXBackupSetupDriveCell
                cell.selectionStyle = .none
                let rootBackupFolerName = LXPhotoBackupManager.shared?.generateAlbumBackupFolderName() ?? "Lexar Photos Backup/Unknown"
                cell.configContainView(title: "app_album_backup_driver".lx_localized(), des: String(format:  "app_album_backup_destination_folder".lx_localized(), rootBackupFolerName))
                return cell
            case 1:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXBackupSetupAlbumsCell", for: indexPath) as! LXBackupSetupAlbumsCell
                cell.selectionStyle = .none
                let desc = self.selectAlbumCount > 0 ? String(format: "app_album_selected_albums_tip".lx_localized(),self.selectAlbumCount) : "No albums selected"
                cell.configContainView(title: "app_album_select_phone_albums".lx_localized(), des: desc)
                return cell
            case 2:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXAutoBackupSetupCell", for: indexPath) as! LXAutoBackupSetupCell
                cell.selectionStyle = .none
                cell.configContainView(title: "app_album_automatically_backup".lx_localized(), des: "app_album_automatically_backup_tip".lx_localized())
                cell.switchAutoBackupClosure = {
                    self.switchSupportAutoBackup()
                }
                return cell
            case 3:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXAutoBackupSetupRuleCell", for: indexPath) as! LXAutoBackupSetupRuleCell
                cell.selectionStyle = .none
                let backupRule = LXAlbumBackupSetManager.shared.getAlbumBackupFileType()
                cell.configContainView(backupRule)
                cell.backupFileTypeSwitchChangeCallback = { [self] fileType in
                    let rule = LXAlbumBackupSetManager.shared.getAlbumBackupFileType()
                    if rule == FilterRuleType.unknown {
                        // 准备同时关闭照片和视频备份选项时先弹窗确认
                        self.showCloseAlbumAutoBackupConfirmationDialog { [weak self] confirmed in
                            guard let self = self else { return }
                            if (confirmed) {
                                // 选择 Yes，则需要将自动备份关闭，同时将本地备份文件类型改为unknown。选择 No，则不用重置刷新 tableview 即可
                                LXAlbumBackupSetManager.shared.setSelectedBackupFileType(fileType: FilterRuleType.unknown)
                                LXAlbumBackupSetManager.shared.setAutoBackupStatus(isSupportAutoBackup: false)
                                self.showBackupRuleChangeConfirmAlert()
                            } else {
                                LXAlbumBackupSetManager.shared.setSelectedBackupFileType(fileType: fileType)
                            }
                            self.tableView.reloadData()
                        }
                    } else {
                        self.showBackupRuleChangeConfirmAlert()
                    }
                }
                return cell
            default:
                fatalError("Invalid row in Initial Setup")
            }
        } else if self.pageSource == .initialSetup {
            switch indexPath.row {
            case 0:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXAutoBackupSetupCell", for: indexPath) as! LXAutoBackupSetupCell
                cell.selectionStyle = .none
                cell.configContainView(title: "app_album_automatically_backup".lx_localized(), des: "app_album_automatically_backup_tip".lx_localized())
                cell.switchAutoBackupClosure = {
                    self.switchSupportAutoBackup()
                }
                return cell
            case 1:
                let cell = tableView.dequeueReusableCell(withIdentifier: "LXAutoBackupSetupRuleCell", for: indexPath) as! LXAutoBackupSetupRuleCell
                cell.selectionStyle = .none
                let backupRule = LXAlbumBackupSetManager.shared.getAlbumBackupFileType()
                cell.configContainView(backupRule)
                cell.backupFileTypeSwitchChangeCallback = { [self] fileType in
                    let rule = LXAlbumBackupSetManager.shared.getAlbumBackupFileType()
                    if rule == FilterRuleType.unknown {
                        // 准备同时关闭照片和视频备份选项时弹窗确认
                        self.showCloseAlbumAutoBackupConfirmationDialog { [weak self] confirmed in
                            guard let self = self else { return }
                            if (confirmed) {
                                // 选择 Yes，则需要将自动备份关闭，同时将本地备份文件类型改为unknown。选择 No，则不用重置刷新 tableview 即可
                                LXAlbumBackupSetManager.shared.setSelectedBackupFileType(fileType: FilterRuleType.unknown)
                                LXAlbumBackupSetManager.shared.setAutoBackupStatus(isSupportAutoBackup: false)
                            } else {
                                LXAlbumBackupSetManager.shared.setSelectedBackupFileType(fileType: fileType)
                            }
                            self.tableView.reloadData()
                        }
                    }
                }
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
                presentSelectBackupAlbums()
            case 2:
                // Handle Backup Albums selection
                print("Backup Albums selected")
            case 3:
                print("Tap Backup rule cell")
            default:
                break
            }
        } else if self.pageSource == .initialSetup {
            switch indexPath.row {
            case 0:
                // Handle Automatically Backup option
                print("Automatically Backup option selected")
            case 1:
                print("Tap Backup rule cell")
            default:
                break
            }
        }
    }
    
    /// 自动备份开关改变时调用
    func switchSupportAutoBackup() {
        if (LXAlbumBackupSetManager.shared.isSupportAlbumAutoBackup()) {
            // 打开自动备份
            LXAlbumBackupSetManager.shared.setSelectedBackupFileType(fileType: FilterRuleType.rule_photo_video)
            self.tableView.reloadData()
            self.showBackupRuleChangeConfirmAlert()
            return
        } else {
            // 关闭自动备份时弹窗确认
            showCloseAlbumAutoBackupConfirmationDialog { [weak self] confirmed in
                guard let self = self else { return }
                if (!confirmed) {
                    LXAlbumBackupSetManager.shared.setAutoBackupStatus(isSupportAutoBackup: true)
                } else {
                    self.showBackupRuleChangeConfirmAlert()
                }
                self.tableView.reloadData()
            }
        }
    }
    
    /// 请求相册权限后更新页面
    @objc private func checkSystemAlbumAccess() {
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            DispatchQueue.main.async {
                if status == .authorized {
                    // 允许完全访问
                    let selectedAlbums = LXAlbumBackupSetManager.shared.getUserSelectedAlbumBackupAlbums()
                    self.selectAlbumCount = selectedAlbums?.count ?? 0
                } else {
                    // 受限访问或无权限
                    self.selectAlbumCount = 0
                }
                self.tableView.reloadData()
            }
        }
    }
    
    func desFrom(type: FilterRuleType) -> String {
        var desString = ""
        switch type {
        case .rule_photo:
            desString = "app_album_backup_photos".lx_localized()
            break
        case .rule_video:
            desString = "app_album_back_up_videos".lx_localized()
            break
        default:
            desString = "Back up all photos and videos "
            break
        }
        return desString
    }
    
    /// 点击了 Finish Button
    func finishAction() {
//        if let finish = finishClosure {
//            finish()
//        }

        // TODO:[国际化]
        LXAlertView.showLXAlertView(
            topImageName: nil,
            title: "iCloud items Unsupported".lx_localized(),
            description: "iCloud items cannot be backed up at the moment. Support will be added in the next release.".lx_localized(),
            attributedDescription: nil,
            allowBtnTitle: "ok".lx_localized(),
            cancleBtnTitle: "",
            allowCallback: { [weak self] in
                guard let self = self else { return }
                self.finishClosure?()
            },
            cancleCallBack: nil
        )
    }
    
    private func presentSelectBackupAlbums() {
        let selectPhotoVC = LXSelectSystemAlbumsVC()
        selectPhotoVC.modalPresentationStyle = .fullScreen
        selectPhotoVC.selectAlbumsClosure = {
            let selectedAlbums = LXAlbumBackupSetManager.shared.getUserSelectedAlbumBackupAlbums()
            self.selectAlbumCount = selectedAlbums?.count ?? 0
            self.tableView.reloadData()
            self.finishClosure?()
        }
        
        if let topController = self.getTopMostViewController() {
            topController.present(selectPhotoVC, animated: true)
        }
    }
    
    /// 当正在备份中时改变备份规则需要弹窗确认
    private func showBackupRuleChangeConfirmAlert () {
        let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
        if ![.backuping].contains(currentStatus){
            // 未正在备份中时不处理
            return
        }
        let fullStr = "app_album_auto_backup_config_change_tip".lx_localized()
        let fullText = NSMutableAttributedString(string: fullStr, attributes: [
            .font: UIFont.systemFont(ofSize: 13),
            .foregroundColor: getLexarColor(type: .color_text0)
        ])
        let alert = UIAlertController(title: nil, message: nil, preferredStyle: .alert)
        alert.setValue(fullText, forKey: "attributedMessage")
        let yesAction = UIAlertAction(title: "ok".lx_localized(), style: .default) {_ in }
        alert.addAction(yesAction)
        let actionColor = getLexarColor(type: .color_text0)
        yesAction.setValue(actionColor, forKey: "titleTextColor")
        if let topController = getTopMostViewController() {
            topController.present(alert, animated: true, completion: nil)
        }
    }
    
    /// 关闭自动备份开关时弹窗确认
    /// - Parameter completion: 确认后的回调
    private func showCloseAlbumAutoBackupConfirmationDialog(completion: @escaping (Bool) -> Void) {
        // 给部分字体加粗
        let fullStr = "app_album_turn_off_auto_backup_tip".lx_localized()
        let boldStr = "app_album_turn_off_auto_backup_tip_highlight".lx_localized()
        
        let fullText = NSMutableAttributedString(string: fullStr, attributes: [
            .font: UIFont.systemFont(ofSize: 13),
            .foregroundColor: getLexarColor(type: .color_text0)
        ])
        let regularFont = UIFont.systemFont(ofSize: 13)
        let boldFont = UIFont.boldSystemFont(ofSize: 13)
        fullText.addAttribute(.font, value: regularFont, range: NSRange(location: 0, length: fullStr.count))
        if let range = fullStr.range(of: boldStr) {
            let nsRange = NSRange(range, in: fullStr)
            fullText.addAttribute(.font, value: boldFont, range: nsRange)
        }
        
        let alert = UIAlertController(title: nil, message: nil, preferredStyle: .alert)
        alert.setValue(fullText, forKey: "attributedMessage")
        
        let noAction = UIAlertAction(title: "no".lx_localized(), style: .default) { _ in
            completion(false)
        }
        alert.addAction(noAction)
        
        let yesAction = UIAlertAction(title: "yes".lx_localized(), style: .default) { _ in
            completion(true)
        }
        alert.addAction(yesAction)
        
        // 设置两个按钮的字体颜色为相同的颜色
        let actionColor = getLexarColor(type: .color_text0)
        noAction.setValue(actionColor, forKey: "titleTextColor")
        yesAction.setValue(actionColor, forKey: "titleTextColor")
        
        if let topController = getTopMostViewController() {
            topController.present(alert, animated: true, completion: nil)
        }
    }
}

