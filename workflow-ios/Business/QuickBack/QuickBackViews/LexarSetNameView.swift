//
//  LexarSetNameView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/24.
//

import UIKit

struct NameViewConstants {
    static let inputMaxLength = 255
}

class LexarSetNameView: UIView {
    
    var dismissClosure: (() -> Void)?
    var datePickerClosure: (() -> Void)?
    var nextClosure: ((String) -> Void)?
    
    var folderName : String = "" {
        didSet {
            folderName = trimStringTo255Characters(folderName)
            updateTextFieldAndButton()
        }
    }
    
    /// titleLabel
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 2
        label.font = getLexarFont(type: .font_body_semibold1)
        label.textColor = getLexarColor(type: .color_text0)
        label.text = NSLocalizedString("file_manager_create_backup_folder", comment: "")
        return label
    }()
    /// close button
    private lazy var closeButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "Close_line"), for: .normal)
        button.addTarget(self, action: #selector(cancelActionSheet), for: .touchUpInside)
        return button
    }()
    
    private lazy var nameTextfield: UITextField = {
        let name = UITextField()
//        name.placeholder = "Input your name here"
        name.font = getLexarFont(type: .font_body_regular1)
        name.textColor = getLexarColor(type: .color_text0)
        name.delegate = self
        name.isSecureTextEntry = false
        name.borderStyle = .none
        name.clearButtonMode = .always
        return name
    }()
    private lazy var nameBorder: UIView = {
        let name = UIView()
        name.backgroundColor = getLexarColor(type: .color_card0)
        name.layer.cornerRadius = 6
        name.layer.borderWidth = 1
        name.layer.borderColor = getLexarColor(type: .color_boarder0).cgColor
        
        return name
    }()
    
    private lazy var nameByDateButton: UIButton = {
        let button = UIButton()
//        let title = "Date"
//        button.setTitle(title, for: .normal)
//        button.setImage(UIImage(named: "name_folder_add"), for: .normal)
        button.backgroundColor = getLexarColor(type: .color_background1)
        button.titleLabel?.font = getLexarFont(type: .font_body_regular3)
        button.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        button.addTarget(self, action: #selector(presetDatePicker), for: .touchUpInside)
        button.layer.cornerRadius = 14
        
        var configuration = UIButton.Configuration.plain()

        // 设置按钮的标题和图片
        let title = NSLocalizedString("file_manager_name_by_date", comment: "")
        configuration.title = title
        configuration.image = UIImage(named: "name_folder_add")
        configuration.baseForegroundColor = getLexarColor(type: .color_text0)
        configuration.attributedTitle = AttributedString(title, attributes: AttributeContainer([
            .font: getLexarFont(type: .font_body_regular2)
        ]))
        configuration.imagePlacement = .leading
        configuration.imagePadding = 8

        // 设置按钮的内容内边距
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 5, leading: 12, bottom: 5, trailing: 12)
        
        configuration.image?.withConfiguration(UIImage.SymbolConfiguration(pointSize: 14))
        
        button.configuration = configuration
        return button
    }()
    private lazy var ruleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text3)
        label.text = NSLocalizedString("file_manager_backup_folder_name_rules", comment: "")
        return label
    }()
    
    private lazy var cancelButton: UIButton = {
        let button = getLexarSecondaryButton(title: NSLocalizedString("cancel", comment: ""), sizeType: .s_large)
        button.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        button.addTarget(self, action: #selector(cancelActionSheet), for: .touchUpInside)
        
        return button
    }()
    
    private lazy var nextButton: UIButton = {
        let button = getLexarPriaryButton(title: NSLocalizedString("next", comment: ""), sizeType: .s_large)
        button.addTarget(self, action: #selector(nextStep), for: .touchUpInside)
        button.isEnabled = false
        return button
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
        
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
    private func createSubViews() {
        self.layer.cornerRadius = 10
        self.layer.maskedCorners = CACornerMask(rawValue: CACornerMask.layerMinXMinYCorner.rawValue | CACornerMask.layerMaxXMinYCorner.rawValue)
        self.backgroundColor = getLexarColor(type: .color_background0)
        
        addSubview(closeButton)
        addSubview(titleLabel)
        addSubview(nameBorder)
        nameBorder.addSubview(nameTextfield)
        
        addSubview(nameByDateButton)
        addSubview(ruleLabel)
        
        addSubview(cancelButton)
        addSubview(nextButton)
        
        
        closeButton.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(28, 28))
            make.right.equalTo(-20)
            make.top.equalTo(24)
        }
        titleLabel.snp.makeConstraints { make in
            make.left.top.equalTo(24)
            make.right.equalTo(closeButton.snp.left).offset(-8)
        }
        nameBorder.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-20)
            make.top.equalTo(closeButton.snp.bottom).offset(24)
            make.height.equalTo(46)
        }
        nameTextfield.snp.makeConstraints { make in
            make.top.bottom.equalTo(0)
            make.left.equalTo(12)
            make.right.equalTo(-12)
        }
        
        nameByDateButton.snp.makeConstraints { make in
            make.top.equalTo(nameBorder.snp.bottom).offset(8)
            make.left.equalTo(24)
            make.height.equalTo(28)
        }
        
        ruleLabel.snp.makeConstraints { make in
            make.top.equalTo(nameByDateButton.snp.bottom).offset(8)
            make.left.equalTo(24)
            make.right.equalTo(-24)
        }
        
        cancelButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(self.snp.centerX).offset(-12)
            make.height.equalTo(52)
            make.top.equalTo(ruleLabel.snp.bottom).offset(24)
            make.bottom.equalTo(-54)
        }
        nextButton.snp.makeConstraints { make in
            make.right.equalTo(-24)
            make.left.equalTo(self.snp.centerX).offset(12)
            make.height.equalTo(52)
            make.top.equalTo(ruleLabel.snp.bottom).offset(24)
            make.bottom.equalTo(-54)
        }
        
        nameTextfield.becomeFirstResponder()
    }
    
    private func updateTextFieldAndButton() {
        // 防止重复设置或循环调用
        if nameTextfield.text != folderName {
            nameTextfield.text = folderName
        }
        
        // 仅当folderName非空时启用按钮
        nextButton.isEnabled = !folderName.isEmpty
    }

    @objc func cancelActionSheet() {
        dismissClosure?()
        if let dismiss = dismissClosure {
            dismiss()
        }
    }
    
    @objc func presetDatePicker() {
        datePickerClosure?()
        if let picker = datePickerClosure {
            picker()
        }
    }
    
    @objc func nextStep() {
        if nextClosure != nil {
            if let text = nameTextfield.text {
                nextClosure!(text.trimmingCharacters(in: .whitespacesAndNewlines))
            }
        }
    }
    /// 字符长度超过 255 处理
    func trimStringTo255Characters(_ input: String) -> String {
        return String(input.prefix(NameViewConstants.inputMaxLength))
    }
}

