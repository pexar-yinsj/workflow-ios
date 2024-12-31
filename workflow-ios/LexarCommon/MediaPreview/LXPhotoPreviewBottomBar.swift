//
//  LXPhotoPreviewBottomBar.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/21.
//

import UIKit

//class LXPhotoPreviewBottomBar: UIView {
//
//    var saveAction: (() -> Void)?
//    var deleteAction: (() -> Void)?
//    var backupAction: (() -> Void)?
//
//    private let saveButton = UIButton(type: .system)
//    private let deleteButton = UIButton(type: .system)
//    private let backupButton = UIButton(type: .system)
//
//    // Media source type that defines which buttons to show
//    var mediaSourceType: MediaSourceType = .externalSSD {
//        didSet {
//            updateButtonVisibility()  // Update buttons based on the media source type
//        }
//    }
//
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        setupButtons()
//    }
//
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        setupButtons()
//    }
//
//    private func setupButtons() {
//        self.backgroundColor = .white
//
//        // Configure buttons using UIButtonConfiguration
//        saveButton.configuration = createButtonConfiguration(title: "Save", normalImageName: "preview_save", disabledImageName: "preview_save_disable")
//        saveButton.addTarget(self, action: #selector(didTapSave), for: .touchUpInside)
//
//        deleteButton.configuration = createButtonConfiguration(title: "Delete", normalImageName: "preview_delete", disabledImageName: "preview_delete_disable")
//        deleteButton.addTarget(self, action: #selector(didTapDelete), for: .touchUpInside)
//
//        backupButton.configuration = createButtonConfiguration(title: "Backup", normalImageName: "preview_backup", disabledImageName: "preview_backup_disable")
//        backupButton.addTarget(self, action: #selector(didTapBackup), for: .touchUpInside)
//
//        // Add buttons to the view
//        addButtonsToView()
//    }
//
//    // Helper function to create UIButtonConfiguration
//    private func createButtonConfiguration(title: String, normalImageName: String, disabledImageName: String) -> UIButton.Configuration {
//        var config = UIButton.Configuration.plain()
//
//        config.image = UIImage(named: normalImageName)
//        config.imagePlacement = .top
//        config.imagePadding = 8
//        config.title = title
//        config.baseForegroundColor = .black
//        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
//            var outgoing = incoming
//            outgoing.font = UIFont.systemFont(ofSize: 15)
//            return outgoing
//        }
//        config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 25)
//
//        return config
//    }
//
//    // Add buttons to the view and set up constraints
//    private func addButtonsToView() {
//        addSubview(saveButton)
//        addSubview(deleteButton)
//        addSubview(backupButton)
//
//        // Set the size for buttons (80x52)
//        let buttonSize = CGSize(width: 80, height: 52)
//        let buttonSpacing: CGFloat = 56
//
//        // Set constraints for saveButton
//        saveButton.translatesAutoresizingMaskIntoConstraints = false
//        NSLayoutConstraint.activate([
//            saveButton.widthAnchor.constraint(equalToConstant: buttonSize.width),
//            saveButton.heightAnchor.constraint(equalToConstant: buttonSize.height),
//            saveButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: (UIScreen.main.bounds.width - buttonSize.width * 2 - buttonSpacing) / 2), // Center with equal spacing
//            saveButton.topAnchor.constraint(equalTo: topAnchor, constant: 12) // Distance from the top
//        ])
//
//        // Set constraints for deleteButton
//        deleteButton.translatesAutoresizingMaskIntoConstraints = false
//        NSLayoutConstraint.activate([
//            deleteButton.widthAnchor.constraint(equalToConstant: buttonSize.width),
//            deleteButton.heightAnchor.constraint(equalToConstant: buttonSize.height),
//            deleteButton.leadingAnchor.constraint(equalTo: saveButton.trailingAnchor, constant: buttonSpacing),
//            deleteButton.topAnchor.constraint(equalTo: topAnchor, constant: 12)
//        ])
//
//        // Set constraints for backupButton
//        backupButton.translatesAutoresizingMaskIntoConstraints = false
//        NSLayoutConstraint.activate([
//            backupButton.widthAnchor.constraint(equalToConstant: buttonSize.width),
//            backupButton.heightAnchor.constraint(equalToConstant: buttonSize.height),
//            backupButton.leadingAnchor.constraint(equalTo: saveButton.leadingAnchor),
//            backupButton.topAnchor.constraint(equalTo: topAnchor, constant: 12)
//        ])
//    }
//
//    // Update button visibility based on the mediaSourceType
//    private func updateButtonVisibility() {
//        switch mediaSourceType {
//        case .externalSSD:
//            // Show Save and Delete buttons, hide Backup
//            saveButton.isHidden = false
//            deleteButton.isHidden = false
//            backupButton.isHidden = true
//        case .systemAlbum:
//            // Show Backup and Delete buttons, hide Save
//            saveButton.isHidden = true
//            deleteButton.isHidden = false
//            backupButton.isHidden = false
//        }
//    }
//
//    @objc private func didTapSave() {
//        saveAction?()
//    }
//
//    @objc private func didTapDelete() {
//        deleteAction?()
//    }
//
//    @objc private func didTapBackup() {
//        backupAction?()
//    }
//
//    // Update button states based on conditions (this will keep the buttons enabled/disabled)
//    func updateButtonsState(canSave: Bool, canDelete: Bool, canBackup: Bool) {
//        saveButton.isEnabled = canSave
//        deleteButton.isEnabled = canDelete
//        backupButton.isEnabled = canBackup
//
//        // Update the image for the enabled/disabled states
//        updateButtonImages()
//    }
//
//    // Update button images based on their enabled/disabled state
//    private func updateButtonImages() {
//        saveButton.configuration?.image = saveButton.isEnabled ? UIImage(named: "preview_save") : UIImage(named: "preview_save_disable")
//        deleteButton.configuration?.image = deleteButton.isEnabled ? UIImage(named: "preview_delete") : UIImage(named: "preview_delete_disable")
//        backupButton.configuration?.image = backupButton.isEnabled ? UIImage(named: "preview_backup") : UIImage(named: "preview_backup_disable")
//    }
//}

class LXPhotoPreviewBottomBar: UIView {

    var saveAction: (() -> Void)?
    var deleteAction: (() -> Void)?
    var backupAction: (() -> Void)?

    private let saveButton = UIButton(type: .system)
    private let deleteButton = UIButton(type: .system)
    private let backupButton = UIButton(type: .system)

    // Cache dictionary for images
    private var cachedImages: [String: UIImage] = [:]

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
        self.backgroundColor = .white

        saveButton.configuration = createButtonConfiguration(title: "save".lx_localized(), normalImageName: "preview_save", disabledImageName: "preview_save_disable")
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
        config.imagePadding = 8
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

        let buttonSize = CGSize(width: 80, height: 52)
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

    func updateButtonsState(canSave: Bool, canDelete: Bool, canBackup: Bool) {
        saveButton.isEnabled = canSave
        deleteButton.isEnabled = canDelete
        backupButton.isEnabled = canBackup
        updateButtonImages()
    }

    private func updateButtonImages() {
        saveButton.configuration?.image = saveButton.isEnabled ? cachedImages["preview_save"] : cachedImages["preview_save_disable"]
        deleteButton.configuration?.image = deleteButton.isEnabled ? cachedImages["preview_delete"] : cachedImages["preview_delete_disable"]
        backupButton.configuration?.image = backupButton.isEnabled ? cachedImages["preview_backup"] : cachedImages["preview_backup_disable"]
    }
}
