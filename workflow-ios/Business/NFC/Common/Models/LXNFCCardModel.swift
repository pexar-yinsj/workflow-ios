//
//  LXNFCCardModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

/**
 * 封装的展示在 NFC 设备列表里的 model
 */
class LXNFCCardModel: Codable {
    var id: Int64 = 0                 // id
    var serialNumber: String = ""     // 是序列号 serialNumber，是 String
    var create_time: Int64 = 0        // 添加的时间戳
    var card_name: String = ""        // card 名称
    var secret_key: Data = Data()     // 密钥
}
