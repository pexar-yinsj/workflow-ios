//
//  LXAlertView.swift
//  workflow-ios
//
//  Created by Lexar on 2024/12/12.
//

import UIKit
import SnapKit

typealias LXAlertAllowCallBack = () -> Void
typealias LXAlertCancleCallBack = () -> Void

// button 的类型
enum LXAlertButtonType {
    case normal        // 普通黑底白字
    case light         // 白底黑字无黑边框
    case light_border  // 白底黑字带黑边框
}

class LXAlertView: UIView {
    
    private var allowCallBack: LXAlertAllowCallBack?
    private var cancleCallBack: LXAlertCancleCallBack?
    
    private static var shared: LXAlertView = LXAlertView()
    
    private var countDownTimer: DispatchSourceTimer?
    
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
        descriptionLabel.textColor = getLexarColor(type: .color_text2)
        descriptionLabel.textAlignment = .center
        descriptionLabel.text = ""
        descriptionLabel.lineBreakMode = .byWordWrapping
        descriptionLabel.numberOfLines = 0
        
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        return descriptionLabel
    }()
    
    // warning Label
    private lazy var warningLabel: UILabel = {
        let warningLabel = UILabel()
        warningLabel.font = .systemFont(ofSize: 13, weight: .regular)
        warningLabel.textColor = getLexarColor(type: .color_primary_default)
        warningLabel.textAlignment = .center
        warningLabel.text = ""
        warningLabel.lineBreakMode = .byWordWrapping
        warningLabel.numberOfLines = 0
        
        warningLabel.translatesAutoresizingMaskIntoConstraints = false
        return warningLabel
    }()
    
    // 倒计时的 Label
    private lazy var countDownLabel: UILabel = {
        let countDownLabel = UILabel()
        countDownLabel.font = .systemFont(ofSize: 34, weight: .regular)
        countDownLabel.textColor = getLexarColor(type: .color_text0 )
        countDownLabel.textAlignment = .center
        countDownLabel.text = "00:00:00"
        countDownLabel.lineBreakMode = .byWordWrapping
        countDownLabel.numberOfLines = 0
        
        countDownLabel.translatesAutoresizingMaskIntoConstraints = false
        return countDownLabel
    }()
    
    // allow button
    private lazy var allowButton: UIButton = {
        let button = UIButton(type: .custom)
        button.titleLabel?.font = getLexarFont(type: .font_body_semibold1)
        button.addTarget(self, action: #selector(allowAction), for: .touchUpInside)
        button.layer.cornerRadius = 10
        button.layer.masksToBounds = true
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    // cancle button
    private lazy var cancleButton: UIButton = {
        let button = UIButton(type: .custom)
        button.titleLabel?.font = getLexarFont(type: .font_body_semibold1)
        button.addTarget(self, action: #selector(cancleAction), for: .touchUpInside)
        button.layer.cornerRadius = 10
        button.layer.masksToBounds = true
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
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
                                warningStr: NSAttributedString? = nil,
                                countDownSeconds: Int64? = 0,
                                allowBtnTitle: String?,
                                cancleBtnTitle: String?,
                                allowBtnType: LXAlertButtonType = .normal,
                                cancleBtnType: LXAlertButtonType = .normal,
                                allowCallback: LXAlertAllowCallBack?,
                                cancleCallBack: LXAlertCancleCallBack?,
                                descriptionAlignment: NSTextAlignment? = .center) {
        runOnMainThread {
            guard let window = UIWindow.getTopMostWindow() else { return }
            
            // 先移除已有弹窗
            shared.dismissAlertView()
            shared.invalidateCountDownTimer()
            
            let alertView = LXAlertView.shared
            alertView.resetState()
            
            alertView.allowCallBack = allowCallback
            alertView.cancleCallBack = cancleCallBack
            
            alertView.isUserInteractionEnabled = true
            alertView.backgroundColor = .black.withAlphaComponent(0.7)
            window.addSubview(alertView)
            alertView.snp.makeConstraints { make in
                make.edges.equalToSuperview()
            }
            
            // 用来记录弹窗上最下面的一个子控件
            var previousView: UIView? = nil
            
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
                descriptionLabel.textAlignment = descriptionAlignment ?? .center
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
            
            if let warningStr = warningStr, warningStr.length > 0 {
                let warningLabel = alertView.warningLabel
                warningLabel.attributedText = warningStr
                alertContainerView.addSubview(warningLabel)
                warningLabel.snp.makeConstraints { make in
                    if let previous = previousView {
                        make.top.equalTo(previous.snp.bottom).offset(8)
                    } else {
                        make.top.equalToSuperview().offset(24)
                    }
                    make.left.right.equalToSuperview().inset(24)
                }
                previousView = warningLabel
            }
            
            if let countDownSeconds = countDownSeconds, countDownSeconds > 0 {
                let countDownLabel = alertView.countDownLabel
                alertContainerView.addSubview(countDownLabel)
                countDownLabel.snp.makeConstraints { make in
                    if let previous = previousView {
                        make.top.equalTo(previous.snp.bottom).offset(8)
                    } else {
                        make.top.equalToSuperview().offset(24)
                    }
                    make.left.right.equalToSuperview().inset(24)
                }
                previousView = countDownLabel
                alertView.startCountDownTimer(remainingSeconds: countDownSeconds)
            }
            
            if (!allowBtnTitle.isNilOrEmpty) {
                let allowButton = alertView.allowButton
                allowButton.setTitle(allowBtnTitle, for: .normal)
                alertView.refreshButton(button: allowButton, style: allowBtnType)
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
                alertView.refreshButton(button: cancleButton, style: cancleBtnType)
                cancleButton.setTitle(cancleBtnTitle, for: .normal)
                alertContainerView.addSubview(cancleButton)
                cancleButton.snp.makeConstraints { make in
                    if let previous = previousView {
                        make.top.equalTo(previous.snp.bottom).offset(16)
                    } else {
                        make.top.equalToSuperview().offset(24)
                    }
                    make.left.right.equalToSuperview().inset(24)
                    make.height.equalTo(52)
                }
                previousView = cancleButton
            }
            
            if let lastView = previousView {
                alertContainerView.snp.makeConstraints{ make in
                    make.left.equalTo(32)
                    make.right.equalTo(-32)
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
    }
    
    // 重置状态，清除旧内容
    private func resetState() {
        subviews.forEach { $0.removeFromSuperview() }
        containerView.subviews.forEach { $0.removeFromSuperview() }
        allowCallBack = nil
        cancleCallBack = nil
    }
    // 隐藏弹窗
    func dismissAlertView() {
        runOnMainThread { [weak self] in
            self?.invalidateCountDownTimer()
            self?.endEditing(true)
            self?.removeFromSuperview()
            
            guard let topVC = self?.getTopMostViewController() else {
                return
            }
            // 当前顶部是 UIAlertController
            if topVC is UIAlertController {
                topVC.dismiss(animated: false)
            }
        }
    }
    
    // 获取最顶部的视图控制器
    private func getTopMostViewController() -> UIViewController? {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            if let window = windowScene.windows.first(where: { $0.isKeyWindow }) {
                var topController = window.rootViewController
                while let presentedViewController = topController?.presentedViewController {
                    topController = presentedViewController
                }
                return topController
            }
        }
        return nil
    }
    
    // 展示自定弹窗
    public static func showCustomContentAlertView(_ customContentView: UIView) {
        guard let window = UIWindow.getTopMostWindow() else { return }

        // 统一管理：隐藏已有弹窗
        let alertView = LXAlertView.shared
        alertView.dismissAlertView()
        alertView.resetState()

        runOnMainThread {
            alertView.isUserInteractionEnabled = true
            alertView.backgroundColor = .black.withAlphaComponent(0.7)

            window.addSubview(alertView)
            alertView.snp.makeConstraints { make in
                make.edges.equalToSuperview()
            }

            alertView.addSubview(customContentView)
            customContentView.snp.makeConstraints { make in
                make.center.equalTo(alertView.snp.center)
            }
        }
    }
    
    // 隐藏自定义弹窗
    public static func dismissCustomContentAlertView () {
        LXAlertView.shared.dismissAlertView()
    }
    
    // MARK: - Private Metods
    private func refreshButton (button: UIButton, style: LXAlertButtonType) {
        switch style {
        case LXAlertButtonType.normal :
            button.backgroundColor = getLexarColor(type: .color_text0)
            button.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
        case LXAlertButtonType.light :
            button.backgroundColor = getLexarColor(type: .color_card0)
            button.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        case LXAlertButtonType.light_border:
            button.backgroundColor = getLexarColor(type: .color_card0)
            button.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
            button.layer.borderWidth = 1
            button.layer.borderColor = getLexarColor(type: .color_text0).cgColor
        }
    }
    
    // 开始倒计时
    private func startCountDownTimer(remainingSeconds: Int64) {
        self.invalidateCountDownTimer()
        var timeLeft = remainingSeconds
        countDownTimer?.cancel()
        countDownTimer = DispatchSource.makeTimerSource(queue: .main)
        countDownTimer?.schedule(deadline: .now(), repeating: 1)
        countDownTimer?.setEventHandler { [weak self] in
            guard let self = self else { return }
            if timeLeft <= 0 {
                self.countDownTimer?.cancel()
                self.countDownLabel.text = "00:00:00"
            } else {
                self.countDownLabel.text = timeLeft.toHHMMSS
                timeLeft -= 1
            }
        }
        countDownTimer?.resume()
    }
    
    // 清除定时器
    private func invalidateCountDownTimer() {
        countDownTimer?.cancel()
        countDownTimer = nil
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
