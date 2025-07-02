//
//  LXWordsInputView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

class LXWordsInputView: LXBaseView, UITextFieldDelegate, LXTextFieldDelegate {
    
    static let lx_presentViewHeight = 288.0         // 当整个 LXWordsInputView 只用来展示（下方没有输入的 buttons ）时的高度
    static let lx_touchEnterViewHeight = 464.0      // 当 LXWordsInputView 有上部分的输入框和下部分的 buttons 时的高度
    static let lx_keyboardEnterViewHeight = 314.0   // 当整个 LXWordsInputView 可以通过键盘输入时的高度
    
    // 助记词输入 view 的类型
    enum LXWordsInputViewType {
        case present               // 纯展示，不允许输入（如生成助记词的页面使用这种类型）
        case tocuch_enter          // 点击了 button 后输入（如生成助记词后进入复述页面使用这种类型）
        case keyboard_enter        // 通过键盘手动输入（如通过助记词恢复旧设备使用的是这种类型）
    }
    
    // 边框的状态
    enum BorderState {
        case present  // 用于展示的状态，为灰色
        case error    // 输入错误时边框为红色
    }
    
    // MARK: - Properties
    
    // 供外部更新边框
    var lxBorderState: BorderState = .present {
        didSet {
            switch lxBorderState {
            case .present :
                containerView.layer.borderColor = getLexarColor(type:.color_boarder0).cgColor
            case .error:
                containerView.layer.borderColor = getLexarColor(type:.color_danger_default).cgColor
            }
        }
    }
    
    // 供外部设置 12 个输入框上的助记词的数组 model
    var textFieldsRecoveryKeyModel: LXRecoveryKeyModel = LXRecoveryKeyModel(items: Array(repeating: "", count: 12)) {
        didSet {
            setTextFieldTextWithModel(model: textFieldsRecoveryKeyModel)
        }
    }
    
    // 供外部设置点击 12 个点击的 button 上的助记词的 model
    var touchBtnsRecoveryKeyModel: LXRecoveryKeyModel = LXRecoveryKeyModel(items: Array(repeating: "", count: 12)) {
        didSet {
            updateButtonsText(model: touchBtnsRecoveryKeyModel)
        }
    }
    
    // LXWordsInputView 的类型
    private var lxViewType: LXWordsInputViewType = .present
    // 每次编辑后的回调（将 12 个输入框上的单词转化成 LXRecoveryKeyModel 以及错误的输入数组 wrongWords 传回去）
    var  editedClosure: ((LXRetellInputsCache?) -> Void)?
    // 输入框组成的数组
    private var wordTextFields: [LXTextField] = []
    // 记录当前正在输入的输入框
    private var currentEditTextField: LXTextField?
    // 12 个助记词 button 组成的数组
    private var wordButtons: [LXEntityButton] = []
    // 输入框的 containerView （就是外围有框线的区域）
    private let containerView = UIView()
    // 当输入错误时错误的文案组成的数组
    private var wrongWords: [(index: Int, word: String?)] = []
    // 展示输入后提示的 label
    private var tipLabel: LXTipLabel?
    
