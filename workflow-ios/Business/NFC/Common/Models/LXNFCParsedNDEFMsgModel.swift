//
//  LXNFCParsedNDEFMsgModel.swift
//  workflow-ios
//
//  Created by taco yan on 2025/5/27.
//

/**
 * 将扫盘读取到的 NFCNDEFMessage 转换成 LXNFCParsedNDEFMsgModel
 */
struct LXNFCParsedNDEFMsgModel: Codable {
    let uriRecord: String?                       // 对应扫盘读取到的 NFCNDEFMessage 的第一个 record ，解析出来为一个字符串 https://m.lexar.com/nfc/clip/jumpenter
    let lxnfcPayload: LXNFCCardPayloadModel?     // 对应扫盘读取到的 NFCNDEFMessage 的第二个 record ，解析出来为一个 LXNFCCardPayloadModel，具体含义见 LXNFCCardPayloadModel
    let androidPackage: String?                  // 对应扫盘读取到的 NFCNDEFMessage 的第三个 record ，解析出来为一个字符串 com.lexar.mall
}
