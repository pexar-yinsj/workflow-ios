//
//  LXBackupSetupAlbumsCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/25.
//

import Foundation


class LXBackupSetupAlbumsCell: UITableViewCell {
    
    private let containView = UIView()
    private var autoTitle = UILabel()
    private var autoDes = UILabel()
    private var line = UIView()
    private var img = UIImageView(image: UIImage(named: "chevron_right"))
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createSubViews()
    }
    
    private func titleLabel() -> UILabel {
        let label = UILabel()
        label.textColor = getLexarColor(type:.color_text0)
        label.numberOfLines = 0
        label.font = UIFont.boldSystemFont(ofSize: 17.0)
        return label
    }
    
    private func desLabel() -> UILabel {
        let label = UILabel()
        label.textColor = getLexarColor(type:.color_text3)
        label.numberOfLines = 0
        label.font = UIFont.systemFont(ofSize: 13.0)
        return label
    }
    
    private func createSubViews() {
        contentView.backgroundColor = getLexarColor(type: .color_background0)
        containView.backgroundColor = getLexarColor(type: .color_background0)
        
        autoTitle = titleLabel()
        autoDes = desLabel()
        line.backgroundColor = getLexarColor(type:.color_boarder0)
        
        contentView.addSubview(containView)
        containView.addSubview(autoTitle)
        containView.addSubview(autoDes)
        containView.addSubview(img)
        containView.addSubview(line)
    }
    
    private func updateUIConstraints() {
        containView.snp.makeConstraints { make in
            make.left.top.equalTo(24)
            make.right.equalTo(-24)
        }
        autoTitle.snp.makeConstraints { make in
            make.top.left.equalTo(0)
            make.right.equalTo(-63)
        }
        autoDes.snp.makeConstraints { make in
            make.left.equalTo(0)
            make.top.equalTo(autoTitle.snp.bottom).offset(8)
            make.right.equalTo(-63)
        }
        line.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(autoDes.snp.bottom).offset(12)
            make.height.equalTo(1)
            make.bottom.equalTo(containView.snp.bottom).offset(0)
        }
        img.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(20, 20))
            make.top.right.equalTo(0)
        }
        
        contentView.snp.makeConstraints { make in
            make.left.top.right.equalTo(0)
            make.bottom.equalTo(containView.snp.bottom).offset(0)
        }
    }
    
    public func configContainView(title: String, des: String) {
        autoTitle.text = title
        autoDes.text = des
        
        updateUIConstraints()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
