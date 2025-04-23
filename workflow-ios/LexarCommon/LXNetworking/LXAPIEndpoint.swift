//
//  LXAPIEndpoint.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

import Alamofire

struct LXAPIEndpoint {
    let path: String
    let method: HTTPMethod
    let defaultParameters: [String: Any]?

    init(path: String, method: HTTPMethod, defaultParameters: [String: Any]? = nil) {
        self.path = path
        self.method = method
        self.defaultParameters = defaultParameters
    }
}
