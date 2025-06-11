//
//  LXNFCCardWriter.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

import Foundation
import CoreNFC

// NFC 写入结果的状态码
enum LXNFCWriteResultCode {
    case nfc_write_result_unknow               // 未知
    case nfc_write_success                     // 写入成功
    case nfc_write_fail_invalid_data           // 数据非法
    case nfc_write_fail_no_access              // 无权限
    case nfc_write_fail_lost_connect           // session 已经断开了
}

class LXNFCCardWriter: NSObject {
    
    // opcode 操作码
    private struct LXNFCWritePayloadCode {
        static let bindOpCode: Data = Data([0x00])                          // 绑卡时设置密码的 opcode 操作码，值为 0，长度为 1 byte
        static let unlockOpCode: Data = Data([0x01])                        // 解锁时的 opcode 操作码，值为 1，长度为 1 byte
        static let modifyOpCode: Data = Data([0x02])                        // 修改密码时的 opcode 操作码，值为  2，长度为 1 byte
        static let deleteOpCode: Data = Data([0x03])                        // 删除密码时的 opcode 操作码，值为   3，长度为 1 byte
        static let retainCode: Data = Data(repeating: 0x00, count: 16)      // 组装写入 NFC 的数据时预留字段(在绑卡、解锁、删除密码时时其值为 0，在修改密码时其值为新设置的密码生成的密钥)，长度为 16 byte
        static let endCode: Data = Data([0xDE, 0xAD, 0xBE, 0xEF])           // payLoad 结束标志用于标识 APP 写入 NFC 卡的数据已完毕，值为 0xDEADBEEF，长度为 4 byte
    }
    
    // 组装数据，将数据写入 NFC 卡
    public static func writeNFCTag (tag: NFCNDEFTag?,
                                    process: LXNFCProcessType,
                                    parsedModel: LXNFCParsedNDEFMsgModel?,
                                    toVerifySecretKey: Data,
                                    toUpdateSecretKey: Data? = nil,
                                    completion: @escaping ((LXNFCParsedNDEFMsgModel?, LXNFCWriteResultCode?, NFCNDEFMessage?) -> Void)) {
        guard let tag = tag, let parsedModel = parsedModel else {
            completion(nil, .nfc_write_fail_invalid_data, nil)
            return
        }
        
        tag.queryNDEFStatus { status, _, error in
            guard status == .readWrite else {
#if !APPCLIP
                logInfo("===== NFC write NDEFStatus is not readWrite.")
#endif
                completion(nil, .nfc_write_fail_no_access, nil)
                return
            }
            
            if let error = error {
                // 如果 tag 对应的 session 断开了，这里会有 error
#if !APPCLIP
                logInfo("===== NFC write 状态错误：\(error.localizedDescription)")
#endif
                completion(nil, .nfc_write_fail_lost_connect, nil)
                return
            }
            
            if let writeMessage = self.assembleNDEFMessageWithModel(parsedModel.lxnfcPayload, process: process, toVerifySecretKey: toVerifySecretKey, toUpdateSecretKey: toUpdateSecretKey) {
                tag.writeNDEF(writeMessage) { error in
                    if let error = error {
#if !APPCLIP
                        logInfo("===== NFC write 数据写入失败：\(error.localizedDescription)")
#endif
                        // !!!: - 特别强调，请注意：这里实际测试出来的，经常 error 报错 NFCError Code=401 "Stack Error"，但是实际上盘成功了（代表实际写入成功了），所以这里 error 不为空时统一不处理，也认为是写入成功了。是否写入成功请统一以第二次读取的结果为准
                        completion(parsedModel, .nfc_write_success, writeMessage)
                    } else {
#if !APPCLIP
                        logInfo("===== NFC write 写入成功：\(writeMessage)")
#endif
                        completion(parsedModel, .nfc_write_success, writeMessage)
                    }
                }
            } else {
                // 组装数据失败
#if !APPCLIP
                logInfo("===== NFC write 组装数据失败")
#endif
                completion(nil, .nfc_write_fail_invalid_data, nil)
            }
        }
    }
    
