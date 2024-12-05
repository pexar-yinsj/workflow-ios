//
//  LexarPrivacyViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/1.
//

import UIKit
import AttributedString

class LexarPrivacyViewController: LexarViewController {
    
    var acceptClosure: (() -> Void)?

    private let textView = UITextView()
    private var terms = ""
    private var privacy = ""
    private var fullText = ""
    
    private let text_label1 = UILabel()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        terms = NSLocalizedString("login_dialog_terms_of_user_highlight", comment: "")
        privacy = NSLocalizedString("login_dialog_privacy_policy", comment: "")
        fullText = NSLocalizedString("login_dialog_pricacy", comment: "")
        
        initView()
    }
    
    func initView() {
        titleView.rightBarType = .r_none
        titleView.leftBarType = .l_back
        titleView.title = ""
        view.addSubview(titleView)
        
        let img = UIImageView(image: UIImage(named: "lexar_privacy"))
        view.addSubview(img)
        img.snp.makeConstraints { make in
            make.top.equalTo(titleView.snp.bottom)
            make.centerX.equalTo(view.snp.centerX)
        }
        
        let thx_label = UILabel()
        thx_label.text = NSLocalizedString("splash_using_the_lexar_app_tip", comment: "")
        thx_label.numberOfLines = 0
        thx_label.font = getLexarFont(type: .font_body_regular2)
        thx_label.textColor = getLexarColor(type: .color_text0)
        thx_label.textAlignment = .left
        view.addSubview(thx_label)
        thx_label.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(img.snp.bottom).offset(40)
        }
        
        let fontSize = getLexarFont(type: .font_body_regular2).pointSize
        let negativeKernValue = -0.01 * fontSize
//        let text = NSLocalizedString("login_dialog_pricacy_tip", comment: "")
//        
//        let text_label0 = UILabel()
//        text_label0.attributed.text = """
//            \(text, .foreground(getLexarColor(type: .color_text0)) ,.font(getLexarFont(type: .font_body_regular2)), .kern(negativeKernValue))
//            """
//        text_label0.font = getLexarFont(type: .font_body_regular2)
//        text_label0.textColor = getLexarColor(type: .color_text0)
//        text_label0.numberOfLines = 0
//        text_label0.isUserInteractionEnabled = true
//        view.addSubview(text_label0)
//        text_label0.snp.makeConstraints { make in
//            make.left.equalTo(24)
//            make.right.equalTo(-24)
//            make.top.equalTo(thx_label.snp.bottom).offset(12)
//        }
        
        
        text_label1.font = getLexarFont(type: .font_body_regular2)
        text_label1.textColor = getLexarColor(type: .color_text0)
        text_label1.numberOfLines = 0
        text_label1.isUserInteractionEnabled = true
        view.addSubview(text_label1)
        text_label1.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(thx_label.snp.bottom).offset(12)
        }
        
        let parts0 = fullText.components(separatedBy: terms)
        let p_1 = parts0.first
        let partsleft = parts0.last
        let parts1 = partsleft?.components(separatedBy: privacy)
        let p_2 = parts1?.first
        let p_3 = parts1?.last
        
        text_label1.attributed.text = """
            \(p_1 ?? "", .foreground(getLexarColor(type: .color_text0)) ,.font(getLexarFont(type: .font_body_regular2)), .kern(negativeKernValue))\(terms, .foreground(getLexarColor(type: .color_link_default)) ,.font(getLexarFont(type: .font_body_regular2)), .action(clicked), .kern(negativeKernValue))\(p_2 ?? "", .foreground(getLexarColor(type: .color_text0)) ,.font(getLexarFont(type: .font_body_regular2)), .kern(negativeKernValue))\(privacy, .foreground(getLexarColor(type: .color_link_default)) ,.font(getLexarFont(type: .font_body_regular2)), .action(clicked), .kern(negativeKernValue))\(p_3 ?? "", .foreground(getLexarColor(type: .color_text0)) ,.font(getLexarFont(type: .font_body_regular2)), .kern(negativeKernValue))
            """
        
        let refuseButton = UIButton(frame: CGRectZero)
        refuseButton.setTitle(NSLocalizedString("btn_disagree", comment: ""), for: .normal)
        refuseButton.titleLabel?.font = getLexarFont(type: .font_body_semibold1)
        refuseButton.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        refuseButton.addTarget(self, action: #selector(exitAction), for: .touchUpInside)
        view.addSubview(refuseButton)
        refuseButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-46)
            make.height.equalTo(52)
        }
        
        let allowButton = getLexarPriaryButton(title: NSLocalizedString("btn_agree", comment: ""), sizeType: .s_large)
        allowButton.addTarget(self, action: #selector(allowAction), for: .touchUpInside)
        allowButton.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
        view.addSubview(allowButton)
        allowButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(refuseButton.snp.top).offset(-12)
            make.height.equalTo(52)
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
        let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
        mmkv.set(true, forKey: Module_private_keys.k_acceptStatus)
        acceptClosure?()
        if let accept = acceptClosure {
            accept()
        }
    }
    
    @objc func exitAction() {
        exit(0)
    }
}
