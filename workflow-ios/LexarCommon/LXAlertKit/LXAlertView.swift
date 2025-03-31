//
//  LXAlertView.swift
//  workflow-ios
//
//  Created by Lexar on 2024/12/12.
//

typealias LXAlertAllowCallBack = () -> Void
typealias LXAlertCancleCallBack = () -> Void

class LXAlertView: UIView {
    
    var allowCallBack: LXAlertAllowCallBack?
    var cancleCallBack: LXAlertCancleCallBack?
    
    private static var isAlertVisible = false
    
    // MARK: - UI Elements
    // container View
    private lazy var containerView: UIView = {
        let containerView = UIView()
        containerView.backgroundColor = getLexarColor(type: .color_card0)
        containerView.layer.cornerRadius = 16
        containerView.layer.masksToBounds = true
        containerView.translatesAutoresizingMaskIntoConstraints = false
        return containerView
    }()
    
    // alert 头部的图标
    private lazy var topImageView: UIImageView = {
        let topImageView = UIImageView()
        topImageView.image = UIImage(named: "")
        topImageView.translatesAutoresizingMaskIntoConstraints = false
        return topImageView
    }()
    
    // alert titleLabel
    private lazy var titleLabel: UILabel = {
        let titleLabel = UILabel()
        titleLabel.font = .systemFont(ofSize: 20, weight: .bold)
        titleLabel.textColor = getLexarColor(type: .color_text0)
        titleLabel.textAlignment = .center
        titleLabel.lineBreakMode = .byWordWrapping
        titleLabel.numberOfLines = 0
        titleLabel.text = ""
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        return titleLabel
    }()
    
    // alert descriptionLabel
    private lazy var descriptionLabel: UILabel = {
        let descriptionLabel = UILabel()
        descriptionLabel.font = .systemFont(ofSize: 15, weight: .regular)
        descriptionLabel.textColor = getLexarColor(type: .color_text0)
        descriptionLabel.textAlignment = .center
        descriptionLabel.text = ""
        descriptionLabel.lineBreakMode = .byWordWrapping
        descriptionLabel.numberOfLines = 0
        
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        return descriptionLabel
    }()
    
