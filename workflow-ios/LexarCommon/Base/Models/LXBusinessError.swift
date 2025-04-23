//
//  LXBusinessError.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

import Foundation

struct LXErrorCode {
    static let ACCESS_TOKEN_EXPIRED = 1001  // Access Token过期，请重新登录
}


struct LXBusinessError: Error {
    let errorCode: Int
    let errorMsg: String

    static let defaultMessage = "网络异常，请稍后再试。" // 统一默认错误消息

    init(errorCode: Int, errorMsg: String? = nil) {
        self.errorCode = errorCode
        self.errorMsg = errorMsg ?? LXBusinessError.defaultMessage
    }

    static func fromCode(_ code: Int, errorMsg: String?) -> LXBusinessError {
        return LXBusinessError(errorCode: code, errorMsg: errorMsg)
    }
}
