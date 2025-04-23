//
//  LXAPIConstants.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

import Foundation

/// API 环境定义
enum APIEnvironment: String {
    case debug = "Debug"
    case staging = "Staging"
    case release = "Release"

    var baseURL: String {
        switch self {
        case .debug:
            return "https://digitalframe-test.pexar.com" // 本地调试环境
        case .staging:
            return "https://digitalframe-test.pexar.com" // 测试环境
        case .release:
            return "https://m.lexar.com" // 正式环境
        }
    }
}

/// API 常量定义
struct LXAPIConstants {
    /// 当前环境配置
    static let environment: APIEnvironment = {
        #if DEBUG
        return .debug
        #elseif STAGING
        return .staging
        #else
        return .release
        #endif
    }()

    /// 当前 Base URL
    static var baseURL: String {
        return environment.baseURL
    }

    /// 接口路径
    struct Endpoints {

        // MARK: - App More
        struct More {
            // 获取更多页面的数据信息
            static let getMorePageInfo = LXAPIEndpoint(path: "/lexar/api/appmanager/app/more", method: .get)
        }
        
    }
}