    // allow button
    private lazy var allowButton: UIButton = {
        let allowButton = getLexarPriaryButton(title: "", sizeType: .s_large)
        allowButton.addTarget(self, action: #selector(allowAction), for: .touchUpInside)
        allowButton.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
        allowButton.layer.cornerRadius = 10
        allowButton.layer.masksToBounds = true
        allowButton.translatesAutoresizingMaskIntoConstraints = false
        return allowButton
    }()
    
    // cancle button
    private lazy var cancleButton: UIButton = {
        let cancleButton = getLexarPriaryButton(title: "", sizeType: .s_large)
        cancleButton.addTarget(self, action: #selector(cancleAction), for: .touchUpInside)
        cancleButton.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
        cancleButton.layer.cornerRadius = 10
        cancleButton.layer.masksToBounds = true
        cancleButton.translatesAutoresizingMaskIntoConstraints = false
        return cancleButton
    }()
    
    // MARK: - Life Cycle
    override init(frame: CGRect) {
        super.init(frame: frame)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    // MARK: - Show & Hide Alert Methods
    static func showLXAlertView(topImageName: String?,
                                title: String?,
                                description: String?,
                                attributedDescription: NSAttributedString?,
                                allowBtnTitle: String?,
                                cancleBtnTitle: String?,
                                allowCallback: LXAlertAllowCallBack?,
                                cancleCallBack: LXAlertCancleCallBack?,
                                descriptionAlignment: NSTextAlignment? = .center) {
        guard !isAlertVisible, let window = UIWindow.getTopMostWindow() else {
            return
        }
        
        // 用来记录弹窗上最下面的一个子控件
        var previousView: UIView? = nil
        
        let alertView = LXAlertView()
        alertView.isUserInteractionEnabled = true
        alertView.backgroundColor = .black.withAlphaComponent(0.7)
        
        let alertContainerView = alertView.containerView
        alertView.addSubview(alertContainerView)
        
        if (!topImageName.isNilOrEmpty) {
            let alertTopImg = alertView.topImageView
            alertTopImg.image = UIImage(named: topImageName ?? "")
            alertContainerView.addSubview(alertTopImg)
            alertTopImg.snp.makeConstraints { make in
                make.top.equalTo(24)
                make.centerX.equalTo(alertContainerView.snp.centerX)
            }
            previousView = alertTopImg
        }
        
        if (!title.isNilOrEmpty) {
            let titleLab = alertView.titleLabel
            titleLab.text = title
            alertContainerView.addSubview(titleLab)
            titleLab.snp.makeConstraints { make in
                if let previous = previousView {
                    make.top.equalTo(previous.snp.bottom).offset(0) // 跟随前一个子控件
                } else {
                    make.top.equalToSuperview().offset(24) // 第一个子控件的顶部
                }
                make.left.right.equalToSuperview().inset(24)
            }
            previousView = titleLab
        }
        
        if let attributedString = attributedDescription, attributedString.length > 0 {
            let descriptionLabel = alertView.descriptionLabel
            descriptionLabel.attributedText = attributedString
            alertContainerView.addSubview(descriptionLabel)
            descriptionLabel.snp.makeConstraints { make in
                if let previous = previousView {
                    make.top.equalTo(previous.snp.bottom).offset(8)
                } else {
                    make.top.equalToSuperview().offset(24)
                }
                make.left.right.equalToSuperview().inset(24)
            }
            previousView = descriptionLabel
        } else if (!description.isNilOrEmpty) {
            let descriptionLabel = alertView.descriptionLabel
            descriptionLabel.text = description
            descriptionLabel.textAlignment = descriptionAlignment ?? .center // ✅ 根据传参设置对齐方式
            alertContainerView.addSubview(descriptionLabel)
            descriptionLabel.snp.makeConstraints { make in
                if let previous = previousView {
                    make.top.equalTo(previous.snp.bottom).offset(8)
                } else {
                    make.top.equalToSuperview().offset(24)
                }
                make.left.right.equalToSuperview().inset(24)
            }
            previousView = descriptionLabel
        }
        
        
        
        if (!allowBtnTitle.isNilOrEmpty) {
            let allowButton = alertView.allowButton
            allowButton.setTitle(allowBtnTitle, for: .normal)
            alertContainerView.addSubview(allowButton)
            allowButton.snp.makeConstraints { make in
                if let previous = previousView {
                    make.top.equalTo(previous.snp.bottom).offset(24)
                } else {
                    make.top.equalToSuperview().offset(24)
                }
                make.left.right.equalToSuperview().inset(24)
                make.height.equalTo(52)
            }
            previousView = allowButton
        }
        
        if (!cancleBtnTitle.isNilOrEmpty) {
            let cancleButton = alertView.cancleButton
            cancleButton.setTitle(cancleBtnTitle, for: .normal)
            alertContainerView.addSubview(cancleButton)
            cancleButton.snp.makeConstraints { make in
                if let previous = previousView {
                    make.top.equalTo(previous.snp.bottom).offset(24)
                } else {
                    make.top.equalToSuperview().offset(24)
                }
                make.left.right.equalToSuperview().inset(24)
                make.height.equalTo(52)
            }
            previousView = cancleButton
        }
        
        if let lastView = previousView {
            alertView.allowCallBack = allowCallback
            alertView.cancleCallBack = cancleCallBack
            isAlertVisible = true
            
            window.addSubview(alertView)
            alertView.snp.makeConstraints{ make in
                make.edges.equalToSuperview()
            }
            
            alertContainerView.snp.makeConstraints{ make in
                make.width.equalTo(328)
                make.bottom.equalTo(lastView.snp.bottom).offset(24)
                make.center.equalToSuperview()
            }
            
            alertView.alpha = 0
            UIView.animate(withDuration: 0.3) {
                alertView.alpha = 1
            }
            alertContainerView.transform = CGAffineTransform(translationX: 0, y: 300)
            UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.8, options: .curveEaseOut, animations: {
                alertContainerView.transform = .identity
            }, completion: nil)
        }
    }
    
    // 隐藏弹窗
    func dismissAlertView() {
        runOnMainThread { [self] in
            self.isUserInteractionEnabled = false
            self.endEditing(true)
            self.removeFromSuperview()
            LXAlertView.isAlertVisible = false
        }
    }
    
    // 展示自定弹窗
    public func showCustomContentAlertView (_ customContentView: UIView) {
        guard !LXAlertView.isAlertVisible, let window = UIWindow.getTopMostWindow() else {
            return
        }
        runOnMainThread { [self] in
            self.isUserInteractionEnabled = true
            self.backgroundColor = .black.withAlphaComponent(0.7)
            UIWindow.getTopMostWindow()?.addSubview(self)
            self.snp.makeConstraints{ make in
                make.edges.equalToSuperview()
            }
            
            self.addSubview(customContentView)
            customContentView.snp.makeConstraints { make in
                make.center.equalTo(self.snp.center)
            }
            LXAlertView.isAlertVisible = true
        }
    }
    
    // 隐藏自定义弹窗
    public func dismissCustomContentAlertView () {
        self.dismissAlertView()
    }
    
    // MARK: - Actions
    @objc private func allowAction() {
        if let allowCallBack = self.allowCallBack {
            allowCallBack()
        }
        self.dismissAlertView()
    }
    
    @objc private func cancleAction() {
        if let cancleCallBack = self.cancleCallBack {
            cancleCallBack()
        }
        self.dismissAlertView()
    }
}
