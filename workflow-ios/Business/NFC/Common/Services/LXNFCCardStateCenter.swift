//
//  LXNFCCardStateCenter.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/27.
//

import Foundation

enum LXNFCCardStateCenter: String {
    case nfc_unavailable
    case nfc_error
    case nfc_invalidData
    case nfc_bindSuccess
    case nfc_unlockSuccess
    case nfc_unlockFailed
    case nfc_verifyResult

    var notificationName: Notification.Name {
        return Notification.Name("LXNFCEvent_\(self.rawValue)")
    }

    func post(object: Any? = nil) {
        NotificationCenter.default.post(name: notificationName, object: object)
    }
}
