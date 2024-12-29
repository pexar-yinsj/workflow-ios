//
//  LXDestinationSwitchTabBar.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/9.
//

import UIKit
import SnapKit

// A custom tab bar view that has two buttons for selecting between Backup Drive and Phone
class LXDestinationSwitchTabBar: UIView {
    
    // Closure to handle tab switching
    var onTabSelected: ((Bool) -> Void)? // true = BackupDrive, false = Phone
    
    private let backupDriveButton = UIButton()
    private let phoneButton = UIButton()

    var isBackupDriveSelected: Bool = true {
        didSet {
            updateTabSelection()
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupTabBar()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupTabBar()
    }

    private func setupTabBar() {
        backupDriveButton.setTitle("app_album_backup_driver".lx_localized(), for: .normal)
        backupDriveButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 15)
        backupDriveButton.setTitleColor(getLexarColor(type: .color_text3), for: .normal)
        backupDriveButton.setTitleColor(getLexarColor(type: .color_primary_default), for: .selected)
        backupDriveButton.addTarget(self, action: #selector(selectBackupDrive), for: .touchUpInside)
        backupDriveButton.isSelected = true
        addSubview(backupDriveButton)
        
        phoneButton.setTitle("app_album_your_phone".lx_localized(), for: .normal)
        phoneButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 15)
        phoneButton.setTitleColor(getLexarColor(type: .color_text3), for: .normal)
        phoneButton.setTitleColor(getLexarColor(type: .color_primary_default), for: .selected)
        phoneButton.addTarget(self, action: #selector(selectPhone), for: .touchUpInside)
        addSubview(phoneButton)
        
        backupDriveButton.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.height.equalTo(40)
            make.centerY.equalToSuperview()
        }
        
        phoneButton.snp.makeConstraints { make in
            make.left.equalTo(backupDriveButton.snp.right).offset(12)
            make.height.equalTo(40)
            make.centerY.equalToSuperview()
            make.right.equalToSuperview().offset(-12)
            make.width.equalTo(backupDriveButton) // 宽度均分
        }
        
        self.backgroundColor = .white
        self.layer.cornerRadius = 30
        self.layer.masksToBounds = true
        self.layer.shadowColor = UIColor.black.cgColor
        self.layer.shadowOpacity = 0.8
        self.layer.shadowOffset = CGSize(width: 10, height: 10) // 右下偏移
        self.layer.shadowRadius = 10
    }
    
    @objc private func selectBackupDrive() {
        if !isBackupDriveSelected {
            isBackupDriveSelected = true
            onTabSelected?(true)
        }
    }
    
    @objc private func selectPhone() {
        if isBackupDriveSelected {
            isBackupDriveSelected = false
            onTabSelected?(false)
        }
    }
    
    // Update the tab bar appearance based on the selected state
    private func updateTabSelection() {
        self.backupDriveButton.isSelected = self.isBackupDriveSelected
        self.phoneButton.isSelected = !self.isBackupDriveSelected
    }
    
    // Programmatically switch tab based on the parameter
    func selectTab(isBackupDriveSelected: Bool) {
        if self.isBackupDriveSelected != isBackupDriveSelected {
            self.isBackupDriveSelected = isBackupDriveSelected
            onTabSelected?(isBackupDriveSelected) // Notify the parent view about the tab switch
        }
    }
}
