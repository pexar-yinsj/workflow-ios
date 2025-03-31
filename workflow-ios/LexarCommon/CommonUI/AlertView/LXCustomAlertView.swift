//
//  LXCustomAlertView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/12.
//

import UIKit

class LXCustomAlertView: UIView {
    
    // UI Elements
    private let iconImageView = UIImageView()
    private let titleLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let okButton = UIButton(type: .system)
    private let contentView = UIView()
    
    // Static property to track if an alert is already being shown
    private static var isAlertVisible = false
    
    // Static method to show the alert globally with customizable parameters
    static func showCustomAlert(icon: UIImage, title: String, description: String, buttonText: String = "ok".lx_localized()) {
        guard !isAlertVisible, let window = LXCustomAlertView.getKeyWindow() else {
            return
        }
        
        let alertView = LXCustomAlertView()
        alertView.iconImageView.image = icon
        alertView.titleLabel.text = title
        alertView.descriptionLabel.text = description
        alertView.okButton.setTitle(buttonText, for: .normal)
        
        // Calculate dynamic height based on content
        alertView.layoutIfNeeded()
        alertView.updateContentHeight()
        
        alertView.show(in: window)
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: - Setup UI
    private func setupUI() {
        self.frame = UIScreen.main.bounds
        self.backgroundColor = UIColor.clear
        
        // Create the gradient background
        let gradientLayer = CAGradientLayer()
        gradientLayer.colors = [UIColor.black.withAlphaComponent(0.4).cgColor, UIColor.black.withAlphaComponent(0.6).cgColor]
        gradientLayer.frame = self.bounds
        self.layer.insertSublayer(gradientLayer, at: 0)
        
        // Setup contentView
        contentView.backgroundColor = .white
        contentView.layer.cornerRadius = 16
        contentView.layer.masksToBounds = true
        addSubview(contentView)
        contentView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            contentView.centerXAnchor.constraint(equalTo: centerXAnchor),
            contentView.centerYAnchor.constraint(equalTo: centerYAnchor), // Update to center the contentView vertically
            contentView.widthAnchor.constraint(equalToConstant: 328)
        ])
        
        // Setup Icon
        iconImageView.contentMode = .scaleAspectFit
        contentView.addSubview(iconImageView)
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iconImageView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            iconImageView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 24),
            iconImageView.widthAnchor.constraint(equalToConstant: 48),
            iconImageView.heightAnchor.constraint(equalToConstant: 48)
        ])
        
        // Setup Title Label
        titleLabel.font = UIFont.boldSystemFont(ofSize: 20)
        titleLabel.textAlignment = .center
        titleLabel.textColor = .black
        titleLabel.numberOfLines = 0
        titleLabel.lineBreakMode = .byWordWrapping
        contentView.addSubview(titleLabel)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            titleLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            titleLabel.topAnchor.constraint(equalTo: iconImageView.bottomAnchor, constant: 10),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16)
        ])
        
        // Setup Description Label
        descriptionLabel.font = UIFont.systemFont(ofSize: 14)
        descriptionLabel.textAlignment = .center
        descriptionLabel.lineBreakMode = .byWordWrapping
        descriptionLabel.textColor = .gray
        descriptionLabel.numberOfLines = 0 // Allow multi-line text
        contentView.addSubview(descriptionLabel)
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            descriptionLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            descriptionLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            descriptionLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            descriptionLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16)
        ])
        
        // Setup OK Button
        okButton.setTitle("ok".lx_localized(), for: .normal)
        okButton.setTitleColor(.white, for: .normal)
        okButton.backgroundColor = .black
        okButton.layer.cornerRadius = 8
        okButton.addTarget(self, action: #selector(okButtonTapped), for: .touchUpInside)
        contentView.addSubview(okButton)
        okButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            okButton.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            okButton.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 20),
            okButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -24),
            okButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            okButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            okButton.heightAnchor.constraint(equalToConstant: 44)
        ])
    }
    
    // Dynamically update content height based on descriptionLabel content
    private func updateContentHeight() {
        let contentHeight = contentView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height
        contentView.heightAnchor.constraint(equalToConstant: contentHeight).isActive = true
    }
    
    // MARK: - Show/Hide Animations
    func show(in parentView: UIView) {
        LXCustomAlertView.isAlertVisible = true // Mark alert as visible
        parentView.addSubview(self)
        self.alpha = 0
        
        // Animate the appearance of the alert
        UIView.animate(withDuration: 0.3) {
            self.alpha = 1
        }
        
        // Animate content view from bottom
        contentView.transform = CGAffineTransform(translationX: 0, y: 300)
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.8, options: .curveEaseOut, animations: {
            self.contentView.transform = .identity
        }, completion: nil)
    }
    
    @objc private func okButtonTapped() {
        // Animate dismissal
        UIView.animate(withDuration: 0.3, animations: {
            self.alpha = 0
            self.contentView.transform = CGAffineTransform(translationX: 0, y: 300)
        }) { _ in
            self.removeFromSuperview()
            LXCustomAlertView.isAlertVisible = false // Reset the flag here after the alert is dismissed
        }
    }
    
    // MARK: - Helper Method to Get Key Window
    private static func getKeyWindow() -> UIWindow? {
        // Iterate through all scenes
        for scene in UIApplication.shared.connectedScenes {
            if let windowScene = scene as? UIWindowScene {
                return windowScene.windows.first { $0.isKeyWindow }
            }
        }
        return nil
    }
}