    // 将扫描 SSD 接收到的 NFCNDEFMessage 序列化为 LXNFCParsedNDEFMsgModel，然后通过 LXNFCCardPayloadModel 组装需要写入到 NFC card 的数据
    private static func assembleNDEFMessageWithModel (_ model: LXNFCCardPayloadModel?,
                                                      process: LXNFCProcessType,
                                                      toVerifySecretKey: Data,
                                                      toUpdateSecretKey: Data? = nil) -> NFCNDEFMessage? {
        guard let parsedModel = model, !(process == .nfc_unknow) else {
#if !APPCLIP
            logInfo("===== NFC write 数据类型不对")
#endif
            return nil
        }
        // 类型字段格式必须是 "domain:type"，且这里跟硬件约定的转成 Data 后为 14 byte
        let typeString = "lexar:nfc"
        guard let typeData = typeString.data(using: .utf8) else {
            return nil
        }
        
        let headData = parsedModel.serialNumber + getProcessCode(process: process) + (getSecretContent(process: process, secretKey: toVerifySecretKey, randomCode: model?.randomCode) ?? toVerifySecretKey) + (getRetainCode(process: process, newSecretKey: toUpdateSecretKey) ?? LXNFCWritePayloadCode.retainCode)
        let crcData = LXAesCipherHelper.crc16ModbusTable(data: headData.bytes).data
        let payloadData = headData + crcData + LXNFCWritePayloadCode.endCode
        let externalPayload = NFCNDEFPayload(
            format: .nfcExternal,
            type: typeData,
            identifier: Data(),  // 可选标识符，通常为空,
            payload: payloadData
        )
        
        let message = NFCNDEFMessage(records: [externalPayload])
        return message
    }
    
    // 获取操作码
    private static func getProcessCode (process: LXNFCProcessType) -> Data {
        switch process {
        case .nfc_unknow:
            return LXNFCWritePayloadCode.bindOpCode
        case .nfc_bind:
            return LXNFCWritePayloadCode.bindOpCode
        case .nfc_unlock:
            return LXNFCWritePayloadCode.unlockOpCode
        case .nfc_password_recover:
            // !!!: - 注意：密码恢复，走的是解锁的逻辑
            return LXNFCWritePayloadCode.unlockOpCode
        case .nfc_recoveryKey_recover:
            // !!!: - 注意：用助记词恢复，走的是修改密码的逻辑
            return LXNFCWritePayloadCode.modifyOpCode
        case .nfc_modify_password:
            return LXNFCWritePayloadCode.modifyOpCode
        case .nfc_delete_card:
            return LXNFCWritePayloadCode.deleteOpCode
        }
    }
    
    // 获取密文
    private static func getSecretContent (process: LXNFCProcessType,
                                         secretKey: Data,
                                         randomCode: Data?) -> Data? {
        guard let randomCode = randomCode else { return secretKey }
        switch process {
        case .nfc_unknow:
            return secretKey
        case .nfc_bind:
            return secretKey
        case .nfc_unlock:
            // 使用密钥对随机码进行 AES128 加密后生成
            return LXAesCipherHelper.aesEncrypt(data: randomCode, key: secretKey)
        case .nfc_password_recover:
            // !!!: - 注意：密码恢复，走的是解锁的逻辑
            return LXAesCipherHelper.aesEncrypt(data: randomCode, key: secretKey)
        case .nfc_recoveryKey_recover:
            // !!!: - 注意：用助记词恢复，走的是修改密码的逻辑
            return LXAesCipherHelper.aesEncrypt(data: randomCode, key: secretKey)
        case .nfc_modify_password:
            // 使用旧密钥对随机码进行 AES128 加密后生成
            return LXAesCipherHelper.aesEncrypt(data: randomCode, key: secretKey)
        case .nfc_delete_card:
            // 使用旧密钥对随机码进行 AES128 加密后生成
            return LXAesCipherHelper.aesEncrypt(data: randomCode, key: secretKey)
        }
    }
    
    // 获取预留字段，在绑卡、解锁、删除密码时时其值为 0，在修改密码时其值为新设置的密码生成的密钥，长度为 16 byte
    private static  func getRetainCode (process: LXNFCProcessType, newSecretKey: Data? = nil) -> Data? {
        switch process {
        case .nfc_unknow:
            return LXNFCWritePayloadCode.retainCode
        case .nfc_bind:
            return LXNFCWritePayloadCode.retainCode
        case .nfc_unlock:
            return LXNFCWritePayloadCode.retainCode
        case .nfc_password_recover:
            // !!!: - 注意：密码恢复，走的是解锁的逻辑
            return LXNFCWritePayloadCode.retainCode
        case .nfc_recoveryKey_recover:
            // !!!: - 注意：用助记词恢复，走的是修改密码的逻辑
            return newSecretKey
        case .nfc_modify_password:
            return newSecretKey
        case .nfc_delete_card:
            return LXNFCWritePayloadCode.retainCode
        }
    }
}
