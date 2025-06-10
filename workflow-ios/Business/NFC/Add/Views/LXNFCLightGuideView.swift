//
//  LXNFCLightGuideView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/3.
//

class LXNFCLightGuideView: LXBaseView {
    
    // MARK: - Properties
    var clickedFinishClosure: (() -> Void)?
    var clickedTryAgainClosure: (() -> Void)?
    
    // MARK: - UI Elements

    // 背景的 scrollview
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
    
    // success 的图
    private let successImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "backup_success")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    // 标题 Label
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.font = UIFont.systemFont(ofSize: 22, weight: .semibold)
        label.textAlignment = .center
        label.textColor = getLexarColor(type:.color_text0)
        return label
    }()
    
    // 描述 Label
    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.font = UIFont.systemFont(ofSize: 15)
        label.textAlignment = .center
        label.textColor = getLexarColor(type:.color_text1)
        return label
    }()
    
    // 指示灯的图
    private let lightImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "nfc_light_guide")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    // MARK: - Life Cycle
    init(proccess: LXNFCProcessType) {
        super.init(frame: .zero)
        setupUI(proccess: proccess)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    // MARK: - Private Methods
    private func setupUI(proccess: LXNFCProcessType) {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(backScrollView)
        backScrollView.addSubview(contentView)
        contentView.addSubview(successImageView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(descriptionLabel)
        contentView.addSubview(lightImageView)
        
        backScrollView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview().inset(160)
        }
        
        contentView.snp.makeConstraints { make in
            make.edges.equalTo(backScrollView.contentLayoutGuide)
            make.width.equalTo(backScrollView.frameLayoutGuide) // 横向不滚动
        }
        
        successImageView.snp.makeConstraints { make in
            make.top.equalTo(24)
            make.centerX.equalToSuperview()
        }
        
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(successImageView.snp.bottom).offset(8)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(16)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        lightImageView.snp.makeConstraints { make in
            make.top.equalTo(descriptionLabel.snp.bottom).offset(24)
            make.centerX.equalToSuperview()
        }
                
        contentView.snp.makeConstraints { make in
            make.bottom.equalTo(lightImageView.snp.bottom).offset(20)
        }
        
        let finishButton = LXEntityButton(title: "Finish".lx_localized(), actionHandler: { [weak self] button in
            guard let self = self else { return }
            self.handleClickedFinishAction()
        })
        finishButton.entityButtonType = .black_gray
        self.addSubview(finishButton)
        finishButton.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(24)
            make.trailing.equalToSuperview().inset(24)
            make.bottom.equalToSuperview().offset(-102)
        }
        
        let tryButton = LXBorderButton()
        tryButton.title = "Try Again".lx_localized()
        tryButton.font = UIFont.systemFont(ofSize: 17.0, weight: .medium)
        tryButton.cornerRadius = 10.0
        tryButton.borderButtonTyp = .light_border
        tryButton.actionHandler = { [weak self] button in
            guard let self = self else { return }
            self.handleTryAgainAction()
        }
        self.addSubview(tryButton)
        tryButton.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(24)
            make.trailing.equalToSuperview().inset(24)
            make.bottom.equalToSuperview().offset(-34)
        }
        
        // 默认文案
        titleLabel.text = "Device Re-added".lx_localized()
        descriptionLabel.text = "LED off indicates the device is re-added. If it's still on, please try again."
        
        if proccess == .nfc_password_recover {
            titleLabel.text = "Device Re-added".lx_localized()
            descriptionLabel.text = "LED off indicates the device is re-added. If it's still on, please try again."
        }
        
        if proccess == .nfc_recoveryKey_recover {
            titleLabel.text = "Device Re-added and Password Changed".lx_localized()
            descriptionLabel.text = "LED off indicates the device is re-added and the password is changed successfully. If it's still on, please try again."
        }
        
        if proccess == .nfc_modify_password {
            titleLabel.text = "Password Changed".lx_localized()
            descriptionLabel.text = "LED off indicates the password is changed successfully. If it's still on, please try again."
        }
    }
    
    // MARK: - Actions
    
    private func handleClickedFinishAction() {
        clickedFinishClosure?()
    }
    
    private func handleTryAgainAction() {
        clickedTryAgainClosure?()
    }
}
