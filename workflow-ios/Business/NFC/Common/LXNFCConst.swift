//
//  LXNFCConst.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/12.
//

import Foundation

struct LXNFCConst {
    
    static let lxNFCPwErrorNotification = Notification.Name("lxNFCPwErrorNotification")
    
    
#if DOMESTIC || DOMESTIC_APPCLIP
    // 国内版本 Lexar-Domestic 及国内版 clip 相关的 const
    static let nfcJumpEnterUrl = URL(string: "https://m.lexar.com/nfc/clip/jumpenter")!
    static let appId = "6470340588"
    static let appGroupID = "group.lexar.workflow-ios"
    static let appURLScheme = "lexarDomestic"              // 只 scheme 名
    static let appURL = URL(string: "lexarDomestic://")!   // 完整 URL
    static let appStoreURL = URL(string: "https://apps.apple.com/app/id\(appId)")!  // App 在 App store 的下载页
    static let nfcMainVCURL = URL(string: "lexarDomestic://jumpPath?\(LXRouterConst.id)=\(LXRouterConst.nfcMainVCClassString)")! // 从外部跳转到 NFC 首页的地址
#elseif INTERNATIONAL || INTERNATIONAL_APPCLIP
    // 国际版本 Lexar-International 及国际版 clip  相关的 const
    static let nfcJumpEnterUrl = URL(string: "https://m.lexar.com/nfc/clip")!
    static let appId = "6670745871"
    static let appGroupID = "group.lexar.workflowintl"
    static let appURLScheme = "lexarInternational"              // 只 scheme 名
    static let appURL = URL(string: "lexarInternational://")!   // 完整 URL
    static let appStoreURL = URL(string: "https://apps.apple.com/app/id\(appId)")!  // App 在 App store 的下载页
    static let nfcMainVCURL = URL(string: "lexarInternational://jumpPath?\(LXRouterConst.id)=\(LXRouterConst.nfcMainVCClassString)")! // 从外部跳转到 NFC 首页的地址
#endif
}
