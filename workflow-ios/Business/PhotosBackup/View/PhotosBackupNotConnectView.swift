//
//  PhotosBackupNotConnectView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/30.
//

import UIKit

class PhotosBackupNotConnectView: UIView {
    
    var diskConnectedClosure: (() -> Void)?
    
    public var diskInfo: LexarDiskInfo! {
        didSet {
            titleLabel.text = diskInfo.name + "Not Detected"
        }
    }
    
    private lazy var img: UIImageView = {
        let img = UIImageView(image: UIImage(named: "backup_fail"))
        return img
    }()
    
    private lazy var titleLabel: UILabel = {
        let title = UILabel()
        title.textColor = getLexarColor(type: .color_text0)
        title.font = getLexarFont(type: .font_heading5)
        title.textAlignment = .center
        return title
    }()
    
    private lazy var reasonLabel: UILabel = {
        let label = UILabel()
        label.textColor = getLexarColor(type: .color_guide_title)
        label.font = getLexarFont(type: .font_body_regular2)
        label.numberOfLines = 0
        label.text = """
        1.Connect your external drive, and tap “Refresh”.
        2.Tap Change Drive if you want to select a different drive for backing up your photos.
        """
        return label
    }()
    
    private lazy var refreshButton: UIButton = {
        let btn = getLexarPriaryButton(title: "Refesh", sizeType: .s_large)
        btn.isEnabled = true
        btn.addTarget(self, action: #selector(refreshAction), for: .touchUpInside)
        return btn
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }
    
    private func createSubViews() {
        addSubview(img)
        addSubview(titleLabel)
        addSubview(reasonLabel)
        addSubview(refreshButton)
        
        img.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(100, 100))
            make.centerX.equalTo(self.snp.centerX)
            make.top.equalTo(127)
        }
        
        titleLabel.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(img.snp.bottom).offset(16)
            make.height.equalTo(25)
        }
        
        reasonLabel.snp.makeConstraints { make in
            make.left.equalTo(36)
            make.right.equalTo(-36)
            make.top.equalTo(titleLabel.snp.bottom).offset(16)
        }
        
        refreshButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-34)
            make.height.equalTo(52)
        }
    }
    
    @objc func refreshAction() {
        if let connect = diskConnectedClosure {
            connect()
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
