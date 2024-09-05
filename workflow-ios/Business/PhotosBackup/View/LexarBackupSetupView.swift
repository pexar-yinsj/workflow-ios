//
//  LexarBackupSetupView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/27.
//

import UIKit

class LexarBackupSetupView: UIView, UITableViewDelegate, UITableViewDataSource {
    
    var setRulesClosure: (() -> Void)?
    var finishClosure: (() -> Void)?
    
    lazy var tableView: UITableView = {
        let tableView = UITableView(frame: CGRectZero, style: .grouped)
        tableView.register(LexarAutoCell.self, forCellReuseIdentifier: "LexarAutoCell")
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = false
//        tableView.estimatedRowHeight = 78
        tableView.separatorInset = .zero
        return tableView
    }()
    
    lazy var finishButton: UIButton = {
        let btn = getLexarPriaryButton(title: "Finish", sizeType: .s_large)
        btn.isEnabled = true
        btn.addTarget(self, action: #selector(finishAction), for: .touchUpInside)
        return btn
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }
    
    private func createSubViews() {
        addSubview(finishButton)
        addSubview(tableView)
        
        finishButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-34)
            make.height.equalTo(52)
        }
        
        tableView.snp.makeConstraints { make in
            make.left.right.top.equalTo(0)
            make.bottom.equalTo(finishButton.snp.top).offset(-8)
        }
    }
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 2
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "LexarAutoCell") as! LexarAutoCell
        cell.selectionStyle = .none
        if indexPath.row == 0 {
            cell.configContainView(type: .right_switch, title: "Automatically Backup", des: "Automatically back up items when connected your device and open the App immediately")
        } else if indexPath.row == 1 {
            let mmkv = LexarMMKVManager().MMKV_Module_Files()
            let type = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_rules)
            
            cell.configContainView(type: .right_img, title: "Backup Rules", des: desFrom(type: filterRuleType(rawValue: type) ?? .rule_photo_video))
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath.row == 1 {
            if let setRules = setRulesClosure {
                setRules()
            }
        }
    }
    
    func desFrom(type: filterRuleType) -> String {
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
    
    @objc private func finishAction() {
        if let finish = finishClosure {
            finish()
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}

class LexarAutoCell: UITableViewCell {
    
    enum cellType {
        case right_switch
        case right_img
    }
    
    private let containView = UIView()
    private var autoTitle = UILabel()
    private var autoDes = UILabel()
    private var sw = UISwitch()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createSubViews()
    }
    
    private func createSubViews() {
        
        autoTitle = titleLabel()
        autoDes = desLabel()
        
        let line = UIView()
        line.backgroundColor = .green

        contentView.addSubview(containView)
        contentView.addSubview(autoTitle)
        contentView.addSubview(autoDes)
        contentView.addSubview(line)
        
        containView.snp.makeConstraints { make in
            make.right.equalTo(-24)
            make.size.equalTo(CGSize(width: 54, height: 32))
            make.centerY.equalTo(contentView.snp.centerY)
        }
        autoTitle.snp.makeConstraints { make in
            make.top.equalTo(12)
            make.left.equalTo(24)
            make.right.equalTo(containView.snp.left).offset(-12)
        }
        autoDes.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.bottom.equalTo(-12)
            make.top.equalTo(autoTitle.snp.bottom).offset(8)
            make.right.equalTo(containView.snp.left).offset(-12)
        }
        line.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(0)
            make.height.equalTo(1)
        }
    }
    
    public func configContainView(type: cellType, title: String, des: String) {
        for subview in containView.subviews {
            subview.removeFromSuperview()
        }
        
        autoTitle.text = title
        autoDes.text = des
        
        if type == .right_switch {
            let kv = LexarMMKVManager.shared.MMKV_Module_Files()
            let swIsOn = kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
            sw = getLexarSwitch()
            sw.isOn = swIsOn
            sw.addTarget(self, action: #selector(swichValueChange), for: .valueChanged)
            containView.addSubview(sw)
            sw.snp.makeConstraints { make in
                make.edges.equalTo(0)
            }
        } else if type == .right_img {
            let img = UIImageView(image: UIImage(named: "chevron_right"))
            containView.addSubview(img)
            img.snp.makeConstraints { make in
                make.size.equalTo(CGSizeMake(20, 20))
                make.centerY.equalTo(containView.snp.centerY)
                make.right.equalTo(0)
            }
        }
    }
    
    private func titleLabel() -> UILabel {
        let label = UILabel()
        label.textColor = .red
        label.font = getLexarFont(type: .font_body_semibold3)
        return label
    }
    
    private func desLabel() -> UILabel {
        let label = UILabel()
        label.textColor = .red
        label.numberOfLines = 0
        label.font = getLexarFont(type: .font_body_semibold3)
        return label
    }
    
    @objc func swichValueChange() {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        kv.set(sw.isOn, forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
