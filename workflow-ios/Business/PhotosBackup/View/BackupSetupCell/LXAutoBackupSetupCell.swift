//
//  LXAutoBackupSetupCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/25.
//

import Foundation

class LXAutoBackupSetupCell: UITableViewCell {

    private let containView = UIView()
    private var autoTitle = UILabel()
    private var autoDes = UILabel()
    private var sw = UISwitch()
    
    var switchAutoBackupClosure: (() -> Void)?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createSubViews()
    }
    
    private func createSubViews() {
        contentView.backgroundColor = getLexarColor(type: .color_background0)
        containView.backgroundColor = getLexarColor(type: .color_background0)
        
        autoTitle = titleLabel()
        autoDes = desLabel()
        
        sw = getLexarSwitch()
        sw.addTarget(self, action: #selector(swichValueChange), for: .valueChanged)

        contentView.addSubview(containView)
        containView.addSubview(autoTitle)
        containView.addSubview(autoDes)
        containView.addSubview(sw)
        
        containView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.bottom.equalToSuperview()
        }
        
        sw.snp.makeConstraints { make in
            make.centerY.equalToSuperview()
            make.right.equalToSuperview()
        }
        
        autoTitle.snp.makeConstraints { make in
            make.top.equalTo(0)
            make.left.equalTo(0)
            make.right.equalTo(sw.snp.left).offset(-12)
            make.height.equalTo(22)
        }
        
        autoDes.snp.makeConstraints { make in
            make.left.equalTo(0)
            make.top.equalTo(autoTitle.snp.bottom).offset(8)
            make.right.equalTo(sw.snp.left).offset(-12)

        }
    }
    
    public func configContainView(title: String, des: String) {
        autoTitle.text = title
        autoDes.text = des
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        let swIsOn = kv.bool(forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup, defaultValue: true)
        sw.isOn = swIsOn
    }
    
    private func titleLabel() -> UILabel {
        let label = UILabel()
        label.textColor =  getLexarColor(type:.color_text0)
        label.font = UIFont.boldSystemFont(ofSize: 17)
        return label
    }
    
    private func desLabel() -> UILabel {
        let label = UILabel()
        label.textColor =  getLexarColor(type:.color_text3)
        label.numberOfLines = 0
        label.font = UIFont.systemFont(ofSize: 13)
        return label
    }
    
    @objc func swichValueChange() {
        let kv = LexarMMKVManager.shared.MMKV_Module_Files()
        kv.set(sw.isOn, forKey: Module_FilesManager_keys.k_photos_backup_rules_autobackup)
        
        if let switchAutoBackup = switchAutoBackupClosure{
            switchAutoBackup()
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
