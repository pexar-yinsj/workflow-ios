//
//  LXClipNFCGuideView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

import UIKit

class LXClipNFCGuideView: UIView, UIGestureRecognizerDelegate {
    
    // MARK: - Properties
    var clickedClosure: (() -> Void)?
    private var addButton = LXEntityButton()
    
    // MARK: - UI Elements
    private let backScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.isScrollEnabled = true
        return scrollView
    }()
    
    // content view
    private let contentView: UIView = {
        let contentView = UIView()
        return contentView
    }()
    
    // card icon 的图
    private let cardImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "big_nfc_card")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    // 主标题 Label
    private let titleLabel: UILabel = {
        let contentLabel = UILabel()
        contentLabel.numberOfLines = 0
        contentLabel.lineBreakMode = .byWordWrapping
        contentLabel.font = UIFont.systemFont(ofSize: 28, weight: .bold)
        contentLabel.textAlignment = .center
        contentLabel.textColor = getLexarColor(type:.color_text0)
        return contentLabel
    }()
    
    // 描述 Label
    private let descriptionLabel: UILabel = {
        let descriptionLabel = UILabel()
        descriptionLabel.numberOfLines = 0
        descriptionLabel.lineBreakMode = .byWordWrapping
        descriptionLabel.font = UIFont.systemFont(ofSize: 13)
        descriptionLabel.textAlignment = .center
        descriptionLabel.textColor = getLexarColor(type:.color_text2)
        return descriptionLabel
    }()
    
    // MARK: - Public Methods
    public func updateWithAppInstallStatus (_ isAppInstalled: Bool) {
        titleLabel.text = isAppInstalled ? "Complete Setup in App" : "App Required for NFC Unlock"
        descriptionLabel.text = isAppInstalled ? "Please add the device in the app before using the NFC unlocking feature." : "Please download the app complete the setup to use the Lexar NFC Encryption SSD unlocking feature."
        self.addButton.title = isAppInstalled ? "Open App" : "Download App"
    }
    
    // MARK: - Life Cycle
    init(isAppInstalled: Bool) {
        super.init(frame: .zero)
        setupUI(isAppInstalled: isAppInstalled)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    // MARK: - Private Methods
    private func setupUI(isAppInstalled: Bool) {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(backScrollView)
        backScrollView.addSubview(contentView)
        contentView.addSubview(cardImageView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(descriptionLabel)
        
        backScrollView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview().inset(100)
        }
        
        contentView.snp.makeConstraints { make in
            make.edges.equalTo(backScrollView.contentLayoutGuide)
            make.width.equalTo(backScrollView.frameLayoutGuide) // 横向不滚动
        }
        
        cardImageView.snp.makeConstraints { make in
            make.top.equalTo(44)
            make.centerX.equalToSuperview()
        }
        
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(cardImageView.snp.bottom).offset(28)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(12)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        contentView.snp.makeConstraints { make in
            make.bottom.equalTo(descriptionLabel.snp.bottom).offset(20)
        }
        
        
        titleLabel.text = isAppInstalled ? "Complete Setup in App" : "App Required for NFC Unlock"
        descriptionLabel.text = isAppInstalled ? "Please add the device in the app before using the NFC unlocking feature." : "Please download the app complete the setup to use the Lexar NFC Encryption SSD unlocking feature."
        let buttonText = isAppInstalled ? "Open App" : "Download App"
        let addButton = LXEntityButton(title: buttonText, actionHandler: { [weak self] button in
            guard let self = self else { return }
            self.handleClickAction()
        })
        self.addButton = addButton
        self.addButton.entityButtonType = .black_gray
        self.addSubview(self.addButton)
        self.addButton.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(24)
            make.trailing.equalToSuperview().inset(24)
            make.bottom.equalToSuperview().offset(-34)
        }
    }
    
    // MARK: - Actions
    private func handleClickAction() {
        clickedClosure?()
    }
}
