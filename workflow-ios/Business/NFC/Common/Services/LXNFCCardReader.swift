//
//  LXNFCCardReader.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

import Foundation
import CoreNFC

// NFC 读取结果的状态码
enum LXNFCReadResultCode: Equatable {
    case nfc_read_result_unknow               // 未知
    case nfc_read_success                     // 读取成功
    
    case nfc_read_fail(FailCode)              // 失败类，读取失败（tag、CRC、无权限等）
    case nfc_read_error(ErrorCode)            // 错误类，读取成功后再校验失败（例如 SN 校验等）
    
    enum FailCode: Int, Equatable  {
        case tag_invalid                      // tag 非法
        case no_access                        // 无权限
        case lost_connect                     // session 已经断开了
        case read_error                       // 读取的数据返回报错
        case data_formart_error               // 读取的数据错误
        case data_not_lexar_ssd_error               // 非 Lexar 的产品
        case data_message_nil                 // 读取出来的数据为空
        case crc_invalid                      // CRC 校验不通过
    }

    enum ErrorCode: Int, Equatable  {
        case sn_invalid                       // 传入的 SN 非法
        case pw_invalid                       // 传入的密码生成的密钥校验不通过
        case crc_verify_fail                  // 传入的 CRC 校验不通过，注意这里跟 crc_invalid 不一样
        case secretKey_exist                  // 密钥已存在，例如给已经绑定的卡再次绑定时会报这个错误
        case secretKey_not_exist              // 密钥不存在，例如给未绑定的卡重新添加时会报这个错误
    }
    
    static func == (lhs: LXNFCReadResultCode, rhs: LXNFCReadResultCode) -> Bool {
        switch (lhs, rhs) {
        case (.nfc_read_result_unknow, .nfc_read_result_unknow),
             (.nfc_read_success, .nfc_read_success):
            return true
        case let (.nfc_read_fail(a), .nfc_read_fail(b)):
            return a == b
        case let (.nfc_read_error(a), .nfc_read_error(b)):
            return a == b
        default:
            return false
        }
    }
}

class LXNFCCardReader: NSObject {
    
    // 手机写入数据后，PSSD没有上盘，查询该错误码（0：无错误 0x01：SN错误 0x02：密码校验错误 0x04：CRC错误 0x08: 密钥已存在 0x10: 密钥不存在）
    private struct LXNFCReadErrorData {
        static let no_error: Data = Data([0x00])                            // 无错误，值为 0，长度为 1 byte
        static let sn_error: Data = Data([0x01])                            // SN 错误，值为 1，长度为 1 byte
        static let pw_error: Data = Data([0x02])                            // 密码校验错误，值为 2，长度为 1 byte
        static let crc_error: Data = Data([0x04])                           // CRC 错误，值为 4，长度为 1 byte
        static let secretKey_exist: Data = Data([0x08])                     // 密钥已存在，值为 8，长度为 1 byte
        static let secretKey_not_exist: Data = Data([0x10])                 // 密钥不存在，值为 10，长度为 1 byte
    }
    
    private static let lexarSSDIdntifier = "com.lexar.mall" // Lexar SSD 的标识
    
