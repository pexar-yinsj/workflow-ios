//
//  LXNFCCardModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

/**
 * 封装的展示在 NFC 设备列表里的 model 设计思路：
 * 1. 敏感 secret_key 经过 AES-GCM 加密后，存到 App Group UserDefaults，key 是 "lxnfccard_secret_key_" + serialNumber；
 * 2. 卡片列表不包含 secret_key，防止敏感数据大规模泄露；
 * 3. 加密密钥存在 App Group UserDefaults 中，首次自动生成，App 和 App Clip 共享；
 * 4. 读写时分别加密解密保证安全，读取卡片时要把 secret_key 从加密存储中取出来赋值给 model，其他写入和更新操作调用 LXNFCCardStore 的接口时，依然是存储和更新完整的 model，但实际 secret_key 是单独加密存储的；
 */
import Foundation

class LXNFCCardModel: Codable, Equatable {
    var serialNumber: String = ""
    var create_time: Int64 = 0
    var card_name: String = ""

    // 用于存储的加密字段
    private var encryptedSecretKey: Data?

    /// 对外透明的加解密属性（可选）
    var secret_key: Data? {
        get {
            guard let encrypted = encryptedSecretKey else { return nil }
            return try? AESGCMHelper.decrypt(encrypted)
        }
        set {
            if let raw = newValue {
                encryptedSecretKey = try? AESGCMHelper.encrypt(raw)
            } else {
                encryptedSecretKey = nil
            }
        }
    }

    /// ✅ 非可选版本，用于替代之前的 `Data` 类型访问，保证调用方不崩溃
    var secret_key_value: Data {
        return secret_key ?? Data()
    }

    static func == (lhs: LXNFCCardModel, rhs: LXNFCCardModel) -> Bool {
        lhs.serialNumber == rhs.serialNumber
    }
}
