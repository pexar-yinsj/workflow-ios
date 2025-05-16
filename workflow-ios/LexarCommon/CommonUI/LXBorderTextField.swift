//
//  LXBorderTextField.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/16.
//

import UIKit

class LXBorderTextField: UITextField, UITextFieldDelegate {
    
    // 外部代理，用于转发 UITextFieldDelegate
    public weak var externalDelegate: UITextFieldDelegate?
    
    // 边框的状态
    enum BorderState {
        case normal // 正常状态
        case error  // 输入错误的状态
    }
    
    // 供外部设置边框颜色（如输入错误时边框为红色，正常状态边框为黑色）
    var borderState: BorderState = .normal {
        didSet {
            updateBorder()
        }
    }
    
    // MARK: - UI Elements
    private let clearButton = UIButton()
    
    // MARK: - Init
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    // MARK: - Private Methods
    
    private func setupView() {
        layer.borderWidth = 1
        layer.cornerRadius = 8
        layer.borderColor = getLexarColor(type:.color_text0).cgColor
        clipsToBounds = true
        
        borderStyle = .none
        delegate = self
        clearButtonMode = .never
        translatesAutoresizingMaskIntoConstraints = false
        
        self.snp.makeConstraints { make in
            make.width.equalTo(self.width)
            make.height.equalTo(self.height)
        }
        
        clearButton.setImage(UIImage(named: "textfield_clear"), for: .normal)
        clearButton.enlargeEdgeInsets = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        clearButton.translatesAutoresizingMaskIntoConstraints = false
        clearButton.addTarget(self, action: #selector(clearText), for: .touchUpInside)
        
        let rightContainer = UIView()
        rightContainer.addSubview(clearButton)
        
        clearButton.snp.makeConstraints { make in
            make.centerY.equalToSuperview()
            make.right.equalToSuperview().inset(16)
            make.width.height.equalTo(20)
        }

        // 容器宽度 = 按钮宽度 + 间距
        rightContainer.snp.makeConstraints { make in
            make.width.equalTo(20 + 16) // 按钮宽度 + 右间距
            make.height.equalTo(self.height)
        }
        
        // 设置 rightView
        self.rightView = rightContainer
        self.rightViewMode = .never  // 初始隐藏
        // 设置 leftView
        leftView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 0))
        leftViewMode = .always
        
        self.addTarget(self, action: #selector(textDidChange), for: .editingChanged)
        
        self.layoutIfNeeded()
        sendActions(for: .editingChanged)
    }
    
    // 输入内容变化
    @objc private func textDidChange() {
        // 更新 clear btton 的可见状态
        self.rightViewMode = (self.text?.isEmpty == false) ? .always : .never
    }
    
    // 清楚输入内容
    @objc private func clearText() {
        self.text = ""
        sendActions(for: .editingChanged)
        self.rightViewMode = (self.text?.isEmpty == false) ? .always : .never
    }
    
    // 更新输入框的边框颜色
    private func updateBorder() {
        switch borderState {
        case .normal:
            layer.borderColor = getLexarColor(type:.color_text0).cgColor
        case .error:
            layer.borderColor = getLexarColor(type:.color_danger_default).cgColor
        }
    }
    
    // MARK: - UITextFieldDelegate 转发
    
    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        return externalDelegate?.textFieldShouldBeginEditing?(textField) ?? true
    }
    
    func textFieldDidBeginEditing(_ textField: UITextField) {
        externalDelegate?.textFieldDidBeginEditing?(textField)
    }
    
    func textFieldShouldEndEditing(_ textField: UITextField) -> Bool {
        return externalDelegate?.textFieldShouldEndEditing?(textField) ?? true
    }
    
    func textFieldDidEndEditing(_ textField: UITextField) {
        externalDelegate?.textFieldDidEndEditing?(textField)
    }
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        return externalDelegate?.textField?(textField, shouldChangeCharactersIn: range, replacementString: string) ?? true
    }
    
    func textFieldShouldClear(_ textField: UITextField) -> Bool {
        return externalDelegate?.textFieldShouldClear?(textField) ?? true
    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        return externalDelegate?.textFieldShouldReturn?(textField) ?? true
    }
}
