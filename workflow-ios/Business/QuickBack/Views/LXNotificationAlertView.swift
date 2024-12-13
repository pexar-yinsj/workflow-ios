//
//  LXNotificationAlertView.swift
//  workflow-ios
//
//  Created by Nilson on 2024/12/12.
//

class LXNotificationAlertView: UIView {
    var acceptClosure: (() -> Void)?
    var cancleClosure: (() -> Void)?
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        initAlertView()
    }
    
    
    private func initAlertView () {
        self.backgroundColor = getLexarColor(type: .color_card0)
        self.layer.cornerRadius = 16
        self.layer.masksToBounds = true
        self.snp.makeConstraints { make in
            make.width.equalTo(328)
            make.height.equalTo(380)
        }
        
        let topImg = UIImageView(image: UIImage(named: "lx_message"))
        self.addSubview(topImg)
        topImg.snp.makeConstraints { make in
            make.top.equalTo(self.snp.top).offset(24)
            make.centerX.equalTo(self.snp.centerX)
        }
        
        let contentView = UIView()
        contentView.backgroundColor = getLexarColor(type: .color_card0)
        self.addSubview(contentView)
        
        let contentLab = UILabel()
        contentLab.text = NSLocalizedString("app_filemanager_notification_permission_desc", comment: "")
        contentLab.font = getLexarFont(type: .font_body_regular2)
        contentLab.textColor = getLexarColor(type: .color_text1)
        contentLab.textAlignment = .center
        contentLab.numberOfLines = 0
        contentLab.lineBreakMode = .byWordWrapping
        contentView.addSubview(contentLab)
        contentLab.snp.makeConstraints { make in
            make.left.right.top.equalTo(0)
        }
                
        contentView.snp.makeConstraints { make in
            make.top.equalTo(topImg.snp.bottom).offset(12)
            make.left.equalTo(self.snp.left).offset(24)
            make.right.equalTo(self.snp.right).offset(-24)
            make.bottom.equalTo(contentLab.snp.bottom).offset(0)
            make.centerX.equalTo(self.snp.centerX)
        }

        let btnContainerView = UIView()
        btnContainerView.backgroundColor = getLexarColor(type: .color_card0)
        self.addSubview(btnContainerView)
        
        let allowButton = getLexarPriaryButton(title: NSLocalizedString("btn_agree", comment: ""), sizeType: .s_large)
        allowButton.addTarget(self, action: #selector(acceptAction), for: .touchUpInside)
        allowButton.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
        allowButton.layer.cornerRadius = 10
        allowButton.layer.masksToBounds = true
        btnContainerView.addSubview(allowButton)
        allowButton.snp.makeConstraints { make in
            make.left.right.top.equalTo(0)
            make.height.equalTo(52)
        }
        
        let refuseButton = UIButton(frame: CGRectZero)
        refuseButton.setTitle(NSLocalizedString("not_now", comment: ""), for: .normal)
        refuseButton.titleLabel?.font = getLexarFont(type: .font_body_semibold1)
        refuseButton.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        refuseButton.addTarget(self, action: #selector(cancleAction), for: .touchUpInside)
        btnContainerView.addSubview(refuseButton)
        refuseButton.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(allowButton.snp.bottom).offset(12)
            make.height.equalTo(52)
        }
        
        btnContainerView.snp.makeConstraints { make in
            make.left.equalTo(self.snp.left).offset(24)
            make.right.equalTo(self.snp.right).offset(-24)
            make.bottom.equalTo(self.snp.bottom).offset(-16)
            make.height.equalTo(116)
            make.centerX.equalTo(self.snp.centerX)
        }
    }

    @objc func acceptAction() {
        acceptClosure?()
        if let accept = acceptClosure {
            accept()
            self.removeFromSuperview()
        }
    }
    
    @objc func cancleAction() {
        cancleClosure?()
        if let cancle = cancleClosure {
            cancle()
            self.removeFromSuperview()
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        initAlertView()
    }
}
