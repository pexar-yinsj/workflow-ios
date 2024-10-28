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
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createSubViews()
    }
    
    private func createSubViews() {
        contentView.backgroundColor = getLexarColor(type: .color_background0)
        containView.backgroundColor = getLexarColor(type: .color_background0)
        
        autoTitle = titleLabel()
        autoDes = desLabel()
        
        let line = UIView()
        line.backgroundColor = getLexarColor(type:.color_boarder0)
        
        let img = UIImageView(image: UIImage(named: "chevron_right"))

        contentView.addSubview(containView)
        containView.addSubview(autoTitle)
        containView.addSubview(autoDes)
        containView.addSubview(img)
        containView.addSubview(line)
        
        containView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
//            make.centerY.equalTo(contentView.snp.centerY)
            make.top.bottom.equalToSuperview()
        }
        autoTitle.snp.makeConstraints { make in
            make.top.equalTo(24)
            make.left.equalTo(0)
//            make.right.equalTo(containView.snp.left).offset(-12)
        }
        autoDes.snp.makeConstraints { make in
            make.left.equalTo(0)
//            make.bottom.equalTo(-12)
            make.top.equalTo(autoTitle.snp.bottom).offset(8)
            make.right.equalTo(-10)
//            make.right.equalTo(containView.snp.left).offset(-12)
        }
        line.snp.makeConstraints { make in
            make.left.equalTo(0)
            make.right.equalTo(0)
            make.bottom.equalTo(-24)
            make.height.equalTo(1)
        }
        
        img.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(20, 20))
            make.top.equalTo(24)
//            make.centerY.equalTo(containView.snp.centerY)
            make.right.equalTo(0)
        }
    }
    
    public func configContainView(title: String, des: String) {
        autoTitle.text = title
        autoDes.text = des
    }
    
    private func titleLabel() -> UILabel {
        let label = UILabel()
        label.textColor = getLexarColor(type:.color_text0)
        label.font = getLexarFont(type:.font_heading5)
        return label
    }
    
    private func desLabel() -> UILabel {
        let label = UILabel()
        label.textColor = getLexarColor(type:.color_text3)
        label.numberOfLines = 0
        label.font = getLexarFont(type:.font_body_regular3)
        return label
    }
        
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
