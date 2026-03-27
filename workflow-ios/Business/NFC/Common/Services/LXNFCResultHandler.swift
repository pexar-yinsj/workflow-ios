//
//  LXNFCResultHandler.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/5.
//

import ObjectiveC
import UIKit

class LXNFCResultHandler: NSObject {
    static let k_isLightGuideShowed = "k_isLightGuideShowed"
    
    // NFC 流程结束后展示灯灭的 actionsheet
    public static func presentLightGuideActionSheet(title: String? = nil, description: String? = nil) {
        DispatchQueue.main.async {
            let actionSheet = LXNFCLightGuideActionSheet()
            actionSheet.configSheetWithMsg(title: title, description: description)
            let actionSheetVC = LXActionSheetVC(customContentView: actionSheet,
                                                topViewType: LXActionSheetTopViewType.k_close)
            actionSheetVC.backgroundColor = getLexarColor(type: .color_card0)

            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let topWindow = windowScene.windows.first(where: { $0.isKeyWindow }) {
                var topController = topWindow.rootViewController
                while let presentedViewController = topController?.presentedViewController {
                    topController = presentedViewController
                }
                topController?.present(actionSheetVC, animated: false)
                
                if UserDefaults.standard.value(forKey: k_isLightGuideShowed) as? Bool == nil {
                    // 首次展示不自动消失
                    UserDefaults.standard.set(true, forKey: k_isLightGuideShowed)
                    UserDefaults.standard.synchronize()
                    actionSheetVC.clickedBackTransparentViewClosure = {}
                }else {
                    actionSheetVC.clickedBackTransparentViewClosure = { [weak actionSheetVC] in
                        actionSheetVC?.dismissAnimate()
                    }
                    // === 延时 3 秒后检查是否还在展示 ===
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                        if actionSheetVC.presentingViewController != nil {
                            actionSheetVC.dismissAnimate()
                        }
                    }
                }
            }
        }
    }
    
    // NFC 流程结束后展示结果错误的各种弹窗
    public static func presentErrorAlert (title: String? = nil,
                                          description: String? = nil,
                                          attributedDescription: NSAttributedString? = nil,
                                          allowBtnTitle: String? = "ok".lx_localized(),
                                          cancleBtnTitle: String? = nil,
                                          cancleBtnType: LXAlertButtonType = .normal,
                                          allowCallback: LXAlertAllowCallBack? = nil,
                                          cancleCallBack: LXAlertCancleCallBack? = nil) {
        LXAlertView.showLXAlertView(topImageName: "common_error",
                                    title: title,
                                    description: description,
                                    attributedDescription: attributedDescription,
                                    allowBtnTitle: allowBtnTitle,
                                    cancleBtnTitle: cancleBtnTitle,
                                    cancleBtnType: cancleBtnType,
                                    allowCallback: allowCallback,
                                    cancleCallBack: cancleCallBack)
    }
    
    // 展示带倒计时的弹窗
    public static func presentCountDownErrorAlert (title: String? = nil,
                                                   description: String? = nil,
                                                   attributedDescription: NSAttributedString? = nil,
                                                   warningStr: NSAttributedString? = nil,
                                                   countDownSeconds: Int64? = 0,
                                                   allowBtnTitle: String? = "ok".lx_localized(),
                                                   cancleBtnTitle: String? = nil,
                                                   cancleBtnType: LXAlertButtonType = .normal,
                                                   allowCallback: LXAlertAllowCallBack? = nil,
                                                   cancleCallBack: LXAlertCancleCallBack? = nil) {
        LXAlertView.showLXAlertView(topImageName: "common_error",
                                    title: title,
                                    description: description,
                                    attributedDescription: attributedDescription,
                                    warningStr: warningStr,
                                    countDownSeconds: countDownSeconds,
                                    allowBtnTitle: allowBtnTitle,
                                    cancleBtnTitle: cancleBtnTitle,
                                    cancleBtnType: cancleBtnType,
                                    allowCallback: allowCallback,
                                    cancleCallBack: cancleCallBack)
    }
}
