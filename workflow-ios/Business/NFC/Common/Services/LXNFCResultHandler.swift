//
//  LXNFCResultHandler.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/5.
//

import ObjectiveC
import UIKit

class LXNFCResultHandler: NSObject {
    
    // NFC 流程结束后展示灯灭的 actionsheet
    public static func presentLightGuideActionSheet (title: String? = nil, description: String? = nil) {
        DispatchQueue.main.async {
            let actionSheet = LXNFCLightGuideActionSheet()
            actionSheet.configSheetWithMsg(title: title, description: description)
            let actionSheetVC = LXActionSheetVC(customContentView: actionSheet, topViewType: LXActionSheetTopViewType.k_close)
            actionSheetVC.backgroundColor = getLexarColor(type:.color_card0)
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let topWindow = windowScene.windows.first(where: { $0.isKeyWindow }) {
                var topController = topWindow.rootViewController
                while let presentedViewController = topController?.presentedViewController {
                    topController = presentedViewController
                }
                topController?.present(actionSheetVC, animated: false)
            }
        }
    }
    
    // NFC 流程结束后展示结果错误的各种弹窗
    public static func presentErrorAlert (title: String? = nil,
                                          description: String? = nil,
                                          allowCallback: LXAlertAllowCallBack? = nil) {
        LXAlertView.showLXAlertView(topImageName: "common_error",
                                    title: title,
                                    description: description,
                                    attributedDescription: nil,
                                    allowBtnTitle: "ok".lx_localized(),
                                    cancleBtnTitle: nil,
                                    allowCallback: allowCallback,
                                    cancleCallBack: nil)
    }
}
