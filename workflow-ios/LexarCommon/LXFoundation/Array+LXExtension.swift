//
//  Array+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/28.
//

extension Array where Element == UInt8 {
    /// 将 [UInt8] 转换为 Data
    var data: Data {
        return Data(self)
    }
}
