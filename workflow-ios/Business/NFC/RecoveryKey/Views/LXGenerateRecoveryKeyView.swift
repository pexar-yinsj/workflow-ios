//
//  LXGenerateRecoveryKeyView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

class LXGenerateRecoveryKeyView: LXBaseView {
    
    // MARK: - Properties
    var clickNextClosure: ((CGFloat) -> Void)?
    var clickSaveKeyClosure: ((CGFloat) -> Void)?
    private var recoveryKeyModel: LXRecoveryKeyModel?
    private var wordsInputView = LXWordsInputView(lxViewType: .present)
    private var currentProccess: LXNFCProcessType = .nfc_bind // 当前扫描卡对应的流程（绑卡、解密、更改密码、删除密码等）
    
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
    
    // 主标题 Label
    private let titleLabel: UILabel = {
        let contentLabel = UILabel()
        contentLabel.numberOfLines = 0
        contentLabel.lineBreakMode = .byWordWrapping
        contentLabel.text = "app_nfc_password_recovery_key".lx_localized()
        contentLabel.font = UIFont.systemFont(ofSize: 28, weight: .semibold)
        contentLabel.textAlignment = .left
        contentLabel.textColor = getLexarColor(type:.color_text0)
        return contentLabel
    }()
    
    // 描述 Label
    private let descriptionLabel: UILabel = {
        let descriptionLabel = UILabel()
        descriptionLabel.numberOfLines = 0
        descriptionLabel.lineBreakMode = .byWordWrapping
        descriptionLabel.text = "app_nfc_password_recovery_key_desc".lx_localized()
        descriptionLabel.font = UIFont.systemFont(ofSize: 15)
        descriptionLabel.textAlignment = .left
        descriptionLabel.textColor = getLexarColor(type:.color_text1)
        return descriptionLabel
    }()
    
    // MARK: - Life Cycle
    init(recoveryKeyModel: LXRecoveryKeyModel, proccess: LXNFCProcessType) {
        super.init(frame: .zero)
        self.recoveryKeyModel = recoveryKeyModel
        self.currentProccess = proccess
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    // MARK: - Private Methods
    private func setupUI() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(backScrollView)
        backScrollView.addSubview(contentView)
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
        
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(24)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(12)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        contentView.addSubview(wordsInputView)
        wordsInputView.lxBorderState = .present
        wordsInputView.snp.makeConstraints { make in
            make.top.equalTo(descriptionLabel.snp.bottom).offset(24)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
            make.height.equalTo(LXWordsInputView.lx_presentViewHeight)
        }
        wordsInputView.textFieldsRecoveryKeyModel = self.recoveryKeyModel ?? LXRecoveryKeyModel(items: Array(repeating: "", count: 12))
        
        let saveButton = LXEntityButton(title: "app_nfc_save_my_recovery_key".lx_localized(), titleFont: UIFont.systemFont(ofSize: 15, weight: .semibold), actionHandler: { [weak self] button in
            guard let self = self else { return }
            self.clickSaveKeyAction()
        })
        saveButton.entityButtonType = .successBlue
        saveButton.isEnabled = true
        contentView.addSubview(saveButton)
        saveButton.snp.makeConstraints { make in
            make.top.equalTo(wordsInputView.snp.bottom).offset(24)
            make.height.equalTo(44)
            make.width.equalTo(200)
            make.centerX.equalToSuperview()
        }
        
        contentView.snp.makeConstraints { make in
            make.bottom.equalTo(saveButton.snp.bottom).offset(20)
        }
        
        var nextBtnText = "next".lx_localized()
        if self.currentProccess == .nfc_recoveryKey_recover ||
            self.currentProccess == .nfc_modify_password {
            nextBtnText = "ok".lx_localized()
        }
        
        let nextButton = LXEntityButton(title: nextBtnText, actionHandler: { [weak self] button in
            guard let self = self else { return }
            self.clickNextAction()
        })
        nextButton.entityButtonType = .black_gray
        self.addSubview(nextButton)
        nextButton.layer.zPosition = 1000
        nextButton.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(24)
            make.trailing.equalToSuperview().inset(24)
            make.bottom.equalToSuperview().offset(-34)
        }
        
        self.layoutIfNeeded()
    }
    
    // MARK: - Actions
    
    // 点击 Next 的事件
    private func clickNextAction() {
        let screenShotViewHeight = wordsInputView.frame.origin.y + wordsInputView.frame.height + 24 + 36 + 24 // 生成保存截图的高度
        clickNextClosure?(screenShotViewHeight)
    }
    
    // 点击 Save Key 的事件
    private func clickSaveKeyAction () {
        let screenShotViewHeight = wordsInputView.frame.origin.y + wordsInputView.frame.height + 24 + 36 + 24 // 生成保存截图的高度
        clickSaveKeyClosure?(screenShotViewHeight)
    }
}
