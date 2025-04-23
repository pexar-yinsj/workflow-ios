//
//  LXBaseService.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

import Foundation

class LXBaseService {
    
    /// 通用错误处理
    func handleError<T>(
        _ error: LXNetworkError,
        onRetry: (() -> Void)? = nil,
        completion: @escaping (Result<T, LXNetworkError>) -> Void
    ) {
        switch error {
        case .noInternet:
            print("No internet connection.")
        case .timeout:
            print("Request timed out.")
        case .invalidResponse:
            print("Invalid server response.")
        case .serverError(let statusCode, let message):
            print("Server error: \(statusCode) - \(message ?? "No message")")
        case .businessError(let code, let message):
            print("Business error: \(code) - \(message ?? "No message")")
            switch code {
            case LXErrorCode.ACCESS_TOKEN_EXPIRED:
                print("Access Token issue. Please log in again.")
                return
            default:
                break
            }
        case .unknown:
            print("Unknown error occurred.")
        }
        completion(.failure(error))
    }
    
    /// 通用响应处理
    func handleResponse<T: Decodable>(
        responseData: ResponseData,
        completion: @escaping (Result<T, LXNetworkError>) -> Void
    ) {
        print("Raw response data type: \(type(of: responseData))")
        print("Raw response data: \(responseData)")

        // 直接尝试解码为目标类型
        if let decodedData: T = responseData.decode() {
            completion(.success(decodedData))
        } else {
            print("Failed to decode response data: \(responseData)")
            completion(.failure(.invalidResponse))
        }
    }
    
    /// 处理空响应数据
    func handleEmptyResponse(
        responseData: ResponseData,
        completion: @escaping (Result<Void, LXNetworkError>) -> Void
    ) {
        completion(.success(()))
    }
}
