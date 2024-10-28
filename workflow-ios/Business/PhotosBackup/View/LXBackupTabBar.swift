//
//  LXBackupTabBar.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/9.
//

import UIKit
import SnapKit

// A custom tab bar view that has two buttons for selecting between Backup Drive and Phone
class LXBackupTabBar: UIView {
    
    // Closure to handle tab switching
    var onTabSelected: ((Bool) -> Void)? // true = BackupDrive, false = Phone
    
    private let backupDriveButton = UIButton()
    private let phoneButton = UIButton()
    private let underlineView = UIView()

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
        // Configure the backup drive button
        backupDriveButton.setTitle("Backup Drive", for: .normal)
        backupDriveButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 17)
        backupDriveButton.setTitleColor(.black, for: .normal)
        backupDriveButton.addTarget(self, action: #selector(selectBackupDrive), for: .touchUpInside)
        
        // Configure the phone button
        phoneButton.setTitle("Phone", for: .normal)
        phoneButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 17)
        phoneButton.setTitleColor(getLexarColor(type: .color_text3), for: .normal)
        phoneButton.addTarget(self, action: #selector(selectPhone), for: .touchUpInside)
        
        // Configure the underline view
        underlineView.backgroundColor = .red
        underlineView.layer.cornerRadius = 1  // Make the underline rounded
        underlineView.clipsToBounds = true    // Ensure it clips to its bounds
              
        
        // Add the subviews
        addSubview(backupDriveButton)
        addSubview(phoneButton)
        addSubview(underlineView)
        
        // Set up layout with SnapKit
        backupDriveButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.centerY.equalToSuperview()

        }
        
        phoneButton.snp.makeConstraints { make in
            make.left.equalTo(backupDriveButton.snp.right).offset(32)
            make.centerY.equalToSuperview()
        }
        
        underlineView.snp.makeConstraints { make in
            make.left.equalTo(backupDriveButton) // Start with the BackupDrive button
            make.top.equalTo(backupDriveButton.snp.bottom).offset(2)
            make.width.equalTo(backupDriveButton)
            make.height.equalTo(2)
        }
    }
    
    // Switch to Backup Drive
    @objc private func selectBackupDrive() {
        if !isBackupDriveSelected {
            isBackupDriveSelected = true
            onTabSelected?(true) // Notify the view about the tab switch
        }
    }
    
    // Switch to Phone
    @objc private func selectPhone() {
        if isBackupDriveSelected {
            isBackupDriveSelected = false
            onTabSelected?(false) // Notify the view about the tab switch
        }
    }
    
    // Update the tab bar appearance based on the selected state
    private func updateTabSelection() {
        UIView.animate(withDuration: 0.3) {
            if self.isBackupDriveSelected {
                // Set Backup Drive button as selected with bold font
                self.backupDriveButton.setTitleColor(.black, for: .normal)
                self.backupDriveButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 17)
                
                // Set Phone button as unselected with regular font
                self.phoneButton.setTitleColor(getLexarColor(type: .color_text3), for: .normal)
                self.phoneButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 17)
                
                // Update underline to BackupDrive button
                self.updateUnderlinePosition(for: self.backupDriveButton)
            } else {
                // Set Phone button as selected with bold font
                self.backupDriveButton.setTitleColor(getLexarColor(type: .color_text3), for: .normal)
                self.backupDriveButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 17)
                
                // Set Phone button as selected with bold font
                self.phoneButton.setTitleColor(.black, for: .normal)
                self.phoneButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 17)
                
                // Update underline to Phone button
                self.updateUnderlinePosition(for: self.phoneButton)
            }
        }
    }
    
    // Update underline position and width based on the selected button
    private func updateUnderlinePosition(for selectedButton: UIButton) {
        underlineView.snp.remakeConstraints { make in
            make.left.equalTo(selectedButton)
            make.top.equalTo(selectedButton.snp.bottom).offset(2)
            make.width.equalTo(selectedButton)
            make.height.equalTo(2)
        }
        self.layoutIfNeeded() // Ensure layout updates smoothly
    }
    
    // Programmatically switch tab based on the parameter
    func selectTab(isBackupDriveSelected: Bool) {
        if self.isBackupDriveSelected != isBackupDriveSelected {
            self.isBackupDriveSelected = isBackupDriveSelected
            onTabSelected?(isBackupDriveSelected) // Notify the parent view about the tab switch
        }
    }
}
