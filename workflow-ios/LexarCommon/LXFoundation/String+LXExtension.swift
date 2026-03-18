//
//  String+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2024/12/23.
//

import CoreFoundation
import Foundation
import UIKit

extension Optional where Wrapped == String {
    /// 判断字符串是否为 nil 或为空白字符
    var isNilOrEmpty: Bool {
        guard let unwrapped = self else {
            return true
        }
        return unwrapped.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

extension String {
    /// 去除字符串首尾的空格和换行符
    func trimmingFirstAndLastSpacesAndNewlines() -> String {
        return self.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    /// 将数字转换成字符串，从右往左每隔三个字符添加一个逗号，如 12345 会转换为 "12,345"
    static func formatNumberWithCommas(_ number: Int?) -> String {
        guard let number = number else {
            return ""
        }
        
        let numberFormatter = NumberFormatter()
        numberFormatter.numberStyle = .decimal
        return numberFormatter.string(from: NSNumber(value: number)) ?? ""
    }
    
    /// 判断字符串是否是可被 WebView 打开的 URL（仅 http / https）
    var lx_isValidWebURL: Bool {
        guard let url = URL(string: self),
              let scheme = url.scheme?.lowercased(),
              (scheme == "http" || scheme == "https") else {
            return false
        }
        return true
    }
}

extension String {
    /// 将传入的磁盘大小 btye 转换为 KB、GB、TB 的字符串返回
    static func formatDiskSizeToString(_ bytes: Int64?) -> String {
        guard let bytes = bytes, bytes >= 0 else {
            return "Invalid size"
        }
        
        let units = ["B", "KB", "MB", "GB", "TB"]
        var size = Double(bytes)
        var index = 0
        
        while size >= 1024 && index < units.count - 1 {
            size /= 1024
            index += 1
        }
        
        return String(format: "%.2f %@", size, units[index])
    }
    
    /// 十进制：与 Files 更一致（GB/TB）
    static func formatDiskSizeToStringDecimal(_ bytes: Int64?) -> String {
        guard let bytes = bytes, bytes >= 0 else { return "Invalid size" }

        let units = ["B", "KB", "MB", "GB", "TB"]
        var size = Double(bytes)
        var index = 0

        while size >= 1000 && index < units.count - 1 {
            size /= 1000
            index += 1
        }

        return String(format: "%.2f %@", size, units[index])
    }
}

extension String {
    /// 给一个完整的字符串中的部分字符加粗
    func boldSubstring(substring: String?, normalFontSize: CGFloat, boldFontSize: CGFloat, color: UIColor) -> NSMutableAttributedString {
        // 确保 substring 非空且存在于完整字符串中
        guard let substring = substring, !substring.isEmpty, self.contains(substring) else {
            return NSMutableAttributedString(string: self, attributes: [.font: UIFont.systemFont(ofSize: normalFontSize), .foregroundColor: color])
        }
        
        let attributedString = NSMutableAttributedString(string: self, attributes: [.font: UIFont.systemFont(ofSize: normalFontSize), .foregroundColor: color])
        let boldFont = UIFont.boldSystemFont(ofSize: boldFontSize)
        
        // 遍历所有出现的位置并加粗
        var searchRange = NSRange(location: 0, length: self.utf16.count)
        while let foundRange = self.range(of: substring, options: .caseInsensitive, range: Range(searchRange, in: self)) {
            let nsRange = NSRange(foundRange, in: self)
            attributedString.addAttributes([.font: boldFont], range: nsRange)
            // 更新 searchRange，避免重复匹配相同位置
            searchRange = NSRange(location: nsRange.location + nsRange.length, length: self.utf16.count - (nsRange.location + nsRange.length))
        }
        
        return attributedString
    }
    
    /// 给一个完整的字符串中的部分字符加粗并添加下划线
    func boldAndUnderlineSubstring(substring: String?, normalFontSize: CGFloat, boldFontSize: CGFloat, color: UIColor) -> NSMutableAttributedString {
        // 确保 substring 非空且存在于完整字符串中
        guard let substring = substring, !substring.isEmpty, self.contains(substring) else {
            return NSMutableAttributedString(string: self, attributes: [.font: UIFont.systemFont(ofSize: normalFontSize), .foregroundColor: color])
        }
        
        let attributedString = NSMutableAttributedString(string: self, attributes: [.font: UIFont.systemFont(ofSize: normalFontSize), .foregroundColor: color])
        let boldFont = UIFont.boldSystemFont(ofSize: boldFontSize)
        
        // 遍历所有出现的位置并加粗
        var searchRange = NSRange(location: 0, length: self.utf16.count)
        while let foundRange = self.range(of: substring, options: .caseInsensitive, range: Range(searchRange, in: self)) {
            let nsRange = NSRange(foundRange, in: self)
            attributedString.addAttributes([.font: boldFont, .underlineStyle: NSUnderlineStyle.single.rawValue], range: nsRange)
            // 更新 searchRange，避免重复匹配相同位置
            searchRange = NSRange(location: nsRange.location + nsRange.length, length: self.utf16.count - (nsRange.location + nsRange.length))
        }
        
        return attributedString
    }
}

extension String {
    var fileURL: URL {
        return URL(fileURLWithPath: self)
    }
}

extension String {
    var pathExtension: String {
        let array = components(separatedBy: ".")
        guard array.count > 1 else {
            return ""
        }
        return array[array.count - 1]
    }

    var lastPathComponent: String {
        let array = components(separatedBy: "/")
        return array[array.count - 1]
    }

    var deletingPathExtension: String {
        guard let range = range(of: ".", options: String.CompareOptions.backwards, range: nil, locale: nil) else {
            return self
        }
        return String(prefix(upTo: range.lowerBound))
    }

    var deletingLastPathComponent: String {
        return (self as NSString).deletingLastPathComponent
    }

    var relativePath: String {
        guard let range = range(of: DocumentDirectory.path) else {
            return ""
        }
        return String(suffix(from: range.upperBound))
    }
}

extension String {
    public var urlParametersDecode: [String: String] {
        guard let string = self.components(separatedBy: "?").last else { return [:] }
        var parameters = [String: String]()
        string.components(separatedBy: "&").forEach { (keyValue) in
            let components = keyValue.components(separatedBy: "=")
            guard components.count == 2 else { return }
            parameters[components[0]] = components[1].removingPercentEncoding
        }
        return parameters
    }
}