    // MARK: - UI Elements
    private let backScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.isScrollEnabled = false
        scrollView.showsVerticalScrollIndicator = false
        return scrollView
    }()
    
    // content view
    private let contentView: UIView = {
        let contentView = UIView()
        return contentView
    }()
    
    // MARK: - Life Cycle
    init(lxViewType: LXWordsInputViewType) {
        super.init(frame: .zero)
        self.lxViewType = lxViewType
        setupUI()
        
        if lxViewType == .keyboard_enter {
            NotificationCenter.default.addObserver(self,
                                                   selector: #selector(keyboardFrameChanged(_:)),
                                                   name: UIResponder.keyboardWillChangeFrameNotification,
                                                   object: nil)
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    deinit {
        for codeTextField in wordTextFields {
            codeTextField.resignFirstResponder()
        }
        NotificationCenter.default.removeObserver(self)
    }
    
    
    override func becomeFirstResponder() -> Bool {
        switch lxViewType {
        case .present :
            return false                  // 禁止弹出键盘
        case .tocuch_enter :
            return false                  // 禁止弹出键盘
        case .keyboard_enter:
            return true                   // 可以弹出键盘
        }
    }
        
    // MARK: - Public Methods
    
    // 当检测到输入错误时，展示红色框
    public func highlightWrongTextFieldWithWords (wrongWords: [(index: Int, word: String?)]?) {
        switch lxViewType {
        case .present :
            print("Do nothing")
        case .tocuch_enter :
            guard let words = wrongWords, words.count > 0 else { return }
            self.wrongWords = words
            self.updateContainerView()
            for (index, word) in words  {
                if let textFieldText = wordTextFields[index].text, textFieldText == word {
                    wordTextFields[index].borderState = .error
                }
            }
            
            let textFieldText = wordTextFields.last
            textFieldText?.sendActions(for: .editingChanged) // 这一步是为了让重新设置 wrongWords
            
        case .keyboard_enter:
            print("Do nothing")
            self.updateContainerView(isEdit: false)
        }
    }
    
    
    // MARK: - Private Methods
    
    private func setupUI() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(backScrollView)
        backScrollView.addSubview(contentView)
        
        backScrollView.snp.makeConstraints { make in
            make.top.bottom.leading.trailing.equalToSuperview()
        }
        
        contentView.snp.makeConstraints { make in
            make.edges.equalTo(backScrollView.contentLayoutGuide)
            make.width.equalTo(backScrollView.frameLayoutGuide) // 横向不滚动
        }
        
        let inputView = setupTextFieldInputView()
        contentView.addSubview(inputView)
        inputView.snp.makeConstraints { make in
            make.top.equalTo(0)
            make.centerX.equalToSuperview()
            make.width.equalToSuperview()
            make.height.equalTo(LXWordsInputView.lx_presentViewHeight)
        }
        
        // previousView 用来记录弹窗上最下面的一个子控件
        var previousView = inputView
        
        tipLabel = LXTipLabel(title: "app_nfc_recoverykey_invalid".lx_localized())
        tipLabel?.lx_tipType = .error
        tipLabel?.isHidden = true
        tipLabel?.textInsets = UIEdgeInsets(top: 8, left: 0, bottom: 0, right: 0) // 设置顶部内边距为 8
        contentView.addSubview(tipLabel ?? LXTipLabel(title: "Iapp_nfc_recoverykey_invalid".lx_localized()))
        tipLabel?.snp.makeConstraints { make in
            make.top.equalTo(previousView.snp.bottom).offset(0) // 举例上面输入框的举例用内边距实现
            make.left.right.equalTo(0)
            make.height.equalTo(0)
        }
        previousView = tipLabel ?? LXTipLabel(title: "app_nfc_recoverykey_invalid".lx_localized())
        
        if let buttonsEnterView = setupButtonsEnterView() {
            // 当类型为 tocuch_enter 时需要在输入框底部添加 12 个 button
            contentView.addSubview(buttonsEnterView)
            buttonsEnterView.snp.makeConstraints { make in
                make.top.equalTo(previousView.snp.bottom).offset(24)
                make.centerX.equalToSuperview()
                make.width.equalToSuperview()
                make.height.equalTo(126)
            }
            previousView = buttonsEnterView
        }
        
        contentView.snp.makeConstraints { make in
            // 保证在输入框输入时可以刚好滑动整个输入 view 的高度，从而保证最后一行可以显示出来
            make.bottom.equalTo(previousView.snp.bottom).offset(LXWordsInputView.lx_keyboardEnterViewHeight - 78)
        }
        
        // 设置输入框的初始状态
        for (index, textField) in wordTextFields.enumerated()  {
            switch lxViewType {
            case .present :
                textField.isUserInteractionEnabled = false                    // 不允许响应点击
                textField.borderState = .normal
            case .tocuch_enter :
                textField.isUserInteractionEnabled = true                    // 允许响应点击
                textField.canPresentCursor = false
                textField.canPresentKeyboard = false
                // 因为不能拉起键盘，这里需要给输入框添加点击事件，在点击后高亮（仅在输入框未输入的情况下可以点击，已经输入文案的只允许删除）
                let tapGesture = UITapGestureRecognizer(target: self, action: #selector(textFieldTapped(_:)))
                textField.addGestureRecognizer(tapGesture)
                textField.borderState = .normal
                textField.setCustomRightButtonImage(rightImageName: "textfield_clear", buttonSize: CGSize(width: 20, height: 20), rightPadding: 8)
            case .keyboard_enter:
                textField.isUserInteractionEnabled = true                   // 只有是 keyboard_enter 类型的才允许手动点击唤起键盘
                textField.canPresentCursor = true
                textField.canPresentKeyboard = true
                textField.borderState = .normal
                textField.setCustomRightButtonImage(rightImageName: "textfield_clear", buttonSize: CGSize(width: 20, height: 20), rightPadding: 8)
            }
        }
        
        self.layoutIfNeeded()
    }
    
    // 通过传入的 LXRecoveryKeyModel 更新界面上 textField 中的 text
    private func setTextFieldTextWithModel (model: LXRecoveryKeyModel = LXRecoveryKeyModel(items: Array(repeating: "", count: 12))) {
        for (index, textField) in wordTextFields.enumerated()  {
            if model.items.count > index {
                textField.text = model.items[index]
            } else {
                textField.text = ""
            }
            if (lxViewType == .tocuch_enter) {
                textField.sendActions(for: .editingChanged)
            }
        }
        
        if (lxViewType == .tocuch_enter),
           let firstEmptyTextFieldIndex = wordTextFields.firstIndex(where: { ($0.text.isNilOrEmpty)}) {
            let firstEmptyField = wordTextFields[firstEmptyTextFieldIndex] // 首个未输入的输入框
            currentEditTextField?.borderState = .normal
            currentEditTextField = firstEmptyField
            currentEditTextField?.borderState = .enter
        }
    }
    
    // 通过传入的 LXRecoveryKeyModel 更新界面上 12 个可点击 button 中的 text
    private func updateButtonsText (model: LXRecoveryKeyModel = LXRecoveryKeyModel(items: Array(repeating: "", count: 12))) {
        guard lxViewType == .tocuch_enter else { return }
        var buttonOriginWordArr = model.items
        let textFieldWordArr = self.textFieldsRecoveryKeyModel.items
        guard !buttonOriginWordArr.isEmpty , buttonOriginWordArr.count > 0 else { return }
        for (index, button) in wordButtons.enumerated()  {
            let index = Int.random(in: 0..<buttonOriginWordArr.count)
            let text = buttonOriginWordArr.remove(at: index) // 随机取出一个助记词，然后将其从数组中删除
            button.setTitle(text, for: .normal)
            button.setTitle(text, for: .disabled)
            button.isEnabled = !textFieldWordArr.contains(text)
        }
    }
    
    // 创建 12 个输入框的 view
    private func setupTextFieldInputView () -> UIView {
        let textInputsView = UIStackView()
        textInputsView.axis = .vertical
        textInputsView.spacing = 16
        textInputsView.distribution = .fillEqually
        textInputsView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(textInputsView)
        textInputsView.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(12)
            make.left.equalToSuperview().offset(12)
            make.right.equalToSuperview().offset(-12)
            make.bottom.equalToSuperview().offset(-12)
        }
        
        // 创建 6 行，每行 2 个 item
        for i in 0..<6 {
            let horizontalStackView = UIStackView()
            horizontalStackView.axis = .horizontal
            horizontalStackView.spacing = 12
            horizontalStackView.distribution = .fillEqually
            
            for j in 0..<2 {
                let index = i * 2 + j
                let itemView = setupTextFieldInputItem(labelText: "\(index+1)", placeholder: "")
                horizontalStackView.addArrangedSubview(itemView)
            }
            
            textInputsView.addArrangedSubview(horizontalStackView)
        }
        
        containerView.layer.borderWidth = 1
        containerView.layer.cornerRadius = 12
        containerView.layer.masksToBounds = true
        return containerView
    }
    
    // 创建单个的输入框 item (UILable + UITextfield)
    private func setupTextFieldInputItem (labelText: String, placeholder: String) -> UIView {
        let indexLabel = UILabel()
        indexLabel.text = labelText
        indexLabel.font = .systemFont(ofSize: 13)
        indexLabel.textAlignment = .center
        indexLabel.textColor = getLexarColor(type: .color_text1)
        indexLabel.translatesAutoresizingMaskIntoConstraints = false
        indexLabel.snp.makeConstraints { make in
            make.width.equalTo(16)
        }
        
        let textField = LXTextField(frame: CGRect(x: 0, y: 0, width: 20, height: 34)) // 这里给的宽高是一个临时的，最终的宽高会依靠 UIStackView 撑开
        textField.backgroundColor = getLexarColor(type: .color_card0)
        textField.textColor = getLexarColor(type: .color_text1)
        textField.textAlignment = .left
        textField.placeholder = placeholder
        textField.leftViewMode = .never
        textField.font = .systemFont(ofSize: 13)
        textField.delegate = self
        textField.lxDelegate = self
        textField.borderState = .normal
        textField.text = ""
        textField.setLeftPaddingPoints(leftPadding: 8.0)
        textField.setCustomRightButtonImage(rightPadding: 8)
        wordTextFields.append(textField)
        
        let container = UIStackView(arrangedSubviews: [indexLabel, textField])
        container.axis = .horizontal
        container.spacing = 8
        container.alignment = .fill
        container.distribution = .fill
        
        return container
    }
    
    // 创建 12 个 button 的 view
    private func setupButtonsEnterView () -> UIView? {
        guard self.lxViewType == .tocuch_enter else { return nil }
        let outerStackView = UIStackView()
        outerStackView.axis = .vertical
        outerStackView.spacing = 12
        outerStackView.distribution = .fillEqually
        outerStackView.translatesAutoresizingMaskIntoConstraints = false
        
        for j in 0..<3 {
            let rowStackView = UIStackView()
            rowStackView.axis = .horizontal
            rowStackView.spacing = 12
            rowStackView.distribution = .fillEqually
            
            for i in 0..<4 {
                let button = LXEntityButton(title: "", titleFont: UIFont.systemFont(ofSize: 13), actionHandler: { [weak self] button in
                    guard let self = self else { return }
                    let title = button.currentTitle ?? ""
                    self.clickRecoveryKeyBtn(button: button, index: (j * 4 + i + 1), word: title)
                })
                button.entityButtonType = .black_gray
                button.isEnabled = true
                wordButtons.append(button)
                rowStackView.addArrangedSubview(button)
            }
            outerStackView.addArrangedSubview(rowStackView)
        }
        
        return outerStackView
    }
    
    // 通过输入错误的单词组成的数组 wrong words 来更新外部的边框
    private func updateContainerView (isEdit: Bool = false) {
        switch lxViewType {
        case .present :
            print("Do nothing")
        case .tocuch_enter :
            guard self.wrongWords.count > 0 else {
                self.lxBorderState = .present
                removeTipView()
                return
            }
            self.lxBorderState = .error
            addTipView()
        case .keyboard_enter:
            if isEdit {
                // 开始编辑了就移除红色框
                self.lxBorderState = .present
                removeTipView()
            } else {
                self.lxBorderState = .error
                addTipView()
            }
        }
    }
    
    // 添加 tipView
    private func addTipView () {
        if let tipLabel = self.tipLabel, (tipLabel.isHidden == false) {
            // 先判断，如果已经在展示了则不添加
            return
        }
        // 展示错误提示
        self.tipLabel?.isHidden = false
        self.tipLabel!.snp.updateConstraints { make in
            make.height.equalTo(26)
        }
        self.layoutIfNeeded()
    }
    
    // 移除 tipView
    private func removeTipView () {
        self.tipLabel?.isHidden = true
        self.tipLabel!.snp.updateConstraints { make in
            make.height.equalTo(0)
        }
        self.layoutIfNeeded()
    }
    
    // MARK: - Actions & Notifications

    // 点击了助记词的 button
    private func clickRecoveryKeyBtn (button: LXEntityButton?, index: Int, word: String) {
        guard let enteringTextField = currentEditTextField,
              let currentTextFieldIndex = wordTextFields.firstIndex(of: enteringTextField) else { return }
        enteringTextField.text = word
        enteringTextField.sendActions(for: .editingChanged)
    }
    
    // 在 tocuch_enter 的类型下，点击了某个未输入文案的输入框后，该输入框高亮，且变成当前正在编辑的输入框
    // 如果已经输入文案了则不允许点击，只允许删除
    @objc private func textFieldTapped (_ gesture: UITapGestureRecognizer) {
        guard lxViewType == .tocuch_enter ,
              let textField = gesture.view as? LXTextField,
              textField.text.isNilOrEmpty else { return }
        currentEditTextField?.borderState = .normal // 旧的输入框取消高亮
        currentEditTextField = textField
        currentEditTextField?.borderState = .enter
    }
    
    @objc private func keyboardFrameChanged(_ notification: Notification) {
        guard lxViewType == .keyboard_enter,
              let editTextField = currentEditTextField,
              let currentTextFieldIndex = wordTextFields.firstIndex(of: editTextField),
              let userInfo = notification.userInfo,
              let endFrame = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              let duration = userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval,
              let curveValue = userInfo[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt else {
            return
        }
        let animationOptions = UIView.AnimationOptions(rawValue: curveValue << 16)
        let isKeybordShow = (endFrame.origin.y < kScreenHeight)
        if isKeybordShow {
            // 键盘弹出，让正在输入的输入框滑动到举例 backScrollView 顶部  1 行的距离
            let totalRowCount = wordTextFields.count / 2
            let rowIndex = currentTextFieldIndex / 2
            let rowHeight = Int(self.backScrollView.height) / totalRowCount
            var contentOffset = CGPoint(x: 0, y: 0)
            if rowIndex > 1 {
                let needScrollHeight = (rowIndex - 1) * rowHeight - 20
                contentOffset = CGPoint(x: 0, y: needScrollHeight)
            }
            
            UIView.animate(withDuration: duration,
                           delay: 0,
                           options: animationOptions,
                           animations: {
                self.backScrollView.setContentOffset(contentOffset, animated: false)
            }, completion: nil)
        } else {
            // 键盘隐藏，让 backScrollView 回滚到起始位置
            UIView.animate(withDuration: duration,
                           delay: 0,
                           options: animationOptions,
                           animations: {
                self.backScrollView.setContentOffset(.zero, animated: false)
            }, completion: nil)
            
            // 隐藏键盘时将高亮的输入框置为非高亮
            let allFilled = wordTextFields.allSatisfy { !($0.text.isNilOrEmpty) } // 判断是否 12 个输入框都输入有内容且不为空字符串
            if allFilled {
                currentEditTextField?.borderState = .normal
                currentEditTextField = nil
            }
        }
        backScrollView.isScrollEnabled = (self.lxViewType == .keyboard_enter && isKeybordShow) // 键盘弹出时才允许滑动，键盘收起不允许滑动
    }
}


extension LXWordsInputView {
    
    // MARK: - LXTextFieldDelegate
    func textFieldBackKeyPressed(_ textField: UITextField) {
    }
    
    func textDidChange(_ textField: UITextField, beforeChangeText: String?, afterChangeText: String?) {
        guard let lxTextField = textField as? LXTextField,
              let currentTextFieldIndex = wordTextFields.firstIndex(of: lxTextField) else { return }
        let totalCount = wordTextFields.count
        
        switch lxViewType {
        case .present :
            print("lxViewType is prensent")
        case .tocuch_enter :
            // 先处理删除操作
            if afterChangeText.isNilOrEmpty,
               let targetButton = wordButtons.first(where: { $0.title(for: .normal) == beforeChangeText }){
                targetButton.isEnabled = true
                textFieldsRecoveryKeyModel.items[currentTextFieldIndex] = afterChangeText ?? "" // 存储输入的文案，用于恢复
                currentEditTextField?.borderState = .normal // 旧的输入框取消高亮
                currentEditTextField = textField as? LXTextField
                currentEditTextField?.borderState = (lxViewType == .tocuch_enter || lxViewType == .keyboard_enter) ? .enter : .normal
                
                self.wrongWords.removeAll { $0.index == currentTextFieldIndex && $0.word == beforeChangeText } // 当将错误的输入删除后需要将其从 self.wrongWords 中移除
                updateContainerView()
            }
            
            // 再处理输入操作
            if !afterChangeText.isNilOrEmpty,
               let targetButton = wordButtons.first(where: { $0.title(for: .normal) == afterChangeText }) {
                targetButton.isEnabled = false
                textFieldsRecoveryKeyModel.items[currentTextFieldIndex] = afterChangeText ?? "" // 存储输入的文案，用于恢复
                // 从当前索引 + 1 开始向后查找未填内容的输入框，如果未找到则从第一个输入框往当前输入框里面查找
                for i in 0..<totalCount {
                    let index = (currentTextFieldIndex + i) % totalCount
                    let firstEmptyField = wordTextFields[index]
                    if (firstEmptyField.text.isNilOrEmpty) {
                        // 找到了第一个未输入内容的 UITextField
                        currentEditTextField?.borderState = .normal // 旧的输入框取消高亮
                        currentEditTextField = firstEmptyField
                        currentEditTextField?.borderState = (lxViewType == .tocuch_enter || lxViewType == .keyboard_enter) ? .enter : .normal // 未输入内容的 UITextField 高亮
                        break
                    }
                }
                
                let allFilled = wordTextFields.allSatisfy { !($0.text.isNilOrEmpty) } // 判断是否 12 个输入框都输入有内容且不为空字符串
                if allFilled {
                    currentEditTextField?.borderState = .normal
                    currentEditTextField = nil
                }
            }
            
            let texts: [String] = wordTextFields.map { $0.text ?? "" } // 将 12 个输入框中内容拼接一个数组，如果未输入就默认为 ""
            let retellInputsCache = LXRetellInputsCache()
            retellInputsCache.inputTexts = LXRecoveryKeyModel(items: texts)
            retellInputsCache.wrongWords = self.wrongWords
            editedClosure?(retellInputsCache)
            
        case .keyboard_enter :
            if afterChangeText.isNilOrEmpty {
                // 处理删除操作
                currentEditTextField?.borderState = .normal // 旧的输入框取消高亮
                currentEditTextField = textField as? LXTextField
                currentEditTextField?.borderState = (lxViewType == .tocuch_enter || lxViewType == .keyboard_enter) ? .enter : .normal
                _ = currentEditTextField?.becomeFirstResponder()
            }
            let texts: [String] = wordTextFields.map { $0.text?.trimmingFirstAndLastSpacesAndNewlines() ?? "" } // 将 12 个输入框中内容去掉首尾空格拼接一个数组，如果未输入就默认为 ""
            let retellInputsCache = LXRetellInputsCache()
            retellInputsCache.inputTexts = LXRecoveryKeyModel(items: texts)
            retellInputsCache.wrongWords = []
            editedClosure?(retellInputsCache)
        }
    }
        
    // MARK: - UITextFieldDelegate
    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        if lxViewType == .keyboard_enter {
            currentEditTextField?.borderState = .normal
            currentEditTextField = textField as? LXTextField
            currentEditTextField?.borderState = .enter
            updateContainerView(isEdit: true)
        }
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
         let clearStr = string.trimmingFirstAndLastSpacesAndNewlines() // 去掉收尾的空格和换行符
        if let customField = textField as? LXTextField,
           lxViewType == .keyboard_enter,
           let pasteText = customField.justPastedText {
            let cleanedPasted = pasteText.replacingOccurrences(of: "\r", with: " ").replacingOccurrences(of: "\n", with: " ") // 去除换行符等
            guard cleanedPasted == clearStr else { return true }
            // 粘贴行为
            let (isValid, words) = LXRecoveryKeyService.isUserPasteTextContainRecoveryKeyModel(toPateText: cleanedPasted)
            if isValid,
               let keys = words?.items,
               keys.count == 12 {
                // 一次性粘贴 12 个字符串
                for (index, key) in keys.enumerated() {
                    let input = wordTextFields[index]
                    input.text = key
                    input.textDidChange()
                    _ = self.textFieldShouldBeginEditing(input)
                    _ = input.resignFirstResponder()
                }
                return false
            }
        }
        return true
    }
    
    func textFieldShouldClear(_ textField: UITextField) -> Bool {
        return true
    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
    
    func textFieldDidChangeSelection(_ textField: UITextField) {
        
    }
}
