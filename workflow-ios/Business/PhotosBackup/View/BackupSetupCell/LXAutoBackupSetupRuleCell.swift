//
//  LXAutoBackupSetupRuleCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/25.
//

import Foundation

class LXAutoBackupSetupRuleCell: UITableViewCell {
    private let containView = UIView()
    private var autoTitle = UILabel()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createSubViews()
    }
    
    private func createSubViews() {
        contentView.backgroundColor = getLexarColor(type: .color_background0)
        containView.backgroundColor = getLexarColor(type: .color_background0)
        
        autoTitle = titleLabel()
        
        let img = UIImageView(image: UIImage(named: "chevron_right"))
  
        contentView.addSubview(containView)
        containView.addSubview(autoTitle)
        containView.addSubview(img)
        
        containView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.bottom.equalToSuperview()
        }
        autoTitle.snp.makeConstraints { make in
            make.left.equalTo(0)
            make.height.equalTo(20)
            make.centerY.equalTo(containView.snp.centerY)
        }
        
        img.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(20, 20))
            make.centerY.equalTo(containView.snp.centerY)
            make.right.equalTo(0)
        }

    }
    
    public func configContainView(title: String) {
        autoTitle.text = title
    }
    
    private func titleLabel() -> UILabel {
        let label = UILabel()
        label.textColor = getLexarColor(type:.color_text0)
        label.font = UIFont.systemFont(ofSize: 15)
        return label
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
