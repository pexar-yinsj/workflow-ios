//
//  LXNFCCardReader.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

import Foundation
import CoreNFC

class LXNFCCardReader: NSObject {
    
    private static let lexarSSDIdntifier = "com.lexar.mall" // Lexar SSD 的标识
    
    // 从 NFCNDEFTag 读取出 LXNFCParsedNDEFMsgModel
    public static func readNFCTag (tag: NFCNDEFTag?,
                                   completion: @escaping ((LXNFCParsedNDEFMsgModel?, LXNFCSessionResultState?) -> Void)){
        guard let tag = tag else {
            completion(nil, .nfc_invalidData)
            return
        }
        tag.queryNDEFStatus(completionHandler: { (ndefStatus: NFCNDEFStatus, capacity: Int, error: Error?) in
            guard ndefStatus == .readWrite else {
                logInfo("===== NFC read NDEFStatus is not readWrite.")
                completion(nil, .nfc_invalidData)
                return
            }
            
            if let error = error {
                // 如果 tag 对应的 session 断开了，这里会有 error
                logInfo("===== NFC read 状态错误：\(error.localizedDescription)")
                completion(nil, .nfc_invalidData)
                return
            }
            
            tag.readNDEF(completionHandler: { (message: NFCNDEFMessage?, error: Error?) in
                if nil != error ||
                    nil == message ||
                    !isLexarSSD(message) {
                    logInfo("===== NFC read Fail to read NDEF from tag.")
                    completion(nil, .nfc_invalidData)
                    return
                }
                
                if let parsedModel = self.parseNDEFMessage(message ?? NFCNDEFMessage(records: [])),
                   let payloadModel = parsedModel.lxnfcPayload,
                   payloadModel.encryptStatus.count == 1 {
                    // 编码成 JSON
                    var jsonString = ""
                    if let jsonData = try? JSONEncoder().encode(parsedModel),
                       let jsonStr = String(data: jsonData, encoding: .utf8) {
                        logInfo("===== NFC read JSON: \(jsonString)")
                        jsonString = jsonStr
                    }
                    
                    // 将 json 字符串转成 model
                    if let jsonData = jsonString.data(using: .utf8) {
                        do {
                            _ = try JSONDecoder().decode(LXNFCParsedNDEFMsgModel.self, from: jsonData)
                        } catch {
                            logInfo("===== NFC read 解析失败: \(error)")
                        }
                    } else {
                        logInfo("===== NFC read 字符串转 Data 失败")
                    }
                    let state = (payloadModel.encryptStatus[0] == 1) ? LXNFCSessionResultState.nfc_encrypted : LXNFCSessionResultState.nfc_unencrypted
                    let errorCodeStr = payloadModel.errorCode.hexString
                    logInfo("===== NFC read 成功！！！！，加密状态：\(payloadModel.encryptStatus[0])，错误码：\(errorCodeStr)")
                    completion(parsedModel, state)
                } else {
                    completion(nil, .nfc_invalidData)
                    return
                }                
            })
        })
    }
        
    // 判断是否为 Lexar 的 SSD
    public static func isLexarSSD(_ msg: NFCNDEFMessage?) -> Bool {
        guard let message = msg, message.records.count == 3 else {
            logInfo("===== NFC read is not lexar SSD 1")
            return false
        }
        let record = message.records[2]
        
        if record.typeNameFormat == .nfcExternal,
           let identifier = String(data: record.payload, encoding: .utf8),
           identifier == lexarSSDIdntifier  {
            logInfo("===== NFC read is lexar SSD")
            return true
        } else {
            logInfo("===== NFC read is not lexar SSD 2")
            return false
        }
    }
    
    // 将扫描 SSD 接收到的 NFCNDEFMessage 序列化为 LXNFCParsedNDEFMsgModel
    private static func parseNDEFMessage(_ message: NFCNDEFMessage) -> LXNFCParsedNDEFMsgModel? {
        guard message.records.count == 3 else {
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
            logInfo("===== NFC read parseNDEFMessage success")
            return LXNFCParsedNDEFMsgModel(uriRecord: uriRecord,
                                           lxnfcPayload: lxnfcPayload,
                                           androidPackage: androidPackage)
        } else {
            logInfo("===== NFC read parseNDEFMessage fail")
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
        logInfo("===== NFC read parseURI success: \(uri)")
        return uri
    }
    
    // 将 NFCNDEFMessage 中的第二个 record 序列化为 LXNFCCardPayloadModel
    private static func parseLXNFCPayload(from record: NFCNDEFPayload) -> LXNFCCardPayloadModel? {
        guard record.typeNameFormat == .nfcExternal,
              record.payload.count >= 36 else {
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
        
        logInfo("===== NFC read parseLXNFCPayload success: \(model)")
        return model
    }
}
