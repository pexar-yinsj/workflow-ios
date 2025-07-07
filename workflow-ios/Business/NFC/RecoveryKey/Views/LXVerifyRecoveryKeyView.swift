//
//  LXVerifyRecoveryKeyView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

class LXVerifyRecoveryKeyView: LXBaseView {
    
    // MARK: - Properties
    var clickNextClosure: ((LXRecoveryKeyModel?) -> Void)?
    private var wordsInputView = LXWordsInputView(lxViewType: .keyboard_enter)
    private var userEnterModel: LXRecoveryKeyModel? // 用户输入完 12 个助记词后生成的 model
    // Next Button
    private var nextButton: LXEntityButton?
    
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
        contentLabel.text = "app_nfc_enter_recovery_key".lx_localized()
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
        descriptionLabel.text = "app_nfc_enter_recovery_key_desc".lx_localized()
        descriptionLabel.font = UIFont.systemFont(ofSize: 15)
        descriptionLabel.textAlignment = .left
        descriptionLabel.textColor = getLexarColor(type:.color_text1)
        return descriptionLabel
    }()
    
    // MARK: - Life Cycle
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: -  Public Methods
    
    // 校验到输入的内容有误时
    public func highlightWrongInputWithWords () {
        wordsInputView.highlightWrongTextFieldWithWords(wrongWords: nil)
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
            make.height.equalTo(LXWordsInputView.lx_keyboardEnterViewHeight)
        }
        wordsInputView.textFieldsRecoveryKeyModel = LXRecoveryKeyModel(items: Array(repeating: "", count: 12))
        wordsInputView.touchBtnsRecoveryKeyModel = LXRecoveryKeyModel(items: Array(repeating: "", count: 12))
        wordsInputView.editedClosure = { [weak self] retellInputsCache in
            guard let self = self, let model = retellInputsCache?.inputTexts else { return }
            let allNotEmpty = model.items.allSatisfy { !($0.isEmpty || $0 == "") }
            self.nextButton?.isEnabled = allNotEmpty  // 所有输入框都有输入时才允许可点击
            self.userEnterModel = retellInputsCache?.inputTexts
        }
        
        contentView.snp.makeConstraints { make in
            make.bottom.equalTo(wordsInputView.snp.bottom).offset(20)
        }
        
        self.nextButton = LXEntityButton(title: "next".lx_localized(), actionHandler: { [weak self] button in
            guard let self = self else { return }
            self.clickNextAction()
        })
        self.nextButton?.entityButtonType = .black_gray
        self.nextButton?.isEnabled = false
        self.addSubview(self.nextButton ?? LXEntityButton())
        self.nextButton?.layer.zPosition = 1000
        self.nextButton?.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(24)
            make.trailing.equalToSuperview().inset(24)
            make.bottom.equalToSuperview().offset(-34)
        }
        
        self.layoutIfNeeded()
    }
    
    // MARK: - Actions & Notifications
    
    private func clickNextAction() {
        guard let model = self.userEnterModel else { return }
        clickNextClosure?(model)
    }
}
