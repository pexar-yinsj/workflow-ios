//
//  LXBaseRequest.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

class LXBaseRequest: LXBaseModel {
    // MARK: - Properties
    var headers: [String: String] = [:]

    // MARK: - Initializers
    required init() {
        super.init()
    }

    init(headers: [String: String]) {
        self.headers = headers
        super.init()
    }
    
    required init(from decoder: any Decoder) throws {
        fatalError("init(from:) has not been implemented")
    }
    
    // MARK: - Header Management
    func addHeader(key: String, value: String) {
        headers[key] = value
    }

    func addHeaders(_ additionalHeaders: [String: String]) {
        headers.merge(additionalHeaders) { (_, new) in new }
    }
}
