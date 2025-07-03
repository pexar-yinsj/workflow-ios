//
//  LXNFCSetNameView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/16.
//

class LXNFCSetNameView: LXBaseView, UITextFieldDelegate, LXTextFieldDelegate {

    // MARK: - Properties
    private var oldCardName: String?  // 旧的卡名称，只有更改卡名称时才有，给新卡设置名称时其值为空
    
    // MARK: - Properties
    var clickNextClosure: ((String?) -> Void)?
    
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
        label.text = "app_nfc_card_enter_device_name".lx_localized()
        label.font = UIFont.systemFont(ofSize: 28, weight: .semibold)
        label.textAlignment = .left
        label.backgroundColor = getLexarColor(type: .color_background0)
        label.textColor = getLexarColor(type:.color_text0)
        return label
    }()
    
    // 输入框
    private let textField = LXTextField(frame: CGRect(x: 0, y: 0, width: kScreenWidth - 24 * 2, height: 56))
    
    // Next Button
    private var nextButton: LXEntityButton?
    // 展示错误提示的 label
    private var errorTipLabel: LXTipLabel?
    // 因为展示错误提示时需要延时 2 秒后隐藏，如果在 2 秒内多次调用 addErrorTip 会造成前面的延时隐藏把后面的展示给隐藏了，避免干扰这里引入 UUID
    private var currentErrorTaskID: UUID?
    
    // MARK: - Init
    
    init(oldCardName: String? = nil) {
        super.init(frame: .zero)
        self.oldCardName = oldCardName
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
        textField.resignFirstResponder()
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Public Methods
    public func setTextFieldFirstResponder () {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            _ = self.textField.becomeFirstResponder() // 让键盘弹出
        }
    }
    
    // MARK: - Private Methods
    private func setupUI() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(backScrollView)
        backScrollView.addSubview(contentView)
        contentView.addSubview(titleLabel)
        
        textField.delegate = self
        textField.lxDelegate = self
        textField.setLeftPaddingPoints(leftPadding: 16.0)
        textField.setCustomRightButtonImage(rightImageName: "textfield_clear", buttonSize: CGSize(width: 20, height: 20), rightPadding: 16)
        textField.placeholder = "app_nfc_enter_name_placeholder".lx_localized()
        textField.text = (self.oldCardName.isNilOrEmpty) ? "app_lexar_nfc_pssd_default_name".lx_localized() : self.oldCardName  // 默认的名称
        textField.sendActions(for: .editingChanged) // 因为有默认输入，这里可以让右侧清除 button 展示
        textField.addTarget(self, action: #selector(textFieldDidChange(_:)), for: .editingChanged)
        contentView.addSubview(textField)
        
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
        
        textField.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(24)
            make.left.equalTo(24)
            make.right.equalTo(-24)
        }
        
        if UIScreen.main.isZoomedMode {
            contentView.snp.makeConstraints { make in
                make.height.equalTo(kScreenHeight - kUINavigationBarHeight - 350)
            }
        } else {
            contentView.snp.makeConstraints { make in
                make.bottom.equalTo(textField.snp.bottom).offset(60)
            }
        }
        
        self.nextButton = LXEntityButton(title: "next".lx_localized(), actionHandler: { [weak self] button in
            guard let self = self else { return }
            self.clickedNext()
        })
        self.nextButton?.entityButtonType = .black_gray
        self.nextButton?.layer.zPosition = 1000
        self.nextButton?.isEnabled = self.oldCardName.isNilOrEmpty // 更改名称时默认不能点击，起新名称时默认可以点击
        self.addSubview(self.nextButton ?? LXEntityButton())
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
    
    // 检查输入框的内容是否合法
    private func isTextInputValidation (name: String?) -> (canEnter: Bool, finalText: String?, errorMessage: String?) {
        guard let ssdName = name, !name.isNilOrEmpty else { return (true, nil, "app_nfc_card_name_not_empty".lx_localized()) }
        if ssdName.count > 50 { return (false, String(ssdName.prefix(50)),"app_reached_input_limit".lx_localized()) } // 长度不能大于 50
        return (true, nil, nil)
    }
    
    // 当增加 titleLabel 或移除时移动 backScrollView 以便放大模式下能显示错误提示
    private func moveScrollView (yPoint: CGFloat) {
        guard UIScreen.main.isZoomedMode else { return }
        backScrollView.setContentOffset(CGPoint(x: 0, y: yPoint), animated: true)
    }
    
    // MARK: - Actions & Notifications
    
    // 点击了 Next
    private func clickedNext() {
        textField.resignFirstResponder()
        if let ssdName = textField.text?.trimmingFirstAndLastSpacesAndNewlines(), let clickNextFunc = clickNextClosure { // 去掉收尾的空格和换行后的 SSD 的名称
            clickNextFunc(ssdName)
        } else {
            // 增加错误提示
            self.addErrorTip(errorMsg: "app_nfc_card_name_not_empty".lx_localized(), textInput: textField.text)
        }
    }
    
    // 键盘弹出时将 nextButton 也弹出
    @objc func handleKeyboardWillChangeFrame(_ notification: Notification) {
        guard
            let userInfo = notification.userInfo,
            let endFrame = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
            let duration = userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval,
            let curve = userInfo[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt,
            let nextButton = self.nextButton else { return }

        let keyboardY = endFrame.origin.y
        let offset = max(0, kScreenHeight - keyboardY + 0) // 如果要改变 button 在键盘上方的距离可以调整这里的 0 的值

        UIView.animate(withDuration: duration,
                       delay: 0,
                       options: UIView.AnimationOptions(rawValue: curve << 16),
                       animations: {
            nextButton.transform = CGAffineTransform(translationX: 0, y: -offset)
        })
    }
    
    // 输入框内容发生变化时调用
    @objc func textFieldDidChange(_ textField: UITextField) {
        self.nextButton?.isEnabled = !(textField.text.isNilOrEmpty)
    }
    
    // 当输入有问题时添加提示同时输入框边框变成红色
    private func addErrorTip (errorMsg: String?, textInput: String?) {
        // 先取消之前已经展示了的错误提示
        if textField.borderState == .error { textField.borderState = .enter }
        if self.errorTipLabel?.isHidden == false {
            self.errorTipLabel?.isHidden = true
            self.errorTipLabel?.removeFromSuperview()
            self.errorTipLabel = nil
        }
        
        // 展示新的错误提示
        textField.borderState = .error
        self.errorTipLabel = LXTipLabel(title: errorMsg)
        errorTipLabel?.lx_tipType = .error
        self.addSubview(self.errorTipLabel ?? LXTipLabel(title: errorMsg))
        self.errorTipLabel!.snp.makeConstraints { make in
            make.top.equalTo(textField.snp.bottom).offset(8)
            make.left.equalTo(24)
            make.right.equalTo(-24)
        }
        
        moveScrollView(yPoint: 60)
        
        // 生成新的任务 ID
        let taskID = UUID()
        self.currentErrorTaskID = taskID
        
        if !textInput.isNilOrEmpty {
            // 当输入框中的内容不为空时需要 2.0 秒后隐藏 tip
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                guard let self = self else { return }
                // 只处理当前的任务，避免 2 秒内前面的延时隐藏与后面的展示冲突
                guard self.currentErrorTaskID == taskID else { return }
                textField.borderState = .enter // 2秒后红色提示消失
                self.errorTipLabel?.isHidden = true
                self.errorTipLabel?.removeFromSuperview()
                self.errorTipLabel = nil
                self.moveScrollView(yPoint: 0)
            }
        }
    }
}


