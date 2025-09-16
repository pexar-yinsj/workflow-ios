//
//  Data+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/27.
//

import Foundation

extension Data {
    // 将 data 转换成 hexString
    var hexString: String {
        self.map { String(format: "%02x", $0) }.joined()
    }
    
    // 将 data 转换成 asciiString
    var asciiString: String {
        // 去掉 Data 末尾的 0x00
        var trimmed = self
        while trimmed.last == 0 {
            trimmed.removeLast()
        }
        let str = String(data: trimmed, encoding: .ascii) ?? "<invalid ascii>"
        return str
    }
    
    // 将 data 转换成 utf8String
    var utf8String: String {
        String(data: self, encoding: .utf8) ?? "<invalid utf8>"
    }
}

extension Data {
    /// 将 Data 转换为 [UInt8]
    var bytes: [UInt8] {
        return [UInt8](self)
    }

    /// 初始化 Data from [UInt8]
    init(bytes: [UInt8]) {
        self.init(bytes)
    }
}