    // 从 NFCNDEFTag 读取出 LXNFCParsedNDEFMsgModel
    public static func readNFCTag (tag: NFCNDEFTag?,
                                   writedMessage: NFCNDEFMessage? = nil,
                                   retryCount: Int = 0,   // 重试的次数
                                   maxRetry: Int = 5,     // 最大重试次数
                                   completion: @escaping ((LXNFCParsedNDEFMsgModel?, LXNFCReadResultCode?) -> Void)){
        guard let tag = tag else {
            completion(nil, .nfc_read_fail(.tag_invalid))
            return
        }
        tag.queryNDEFStatus(completionHandler: { (ndefStatus: NFCNDEFStatus, capacity: Int, error: Error?) in
            guard ndefStatus == .readWrite else {
#if !APPCLIP
                logInfo("===== NFC read NDEFStatus is not readWrite.")
#endif
                completion(nil, .nfc_read_fail(.no_access))
                return
            }
            
            if let error = error {
                // 如果 tag 对应的 session 断开了，这里会有 error
#if !APPCLIP
                logInfo("===== NFC read 状态错误：\(error.localizedDescription)")
#endif
                completion(nil, .nfc_read_fail(.lost_connect))
                return
            }
            
            tag.readNDEF(completionHandler: { (message: NFCNDEFMessage?, error: Error?) in
                if nil != error  {
#if !APPCLIP
                    logInfo("===== NFC read NDEF from tag error：\(error?.localizedDescription ?? "")")
#endif
                    completion(nil, .nfc_read_fail(.read_error))
                    return
                }
#if !APPCLIP
                logInfo("===== NFC read message：\(message)")
#endif
                
                if !isLexarSSD(message) {
#if !APPCLIP
                    logInfo("===== NFC read Fail to read NDEF from tag：\(!isLexarSSD(message))")
#endif
                    completion(nil, .nfc_read_fail(.data_not_lexar_ssd_error))
                    return
                }
                
                guard let message = message else {
                    // 如果读取不到内容则代表成功
#if !APPCLIP
                    logInfo("===== NFC read Fail to read NDEF from tag")
#endif
                    completion(nil, .nfc_read_fail(.data_message_nil))
                    return
                }
                                
                if let parsedModel = self.parseNDEFMessage(message),
                   let payloadModel = parsedModel.lxnfcPayload,
                   payloadModel.encryptStatus.count == 1 {
                    writeReadLogToLocal(parsedModel)
                    if !isCRCCodeValid(model: payloadModel) {
                        // 校验读出来的 CRC 是否合法
#if !APPCLIP
                        logInfo("===== NFC read parseLXNFCPayload fail CRCCode invalid : \(parsedModel)")
#endif
                        completion(nil, .nfc_read_fail(.crc_invalid))
                        return
                    }
                    let readResultCode = getReadResultCode(payloadModel)
                    completion(parsedModel, readResultCode)
                } else {
                    completion(nil, .nfc_read_fail(.data_formart_error))
                    return
                }                
            })
        })
    }
        
    // 判断是否为 Lexar 的 SSD
    public static func isLexarSSD(_ msg: NFCNDEFMessage?) -> Bool {
#if !APPCLIP
                logInfo("===== NFC read msg：\(msg)")
#endif
        guard let message = msg, message.records.count == 3 else {
#if !APPCLIP
                logInfo("===== NFC read msg1：\(msg)")
#endif
#if !APPCLIP
            logInfo("===== NFC read is not lexar SSD 1")
#endif
            return false
        }
        let record = message.records[2]
        
        if record.typeNameFormat == .nfcExternal,
           let identifier = String(data: record.payload, encoding: .utf8),
           identifier == lexarSSDIdntifier  {
#if !APPCLIP
            logInfo("===== NFC read is lexar SSD")
#endif
            return true
        } else {
#if !APPCLIP
            logInfo("===== NFC read is not lexar SSD 2")
#endif
            return false
        }
    }
    
    // 将扫描 SSD 接收到的 NFCNDEFMessage 序列化为 LXNFCParsedNDEFMsgModel
    private static func parseNDEFMessage(_ message: NFCNDEFMessage) -> LXNFCParsedNDEFMsgModel? {
        guard message.records.count == 3 else { // 首次读取的时候 record 为 3 个，再次读取的时候为 1 个
            return nil
        }
        
        var firstRecord: String? = nil
        var secondPayload: LXNFCCardPayloadModel? = nil
        var thirdPayload: String? = nil
        
        for (index, record) in message.records.enumerated() {
            switch index {
            case 0:
                firstRecord = parseURI(from: record)
            case 1:
                secondPayload = parseLXNFCPayload(from: record)
            case 2:
                if record.typeNameFormat == .nfcExternal {
                    thirdPayload = String(data: record.payload, encoding: .utf8)
                }
            default:
                break
            }
        }
        
        if let uriRecord = firstRecord,
           let lxnfcPayload = secondPayload,
           let androidPackage = thirdPayload {
#if !APPCLIP
            logInfo("===== NFC read parseNDEFMessage success")
#endif
            return LXNFCParsedNDEFMsgModel(uriRecord: uriRecord,
                                           lxnfcPayload: lxnfcPayload,
                                           androidPackage: androidPackage)
        } else {
#if !APPCLIP
            logInfo("===== NFC read parseNDEFMessage fail")
#endif
            return nil
        }
    }
    
