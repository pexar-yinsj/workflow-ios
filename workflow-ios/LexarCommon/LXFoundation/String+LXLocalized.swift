//
//  String+LXLocalized.swift
//  workflow-ios
//
//  Created by Lexar on 2024/12/24.
//

import Foundation

extension String {
    /// 加载国际化语言的通用方法
    /// - Parameters:
    ///   - bundle: 指定的语言资源文件包，默认为主包
    ///   - tableName: 指定的 strings 文件名，默认为 `Localizable`
    ///   - defaultValue: 当 key 不存在时返回的默认值
    /// - Returns: 本地化字符串，如果 key 不存在则返回默认值或 key 本身
    func lx_localized(bundle: Bundle = Bundle.main as! Bundle, tableName: String = "Localizable", defaultValue: String? = nil) -> String {
        let localizedString = bundle.localizedString(forKey: self, value: nil, table: tableName)
        if localizedString == self, let fallback = defaultValue {
            return fallback // 返回指定默认值
        }
        return localizedString
    }
}
