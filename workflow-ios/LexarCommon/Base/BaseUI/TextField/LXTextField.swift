//
//  LXTextField.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/16.
//

import UIKit

@objc protocol LXTextFieldDelegate: AnyObject {
    @objc optional func textFieldBackKeyPressed(_ textField: UITextField)   // 用户按下删除键（如⌫）时调用
    @objc optional func textDidBeginEditing(_ textField: UITextField, beforeChangeText: String?)    // 输入框文案即将变化前调用
    @objc optional func textDidChange(_ textField: UITextField, beforeChangeText: String?, afterChangeText: String?)  // 输入框文案将变化后调用
}

class LXTextField: UITextField, UITextFieldDelegate {
    
    // 输入框类型
    enum LXTextFieldType {
        case none        // 普通输入框
        case passward    // 密码类型的输入框
    }
    
    // 边框的状态
    enum BorderState {
        case normal   // 正常状态无边框
        case present  // 用于展示的状态，为灰色
        case enter    // 输入的状态边框为黑色
        case error    // 输入错误时边框为红色
    }
    
    // 供外部设置输入框类型
    var type: LXTextFieldType = .none {
        didSet {
            if type == .passward {
                self.isSecureTextEntry = true
                self.autocorrectionType = .no
            }
        }
    }
    
    // 供外部更新边框
    var borderState: BorderState = .normal {
        didSet {
            updateBorder()
        }
    }
    
    // 自定义协议方法的代理
    public weak var lxDelegate: LXTextFieldDelegate?
    // 记录粘贴操作时剪切板里的字符串内容
    var justPastedText: String?
    // 控制是否能弹出键盘（默认允许）
    var canPresentKeyboard: Bool = true
    // 控制是否展示输入光标（默认允许）
    var canPresentCursor: Bool = true
    // 控制是否允许自动填充（默认允许）
    var allowAutoFill: Bool = true
    // 控制是否允许粘贴（默认允许）
    var allowPaste: Bool = true
    // 控制是否允许复制（默认允许）
    var allowCopy: Bool = true
    // 控制是否允许剪切（默认允许）
    var allowCut: Bool = true
    // 控制是否允许选择（默认允许）
    var allowSelect: Bool = true
    // 控制是否允许全选（默认允许）
    var allowSelectAll: Bool = true
    // 输入框中文案变化前的文案
    private var beforeChangeText: String?

