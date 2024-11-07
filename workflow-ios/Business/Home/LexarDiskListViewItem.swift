//
//  LexarDiskListViewItem.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/25.
//

import UIKit
import SnapKit

class LexarDiskListViewItem: UIView {
    
    public var didSelectDisk = false
    
    private lazy var diskIcon:UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var diskNameLabel:UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = kFontBoldSize(16)
        contentLabel.textColor = kColor_333333
        return contentLabel
    }()
    
    private lazy var diskUsageLabel:UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = kFontSize(12)
        contentLabel.textColor = kColor_333333
        return contentLabel
    }()
    
    private lazy var diskFormatLabel:UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = kFontSize(12)
        contentLabel.textColor = kColor_333333
        return contentLabel
    }()
    
    private lazy var diskExitButton:UIButton = {
       let exitButton = UIButton()
        exitButton.setImage(UIImage(named: "tabbar_home_sel"), for: .normal)
        exitButton.addTarget(self, action: #selector(exitDisk), for: .touchUpInside)
        return exitButton
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        creatView()
    }
    
    func creatView() {
        self.backgroundColor = .white
        
        addSubview(diskIcon)
        addSubview(diskNameLabel)
        addSubview(diskUsageLabel)
        addSubview(diskFormatLabel)
        addSubview(diskExitButton)
        
        layoutSubViewsConstraints()
    }
    
    func layoutSubViewsConstraints() {
        diskIcon.snp.makeConstraints { make in
            make.left.top.equalTo(10)
            make.bottom.equalTo(-10)
            make.size.equalTo(CGSize(width: 50, height: 50))
        }
        
        diskNameLabel.snp.makeConstraints { make in
            make.left.equalTo(diskIcon.snp_rightMargin).offset(10)
            make.top.equalTo(10)
            make.bottom.equalTo(-10)
            make.size.equalTo(CGSize(width: 50, height: 50))
        }
    }
    
    @objc func exitDisk() {
        
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
}
