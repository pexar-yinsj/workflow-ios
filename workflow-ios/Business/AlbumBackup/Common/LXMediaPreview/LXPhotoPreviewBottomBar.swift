//
//  LXPhotoPreviewBottomBar.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/21.
//

import UIKit

class LXPhotoPreviewBottomBar: UIView {
    
    var saveAction: (() -> Void)?
    var deleteAction: (() -> Void)?
    var backupAction: (() -> Void)?
    
    private let saveButton = UIButton(type: .system)
    private let deleteButton = UIButton(type: .system)
    private let backupButton = UIButton(type: .system)
    
    // Cache dictionary for images
    private var cachedImages: [String: UIImage] = [:]
    
    private var lastBackupStatus: Bool = false
    
    var mediaSourceType: MediaSourceType = .externalSSD {
        didSet {
            updateButtonVisibility()  // Update buttons based on the media source type
        }
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupButtons()
        cacheButtonImages() // Preload images
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupButtons()
        cacheButtonImages() // Preload images
    }
    
    private func setupButtons() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        
        saveButton.configuration = createButtonConfiguration(title: "restore".lx_localized(), normalImageName: "preview_save", disabledImageName: "preview_save_disable")
        saveButton.addTarget(self, action: #selector(didTapSave), for: .touchUpInside)
        
        deleteButton.configuration = createButtonConfiguration(title: "delete".lx_localized(), normalImageName: "preview_delete", disabledImageName: "preview_delete_disable")
        deleteButton.addTarget(self, action: #selector(didTapDelete), for: .touchUpInside)
        
        backupButton.configuration = createButtonConfiguration(title: "backup".lx_localized(), normalImageName: "preview_backup", disabledImageName: "preview_backup_disable")
        backupButton.addTarget(self, action: #selector(didTapBackup), for: .touchUpInside)
        
        addButtonsToView()
    }
    
    private func cacheButtonImages() {
        let imageNames = ["preview_save", "preview_save_disable", "preview_delete", "preview_delete_disable", "preview_backup", "preview_backup_disable"]
        for name in imageNames {
            if let image = UIImage(named: name) {
                cachedImages[name] = image
            }
        }
    }
    
    private func createButtonConfiguration(title: String, normalImageName: String, disabledImageName: String) -> UIButton.Configuration {
        var config = UIButton.Configuration.plain()
        config.image = cachedImages[normalImageName]
        config.imagePlacement = .top
        config.imagePadding = 4
        config.title = title
        config.baseForegroundColor = .black
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 15)
            return outgoing
        }
        config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 25)
        return config
    }
    
    private func addButtonsToView() {
        addSubview(saveButton)
        addSubview(deleteButton)
        addSubview(backupButton)
        
        let buttonSize = CGSize(width: 140, height: 52)
        let buttonSpacing: CGFloat = 56
        
        saveButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            saveButton.widthAnchor.constraint(equalToConstant: buttonSize.width),
            saveButton.heightAnchor.constraint(equalToConstant: buttonSize.height),
            saveButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: (UIScreen.main.bounds.width - buttonSize.width * 2 - buttonSpacing) / 2),
            saveButton.topAnchor.constraint(equalTo: topAnchor, constant: 12)
        ])
        
        deleteButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            deleteButton.widthAnchor.constraint(equalToConstant: buttonSize.width),
            deleteButton.heightAnchor.constraint(equalToConstant: buttonSize.height),
            deleteButton.leadingAnchor.constraint(equalTo: saveButton.trailingAnchor, constant: buttonSpacing),
            deleteButton.topAnchor.constraint(equalTo: topAnchor, constant: 12)
        ])
        
        backupButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            backupButton.widthAnchor.constraint(equalToConstant: buttonSize.width),
            backupButton.heightAnchor.constraint(equalToConstant: buttonSize.height),
            backupButton.leadingAnchor.constraint(equalTo: saveButton.leadingAnchor),
            backupButton.topAnchor.constraint(equalTo: topAnchor, constant: 12)
        ])
    }
    
    private func updateButtonVisibility() {
        switch mediaSourceType {
        case .externalSSD:
            saveButton.isHidden = false
            deleteButton.isHidden = false
            backupButton.isHidden = true
        case .systemAlbum:
            saveButton.isHidden = true
            deleteButton.isHidden = false
            backupButton.isHidden = false
        }
    }
    
    @objc private func didTapSave() {
        saveAction?()
    }
    
    @objc private func didTapDelete() {
        deleteAction?()
    }
    
    @objc private func didTapBackup() {
        backupAction?()
    }
    
