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
            if rightBarType == .r_exit_setting {
                addSubview(settingButton)
                settingButton.snp.makeConstraints { make in
                    make.right.equalTo(dismissButton.snp.left).offset(-6)
                    make.size.equalTo(CGSizeMake(28, 28))
                    make.top.bottom.equalTo(0)
                }
            }
        }
    }
    
    
    var dismissClosure: (() -> Void)?
    var settingClosure: (() -> Void)?
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 1
        label.textAlignment = .left
        label.font = kFontBoldSize(16)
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
    
    var title: String? {
        didSet {
            titleLabel.text = title
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
        
    }
    
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_background1)
        
        addSubview(titleLabel)
        addSubview(dismissButton)
        
        
        dismissButton.snp.makeConstraints { make in
            make.right.equalTo(-15)
            make.size.equalTo(CGSizeMake(28, 28))
            make.top.bottom.equalTo(0)
        }
        
        
        
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.top.bottom.equalTo(0)
            make.right.equalTo(dismissButton.snp.left)
        }
    }
    
    
    
    @objc func dissmiss() {
        dismissClosure?()
        if let dismiss = dismissClosure {
            dismiss()
        }
    }
    
    @objc func settings() {
        settingClosure?()
        if let dismiss = settingClosure {
            dismiss()
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
}
