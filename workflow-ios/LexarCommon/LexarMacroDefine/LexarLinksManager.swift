//
//  LexarLinksManager.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/2.
//

import Foundation

let host = "https://account.lexar.com"

public enum editionType {
    case userTerm_domestic
    case userTerm_international
    case privacy_domestic
    case privacy_international
}

internal func getLexarPrivacy(type: editionType) -> String {
    var link = ""
    switch type {
    case .userTerm_domestic:
        link = host + "/legal/lexarEULA?editionType=china"
        break
    case .userTerm_international:
        link = host + "/legal/lexarEULA?editionType=global"
        break
    case .privacy_domestic:
        link = host + "/legal/privacyNotice?editionType=china"
    case .privacy_international:
        link = host + "/legal/privacyNotice?editionType=global"
    }
    return link
}
