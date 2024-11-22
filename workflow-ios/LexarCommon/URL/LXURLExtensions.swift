//
//  LXURLExtensions.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/22.
//

import Foundation

extension URL {
    /// 修正路径以确保 URL 编码安全
    func normalizedPath() -> String {
        // 解码路径，处理已编码的字符
        let decodedPath = self.path.removingPercentEncoding ?? self.path
        // 确保路径中不包含多余的 "//"
        return decodedPath.replacingOccurrences(of: "//", with: "/")
    }
    
    /// 将路径转为合法 URL
    func safeURL() -> URL? {
        guard let encodedPath = self.path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else {
            return nil
        }
        return URL(string: "file://" + encodedPath)
    }
}
