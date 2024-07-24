//
//  LexarSetNameView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/24.
//

import UIKit

class LexarSetNameView: UIView {
    /// titleLabel
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 2
        label.font = getLexarFont(type: .font_body_semibold1)
        label.textColor = getLexarColor(type: .color_text0)
        label.text = "Name Your New Backup’s Folder  "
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
        name.placeholder = "Input your name here"
        name.font = getLexarFont(type: .font_body_regular1)
        name.textColor = getLexarColor(type: .color_text0)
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
        button.setTitle("Name by Date", for: .normal)
        button.backgroundColor = getLexarColor(type: .color_background0)
        button.titleLabel?.font = getLexarFont(type: .font_body_regular3)
        button.addTarget(self, action: #selector(presetDatePicker), for: .touchUpInside)
        button.layer.cornerRadius = 4
        
        return button
    }()
    private lazy var ruleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = getLexarFont(type: .font_body_semibold1)
        label.textColor = getLexarColor(type: .color_text0)
        label.text = "· The name mush not include the following symbols: '?', '、', '/', '╲', '*', '<', '>', '|' \n ·  Input up to 255 characters"
        return label
    }()
    
    private lazy var cancelButton: UIButton = {
        let button = LexarModelButton() // getLexarStandardButton(title: "Start", sizeType: .s_large)
        button.setTitle("Next", for: .normal)
        button.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
//        button.addTarget(self, action: #selector(backupAction), for: .touchUpInside)
        button.isEnabled = false
        
        return button
    }()
    
    private lazy var nextButton: UIButton = {
        let button = UIButton()
        button.setTitle("Name by Date", for: .normal)
        button.backgroundColor = getLexarColor(type: .color_background0)
        button.titleLabel?.font = getLexarFont(type: .font_body_regular3)
        button.addTarget(self, action: #selector(presetDatePicker), for: .touchUpInside)
        button.layer.cornerRadius = 4
        
        return button
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
        
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        
        addSubview(closeButton)
        addSubview(titleLabel)
        addSubview(nameBorder)
        nameBorder.addSubview(nameTextfield)
        
        addSubview(nameByDateButton)
        addSubview(ruleLabel)
        
        
        
        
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
        
        
        
    }

    @objc func cancelActionSheet() {
        
    }
    
    @objc func presetDatePicker() {
        
    }
    
}
