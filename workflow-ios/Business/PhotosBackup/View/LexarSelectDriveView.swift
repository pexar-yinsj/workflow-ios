//
//  LexarSelectDriveView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/23.
//

import UIKit

class LexarSelectDriveView: UIView {
    
    var selectDriveClosure: (() -> Void)?
    var selectDriveNextClosure: (() -> Void)?

    private lazy var imageDrive: UIImageView = {
        let img = UIImageView(image: UIImage(named: "disk_placeholder"))
        img.layer.cornerRadius = 8
        return img
    }()
    
    private lazy var deslabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.text = "Please plug-in and select the external drive you for you photos backup"
        label.textColor = getLexarColor(type: .color_text3)
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var selectDrive: UIButton = {
        let select = UIButton()
        select.setTitle("Tap to select a drive", for: .normal)
        select.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
        select.titleLabel?.font = getLexarFont(type: .font_body_semibold1)
        select.contentHorizontalAlignment = .left
        select.addTarget(self, action: #selector(selectDriveAction), for: .touchUpInside)
        return select
    }()
    
    private lazy var nextButton: UIButton = {
        let btn = getLexarPriaryButton(title: "Next", sizeType: .s_large)
        btn.isEnabled = false
        btn.addTarget(self, action: #selector(nextAction), for: .touchUpInside)
        return btn
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        createSubViews()
    }
    
    private func createSubViews() {
        addSubview(imageDrive)
        addSubview(deslabel)
        
        let bgView = UIView()
        bgView.backgroundColor = .darkGray // 7F7F7F
        bgView.layer.cornerRadius = 8
        addSubview(bgView)
        
        bgView.addSubview(selectDrive)
        
        let img = UIImageView(image: UIImage(named: "chevron_right_white"))
        img.contentMode = .scaleAspectFit
        bgView.addSubview(img)
        
        addSubview(nextButton)
        
        imageDrive.snp.makeConstraints { make in
            make.top.equalTo(32)
            make.centerX.equalTo(self.snp.centerX)
            make.size.equalTo(CGSizeMake(180, 180))
        }
        
        deslabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(imageDrive.snp.bottom).offset(24)
        }
        
        bgView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(deslabel.snp.bottom).offset(24)
            make.height.equalTo(69)
        }
        
        img.snp.makeConstraints { make in
            make.right.equalTo(-24)
            make.size.equalTo(CGSize(width: 20, height: 20))
            make.centerY.equalTo(bgView.snp.centerY)
        }
        
        selectDrive.snp.makeConstraints { make in
            make.left.equalTo(20)
            make.top.right.bottom.equalTo(0)
        }
        
        nextButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-34)
            make.height.equalTo(52)
        }
    }
    
    @objc func selectDriveAction() {
        if let select = selectDriveClosure {
            select()
        }
        
    }
    
    @objc private func nextAction() {
        if let next = selectDriveNextClosure {
            next()
        }
    }
    
    public func configNextButtonStatus(enable: Bool) {
        nextButton.isEnabled = enable
    }
    
    // Method to update the title of the selectDrive button and optionally enable or disable it
    public func updateSelectDriveButton(title: String, enabled: Bool = true) {
        selectDrive.setTitle(title, for: .normal)
        nextButton.isEnabled = enabled
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
