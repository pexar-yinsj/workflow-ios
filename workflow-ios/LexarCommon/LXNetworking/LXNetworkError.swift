//
//  LXNetworkError.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

enum LXNetworkError: Error, CustomNSError {
    case noInternet(errorCode: Int)
    case timeout
    case invalidResponse
    case serverError(statusCode: Int, message: String?)
    case businessError(code: Int, message: String?)
    case unknown

    // ✅ 自定义本地化描述
    var localizedDescription: String {
        switch self {
        case .noInternet:
            return "No internet connection. Please try again."
        case .timeout:
            return "Request timed out. Please try again later."
        case .invalidResponse:
            return "Invalid response from server."
        case .serverError(let statusCode, let message):
            return "Server error (Code: \(statusCode)): \(message ?? "Unknown error")"
        case .businessError(_, let message):
            return message ?? "Business error occurred."
        case .unknown:
            return "An unknown error occurred."
        }
    }
    
    // ✅ CustomNSError 实现
    static var errorDomain: String {
        return "com.lexar.pexar.network"
    }

    var errorCode: Int {
        switch self {
        case .noInternet(let errorCode): return errorCode
        case .timeout: return 10001
        case .invalidResponse: return 10002
        case .serverError(let statusCode, _): return statusCode
        case .businessError(let code, _): return code
        case .unknown: return -1
        }
    }

    var errorUserInfo: [String : Any] {
        return [NSLocalizedDescriptionKey: self.localizedDescription]
    }
}
