//
//  String+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2024/12/23.
//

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
    /// 将数字转换成字符串，从右往左每隔三个字符添加一个逗号，如 12345 会转换为 "12,345"
    static func formatNumberWithCommas(_ number: Int?) -> String {
        guard let number = number else {
            return ""
        }
        
        let numberFormatter = NumberFormatter()
        numberFormatter.numberStyle = .decimal
        return numberFormatter.string(from: NSNumber(value: number)) ?? ""
    }
}
