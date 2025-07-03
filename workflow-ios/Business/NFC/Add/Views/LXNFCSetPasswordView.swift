//
//  LXNFCSetPasswordView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/19.
//

class LXNFCSetPasswordView: LXBaseView, UITextFieldDelegate, LXTextFieldDelegate {

    // MARK: - Properties
    var clickNextClosure: ((String?) -> Void)?                 // 点击 Next 后的回调
    var clickForgetClosure: (() -> Void)?                      // 点击忘记密码后的回调
    var toVerifyPassword: String? = nil                        // 外部传入的待验证的密码，如在确认密码的时候要传入上一步输入的密码
    var toVerifySecretKey: Data?  = nil                        // 外部传入的待验证的密钥，如在修改密码时输入密码解锁后需要传入本地存储的设备密钥
    private var currentProccess: LXNFCProcessType = .nfc_bind  // 当前对应的流程（绑卡、解密、更改密码、删除密码等）
    private var codeTextFields: [LXTextField] = []
    // 因为展示错误提示时需要延时 2 秒后隐藏，如果在 2 秒内多次调用 addErrorTip 会造成前面的延时隐藏把后面的展示给隐藏了，避免干扰这里引入 UUID
    private var currentErrorTaskID: UUID?
    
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
    
    // 标题 Label
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.font = UIFont.systemFont(ofSize: 28, weight: .semibold)
        label.textAlignment = .left
        label.backgroundColor = getLexarColor(type: .color_background0)
        label.textColor = getLexarColor(type:.color_text0)
        return label
    }()
    
    // 副标题 Label
    private let subTitleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.font = UIFont.systemFont(ofSize: 15)
        label.textAlignment = .left
        label.backgroundColor = getLexarColor(type: .color_background0)
        label.textColor = getLexarColor(type:.color_text1)
        return label
    }()
    
    private lazy var forgetButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle("app_forget_password".lx_localized(), for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 13)
        button.contentHorizontalAlignment = .right
        button.setTitleColor(getLexarColor(type: .color_link_default), for: .normal)
        button.addTarget(self, action: #selector(clickForgetAction), for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    // 输入框
    private let codeStackView = UIStackView()
    // Next Button
    private var nextButton: LXEntityButton?
    // 展示输入后提示的 label
    private var tipLabel: LXTipLabel?
    
    // MARK: - Life Cycle
    
    init(frame: CGRect, proccess: LXNFCProcessType, title: String?, subTitle: String?) {
        super.init(frame: frame)
        self.currentProccess = proccess
        setupUI(title: title, subTitle: subTitle)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    deinit {
        for codeTextField in codeTextFields {
            codeTextField.resignFirstResponder()
        }
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Public Methods
    public func setTextFieldFirstResponder () {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, codeTextFields.count > 0 else { return }
            let firstTextField = codeTextFields[0]
            _ = firstTextField.becomeFirstResponder() // 让键盘弹出
        }
    }
    
    // 清除所有输入
    public func clearAllCodeTextFields(){
        for (index, codeTextField) in codeTextFields.enumerated().reversed()  {
            codeTextField.text = ""
            let isFirstTextField = (index == 0)
            codeTextField.isUserInteractionEnabled = isFirstTextField
            codeTextField.borderState = isFirstTextField ? .enter : .normal
            if isFirstTextField {
                _ = codeTextField.becomeFirstResponder() // 将光标移动到第一个输入框
            }
        }
        nextButton?.isEnabled = false
    }
    
    // MARK: - Private Methods
    private func setupUI(title: String?, subTitle: String?) {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(backScrollView)
        backScrollView.addSubview(contentView)
        
        titleLabel.text = title
        subTitleLabel.text = subTitle
        contentView.addSubview(titleLabel)
        contentView.addSubview(subTitleLabel)
        contentView.addSubview(forgetButton)
        
        backScrollView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview().inset(100)
        }
        
        contentView.snp.makeConstraints { make in
            make.edges.equalTo(backScrollView.contentLayoutGuide)
            make.width.equalTo(backScrollView.frameLayoutGuide) // 横向不滚动
        }
        
        titleLabel.snp.makeConstraints { make in
            make.top.left.equalTo(24)
            make.right.equalTo(-24)
        }
        
        let subTitleHidden = (subTitle == nil)
        if subTitleHidden {
            subTitleLabel.isHidden = subTitleHidden
        } else {
            subTitleLabel.isHidden = subTitleHidden
            subTitleLabel.snp.makeConstraints { make in
                make.top.equalTo(titleLabel.snp.bottom).offset(12)
                make.left.equalTo(24)
                make.right.equalTo(-24)
            }
        }
        
        // 密码输入框
        codeStackView.axis = .horizontal
        codeStackView.distribution = .fillEqually
        codeStackView.spacing = 12
        contentView.addSubview(codeStackView)
        for i in 0..<6 {
            let textField = LXTextField()
            textField.backgroundColor = getLexarColor(type: .color_card0)
            textField.textColor = getLexarColor(type: .color_text0)
            textField.textAlignment = .center
            textField.leftViewMode = .never
            textField.font = .systemFont(ofSize: 24, weight: .bold)
            textField.keyboardType = .numberPad
            textField.delegate = self
            textField.lxDelegate = self
            textField.borderState = (i == 0) ? .enter : .normal
            textField.isUserInteractionEnabled = (i == 0) // 不允许手动点击唤起键盘
            textField.text = ""
            textField.allowAutoFill = false
            textField.allowPaste = false
            textField.allowCopy = false
            textField.allowCut = false
            textField.type = .passward
            codeTextFields.append(textField)
            codeStackView.addArrangedSubview(textField)
        }
        
        codeStackView.snp.makeConstraints { make in
            make.top.equalTo(subTitleHidden ? titleLabel.snp.bottom : subTitleLabel.snp.bottom).offset(24)
            make.centerX.equalToSuperview()
            make.width.equalToSuperview().offset(-48) // 屏幕宽度减去左右各24的间距
            make.height.equalTo(56)
        }
        
        tipLabel = LXTipLabel(title: "")
        tipLabel?.isHidden = true
        tipLabel?.textInsets = UIEdgeInsets(top: 8, left: 0, bottom: 0, right: 0) // 设置顶部内边距为 8
        contentView.addSubview(self.tipLabel ?? LXTipLabel(title: ""))
        self.tipLabel!.snp.makeConstraints { make in
            make.top.equalTo(codeStackView.snp.bottom).offset(0) // 举例上面输入框的举例用内边距实现
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.height.equalTo(0)
        }
        
        forgetButton.isHidden = (self.currentProccess == .nfc_bind ||
                                 self.currentProccess == .nfc_recoveryKey_recover ||
                                 self.currentProccess == .nfc_modify_password)
        forgetButton.snp.makeConstraints { make in
            make.top.equalTo(tipLabel?.snp.bottom ?? LXTipLabel(title: "")).offset(12)
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.height.equalTo(18)
        }
        
        if UIScreen.main.isZoomedMode {
            contentView.snp.makeConstraints { make in
                make.height.equalTo(kScreenHeight - kUINavigationBarHeight - 290)
            }
        } else {
            contentView.snp.makeConstraints { make in
                make.bottom.equalTo(forgetButton.snp.bottom).offset(60)
            }
        }
        
        self.nextButton = LXEntityButton(title: "next".lx_localized(), actionHandler: { [weak self] button in
            guard let self = self else { return }
            self.clickedNext()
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
        
        // 添加通知监控键盘弹出
        NotificationCenter.default.addObserver(self,
                                                   selector: #selector(handleKeyboardWillChangeFrame(_:)),
                                                   name: UIResponder.keyboardWillChangeFrameNotification,
                                                   object: nil)
    }
    
    // 更新 Next Button 的可点击状态
    private func updateNextButtonStatus (isPasswordValid: Bool = true) {
        let allTextFieldEntered = codeTextFields.allSatisfy { $0.text?.count == 1 }
        nextButton?.isEnabled = allTextFieldEntered && isPasswordValid
    }
    
    // 当增加 titleLabel 或移除时移动 backScrollView 以便放大模式下能显示错误提示
    private func moveScrollView (yPoint: CGFloat) {
        guard UIScreen.main.isZoomedMode else { return }
        backScrollView.setContentOffset(CGPoint(x: 0, y: yPoint), animated: true)
    }
    
    // 检查输入的密码是否合格
    private func isPasswordValidation (password: String?) -> (isValid: Bool, msg: String?) {
        guard let newPassword = password, newPassword.count == 6 else { return (false, "app_nfc_password_empty_tip".lx_localized()) }
        if self.toVerifyPassword.isNilOrEmpty && self.toVerifySecretKey == nil {
            // 不需要校验
            return (true, "")
        }
        
        if !self.toVerifyPassword.isNilOrEmpty {
            // 需要校验跟上一步输入的密码是否一致
            if self.toVerifyPassword == newPassword {
                return (true, "app_password_verified".lx_localized())
            } else {
                clearAllCodeTextFields()
                return (false, "app_password_do_not_match".lx_localized())
            }
        }
        
        if self.toVerifySecretKey != nil {
            //  需要将输入的密码生成密钥并跟上一步传入的密钥做对比
            if let secretKey = LXRecoveryKeyService.generateSecretKeyWithPassWord(password: newPassword), (self.toVerifySecretKey == secretKey) {
                return (true, "app_password_verified".lx_localized())
            } else {
                clearAllCodeTextFields()
                return (false, "app_password_do_not_match".lx_localized())
            }
        }
        
        return (true, "")
    }
    
    // MARK: - Actions & Notifications
    
    // 点击了 Next
    private func clickedNext() {
        guard let clickNextFunc = clickNextClosure else { return }
        for codeTextField in codeTextFields {
            codeTextField.resignFirstResponder() // 收起键盘
        }
        
        let password = codeTextFields.compactMap { $0.text }.joined()
        clickNextFunc(password)
    }
    
    // 点击了忘记密码
    @objc private func clickForgetAction() {
        guard let clickFunc = clickForgetClosure else { return }
        for codeTextField in codeTextFields {
            codeTextField.resignFirstResponder() // 收起键盘
        }
        clickFunc()
    }
    
    // 键盘弹出时将 nextButton 也弹出
    @objc func handleKeyboardWillChangeFrame(_ notification: Notification) {
        guard
            let userInfo = notification.userInfo,
            let endFrame = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
            let duration = userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval,
            let curve = userInfo[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt
        else { return }

        let keyboardY = endFrame.origin.y
        let offset = max(0, kScreenHeight - keyboardY + 0) // 如果要改变 button 在键盘上方的距离可以调整这里的 0 的值

        UIView.animate(withDuration: duration,
                       delay: 0,
                       options: UIView.AnimationOptions(rawValue: curve << 16),
                       animations: {
            self.nextButton?.transform = CGAffineTransform(translationX: 0, y: -offset)
        })
    }
    
    // 隐藏 tipLabel
    private func hideTipLabel () {
        self.tipLabel?.isHidden = true
        self.tipLabel!.snp.updateConstraints { make in
            make.height.equalTo(0)
        }
        moveScrollView(yPoint: 0)
        self.layoutIfNeeded()
    }
    
    // 当输入有问题时添加提示
    private func addTipLabel (msg: String?, isError: Bool = true) {
        // 展示错误提示
        hideTipLabel()
        guard !msg.isNilOrEmpty else { return }
        
        // 展示新的错误提示
        tipLabel?.isHidden = false
        tipLabel?.text = msg
        tipLabel?.lx_tipType = isError ? .error : .sucess
        contentView.addSubview(self.tipLabel ?? LXTipLabel(title: msg))
        self.tipLabel!.snp.updateConstraints { make in
            make.height.equalTo(26)
        }
        
        moveScrollView(yPoint: 100)
        
        self.layoutIfNeeded()
        
        // 生成新的任务 ID
        let taskID = UUID()
        self.currentErrorTaskID = taskID
        
        if isError {
            // 当为错误提示时时需要 2.0 秒后隐藏 tip
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                guard let self = self else { return }
                // 只处理当前的任务，避免 2 秒内前面的延时隐藏与后面的展示冲突
                guard self.currentErrorTaskID == taskID else { return }
                self.hideTipLabel()
            }
        }
    }
}


extension LXNFCSetPasswordView {
    // MARK: - LXTextFieldDelegate
    
    func textFieldBackKeyPressed(_ textField: UITextField) {
        guard textField.text != nil else { return }
        guard let lxTextField = textField as? LXTextField, let index = codeTextFields.firstIndex(of: lxTextField) else { return }
        print("Clear previous text")
        if index > 0 && (lxTextField.text == "" || lxTextField.text == nil) {
            // 当不为首个字符输入框，且当前输入框中的内容为空时，自动将光标移动到前一个
            let previousTextField = codeTextFields[index - 1]
            previousTextField.text = ""
            previousTextField.isUserInteractionEnabled = true
            _ = previousTextField.becomeFirstResponder()
            lxTextField.borderState = .normal
            previousTextField.borderState = .enter
            lxTextField.isUserInteractionEnabled = false
        }
    }
        
    // MARK: - UITextFieldDelegate
    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        return true
    }
    
    func textFieldDidBeginEditing(_ textField: UITextField) {
    }
    
    func textFieldShouldEndEditing(_ textField: UITextField) -> Bool {
        return true
    }
    
    func textFieldDidEndEditing(_ textField: UITextField) {
    }
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard let lxTextField = textField as? LXTextField, var index = codeTextFields.firstIndex(of: lxTextField) else { return true }
        if string.isEmpty {
            // 处理删除的操作
            if range.length == 1 && range.location == 0 {
                lxTextField.text = ""
//                if index > 0 { // 如果不是首个输入框则将标签移动到上一个输入框
//                    let previousTextField = codeTextFields[index - 1]
//                    previousTextField.text = ""
//                    previousTextField.isUserInteractionEnabled = true
//                    _ = previousTextField.becomeFirstResponder()
//                    lxTextField.borderState = .normal
//                    previousTextField.borderState = .enter
//                    lxTextField.isUserInteractionEnabled = false
//                }
                updateNextButtonStatus()
                hideTipLabel()
                return false
            }
            return true
        }
        
        if string.count == 1 {
            // 处理输入的操作
            if index < codeTextFields.count - 1 {
                // 非最后一个输入框
                let nextTextField = codeTextFields[index + 1]
                if lxTextField.text.isNilOrEmpty {
                    // 当前输入框中没有值则填写到当前输入框
                    lxTextField.text = string
                    nextTextField.text = ""
                } else {
                    // 当前输入框中有值了，则将键盘输入的内容填写到下一个输入框中
                    nextTextField.text = string
                    index = index + 1 // 同时将 index + 1
                 }
                nextTextField.isUserInteractionEnabled = true
                _ = nextTextField.becomeFirstResponder()
                lxTextField.borderState = .normal
                nextTextField.borderState = .enter
                lxTextField.isUserInteractionEnabled = false
                
                if index == codeTextFields.count - 1 {
                    // 光标移动到下一个输入框，同时下一个输入框为最后一个输入框
                    let password = codeTextFields.compactMap { $0.text }.joined()
                    let (valid, msg) = isPasswordValidation(password: password)
                    self.addTipLabel(msg: msg, isError: !valid)
                    updateNextButtonStatus(isPasswordValid: valid)
                } else {
                    hideTipLabel()
                    updateNextButtonStatus()
                }
            } else {
                // 最后一个输入框
                if lxTextField.text!.count > 0 { return false } // 最多只允许输入一个字符，多余的不允许输入
                lxTextField.text = string
                let password = codeTextFields.compactMap { $0.text }.joined()
                let (valid, msg) = isPasswordValidation(password: password)
                self.addTipLabel(msg: msg, isError: !valid)
                updateNextButtonStatus(isPasswordValid: valid)
            }
            return false
        }
        return false // 每个输入框最多只允许输入一个字符，多余的不允许输入
    }
    
    func textFieldShouldClear(_ textField: UITextField) -> Bool {
        return true
    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
    
    func textFieldDidChangeSelection(_ textField: UITextField) {
        // 当用户点击了输入框将时强制将光标移动到该输入框最后一个字符后面（如果输入框为空就不移动）
        guard let lxTextField = textField as? LXTextField else { return }
        lxTextField.moveCursorToEnd()
    }
}
