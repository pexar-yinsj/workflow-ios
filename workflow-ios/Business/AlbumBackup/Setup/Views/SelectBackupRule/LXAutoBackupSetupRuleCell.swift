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
    private var containView = UIView()
    private var contentsLabel = UILabel()
    private var photosItem = UIView()
    private var photosLabel = UILabel()
    private var videosItem = UIView()
    private var videosLabel = UILabel()
    private var line = UIView()
    
    var backupFileTypeSwitchChangeCallback: ((FilterRuleType) -> Void)?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createSubViews()
    }
    
    private func contentsLab() -> UILabel {
        let label = UILabel()
        label.textColor = getLexarColor(type:.color_text0)
        label.font = UIFont.boldSystemFont(ofSize: 15)
        label.text = "app_album_backup_contents".lx_localized()
        label.numberOfLines = 0
        return label
    }
    
    private func photosLab() -> UILabel {
        let label = UILabel()
        label.numberOfLines = 0
        label.textColor = getLexarColor(type:.color_text0)
        label.font = UIFont.systemFont(ofSize: 15)
        label.text = "app_album_photos".lx_localized()
        return label
    }
    
    private func videosLab() -> UILabel {
        let label = UILabel()
        label.numberOfLines = 0
        label.textColor = getLexarColor(type:.color_text0)
        label.font = UIFont.systemFont(ofSize: 15)
        label.text = "app_album_videos".lx_localized()
        return label
    }

    private func createSubViews() {
        contentView.backgroundColor = getLexarColor(type: .color_background0)
        
        containView.backgroundColor = getLexarColor(type: .color_background0)
        contentView.addSubview(containView)
        line.backgroundColor = getLexarColor(type:.color_boarder0)
        containView.addSubview(line)
        
        contentsLabel = contentsLab()
        containView.addSubview(contentsLabel)
        
        containView.addSubview(photosItem)
        photosLabel = photosLab()
        photosItem.addSubview(photosLabel)
        photosSwitch = getLexarSwitch()
        photosSwitch.addTarget(self, action: #selector(switchValueChange), for: .valueChanged)
        photosItem.addSubview(photosSwitch)
        
        containView.addSubview(videosItem)
        videosLabel = videosLab()
        videosItem.addSubview(videosLabel)
        videosSwitch = getLexarSwitch()
        videosSwitch.addTarget(self, action: #selector(switchValueChange), for: .valueChanged)
        videosItem.addSubview(videosSwitch)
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
    
    private func updateUIConstraints() {
        containView.snp.makeConstraints { make in
            make.top.equalTo(4)
            make.left.equalTo(24)
            make.right.equalTo(-24)
        }
        
        contentsLabel.snp.makeConstraints { make in
            make.top.left.equalTo(0)
            make.right.equalTo(-63)
        }
        
        photosItem.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(contentsLabel.snp.bottom).offset(8)
            make.height.equalTo(31)
        }
        photosLabel.snp.makeConstraints { make in
            make.left.top.equalTo(0)
            make.height.equalTo(31)
        }
        photosSwitch.snp.makeConstraints { make in
            make.right.top.equalTo(0)
        }
        
        videosItem.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(photosItem.snp.bottom).offset(12)
            make.height.equalTo(31)
        }
        videosLabel.snp.makeConstraints { make in
            make.left.top.equalTo(0)
            make.height.equalTo(31)
        }
        videosSwitch.snp.makeConstraints { make in
            make.right.top.equalTo(0)
        }
        
        line.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(videosItem.snp.bottom).offset(24)
            make.height.equalTo(1)
            make.bottom.equalTo(containView.snp.bottom).offset(0)
        }
        
        contentView.snp.makeConstraints { make in
            make.left.top.right.equalTo(0)
            make.bottom.equalTo(containView.snp.bottom).offset(0)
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
        
        updateUIConstraints()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
