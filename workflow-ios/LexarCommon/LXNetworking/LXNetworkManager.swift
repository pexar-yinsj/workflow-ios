//
//  LXNetworkManager.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

import Alamofire

class LXNetworkManager {
    static let shared = LXNetworkManager()

    private init() {}

    func request(
        endpoint: LXAPIEndpoint,
        parameters: [String: Any]? = nil,
        additionalHeaders: HTTPHeaders? = nil,
        completion: @escaping (Result<ResponseData, LXNetworkError>) -> Void
    ) {
        let url = LXAPIConstants.baseURL + endpoint.path
        var finalParameters = endpoint.defaultParameters ?? [:]
        if let params = parameters {
            finalParameters.merge(params) { _, new in new }
        }

        // 构造请求头
        let headers = buildHeaders(additionalHeaders)

        AF.request(
            url,
            method: endpoint.method,
            parameters: finalParameters,
            encoding: endpoint.method == .get ? URLEncoding.default : JSONEncoding.default,
            headers: headers
        ).validate().responseDecodable(of: LXBaseResponse.self) { response in
            self.logRequestDetails(endpoint: endpoint, parameters: finalParameters)
            self.logResponseDetails(endpoint: endpoint, response: response)

            switch response.result {
            case let .success(baseResponse):
                if baseResponse.isSuccess {
                    completion(.success(baseResponse.data ?? .null))
                } else {
                    completion(.failure(.businessError(code: baseResponse.code, message: baseResponse.msg)))
                }
            case let .failure(error):
                self.handleError(response: response, error: error, completion: completion)
            }
        }
    }

    private func buildHeaders(_ additionalHeaders: HTTPHeaders?) -> HTTPHeaders {
        var headers: HTTPHeaders = [
            "Content-Type": "application/json",
            "Accept": "application/json",
        ]

        // Add Authorization Token
        if let token = getAccessToken() {
            headers.add(name: "Authorization", value: "Bearer \(token)")
        }
        
        // Add Accept-Language header based on the device's language
        let languageCode = LXUtils.getLanguageCode() // Get the language code (e.g., "en", "zh")
        headers.add(name: "Accept-Language", value: languageCode)
//        headers.add(name: "Accept-Language", value: "en")
        logDebug("[Accept-Language] languageCode:\(languageCode)")
        
        // Device Information Headers
        headers.add(name: "x-device-type", value: LXUtils.getDeviceType()) // e.g., "iOS"
        headers.add(name: "x-device-model", value: LXUtils.getDeviceModel()) // e.g., "iPhone 15 Pro"
        headers.add(name: "x-os-version", value: LXUtils.getOSVersion()) // e.g., "iOS 15"
        
        // App Information Headers
        headers.add(name: "x-app-id", value: "pexar.mobile") // e.g., "pexar.mobile"
        headers.add(name: "x-bundle-id", value: LXUtils.getAppIdentifier()) // e.g., "com.lexar.pexar"
        headers.add(name: "x-app-version", value: LXUtils.getAppVersion()) // e.g., "1.1.169.12201669"
        
        // Time and Region Headers
        headers.add(name: "x-timezone", value: TimeZone.current.identifier) // e.g., "Asia/Shanghai"
        headers.add(name: "x-region", value: LXUtils.getRegion()) // e.g., "US"
        
        // Unique Identifiers
        headers.add(name: "x-device-id", value: LXUtils.getDeviceUUID()) // e.g., "aad1ea99b96304fc"
        headers.add(name: "x-request-id", value: UUID().uuidString) // Generate a unique 32-char request ID
        headers.add(name: "x-timestamp", value: "\(Int64(Date().timeIntervalSince1970 * 1000))") // 毫秒级时间戳
        headers.add(name: "x-nonce", value: String(format: "%06d", Int.random(in: 100000...999999))) // 6-digit random number
        
        if let additional = additionalHeaders {
            additional.forEach { header in
                headers.add(name: header.name, value: header.value)
            }
        }
        
        return headers
    }

    private func handleError(
        response: AFDataResponse<LXBaseResponse>,
        error: AFError,
        completion: (Result<ResponseData, LXNetworkError>) -> Void
    ) {
        if let statusCode = response.response?.statusCode {
            if statusCode >= 400, statusCode < 500 {
                completion(.failure(.serverError(statusCode: statusCode, message: "Client error.")))
            } else if statusCode >= 500 {
                completion(.failure(.serverError(statusCode: statusCode, message: "Server error.")))
            }
        } else if error.isSessionTaskError {
            let errorCode = (error.underlyingError as? URLError)?.code.rawValue ?? -1
            completion(.failure(.noInternet(errorCode: errorCode)))
        } else if error.isResponseSerializationError {
            completion(.failure(.invalidResponse))
        } else {
            completion(.failure(.unknown))
        }
    }

    func logRequestDetails(endpoint: LXAPIEndpoint, parameters: [String: Any]) {
        logDebug("[Request Endpoint]: \(endpoint.path)")
        logDebug("[Request Parameters]: \(parameters)")
    }

    func logResponseDetails<T>(endpoint: LXAPIEndpoint, response: DataResponse<T, AFError>) {
        logDebug("[Response Endpoint]: \(endpoint.path)")

        if let data = response.data, let body = String(data: data, encoding: .utf8) {
            logDebug("[Response Body]: \(body)")
        }

        if let error = response.error {
            logDebug("[Error]: \(error)")
        }

        if let statusCode = response.response?.statusCode {
            logDebug("[Status Code]: \(statusCode)")
        }
    }

    // MARK: - Token Management

    func saveTokens(accessToken: String, refreshToken: String) {
        UserDefaults.standard.set(accessToken, forKey: "AccessToken")
        UserDefaults.standard.set(refreshToken, forKey: "RefreshToken")
        print("[NetworkManager] Access and refresh tokens saved.")
    }

    func getAccessToken() -> String? {
        return UserDefaults.standard.string(forKey: "AccessToken")
    }

    func getRefreshToken() -> String? {
        return UserDefaults.standard.string(forKey: "RefreshToken")
    }

    func clearAccessToken() {
        UserDefaults.standard.removeObject(forKey: "AccessToken")
    }

    func clearTokens() {
        UserDefaults.standard.removeObject(forKey: "AccessToken")
        UserDefaults.standard.removeObject(forKey: "RefreshToken")
    }
}

//MAEK: - 请求地址
extension LXNetworkManager {
    
}
