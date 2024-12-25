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
