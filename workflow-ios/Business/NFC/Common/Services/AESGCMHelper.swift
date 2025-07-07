//
//  AESGCMHelper.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/12.
//

import Foundation
import CryptoKit

class AESGCMHelper {
#if DOMESTIC || DOMESTIC_APPCLIP
    private static let keyUserDefaultsKey = "com.lexar.membership.aesgcm.key"
#elseif INTERNATIONAL || INTERNATIONAL_APPCLIP
    private static let keyUserDefaultsKey = "com.lexar.workflowintl.aesgcm.key"
#endif
    
    private static var userDefaults: UserDefaults? {
        UserDefaults(suiteName: LXNFCConst.appGroupID)
    }

    // 读取或生成 AES key，存储在 App Group UserDefaults 中，64 字节的 base64 字符串
    static func getSymmetricKey() -> SymmetricKey {
        if let base64Key = userDefaults?.string(forKey: keyUserDefaultsKey),
           let keyData = Data(base64Encoded: base64Key) {
            return SymmetricKey(data: keyData)
        } else {
            let key = SymmetricKey(size: .bits256)
            let keyData = key.withUnsafeBytes { Data($0) }
            let base64Key = keyData.base64EncodedString()
            userDefaults?.set(base64Key, forKey: keyUserDefaultsKey)
            return key
        }
    }

    // AES-GCM 加密
    static func encrypt(_ plaintext: Data) throws -> Data {
        let key = getSymmetricKey()
        let sealedBox = try AES.GCM.seal(plaintext, using: key)
        // 拼接 nonce + ciphertext + tag，方便解密
        var combined = Data()
        combined.append(Data(sealedBox.nonce))      // 12 bytes nonce
        combined.append(sealedBox.ciphertext)       // ciphertext
        combined.append(sealedBox.tag)               // 16 bytes tag
        return combined
    }

    // AES-GCM 解密
    static func decrypt(_ combined: Data) throws -> Data {
        let key = getSymmetricKey()
        guard combined.count >= (12 + 16) else {
            throw NSError(domain: "AESGCMHelper", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid ciphertext"])
        }
        let nonceData = combined.subdata(in: 0..<12)
        let tagData = combined.subdata(in: (combined.count - 16)..<combined.count)
        let ciphertext = combined.subdata(in: 12..<(combined.count - 16))
        let nonce = try AES.GCM.Nonce(data: nonceData)
        let sealedBox = try AES.GCM.SealedBox(nonce: nonce, ciphertext: ciphertext, tag: tagData)
        let plaintext = try AES.GCM.open(sealedBox, using: key)
        return plaintext
    }
}