extension LexarSetNameView: UITextFieldDelegate {
    
    func textFieldDidChangeSelection(_ textField: UITextField) {
        if textField === nameTextfield {
            folderName = textField.text ?? ""
            if let text = textField.text {
                if text.count > 0 && text.count < NameViewConstants.inputMaxLength {
                    nextButton.isEnabled = true
                } else {
                    nextButton.isEnabled = false
                }
            }
        }
    }
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if range.location == 0 && (string == "." || string == " ") {
            return false
        }
        
        // 不能空格和小数点开头，但是中间可以输入
        if let currentText = textField.text, let textRange = Range(range, in: currentText) {
            let updatedText = currentText.replacingCharacters(in: textRange, with: string)
            
            // Check if the updated text starts with a space or period when there is actually text
            if !updatedText.isEmpty {
                // Check the first character of the updated string
                let firstCharacter = updatedText.prefix(1)
                if firstCharacter == " " || firstCharacter == "." {
                    return false // Do not allow if the first character is a space or period
                }
            }
            
//            // 特殊字符禁止输入 不得包含标点符号： '?', '、', '/', '╲', '*', '<', '>', '|'，
//            let forbiddenStrs = ["?", "/", "\\", "*", "<", ">", "|", "、", "#"]
//            if forbiddenStrs.contains(string) {
//                return false
//            }
            
            // 超过255字符，限制输入
            guard let textFieldText = textField.text,
                  let rangeOfTextToReplace = Range(range, in: textFieldText) else {
                return false
            }
            let substringToReplace = textFieldText[rangeOfTextToReplace]
            let count = textFieldText.count - substringToReplace.count + string.count
            
            return count <= NameViewConstants.inputMaxLength
        }
        
        return true
    }
    
    func textFieldDidBeginEditing(_ textField: UITextField) {
        nameBorder.layer.borderColor = getLexarColor(type: .color_text0).cgColor
    }

    // UITextFieldDelegate 方法 - 结束编辑
    func textFieldDidEndEditing(_ textField: UITextField) {
        nameBorder.layer.borderColor = getLexarColor(type: .color_boarder0).cgColor
        if let text = textField.text, text.count <= NameViewConstants.inputMaxLength {
            updateTextFieldAndButton()
        }
    }
    
    // MARK: - UITextFieldDelegate

    func textFieldShouldClear(_ textField: UITextField) -> Bool {
        print(message: "[LexarSetNameView] textFieldShouldClear")
        // 在这里执行任何需要的操作，例如数据验证、外部调用等
        // 清空名称临时变量
        self.folderName = ""
        
        // 返回 true 允许清除操作，返回 false 则不允许
        return true
    }
}
