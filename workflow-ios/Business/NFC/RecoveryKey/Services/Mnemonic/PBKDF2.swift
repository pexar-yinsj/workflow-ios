//
//  PBKDF2.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/22.
//

import Foundation
import CommonCrypto

enum PBKDF2 {
    enum Hash {
        case sha256
        case sha512
        
        var algorithm: CCPBKDFAlgorithm {
            return CCPBKDFAlgorithm(kCCPBKDF2)
        }
        
        var prf: CCPseudoRandomAlgorithm {
            switch self {
            case .sha256: return CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256)
            case .sha512: return CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA512)
            }
        }
    }
    
    static func derive(
        type: Hash = .sha512,
        password: [UInt8],
        salt: [UInt8],
        keyByteCount: Int = 64,
        rounds: Int = 2048
    ) throws -> [UInt8] {
        var derivedKey = [UInt8](repeating: 0, count: keyByteCount)
        let result = CCKeyDerivationPBKDF(
            type.algorithm,
            String(bytes: password, encoding: .utf8)!,
            password.count,
            salt,
            salt.count,
            type.prf,
            UInt32(rounds),
            &derivedKey,
            keyByteCount
        )
        
        if result != kCCSuccess {
            throw NSError(domain: "PBKDF2Error", code: Int(result), userInfo: nil)
        }
        
        return derivedKey
    }
}
