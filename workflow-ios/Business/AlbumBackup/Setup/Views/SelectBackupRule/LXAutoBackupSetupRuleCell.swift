//
//  LXAutoBackupSetupRuleCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/25.
//

import Foundation

class LXAutoBackupSetupRuleCell: UITableViewCell {
    
    private var photosSwitch = UISwitch()
    private var videosSwitch = UISwitch()
    
    var backupFileTypeSwitchChangeCallback: ((FilterRuleType) -> Void)?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createSubViews()
    }
    
    private func createSubViews() {
        contentView.backgroundColor = getLexarColor(type: .color_background0)
        
        let containView = UIView()
        containView.backgroundColor = getLexarColor(type: .color_background0)
        contentView.addSubview(containView)
        containView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.bottom.equalToSuperview()
        }
        
        let contentsLabel = UILabel()
        contentsLabel.textColor = getLexarColor(type:.color_text0)
        contentsLabel.font = UIFont.boldSystemFont(ofSize: 15)
        contentsLabel.text = "app_album_backup_contents".lx_localized()
        containView.addSubview(contentsLabel)
        contentsLabel.snp.makeConstraints { make in
            make.top.equalTo(16)
            make.left.right.equalTo(0)
            make.height.equalTo(20)
        }
        
        let photosItem = UIView()
        photosItem.backgroundColor = getLexarColor(type: .color_background0)
        containView.addSubview(photosItem)
        photosItem.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(contentsLabel.snp.bottom).offset(12)
            make.height.equalTo(31)
        }
        
        let photosLabel = UILabel()
        photosLabel.textColor = getLexarColor(type:.color_text0)
        photosLabel.font = UIFont.systemFont(ofSize: 15)
        photosLabel.text = "app_album_photos".lx_localized()
        photosItem.addSubview(photosLabel)
        photosLabel.snp.makeConstraints { make in
            make.left.top.equalTo(0)
            make.height.equalTo(31)
        }
        
        photosSwitch = getLexarSwitch()
        photosSwitch.addTarget(self, action: #selector(switchValueChange), for: .valueChanged)
        photosItem.addSubview(photosSwitch)
        photosSwitch.snp.makeConstraints { make in
            make.right.top.equalTo(0)
        }
        
        let videosItem = UIView()
        videosItem.backgroundColor = getLexarColor(type: .color_background0)
        containView.addSubview(videosItem)
        videosItem.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(photosItem.snp.bottom).offset(12)
            make.height.equalTo(31)
        }
        
        let videosLabel = UILabel()
        videosLabel.textColor = getLexarColor(type:.color_text0)
        videosLabel.font = UIFont.systemFont(ofSize: 15)
        videosLabel.text = "app_album_videos".lx_localized()
        videosItem.addSubview(videosLabel)
        videosLabel.snp.makeConstraints { make in
            make.left.top.equalTo(0)
            make.height.equalTo(31)
        }
        
        videosSwitch = getLexarSwitch()
        videosSwitch.addTarget(self, action: #selector(switchValueChange), for: .valueChanged)
        videosItem.addSubview(videosSwitch)
        videosSwitch.snp.makeConstraints { make in
            make.right.top.equalTo(0)
        }
    }
    
    
    /// UISwitch 值改变后设置本地存储的备份文件类型的值
    @objc private func switchValueChange() {
        let oldRuleType = LXAlbumBackupSetManager.shared.getAlbumBackupFileType() // 切换之前筛选的备份文件类型
        if (photosSwitch.isOn && videosSwitch.isOn) {
            LXAlbumBackupSetManager.shared.setSelectedBackupFileType(fileType: FilterRuleType.rule_photo_video)
        }
        
        if (photosSwitch.isOn && !videosSwitch.isOn) {
            LXAlbumBackupSetManager.shared.setSelectedBackupFileType(fileType: FilterRuleType.rule_photo)
        }
        
        if (!photosSwitch.isOn && videosSwitch.isOn) {
            LXAlbumBackupSetManager.shared.setSelectedBackupFileType(fileType: FilterRuleType.rule_video)
        }
        
        if (!photosSwitch.isOn && !videosSwitch.isOn) {
            LXAlbumBackupSetManager.shared.setSelectedBackupFileType(fileType: FilterRuleType.unknown)
        }
        
        if let switchChanged = backupFileTypeSwitchChangeCallback{
            switchChanged(oldRuleType)
        }
    }
    
    /// 通过读取出来的本地存储的相册备份规则，设置 Swith 开关的状态·
    func configContainView (_ backupRule: FilterRuleType) {
        switch backupRule {
        case .unknown:
            photosSwitch.isOn = false
            videosSwitch.isOn = false
        case .rule_photo_video:
            photosSwitch.isOn = true
            videosSwitch.isOn = true
        case .rule_photo:
            photosSwitch.isOn = true
            videosSwitch.isOn = false
        case .rule_video:
            photosSwitch.isOn = false
            videosSwitch.isOn = true
        default:
            photosSwitch.isOn = true
            videosSwitch.isOn = true
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
