//
//  LXNFCConst.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/12.
//

import Foundation

struct LXNFCConst {
    
    // 国内版本 Lexar-Domestic 相关的 const
    static let domestic_appURLScheme = "lexarDomestic"              // 只 scheme 名
    static let domestic_appURL = URL(string: "lexarDomestic://")!   // 完整 URL
    static let domestic_appStoreURL = URL(string: "https://apps.apple.com/app/id6470340588")!  // App 在 App store 的下载页
    static let domestic_nfcMainVCURL = URL(string: "lexarDomestic://jumpPath?\(LXRouterConst.id)=\(LXRouterConst.nfcMainVCURL)")! // 从外部跳转到 NFC 首页的地址
    
    // 国际版本 Lexar-International 相关的 const
    static let international_appURLScheme = "lexarInternational"              // 只 scheme 名
    static let international_appURL = URL(string: "lexarInternational://")!   // 完整 URL
    static let international_appStoreURL = URL(string: "https://apps.apple.com/app/id6670745871")!  // App 在 App store 的下载页
    static let international_nfcMainVCURL = URL(string: "lexarInternational://jumpPath?\(LXRouterConst.id)=\(LXRouterConst.nfcMainVCURL)")! // 从外部跳转到 NFC 首页的地址
}
