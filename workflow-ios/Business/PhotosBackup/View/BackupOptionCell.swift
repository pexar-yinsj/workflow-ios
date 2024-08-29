//
//  BackupOptionCell.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/29.
//

import UIKit

class BackupOptionCell: UITableViewCell {
    
    private lazy var selectionButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "backup_rules_unselect"), for: .normal)
        button.setImage(UIImage(named: "backup_rules_select"), for: .selected)
        button.isUserInteractionEnabled = false
        return button
    }()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = UIFont.systemFont(ofSize: 16)
        return label
    }()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        contentView.backgroundColor = getLexarColor(type: .color_background0)
        contentView.addSubview(selectionButton)
        contentView.addSubview(titleLabel)
        
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(selectionButton.snp.right).offset(16)
            make.right.equalToSuperview().offset(-24)
            make.top.equalToSuperview().offset(21)
            make.bottom.equalToSuperview().offset(-9)
        }
        selectionButton.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(24)
            make.centerY.equalTo(titleLabel.snp.centerY)
            make.width.height.equalTo(20)
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func configure(with title: String, isSelected: Bool) {
        titleLabel.text = title
        selectionButton.isSelected = isSelected
    }
}
