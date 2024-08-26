//
//  LexarMiniTitleView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/26.
//

import UIKit

class LexarMiniTitleView: UIView {
    
    var rightBarType: rightBarItemsType? {
        didSet {
            settingButton.isHidden = false
            dismissButton.isHidden = false
            if rightBarType == .r_exit_setting {
                addSubview(settingButton)
                settingButton.snp.makeConstraints { make in
                    make.right.equalTo(dismissButton.snp.left).offset(-6)
                    make.width.equalTo(28)
                    make.top.bottom.equalTo(0)
                }
            }
            if rightBarType == .r_none {
                settingButton.isHidden = true
                dismissButton.isHidden = true
            }
        }
    }
    
    var leftBarType: leftBarItemsType? {
        didSet {
            if leftBarType == .l_back_title {
                addSubview(backButton)
                backButton.snp.makeConstraints { make in
                    make.left.equalTo(24)
                    make.width.equalTo(28)
                    make.top.bottom.equalTo(0)
                }
            }
        }
    }
    
    
    var dismissClosure: (() -> Void)?
    var settingClosure: (() -> Void)?
    var backClosure: (() -> Void)?
    
    lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 1
        label.textAlignment = .left
        label.font = getLexarFont(type: .font_heading4)
        return label
    }()
    
    private lazy var dismissButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "Close_dot"), for: .normal)
        button.addTarget(self, action: #selector(dissmiss), for: .touchUpInside)
        return button
    }()
    
    private lazy var settingButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "setting"), for: .normal)
        button.addTarget(self, action: #selector(settings), for: .touchUpInside)
        return button
    }()
    
    private lazy var backButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "chevron_left"), for: .normal)
        button.addTarget(self, action: #selector(back), for: .touchUpInside)
        return button
    }()
    
    var title: String? {
        didSet {
            addSubview(titleLabel)
            titleLabel.snp.makeConstraints { make in
                if leftBarType == .l_back_title {
                    make.left.equalTo(backButton.snp.right).offset(8)
                } else {
                    make.left.equalTo(24)
                }
                make.top.bottom.equalTo(0)
                make.right.equalTo(dismissButton.snp.left)
            }
            titleLabel.text = title
        }
    }
    
    var font : UIFont? {
        didSet {
            titleLabel.font = font
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
        
    }
    
    private func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        
        addSubview(dismissButton)
        
        
        dismissButton.snp.makeConstraints { make in
            make.right.equalTo(-15)
            make.width.equalTo(28)
            make.top.bottom.equalTo(0)
        }
        
    }
    
    
    
    @objc func dissmiss() {
//        dismissClosure?()
        if let dismiss = dismissClosure {
            dismiss()
        }
    }
    
    @objc func back() {
//        backClosure?()
        if let back = backClosure {
            back()
        }
    }
    
    @objc func settings() {
//        settingClosure?()
        if let dismiss = settingClosure {
            dismiss()
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
}
