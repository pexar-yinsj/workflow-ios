//
//  LXPrivacyVC.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/1.
//

import UIKit
import AttributedString
import AppTrackingTransparency
import AdSupport

class LXPrivacyVC: UIViewController {
    
    var acceptClosure: ((Bool) -> Void)?
    var showTabbarClosure: ((Bool) -> Void)?

    private var terms = ""
    private var privacy = ""
    private var fullText = ""
    private var alertShadowView = UIView()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = getLexarColor(type: .color_text0)
        
        terms = NSLocalizedString("login_dialog_terms_of_user_highlight", comment: "")
        privacy = NSLocalizedString("login_dialog_privacy_policy", comment: "")
        fullText = NSLocalizedString("login_dialog_pricacy", comment: "")
        
        initAlertView()
    }
    
    @objc private func showTabbar () {
        let mmkv = LXMMKVManager.shared.MMKV_Module_private()
        let accept = mmkv.bool(forKey: Module_private_keys.k_allowReport)
        if let showTabbarClosure = showTabbarClosure {
            showTabbarClosure(accept == true)
        }
    }
    
    func initAlertView () {
        let launchImg = UIImageView(image: UIImage(named: "lexar_launch"))
        view.addSubview(launchImg)
        launchImg.snp.makeConstraints { make in
            make.center.equalTo(view.snp.center)
        }
        
        let mmkv = LXMMKVManager.shared.MMKV_Module_private()
        let accept = mmkv.bool(forKey: Module_private_keys.k_acceptStatus)
        if accept == true {
            perform(#selector(showTabbar), with: nil, afterDelay: 1.5, inModes: [RunLoop.Mode.common])
            return
        }
        
        alertShadowView = UIView()
        alertShadowView.backgroundColor = .black.withAlphaComponent(0.7)
        view.addSubview(alertShadowView)
        alertShadowView.snp.makeConstraints{ make in
            make.edges.equalToSuperview()
        }
        
        let alertContainerView = UIView()
        alertContainerView.backgroundColor = getLexarColor(type: .color_card0)
        alertContainerView.layer.cornerRadius = 16
        alertContainerView.layer.masksToBounds = true
        alertShadowView.addSubview(alertContainerView)
        alertContainerView.snp.makeConstraints { make in
            make.width.equalTo(328)
            make.height.equalTo(370)
            make.center.equalTo(alertShadowView.snp.center)
        }
        
        let topImg = UIImageView(image: UIImage(named: "lexar_privacy"))
        alertContainerView.addSubview(topImg)
        topImg.snp.makeConstraints { make in
            make.top.equalTo(alertContainerView.snp.top).offset(24)
            make.centerX.equalTo(view.snp.centerX)
        }
        
        let contentView = UIView()
        contentView.backgroundColor = getLexarColor(type: .color_card0)
        alertContainerView.addSubview(contentView)
        
        let contentLab1 = UILabel()
        contentLab1.text = NSLocalizedString("splash_using_the_lexar_app_tip", comment: "")
        contentLab1.numberOfLines = 0
        contentLab1.font = getLexarFont(type: .font_body_regular2)
        contentLab1.textColor = getLexarColor(type: .color_text1)
        contentLab1.textAlignment = .left
        contentView.addSubview(contentLab1)
        contentLab1.snp.makeConstraints { make in
            make.left.right.top.equalTo(0)
            make.height.equalTo(20)
        }
        
        let fontSize = getLexarFont(type: .font_body_regular2).pointSize
        let negativeKernValue = -0.01 * fontSize
        
        let contentLab2 = UILabel()
        contentLab2.font = getLexarFont(type: .font_body_regular2)
        contentLab2.textColor = getLexarColor(type: .color_text0)
        contentLab2.numberOfLines = 0
        contentLab2.isUserInteractionEnabled = true
        contentView.addSubview(contentLab2)
        contentLab2.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(contentLab1.snp.bottom).offset(16)
        }
        let parts0 = fullText.components(separatedBy: terms)
        let p_1 = parts0.first
        let partsleft = parts0.last
        let parts1 = partsleft?.components(separatedBy: privacy)
        let p_2 = parts1?.first
        let p_3 = parts1?.last
        contentLab2.attributed.text = """
            \(p_1 ?? "", .foreground(getLexarColor(type: .color_text0)) ,.font(getLexarFont(type: .font_body_regular2)), .kern(negativeKernValue))\(terms, .foreground(getLexarColor(type: .color_link_default)) ,.font(getLexarFont(type: .font_body_regular2)), .action(clicked), .kern(negativeKernValue))\(p_2 ?? "", .foreground(getLexarColor(type: .color_text0)) ,.font(getLexarFont(type: .font_body_regular2)), .kern(negativeKernValue))\(privacy, .foreground(getLexarColor(type: .color_link_default)) ,.font(getLexarFont(type: .font_body_regular2)), .action(clicked), .kern(negativeKernValue))\(p_3 ?? "", .foreground(getLexarColor(type: .color_text0)) ,.font(getLexarFont(type: .font_body_regular2)), .kern(negativeKernValue))
            """
        
        contentView.snp.makeConstraints { make in
            make.top.equalTo(topImg.snp.bottom).offset(24)
            make.left.equalTo(alertContainerView.snp.left).offset(24)
            make.right.equalTo(alertContainerView.snp.right).offset(-24)
            make.bottom.equalTo(contentLab2.snp.bottom).offset(0)
            make.centerX.equalTo(alertContainerView.snp.centerX)
        }

        let btnContainerView = UIView()
        btnContainerView.backgroundColor = getLexarColor(type: .color_card0)
        alertContainerView.addSubview(btnContainerView)
        
        let allowButton = getLexarPriaryButton(title: NSLocalizedString("btn_agree", comment: ""), sizeType: .s_large)
        allowButton.addTarget(self, action: #selector(allowAction), for: .touchUpInside)
        allowButton.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
        allowButton.layer.cornerRadius = 10
        allowButton.layer.masksToBounds = true
        btnContainerView.addSubview(allowButton)
        allowButton.snp.makeConstraints { make in
            make.left.right.top.equalTo(0)
            make.height.equalTo(52)
        }
        
        let refuseButton = UIButton(frame: CGRectZero)
        refuseButton.setTitle(NSLocalizedString("btn_disagree", comment: ""), for: .normal)
        refuseButton.titleLabel?.font = getLexarFont(type: .font_body_semibold1)
        refuseButton.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        refuseButton.addTarget(self, action: #selector(exitAction), for: .touchUpInside)
        btnContainerView.addSubview(refuseButton)
        refuseButton.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(allowButton.snp.bottom).offset(16)
            make.height.equalTo(52)
        }
        
        btnContainerView.snp.makeConstraints { make in
            make.left.equalTo(alertContainerView.snp.left).offset(24)
            make.right.equalTo(alertContainerView.snp.right).offset(-24)
            make.bottom.equalTo(alertContainerView.snp.bottom).offset(-16)
            make.height.equalTo(120)
            make.centerX.equalTo(alertContainerView.snp.centerX)
        }
    }
    
    func clicked(_ result: ASAttributedString.Action.Result) {
        switch result.content {
        case .string(let value):
            var url = ""
            if kAppCurrentLanguage.contains("zh") {
                if value.string == terms {
                    url = getLexarPrivacy(type: .userTerm_domestic)
                } else if value.string == privacy {
                    url = getLexarPrivacy(type: .privacy_domestic)
                }
            } else {
                if value.string == terms {
                    url = getLexarPrivacy(type: .userTerm_international)
                } else if value.string == privacy {
                    url = getLexarPrivacy(type: .privacy_international)
                }
            }
            if UIApplication.shared.canOpenURL(URL(string: url)!) {
                UIApplication.shared.open(URL(string: url)!, options: [:], completionHandler: nil)
            }
            break
        case .attachment(let value):
//            print("点击了附件: \n\(value) \nrange: \(result.range)")
            break
        }
    }
    
    @objc func allowAction() {
        let mmkv = LXMMKVManager.shared.MMKV_Module_private()
        mmkv.set(true, forKey: Module_private_keys.k_acceptStatus)
        alertShadowView.removeFromSuperview()
        requestTrackingAuthorization()
//        if let acceptClosure = acceptClosure {
//            // 已授权
//            acceptClosure()
//            alertShadowView.removeFromSuperview()
//        }
    }
    
    @objc func exitAction() {
        exit(0)
    }
    
    private func requestTrackingAuthorization () {
        guard let acceptClosure = acceptClosure else { return }
        let mmkv = LXMMKVManager.shared.MMKV_Module_private()
        if ATTrackingManager.trackingAuthorizationStatus == .authorized {
            // 已授权
            mmkv.set(true, forKey: Module_private_keys.k_allowReport)
            DispatchQueue.main.async {
                acceptClosure(true)
            }
            return
        }
        
        ATTrackingManager.requestTrackingAuthorization { status in
            let allowtrack = (status == .authorized)
            mmkv.set(allowtrack, forKey: Module_private_keys.k_allowReport)
            DispatchQueue.main.async {
                acceptClosure(allowtrack)
            }
        }
    }
}
