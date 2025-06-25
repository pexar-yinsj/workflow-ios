//
//  LXAPIConstants.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

import Foundation

struct LXAppBaseURL {
    #if DOMESTIC
    static let lx_test = "https://rmac-test.lexar.com"
    static let lx_production = "https://rmac.lexar.com"
    #else // INTERNATIONAL
    static let lx_test = "https://digitalframe-test.pexar.com"
    static let lx_production = "https://m.lexar.com"
    #endif
}

/// API 环境定义
enum APIEnvironment: String {
    case debug = "Debug"
    case testflight = "Testflight"
    case release = "Release"

    var baseURL: String {
        switch self {
        case .debug:
            return LXAppBaseURL.lx_test // 本地调试环境
        case .testflight:
            return LXAppBaseURL.lx_test // 测试环境
        case .release:
            return LXAppBaseURL.lx_production // 正式环境
        }
    }
}

/// API 常量定义
struct LXAPIConstants {
    static let k_LXSelectedEnvironmentBaseURL = "LXSelectedEnvironmentBaseURL"
    
    /// 当前环境配置
    static let environment: APIEnvironment = {
        #if DEBUG
        return .debug
        #else
        if let appStoreReceiptURL = Bundle.main.appStoreReceiptURL?.lastPathComponent {
            if appStoreReceiptURL == "sandboxReceipt" {
                // TestFlight 包
                return .testflight
            }
        }
        return .release
        #endif
    }()

    /// 当前 Base URL
    static var baseURL: String {
        if environment == .release {
            return environment.baseURL
        } else {
            guard let currentBaseURL = UserDefaults.standard.string(forKey: k_LXSelectedEnvironmentBaseURL) else {
                return environment.baseURL
            }
            return currentBaseURL
        }
    }
    
    /// 切换 Base URL
    static func switchToEnvironment(_ env: String?) {
        guard environment != .release, let currentBaseURL = env else { return }
        UserDefaults.standard.set(currentBaseURL, forKey: k_LXSelectedEnvironmentBaseURL)
        UserDefaults.standard.synchronize()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            exit(0)
        }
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
