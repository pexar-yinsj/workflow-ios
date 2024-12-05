//
//  LexarDiskInfoView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/26.
//

import UIKit

class LexarDiskInfoView: UIView {
    
    var onSelectDiskClosure: (() -> Void)?
    var onClearClosure: (() -> Void)?
    
    private lazy var diskIcon:UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .center
        return imageView
    }()
    
    private lazy var diskNameLabel:UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = getLexarFont(type: .font_body_semibold2)
        contentLabel.textColor = getLexarColor(type: .color_text0)
        contentLabel.numberOfLines = 2
        return contentLabel
    }()
    
    private lazy var diskCapacityLabel:UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = getLexarFont(type: .font_body_regular3)
        contentLabel.textColor = getLexarColor(type: .color_text2)
        return contentLabel
    }()
    
    private lazy var diskExitButton:UIButton = {
       let exitButton = UIButton()
        exitButton.addTarget(self, action: #selector(disconnectDisk), for: .touchUpInside)
        let image = UIImage(named: "delete")
        exitButton.setImage(image, for: .normal)
        return exitButton
    }()
    
    private lazy var diskInfoBackView:UIView = {
        let view = UIView()
        view.backgroundColor = getLexarColor(type: .color_card0)
        return view
    }()
    /**-----------------------------------------------**/
    private lazy var diskSelectBackView:UIView = {
        let view = UIView()
        view.backgroundColor = getLexarColor(type: .color_card0)
        return view
    }()
    
    private lazy var selectDiskImg:UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var noticeMsgLabel:UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = getLexarFont(type: .font_body_semibold4)
        contentLabel.numberOfLines = 0
        contentLabel.textAlignment = .center
        contentLabel.textColor = getLexarColor(type: .color_text3)
        return contentLabel
    }()
    
    private lazy var diskSelectButton:UIButton = {
       let button = UIButton()
        button.addTarget(self, action: #selector(selectDiskAction), for: .touchUpInside)
        return button
    }()
    
    
    // 90
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
    }
    
    private func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        diskInfoBackView.backgroundColor = getLexarColor(type: .color_card0)
        diskSelectBackView.backgroundColor = getLexarColor(type: .color_card0)
        addSubview(diskInfoBackView)
        addSubview(diskSelectBackView)
        
        diskInfoBackView.addSubview(diskIcon)
        diskInfoBackView.addSubview(diskNameLabel)
        diskInfoBackView.addSubview(diskCapacityLabel)
        diskInfoBackView.addSubview(diskExitButton)
        
        diskSelectBackView.addSubview(selectDiskImg)
        diskSelectBackView.addSubview(noticeMsgLabel)
        diskSelectBackView.addSubview(diskSelectButton)
        
        setupConstraints()
        
        bringSubviewToFront(diskSelectBackView)
    }
    
    @objc private func selectDiskAction() {
        if let select = onSelectDiskClosure {
            select()
        }
    }
    
    private func setupConstraints() {
        diskInfoBackView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        diskIcon.snp.makeConstraints { make in
            make.left.top.equalTo(12)
            make.bottom.equalTo(-12)
            make.size.equalTo(CGSize(width: 66, height: 66))
        }
        
        diskExitButton.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.centerY.equalTo(diskIcon)
            make.size.equalTo(CGSize(width: 24, height: 24))
        }

        diskNameLabel.snp.makeConstraints { make in
            make.left.equalTo(diskIcon.snp.right).offset(16)
            make.right.equalTo(diskExitButton.snp.left).offset(-8)
            make.top.equalTo(12)
            make.height.equalTo(33)
        }

        diskCapacityLabel.snp.makeConstraints { make in
            make.left.equalTo(diskIcon.snp.right).offset(16)
            make.right.equalTo(diskExitButton.snp.left).offset(-8)
            make.bottom.equalTo(-12)
            make.height.equalTo(33)
        }
        
        diskSelectBackView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        selectDiskImg.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(44, 44))
            make.centerX.equalTo(diskSelectBackView.snp.centerX)
            make.top.equalTo(12)
        }
        noticeMsgLabel.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.right.equalTo(-12)
            make.bottom.equalTo(-13)
            make.height.equalTo(15)
        }
        diskSelectButton.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
    }
    
    @objc public func disconnectDisk() {
        let diskInfo = LexarDiskInfo(diskId: NSObject(), diskName: "", name: "", path: URL(string: "-")!, format: "", total: 0, available: 0, isSourceUrl: true)
        setDiskInfo(info: diskInfo)
        if let clear = onClearClosure {
            clear()
        }
    }
    
    public func setDiskInfo(info : LexarDiskInfo) {
        let name = info.name
        var capacity = ""
        if name.count > 0 {
            diskIcon.image = UIImage(named: "disk_placeholder")
            diskNameLabel.text = name
            if info.isSourceUrl == true {
                if info.total == -1 {
                    capacity = NSLocalizedString("calculating", comment: "calculating...")
                } else {
                    capacity = String(format: NSLocalizedString("app_filemanager_in_total_tip", comment: ""), formatFileSize(bytes: String(info.total)))
                }
            } else {
                capacity = String(format: NSLocalizedString("app_filemanager_free_tip", comment: ""), info.availableCapacity())
            }
            diskCapacityLabel.text =  capacity
            bringSubviewToFront(diskInfoBackView)
        } else {
            selectDiskImg.image = UIImage(named: "add_disk")
            noticeMsgLabel.text = info.isSourceUrl == true ?
            NSLocalizedString("file_manager_choose_source_data_tip", comment: "") :
            NSLocalizedString("file_manager_choose_destination_data_tip", comment: "")
            bringSubviewToFront(diskSelectBackView)
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
}
