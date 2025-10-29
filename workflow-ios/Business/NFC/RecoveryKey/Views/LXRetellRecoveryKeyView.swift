//
//  LXRetellRecoveryKeyView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

class LXRetellRecoveryKeyView: LXBaseView {
    
    // MARK: - Properties
    var editedClosure: ((LXRetellInputsCache?) -> Void)?
    var clickNextClosure: ((LXRecoveryKeyModel?) -> Void)?
    private var retellInputsCache: LXRetellInputsCache?
    private var bttonsRecoveryKeyModel: LXRecoveryKeyModel? // 用来存储外部传入的设置 buttons 上文案的 LXRecoveryKeyModel
    private var wordsInputView = LXWordsInputView(lxViewType: .tocuch_enter)
    private var userEnterModel: LXRecoveryKeyModel? // 用户输入完 12 个助记词后生成的 model
    private var nextButton: LXEntityButton?  // Next Button
    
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
        contentLabel.text = "app_nfc_tap_enter_recovery_key".lx_localized()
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
        descriptionLabel.text = "app_nfc_enter_recovery_key_tip".lx_localized()
        descriptionLabel.font = UIFont.systemFont(ofSize: 15)
        descriptionLabel.textAlignment = .left
        descriptionLabel.textColor = getLexarColor(type:.color_text1)
        return descriptionLabel
    }()
    
    // MARK: - Life Cycle
    init(bttonsRecoveryKeyModel: LXRecoveryKeyModel, retellInputsCache: LXRetellInputsCache) {
        super.init(frame: .zero)
        self.bttonsRecoveryKeyModel = bttonsRecoveryKeyModel
        self.retellInputsCache = retellInputsCache
        self.userEnterModel = nil
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: -  Public Methods
    
    // 校验到输入的内容有误时
    public func highlightWrongInputWithWords (wrongWords: [(index: Int, word: String?)]?) {
        guard let words = wrongWords, words.count > 0 else { return }
        wordsInputView.highlightWrongTextFieldWithWords(wrongWords: words)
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
            make.height.equalTo(LXWordsInputView.lx_touchEnterViewHeight)
        }
        wordsInputView.textFieldsRecoveryKeyModel = retellInputsCache?.inputTexts ?? LXRecoveryKeyModel(items: Array(repeating: "", count: 12))
        wordsInputView.touchBtnsRecoveryKeyModel = self.bttonsRecoveryKeyModel ?? LXRecoveryKeyModel(items: Array(repeating: "", count: 12))
        wordsInputView.highlightWrongTextFieldWithWords(wrongWords: retellInputsCache?.wrongWords)
        wordsInputView.editedClosure = { [weak self] retellInputsCache in
            guard let self = self, let model = retellInputsCache?.inputTexts else { return }
            let allNotEmpty = model.items.allSatisfy { !($0.isEmpty || $0 == "") }
            self.nextButton?.isEnabled = allNotEmpty  // 所有输入框都有输入时才允许可点击
            self.userEnterModel = model
            
            editedClosure?(retellInputsCache)
        }
        
        contentView.snp.makeConstraints { make in
            make.bottom.equalTo(wordsInputView.snp.bottom).offset(20)
        }
        
        self.nextButton = LXEntityButton(title: "confirm".lx_localized(), actionHandler: { [weak self] button in
            guard let self = self else { return }
            if let userModel = self.userEnterModel {
                // 输入有改动过
                self.clickNextAction()
            } else {
                // 进入 LXRetellRecoveryKeyView 的时候已经是 12 个输入框都输入了，且点击 Next 的时候没有改动过输入框
                self.userEnterModel = retellInputsCache?.inputTexts ?? LXRecoveryKeyModel(items: Array(repeating: "", count: 12))
                self.clickNextAction()
            }
        })
        self.nextButton?.isEnabled = wordsInputView.textFieldsRecoveryKeyModel.items.allSatisfy { !($0.isEmpty || $0 == "") }
        self.nextButton?.entityButtonType = .black_gray
        self.addSubview(self.nextButton ?? LXEntityButton())
        self.nextButton?.layer.zPosition = 1000
        self.nextButton?.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(24)
            make.trailing.equalToSuperview().inset(24)
            make.bottom.equalToSuperview().offset(-34)
        }
    }
    
    // MARK: - Actions
    private func clickNextAction() {
        guard let model = self.userEnterModel else { return }
        clickNextClosure?(model)
    }
}
