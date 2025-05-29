//
//  LXAesCipherHelper.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/28.
//

import Foundation
import CommonCrypto

class LXAesCipherHelper: NSObject {
    
    
    // MARK: - CRC16 (Modbus) 计算

    // 获取crc16的值
    public static func crc16ModbusTable(data: [UInt8]) -> [UInt8] {
        let table = crc16ModbusInitTable()
        var crc: UInt16 = 0xFFFF

        for byte in data {
            let index = UInt8((crc ^ UInt16(byte)) & 0xFF)
            crc = (crc >> 8) ^ table[Int(index)]
        }

        let swapped = (crc << 8) | (crc >> 8)
        return [UInt8((swapped >> 8) & 0xFF), UInt8(swapped & 0xFF)]
    }

    // MARK: - AES 加密 (ECB / NoPadding)
    
    // AES 加密
    public static func aesEncrypt(data: Data, key: Data) -> Data? {
        return crypt(data: data, key: key, operation: CCOperation(kCCEncrypt))
    }
    
    public static func aesDecrypt(data: Data, key: Data) -> Data? {
        return crypt(data: data, key: key, operation: CCOperation(kCCDecrypt))
    }
    
    // MARK: - Private Methods
    
    // 获取crc16的表
    private static func crc16ModbusInitTable() -> [UInt16] {
        var table = [UInt16](repeating: 0, count: 256)
        let polynomial: UInt16 = 0xA001

        for i in 0..<256 {
            var crc = UInt16(i)
            for _ in 0..<8 {
                if (crc & 0x0001) != 0 {
                    crc = (crc >> 1) ^ polynomial
                } else {
                    crc = crc >> 1
                }
            }
            table[i] = crc
        }

        return table
    }
    
    // AES 方法
    private static func crypt(data: Data, key: Data, operation: CCOperation) -> Data? {
        guard key.count == kCCKeySizeAES128 else {
            print("Key length must be 16 bytes (AES-128)")
            return nil
        }

        let outputLength = data.count + kCCBlockSizeAES128
        var outputBytes = [UInt8](repeating: 0, count: outputLength)
        var numBytesEncrypted = 0

        let status = key.withUnsafeBytes { keyBytes in
            data.withUnsafeBytes { dataBytes in
                CCCrypt(
                    operation,
                    CCAlgorithm(kCCAlgorithmAES),
                    CCOptions(kCCOptionECBMode),
                    keyBytes.baseAddress,
                    key.count,
                    nil,
                    dataBytes.baseAddress,
                    data.count,
                    &outputBytes,
                    outputLength,
                    &numBytesEncrypted
                )
            }
        }

        if status == kCCSuccess {
            return Data(bytes: outputBytes, count: numBytesEncrypted)
        } else {
            print("AES \(operation == kCCEncrypt ? "encrypt" : "decrypt") failed with status: \(status)")
            return nil
        }
    }
}