extension LXNFCSetNameView {
    
    // MARK: - LXTextFieldDelegate
    func textDidChange(_ textField: UITextField, beforeChangeText: String?, afterChangeText: String?) {
        if afterChangeText.isNilOrEmpty {
            self.addErrorTip(errorMsg: "app_nfc_card_name_not_empty".lx_localized(), textInput: nil)
        }
    }
    
    // MARK: - UITextFieldDelegate
    
    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        return true
    }
    
    func textFieldShouldEndEditing(_ textField: UITextField) -> Bool {
        return true
    }
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if let textField = textField as? LXTextField,
           let currentText = textField.text,
           let textRange = Range(range, in: currentText) {
            let updatedText = currentText.replacingCharacters(in: textRange, with: string) // 获取拟更新后的整个文本
            let (canEnter, finalText, errorMessage) = isTextInputValidation(name: updatedText)
            if !errorMessage.isNilOrEmpty {
                // 增加错误提示
                self.addErrorTip(errorMsg: errorMessage, textInput: updatedText)
            } else {
                // 取消之前已经展示了的错误提示
                if textField.borderState == .error { textField.borderState = .enter }
                if self.errorTipLabel?.isHidden == false {
                    self.errorTipLabel?.isHidden = true
                    self.errorTipLabel?.removeFromSuperview()
                    self.errorTipLabel = nil
                    self.moveScrollView(yPoint: 0)
                }
            }
            if finalText != nil {
                // 最多只允许 50 个字符
                textField.text = finalText
                _ = textField.becomeFirstResponder()
                textField.moveCursorToEnd()
                return false
            }
            return canEnter
        } else {
            return true
        }
    }
    
    func textFieldShouldClear(_ textField: UITextField) -> Bool {
        return true
    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
