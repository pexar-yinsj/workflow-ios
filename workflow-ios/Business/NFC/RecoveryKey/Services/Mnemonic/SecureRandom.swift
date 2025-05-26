//
//  SecureRandom.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/22.
//

import Security

enum SecureRandom {
    static func bytes(size: Int) throws -> [UInt8] {
        var buffer = [UInt8](repeating: 0, count: size)
        let result = SecRandomCopyBytes(kSecRandomDefault, size, &buffer)
        if result == errSecSuccess {
            return buffer
        } else {
            throw NSError(domain: "SecureRandomError", code: Int(result), userInfo: [NSLocalizedDescriptionKey: "Unable to generate secure random bytes"])
        }
    }
}