    // 将 NFCNDEFMessage 中的第一个 record 转换为字符串
    private static func parseURI(from record: NFCNDEFPayload) -> String? {
        guard record.typeNameFormat == .nfcWellKnown, record.payload.count > 1 else { return nil }
        let prefixMap: [UInt8: String] = [
            0x00: "",
            0x01: "http://www.",
            0x02: "https://www.",
            0x03: "http://",
            0x04: "https://"
        ]
        let prefixCode = record.payload.first!
        let uriBody = record.payload.dropFirst()
        let prefix = prefixMap[prefixCode] ?? ""
        let uri = prefix + (String(data: uriBody, encoding: .utf8) ?? "")
#if !APPCLIP
        logInfo("===== NFC read parseURI success: \(uri)")
#endif
        return uri
    }
    
    // 将 NFCNDEFMessage 中的第二个 record 序列化为 LXNFCCardPayloadModel
    private static func parseLXNFCPayload(from record: NFCNDEFPayload) -> LXNFCCardPayloadModel? {
        guard record.typeNameFormat == .nfcExternal,
              record.payload.count >= 36 else {
#if !APPCLIP
            logInfo("===== NFC read parseLXNFCPayload fail data invalid")
#endif
            return nil
        }
        let data = record.payload
        let serialNumber = data.subdata(in: 0..<16)
        let encryptStatus = data.subdata(in: 16..<17)
        let errorCode = data.subdata(in: 17..<18)
        let randomCode = data.subdata(in: 18..<34)
        let crcCode = data.subdata(in: 34..<36)
        let model = LXNFCCardPayloadModel(
            serialNumber: serialNumber,
            encryptStatus: encryptStatus,
            errorCode: errorCode,
            randomCode: randomCode,
            crcCode: crcCode
        )
#if !APPCLIP
        logInfo("===== NFC read parseLXNFCPayload success: \(model)")
#endif
        return model
    }
    
    // 校验读取到的 crcCode 是否合法
    private static func isCRCCodeValid (model: LXNFCCardPayloadModel?) -> Bool {
        guard let model = model else { return false }
        let headData = model.serialNumber + model.encryptStatus + model.errorCode + model.randomCode
        let crcData = LXAesCipherHelper.crc16ModbusTable(data: headData.bytes).data
        return crcData == model.crcCode
    }
    
    // 根据读取到的数据中返回的错误码 errorCode 来映射成 LXNFCReadResultCode
    private static func getReadResultCode (_ model: LXNFCCardPayloadModel) -> LXNFCReadResultCode {
        let errorCode = model.errorCode
        let errorCodeStr = errorCode.hexString
#if !APPCLIP
        logInfo("===== NFC read 成功！！！！，加密状态：\(model.encryptStatus[0])，错误码：\(errorCodeStr)")
#endif
        
        switch errorCode {
        case LXNFCReadErrorData.no_error :
            return .nfc_read_success
        case LXNFCReadErrorData.sn_error :
            return .nfc_read_error(.sn_invalid)
        case LXNFCReadErrorData.pw_error :
            return .nfc_read_error(.pw_invalid)
        case LXNFCReadErrorData.crc_error :
            return .nfc_read_error(.crc_verify_fail)
        case LXNFCReadErrorData.secretKey_exist :
            return .nfc_read_error(.secretKey_exist)
        case LXNFCReadErrorData.secretKey_not_exist :
            return .nfc_read_error(.secretKey_not_exist)
        default:
            return .nfc_read_result_unknow
        }
    }
    
    // 读取出数据后增加本地日志记录读取到的内容
    private static func writeReadLogToLocal (_ parsedModel: LXNFCParsedNDEFMsgModel) {
        // 编码成 JSON
        var jsonString = ""
        if let jsonData = try? JSONEncoder().encode(parsedModel),
           let jsonStr = String(data: jsonData, encoding: .utf8) {
#if !APPCLIP
            logInfo("===== NFC read JSON: \(jsonString)")
#endif
            jsonString = jsonStr
        }
        
        // 将 json 字符串转成 model
        if let jsonData = jsonString.data(using: .utf8) {
            do {
                _ = try JSONDecoder().decode(LXNFCParsedNDEFMsgModel.self, from: jsonData)
            } catch {
#if !APPCLIP
                logInfo("===== NFC read 解析失败: \(error)")
#endif
            }
        } else {
#if !APPCLIP
            logInfo("===== NFC read 字符串转 Data 失败")
#endif
        }
    }
}
