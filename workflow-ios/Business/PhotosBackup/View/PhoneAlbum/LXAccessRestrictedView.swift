//
//  LXAccessRestrictedView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/22.
//

import UIKit
import SnapKit

class LXAccessRestrictedView: UIView {

    // Initialize the restricted access view
    init() {
        super.init(frame: .zero)
        setupView()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // Set up the view components
    private func setupView() {
        self.backgroundColor = getLexarColor(type: .color_background0)

        // ImageView
        let imageView = UIImageView()
        imageView.image = UIImage(named: "phone_album_access_icon")
        imageView.contentMode = .scaleAspectFit
        self.addSubview(imageView)
        imageView.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.top.equalTo(64)
            make.width.height.equalTo(90)
        }

        // Title Label (Black Text)
        let titleLabel = UILabel()
        titleLabel.text = "Unable to access your device's photos. \n Please grant access to all photos."
        titleLabel.textColor = .black
        titleLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        self.addSubview(titleLabel)
        titleLabel.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.top.equalTo(imageView.snp.bottom).offset(16)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }

        // Description Label
        let descriptionLabel = UILabel()
        descriptionLabel.text = "Lexar needs access to your photos to back up all your photos to the external drives. Please go to Settings to grant permission."
        descriptionLabel.textColor = .gray
        descriptionLabel.font = UIFont.systemFont(ofSize: 14)
        descriptionLabel.textAlignment = .center
        descriptionLabel.numberOfLines = 0
        self.addSubview(descriptionLabel)
        descriptionLabel.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.top.equalTo(titleLabel.snp.bottom).offset(16)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }

        // Button
        let button = getLexarPriaryButton(title: "Go to Settings", sizeType: .s_large)
        button.addTarget(self, action: #selector(openSettingsTapped), for: .touchUpInside)
        self.addSubview(button)
        button.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.top.equalTo(descriptionLabel.snp.bottom).offset(24)
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.height.equalTo(52)
        }
    }

    // Open the app's settings when the button is tapped
    @objc private func openSettingsTapped() {
        if let appSettings = URL(string: UIApplication.openSettingsURLString), UIApplication.shared.canOpenURL(appSettings) {
            UIApplication.shared.open(appSettings, options: [:], completionHandler: nil)
        }
    }
    
    // Method to clean up/reset the view
    func cleanup() {
        // Remove all subviews and reset view to its initial state if necessary
        self.subviews.forEach { $0.removeFromSuperview() }
    }
}