    // MARK: - UI Elements
    private lazy var rightButton: UIButton = {
        let button = UIButton(type: .custom)
        button.enlargeEdgeInsets = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    // MARK: - Init
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    override func becomeFirstResponder() -> Bool {
        if canPresentKeyboard {
            super.becomeFirstResponder()
            return  true  // 正常弹出键盘
        } else {
            return false  // 不弹出键盘
        }
    }
    
    override func caretRect(for position: UITextPosition) -> CGRect {
        if canPresentCursor {
            return super.caretRect(for: position) // 显示正常光标
        } else {
            return .zero      // 隐藏输入光标
        }
    }
    
    // 在整个输入框不能点击输入的情况下，确保 rightView 的控件可以响应事件
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if let rightView = rightView, rightView.frame.contains(point) {
            return rightView.hitTest(convert(point, to: rightView), with: event)
        }
        return super.hitTest(point, with: event)
    }
    
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        if action == #selector(paste(_:)) && !allowPaste {
            return false
        }
        if action == #selector(copy(_:)) && !allowCopy {
            return false
        }
        if action == #selector(cut(_:)) && !allowCut {
            return false
        }
        if action == #selector(cut(_:)) && !allowSelect {
            return false
        }
        if action == #selector(cut(_:)) && !allowSelectAll {
            return false
        }
        // 默认行为
        return super.canPerformAction(action, withSender: sender)
    }
    
    
    override func buildMenu(with builder: UIMenuBuilder) {
        super.buildMenu(with: builder)
        // 移除“自动填充”菜单
        if !allowAutoFill {
            builder.remove(menu: .autoFill)
        }
    }
    
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
    }
    
    override func paste(_ sender: Any?) {
        if let pasted = UIPasteboard.general.string {
            justPastedText = pasted
        }
        super.paste(sender)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.sendActions(for: .editingChanged) // 手动触发，保证复制粘贴也能触发 textDidChange
        }
    }
    
    // 输入内容变化后调用
    @objc public func textDidChange() {
        self.rightViewMode = (self.text?.isEmpty == false) ? .always : .never  // 更新 clear btton 的可见状态
        if let lxDelegate = self.lxDelegate, let textDidChange = lxDelegate.textDidChange {
            textDidChange(self, self.beforeChangeText, self.text)
        }
    }
    
    // MARK: - Private Methods
    
    private func setupView() {
        layer.borderWidth = 1
        layer.cornerRadius = 8
        layer.borderColor = getLexarColor(type:.color_text0).cgColor
        clipsToBounds = true
        
        borderStyle = .none
        clearButtonMode = .never
        translatesAutoresizingMaskIntoConstraints = false
        
        self.snp.makeConstraints { make in
            make.width.equalTo(self.width)
            make.height.equalTo(self.height)
        }
        
        self.addTarget(self, action: #selector(textDidBeginEditing), for: .editingDidBegin)
        self.addTarget(self, action: #selector(textDidChange), for: .editingChanged)
        self.layoutIfNeeded()
        sendActions(for: .editingChanged)
    }
    
    // 更新输入框的边框颜色
    private func updateBorder() {
        switch borderState {
        case .normal :
            layer.borderColor = UIColor.clear.cgColor
        case .present :
            layer.borderColor = getLexarColor(type:.color_boarder0).cgColor
        case .enter:
            layer.borderColor = getLexarColor(type:.color_text0).cgColor
        case .error:
            layer.borderColor = getLexarColor(type:.color_danger_default).cgColor
        }
    }
    
    // 输入内容变化前调用
    @objc private func textDidBeginEditing() {
        self.beforeChangeText = self.text
        if let lxDelegate = self.lxDelegate, let textDidBeginEditing = lxDelegate.textDidBeginEditing {
            textDidBeginEditing(self, self.text)
        }
    }
    
    // 清除输入内容
    @objc private func clearText() {
        textDidBeginEditing()
        self.text = ""
        sendActions(for: .editingChanged)
        textDidChange()
    }
    
    // 用户按下删除键（如⌫）时，调用 deleteBackward
    override func deleteBackward() {
        super.deleteBackward()
        if let lxDelegate = self.lxDelegate, let textFieldBackKeyPressed = lxDelegate.textFieldBackKeyPressed {
            textFieldBackKeyPressed(self)
        }
    }
}

extension LXTextField {
    
    /**
     将光标移动到该输入框最后一个字符后面
     */
    func moveCursorToEnd() {
        DispatchQueue.main.async {
            let end = self.endOfDocument
            self.selectedTextRange = self.textRange(from: end, to: end)
        }
    }
    
    /**
     供外部设置输入框左侧的间距

      - Parameters:
         - leftPadding: 左侧空白的边距
     */
    func setLeftPaddingPoints(leftPadding: CGFloat = 0.0) {
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: leftPadding, height: self.frame.height))
        self.leftView = paddingView
        self.leftViewMode = .always
    }
    
    /**
     供外部设置输入框右侧的 rightView

      - Parameters:
         - rightImage: 左侧 button 的图片
         - buttonFrame：左侧 button 的 frame
         - rightPadding：右侧 button 举例最右侧的边距
     */
    func setCustomRightButtonImage (rightImageName: String? = "", buttonSize: CGSize = CGSize(width: 0, height: 0), rightPadding: CGFloat = 0.0) {
        let rightContainer = UIView()
        
        if let imageName = rightImageName, !(imageName == "") {
            rightButton.setImage(UIImage(named: imageName), for: .normal)
            rightButton.addTarget(self, action: #selector(clearText), for: .touchUpInside)
            
            rightContainer.addSubview(rightButton)
            
            rightButton.snp.makeConstraints { make in
                make.centerY.equalToSuperview()
                make.right.equalToSuperview().inset(rightPadding)
                make.width.equalTo(buttonSize.width)
                make.height.equalTo(buttonSize.height)
            }
        }

        // 容器宽度 = 按钮宽度 + 间距
        rightContainer.snp.makeConstraints { make in
            make.width.equalTo(buttonSize.width + rightPadding) // 按钮宽度 + 右间距
            make.height.equalTo(self.height)
        }
        self.rightView = rightContainer
        self.rightViewMode = .never  // 初始隐藏
    }
}
