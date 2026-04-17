//
//  LXBackupRuleOptionCell.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/29.
//

import UIKit

class LXBackupRuleOptionCell: UITableViewCell {
    
    private lazy var selectionButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "backup_rules_icon_unselected"), for: .normal)
        button.setImage(UIImage(named: "backup_rules_icon_selected"), for: .selected)
        button.isUserInteractionEnabled = false
        button.enlargeEdgeInsets = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        return button
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = UIFont.systemFont(ofSize: 15)
        return label
    }()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        contentView.backgroundColor = getLexarColor(type: .color_background0)
        contentView.addSubview(selectionButton)
        contentView.addSubview(titleLabel)
        
        titleLabel.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(24)
            make.top.equalToSuperview().offset(0)
            make.height.equalTo(20)
        }
        
        selectionButton.snp.makeConstraints { make in
            make.right.equalToSuperview().offset(-24)
            make.centerY.equalTo(titleLabel.snp.centerY)
            make.width.height.equalTo(20)
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func configure(with title: String, isSelected: Bool, disable: Bool = false) {
        titleLabel.text = title
        selectionButton.isSelected = isSelected
        
        if disable {
            titleLabel.textColor = getLexarColor(type: .color_disabled0)
            selectionButton.isHidden = true
        } else {
            titleLabel.textColor = getLexarColor(type: .color_text0)
            selectionButton.isHidden = false
        }
        
    }
}
