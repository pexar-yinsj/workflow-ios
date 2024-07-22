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
    
    private lazy var progressView:UIProgressView = {
        let progressView = UIProgressView(progressViewStyle: .default)
        progressView.progressTintColor = .red
        progressView.trackTintColor = .lightGray
        return progressView
    }()
    
    private lazy var diskFormatLabel:UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = kFontSize(12)
        contentLabel.textColor = kColor_333333
        contentLabel.textAlignment = .right
        return contentLabel
    }()
    
    private lazy var diskExitButton:UIButton = {
       let exitButton = UIButton()
        exitButton.addTarget(self, action: #selector(disconnectDisk), for: .touchUpInside)
        let image = UIImage(named: "file_close")
        exitButton.setImage(image, for: .normal)
        return exitButton
    }()
    
    private lazy var diskInfoBackView:UIView = {
        let view = UIView()
        view.backgroundColor = getLexarColor(type: .color_boarder0)
        return view
    }()
    /**-----------------------------------------------**/
    private lazy var diskSelectBackView:UIView = {
        let view = UIView()
        view.backgroundColor = getLexarColor(type: .color_boarder0)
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
    
    
    // 86
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
    }
    
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        addSubview(diskInfoBackView)
        addSubview(diskSelectBackView)
        
        diskInfoBackView.addSubview(diskIcon)
        diskInfoBackView.addSubview(diskNameLabel)
        diskInfoBackView.addSubview(diskUsageLabel)
        diskInfoBackView.addSubview(diskFormatLabel)
        diskInfoBackView.addSubview(diskExitButton)
        diskInfoBackView.addSubview(progressView)
        
        diskSelectBackView.addSubview(selectDiskImg)
        diskSelectBackView.addSubview(noticeMsgLabel)
        diskSelectBackView.addSubview(diskSelectButton)
        
        setupConstraints()
        
        bringSubviewToFront(diskSelectBackView)
    }
    
    @objc private func selectDiskAction() {
        print(message: "LexarDiskInfoView - selectDiskAction")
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
            make.size.width.equalTo(62)
        }
        
        diskExitButton.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.centerY.equalTo(diskIcon)
            make.size.equalTo(CGSize(width: 50, height: 50))
        }
        
        progressView.snp.makeConstraints { make in
            make.left.equalTo(diskIcon.snp.right).offset(12)
            make.right.equalTo(diskExitButton.snp.left).offset(-12)
            make.height.equalTo(5)
            make.centerY.equalTo(diskIcon.snp.centerY)
        }
        
        diskFormatLabel.snp.makeConstraints { make in
            make.right.equalTo(progressView.snp.right)
            make.bottom.equalTo(progressView.snp.top).offset(-5)
        }

        diskNameLabel.snp.makeConstraints { make in
            make.left.equalTo(diskIcon.snp.right).offset(12)
            make.bottom.equalTo(progressView.snp.top).offset(-5)
            make.right.equalTo(diskFormatLabel.snp.left).offset(-5)
        }

        diskUsageLabel.snp.makeConstraints { make in
            make.left.equalTo(diskIcon.snp.right).offset(12)
            make.top.equalTo(progressView.snp.bottom).offset(5)
        }
        
        diskSelectBackView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        selectDiskImg.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(31, 31))
            make.centerX.equalTo(diskSelectBackView.snp.centerX)
            make.bottom.equalTo(diskSelectBackView.snp.centerY)
        }
        noticeMsgLabel.snp.makeConstraints { make in
            make.top.equalTo(selectDiskImg.snp.bottom).offset(5)
            make.left.equalTo(12)
            make.right.equalTo(-12)
        }
        diskSelectButton.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
    }
    
    @objc public func disconnectDisk() {
        setDiskInfo(info: LexarDiskInfo())
        if let clear = onClearClosure {
            clear()
        }
    }
    
    public func setDiskInfo(info : LexarDiskInfo) {
        let name = info.name
        if name.count > 0 {
            diskIcon.image = UIImage(named: "file_icon")
            diskNameLabel.text = name
            diskUsageLabel.text = "\(info.availableCapacity) / \(info.totalCapacity)"
            diskFormatLabel.text = info.format
            progressView.setProgress(info.diskUsePercent, animated: true)
            bringSubviewToFront(diskInfoBackView)
        } else {
            selectDiskImg.image = UIImage(named: "file_icon")
            noticeMsgLabel.text = info.isSourceUrl == true ? "Tap to select the storage you wish to back up" : "Tap to select the backup destination"
            bringSubviewToFront(diskSelectBackView)
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
}
