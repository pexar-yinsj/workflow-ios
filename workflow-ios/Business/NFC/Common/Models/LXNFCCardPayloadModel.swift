//
//  LXNFCCardPayloadModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/27.
//

import Foundation

/**
 * 将扫盘读取到的 NFCNDEFMessage 的第二个 record 转换成 LXNFCCardPayloadModel
 */
struct LXNFCCardPayloadModel: Codable {
    let serialNumber: Data        //  16 byte 的序列号，：生产时写入PSSD，每个 SN 都是唯一的，如：46956900000012DD
    let encryptStatus: Data       //  1 byte 的加密状态：0为 PSSD 未设置密码 1为 PSSD 已经设置密码
    let errorCode: Data           //  1 byte 的错误码：手机写入数据后，PSSD没有上盘，查询该错误码（0：无错误 0x01：SN错误 0x02：密码校验错误 0x04：CRC错误 0x08: 密钥已存在 0x10: 密钥不存在）
    let randomCode: Data          //  16 byte 的随机码：SSD随机生成，每次检测更新，如：d2a40e30a92f3cc687b54b2841e62841
    let crcCode: Data             //  2 byte 的CRC16 校验码：使用 CRC16 算法生成，计算长度从 SN 开始，到 CRC16 字段前，如：¡j
}