//    func updateButtonsState(canSave: Bool, canDelete: Bool, canBackup: Bool) {
//        saveButton.isEnabled = canSave
//        deleteButton.isEnabled = canDelete
//        backupButton.isEnabled = canBackup
//        if !(LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false)  {
//            // 如果磁盘断开，则统一显示未备份
//            backupButton.isEnabled = true
//        }
//        updateButtonImages()
//    }
//    
//    private func updateButtonImages() {
//        var saveButtonConfig =  saveButton.configuration
//        var deleteButtonConfig =  deleteButton.configuration
//        var backupButtonConfig =  backupButton.configuration
//        
//        saveButtonConfig?.image = saveButton.isEnabled ? cachedImages["preview_save"] : cachedImages["preview_save_disable"]
//        deleteButtonConfig?.image = deleteButton.isEnabled ? cachedImages["preview_delete"] : cachedImages["preview_delete_disable"]
//        backupButtonConfig?.title = backupButton.isEnabled ? "backup".lx_localized() : "app_album_backed_up".lx_localized()
//        backupButtonConfig?.image = backupButton.isEnabled ? cachedImages["preview_backup"] : cachedImages["preview_backup_disable"]
//        
//        // 如果 button 已经加载到界面后动态修改 configuration，需要手动调用更新，否则可能不生效
//        saveButton.configuration = saveButtonConfig
//        deleteButton.configuration = deleteButtonConfig
//        backupButton.configuration = backupButtonConfig
//    }
    
    func updateButtonsState(
        canSave: Bool,
        canDelete: Bool,
        canBackup: Bool,
        isAlreadyBackedUp: Bool? = nil
    ) {
        saveButton.isEnabled = canSave
        deleteButton.isEnabled = canDelete
        backupButton.isEnabled = canBackup
        
        if !(LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false)  {
            // 如果磁盘断开，则统一显示未备份
            backupButton.isEnabled = true
        }

        let currentBackupStatus = isAlreadyBackedUp ?? lastBackupStatus
        lastBackupStatus = currentBackupStatus

        // 明确逻辑：如果已备份，按钮禁用；否则取决于 canBackup（磁盘、权限等）
        let isBackedUp = currentBackupStatus == true
        let shouldEnableBackup = !isBackedUp && canBackup
        backupButton.isEnabled = shouldEnableBackup

        updateButtonImages(isAlreadyBackedUp: currentBackupStatus)
    }
    
    private func updateButtonImages(isAlreadyBackedUp: Bool) {
        var saveButtonConfig = saveButton.configuration
        var deleteButtonConfig = deleteButton.configuration
        var backupButtonConfig = backupButton.configuration

        saveButtonConfig?.image = saveButton.isEnabled ? cachedImages["preview_save"] : cachedImages["preview_save_disable"]
        deleteButtonConfig?.image = deleteButton.isEnabled ? cachedImages["preview_delete"] : cachedImages["preview_delete_disable"]
        
        if isAlreadyBackedUp {
            backupButtonConfig?.title = "app_album_backed_up".lx_localized()
            backupButtonConfig?.image = cachedImages["preview_backup_disable"]
        }
        else
        {
            backupButtonConfig?.title = "backup".lx_localized()
            backupButtonConfig?.image = backupButton.isEnabled ? cachedImages["preview_backup"] : cachedImages["preview_backup_disable"]
        }

        saveButton.configuration = saveButtonConfig
        deleteButton.configuration = deleteButtonConfig
        backupButton.configuration = backupButtonConfig
    }
}
