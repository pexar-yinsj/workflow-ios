//
//  LXNFCResultHandler.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/5.
//

import ObjectiveC

class LXNFCResultHandler: NSObject {
    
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
