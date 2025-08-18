//
//  LexarDBCrypto.swift
//  Lexar
//
//  Created by Comic Zhang on 8/15/25.
//

import CryptoKit

enum LexarDBCrypto {
    private static let appMasterKeyData: Data = {
        let a = Data([0xA3,0x29,0x51,0x7B,0xC2,0xDE,0x10,0x44])
        let b = Data([0x5F,0x90,0x11,0x2E,0x73,0x4B,0xC7,0x6D])
        return a + b
    }()

    static func loadOrCreateDiskSalt(hiddenDBFolderURL: URL) throws -> Data {
        let url = hiddenDBFolderURL.appendingPathComponent(".dbsalt")
        if let d = try? Data(contentsOf: url), d.count >= 16 { return d }
        var bytes = [UInt8](repeating: 0, count: 16)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        let salt = Data(bytes)
        try salt.write(to: url, options: .atomic)
        return salt
    }

    static func appWidePassphrase(hiddenDBFolderURL: URL) throws -> Data {
        let salt = try loadOrCreateDiskSalt(hiddenDBFolderURL: hiddenDBFolderURL)
        let key = HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: appMasterKeyData),
            salt: salt,
            info: "lexar-db".data(using: .utf8)!,
            outputByteCount: 32)
        return key.withUnsafeBytes { Data($0) }
    }
}
