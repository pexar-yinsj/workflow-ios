//
//  MnemonicTool.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/22.
//

import Foundation
import CommonCrypto
import CryptoKit

/**
 助记词相关的工具类
 */
public struct MnemonicTool: Equatable, Hashable {
    
    public enum Error: Swift.Error {
        case invalidMnemonic
        case invalidStrengthSize
        case invalidEntropy
    }
    
    public let entropy: [UInt8]
    
    
    public init(strength: Int = 128) throws {
        guard strength >= 32, strength <= 256, strength % 32 == 0 else {
            throw Error.invalidStrengthSize
        }
        try self.init(entropy: SecureRandom.bytes(size: strength / 8))
    }
    
    public init(mnemonic: [String], wordlist: MnemonicWordList = .english) throws {
        try self.init(entropy: Self.generateSecretKeyWithRecoveryKey(mnemonic, wordlist: wordlist))
    }
    
    public init(entropy: [UInt8]) throws {
        guard entropy.count > 0, entropy.count <= 32, entropy.count % 4 == 0 else {
            throw Error.invalidEntropy
        }
        self.entropy = entropy
    }
    
    // Generate Mnemonic Phrase
    public func mnemonic(wordlist: MnemonicWordList = .english) -> [String] {
        return try! Self.generateRecoveryKeyWithSecretKey(entropy, wordlist: wordlist)
    }
    
    // Generate BIP39 Seed
    public func seed(password: String = "", wordlist: MnemonicWordList = .english) -> [UInt8] {
        let mnemonic = Array(self.mnemonic(wordlist: wordlist).joined(separator: " ").utf8)
        let salt = Array((LXRecoveryKeyService.SALT_KEY + password).utf8)
        return try! PBKDF2.derive(type: .sha512, password: mnemonic, salt: salt)
    }
    
    // Check is mnemonic phrase valid
    public static func isValid(phrase: [String], wordlist: MnemonicWordList = .english) -> Bool {
        do {
            let _ = try Self.generateSecretKeyWithRecoveryKey(phrase, wordlist: wordlist)
            return true
        } catch {
            return false
        }
    }
    
    /**
     利用密钥字节数组生成助记词

      - Parameters:
         - entropy: 密钥字节数组
      - Returns: 生成的助记词
     */
    public static func generateRecoveryKeyWithSecretKey(_ secretKey: [UInt8], wordlist: MnemonicWordList = .english) throws -> [String] {
        let (checksum, csBits) = try Self.calculateChecksumBits(secretKey)
        var bytes = [UInt8]()
        bytes.reserveCapacity(secretKey.count + 1)
        bytes.append(contentsOf: secretKey)
        bytes.append(checksum << (8 - csBits))
        
        var phrase = [String]()
        phrase.reserveCapacity((bytes.count * 8 + csBits) / 11)
        
        var hBits = (UInt16(bytes[0]) << 3), hBitsCount: UInt8 = 8
        bytes.withUnsafeBufferPointer { ptr in
            for byte in ptr.suffix(from: 1) {
                let remainderBitsCount = Int8(hBitsCount) - 3
                if remainderBitsCount >= 0 {
                    let index = hBits + (UInt16(byte) >> remainderBitsCount)
                    hBits = UInt16(byte << (8 - remainderBitsCount)) << 3
                    hBitsCount = UInt8(remainderBitsCount)
                    phrase.append(wordlist[index])
                } else {
                    hBits = hBits + (UInt16(byte) << abs(Int32(remainderBitsCount)))
                    hBitsCount += 8
                }
            }
        }
        
        return phrase
    }
    
    // Mnemonic Phrase -> Entropy Bytes
    /**
     利用助记词生成密钥字节数组

      - Parameters:
         - phrase: 助记词数组
      - Returns: 密钥字节数组
     */
    public static func generateSecretKeyWithRecoveryKey (_ phrase: [String], wordlist: MnemonicWordList = .english) throws -> [UInt8] {
        guard phrase.count > 0, phrase.count <= 24, phrase.count % 3 == 0 else {
            throw Error.invalidMnemonic
        }
        var hBits: UInt8 = 0, hBitsCount: UInt8 = 0
        var bytes = [UInt8]()
        bytes.reserveCapacity(Int((Float(phrase.count) * 10.99) / 8) + 1)
        for word in phrase {
            guard let index = wordlist[word] else { throw Error.invalidMnemonic }
            let remainderCount = hBitsCount + 3
            bytes.append(hBits + UInt8(index >> remainderCount))
            if remainderCount >= 8 {
                hBitsCount = remainderCount - 8
                bytes.append(UInt8(truncatingIfNeeded: index >> hBitsCount))
            } else {
                hBitsCount = remainderCount
            }
            hBits = UInt8(truncatingIfNeeded: index << (8 - hBitsCount))
        }
        if phrase.count < 24 { bytes.append(hBits) }
        let checksum = bytes.last!
        let entropy: [UInt8] = bytes.dropLast()
        let calculated = try MnemonicTool.calculateChecksumBits(entropy)
        guard checksum == (calculated.checksum << (8 - calculated.bits)) else {
            throw Error.invalidMnemonic
        }
        return entropy
    }
    
    // Calculate checksum
    public static func calculateChecksumBits(_ entropy: [UInt8]) throws -> (checksum: UInt8, bits: Int) {
        guard entropy.count > 0, entropy.count <= 32, entropy.count % 4 == 0 else {
            throw Error.invalidEntropy
        }
        
        let size = entropy.count / 4
        let hash = SHA256.hash(data: Data(entropy))
        let hashBytes = [UInt8](hash)
        let firstByte = hashBytes[0]
        let checksum = firstByte >> (8 - size)
        return (checksum, size)
    }
}
