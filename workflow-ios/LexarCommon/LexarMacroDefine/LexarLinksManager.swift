//
//  LexarLinksManager.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/2.
//

import Foundation

let host = "https://account-test.lexar.com"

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
        link = host + "/workflowgo-h5/userTerm?editionType=domestic"
        break
    case .userTerm_international:
        link = host + "/workflowgo-h5/userTerm?editionType=international"
        break
    case .privacy_domestic:
        link = host + "/workflowgo-h5/privacyPolicy?editionType=domestic"
    case .privacy_international:
        link = host + "/workflowgo-h5/privacyPolicy?editionType=international"
    }
    return link
}
