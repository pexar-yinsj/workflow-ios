//
//  LXDriveInfoCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/24.
//

import UIKit

class LXDriveInfoCell: UITableViewCell {
    
    var onOpenFilesClosure: (() -> Void)?
    var onClearFilesClosure: (() -> Void)?
    private var driveInfoView = LXDriveInfoView()
    private var containView = UIView()
    private var loadImgView: UIImageView?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createSubViews()
    }
    
    public func setDiskInfo(diskInfo: LexarDiskInfo) {
        driveInfoView.setDiskInfo(info: diskInfo)
        driveInfoView.backgroundColor = getLexarColor(type: .color_card0)
        
        containView.snp.makeConstraints { make in
            make.top.left.right.equalTo(0)
        }
        
        driveInfoView.snp.makeConstraints { make in
            make.top.left.right.equalTo(0)
            make.bottom.equalTo(containView.snp.bottom).offset(-12)
        }
        
        contentView.snp.makeConstraints { make in
            make.left.top.right.equalTo(0)
            make.bottom.equalTo(containView.snp.bottom).offset(0)
        }
        layoutSubviews()
    }
        
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        contentView.backgroundColor = .clear
        
        containView = UIView()
        contentView.addSubview(containView)
        containView.layer.cornerRadius = 6
        containView.layer.masksToBounds = true
        containView.backgroundColor = getLexarColor(type: .color_card0)
        
        driveInfoView = LXDriveInfoView()
        containView.addSubview(driveInfoView)
        
        driveInfoView.onSelectDiskClosure = { [self] in
            if let openFiles = onOpenFilesClosure {
                openFiles()
            }
        }
        
        driveInfoView.onClearClosure = { [self] in
            if let clear = onClearFilesClosure {
                clear()
            }
        }
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        containView.layoutIfNeeded()
        driveInfoView.layoutIfNeeded()
        contentView.layoutIfNeeded()
        contentView.layer.cornerRadius = 6
        contentView.layer.masksToBounds = true
    }
}
