//
//  LexarMiniTitleView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/26.
//

import UIKit

class LexarMiniTitleView: UIView {
    
    var dismissClosure: (() -> Void)?
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 1
        label.textAlignment = .left
        label.font = kFontBoldSize(16)
        return label
    }()
    
    private lazy var dismissButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "mini_title_dismiss"), for: .normal)
        button.addTarget(self, action: #selector(dissmiss), for: .touchUpInside)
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
        addSubview(titleLabel)
        addSubview(dismissButton)
        
        dismissButton.snp.makeConstraints { make in
            make.right.equalTo(-15)
            make.size.equalTo(CGSizeMake(64, 64))
            make.top.bottom.equalTo(0)
        }
        
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(20)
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
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
}
