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

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupButtons()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupButtons()
    }

    private func setupButtons() {
        self.backgroundColor = .white
        
        saveButton.setTitle("Save", for: .normal)
        deleteButton.setTitle("Delete", for: .normal)
        backupButton.setTitle("Backup", for: .normal)

        let stackView = UIStackView(arrangedSubviews: [saveButton, deleteButton, backupButton])
        stackView.axis = .horizontal
        stackView.distribution = .fillEqually
        stackView.alignment = .center
        stackView.spacing = 16

        addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            stackView.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])

        saveButton.addTarget(self, action: #selector(didTapSave), for: .touchUpInside)
        deleteButton.addTarget(self, action: #selector(didTapDelete), for: .touchUpInside)
        backupButton.addTarget(self, action: #selector(didTapBackup), for: .touchUpInside)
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

    // Update button states based on conditions
    func updateButtonsState(canSave: Bool, canDelete: Bool, canBackup: Bool) {
        saveButton.isEnabled = canSave
        deleteButton.isEnabled = canDelete
        backupButton.isEnabled = canBackup
    }
}
