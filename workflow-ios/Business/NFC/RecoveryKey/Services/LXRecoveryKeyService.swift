//
//  LXRecoveryKeyService.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

import Foundation
import CommonCrypto
import CryptoKit

class LXRecoveryKeyService {
    static let SALT_KEY = "mnemonic"    // 盐值
    static let SEED_ITERATIONS = 2048;  // 迭代次数
    static let SEED_KEY_SIZE = 512;     // 种子的长度
    static let SECRET_KEY_SIZE = 128    // 密钥的长度
    
    /**
     利用用户输入的密码生成密钥

      - Parameters：
         - password：用户输入的密码
      - Returns: 生成的密钥 Data
     */
    public static func generateSecretKeyWithPassWord (password: String) -> Data? {
        let salt = Array(LXRecoveryKeyService.SALT_KEY.utf8)
        let passwordData = Array(password.utf8)
        var derivedKey = [UInt8](repeating: 0, count: LXRecoveryKeyService.SECRET_KEY_SIZE / 8)
        let result = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2),
            password, passwordData.count,
            salt, salt.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
            UInt32(LXRecoveryKeyService.SEED_ITERATIONS),
            &derivedKey, derivedKey.count
        )
        
//        let hexString = derivedKey.map { String(format: "%02X", $0) }.joined()  // 可以转成 16 进制的字符串，如：用户输入的 135790 的密码对应生成的 16 进制字符串为 D66D790794B5A3A648925FD139EFE264
        return result == kCCSuccess ? derivedKey.data : nil
    }
    
    /**
     利用设置的密钥生成 12 个助记词的 LXRecoveryKeyModel

      - Returns：生成的 12 个助记词 LXRecoveryKeyModel
     */
    public static func generateRecoveryKeyModel (secretKey: [UInt8] = [] ) -> LXRecoveryKeyModel? {
        guard secretKey.count > 0 else { return nil }
        do {
            let mnemonicWords = try MnemonicTool.generateRecoveryKeyWithSecretKey(secretKey)
            return LXRecoveryKeyModel(items: mnemonicWords)
        } catch {
            logInfo("生成助记词出错: \(error)")
            return nil
        }
    }
    
    /**
     利用用户输入的 12 个助记词的 LXRecoveryKeyModel 生成密钥

      - Returns：生成的 12 个助记词 LXRecoveryKeyModel
     */
    public static func generateSecretKeyWithRecoveryModel (model: LXRecoveryKeyModel?) -> Data? {
        guard let wordsArray: [String] = model?.items, wordsArray.count > 0 else { return nil }
        do {
            let secretArr = try MnemonicTool.generateSecretKeyWithRecoveryKey(wordsArray)
            return secretArr.data
        } catch {
            logInfo("生成密钥出错: \(error)")
            return nil
        }
    }
    
    /**
     判断用户输入的助记词与密钥生成的助记词是否匹配
      - Parameters:
         - userInputModel：用户输入的助记词 model
         - originModel：密钥生成的助记词
      - Returns：不匹配的的助记词组成的数组（数组的元素为：用户输入的不匹配的单词下标和单词组成的元组）
     */
    public static func checkUserInputRecoveryKeyCompatibility (userInputModel: LXRecoveryKeyModel?, originModel: LXRecoveryKeyModel?) -> ([(index: Int, word: String?)]?) {
        var wrongWords: [(index: Int, word: String?)] = []
        guard let originRecoveryKeys = originModel?.items,
              originRecoveryKeys.count > 0,
              let userInputRecoveryKeys = userInputModel?.items,
              userInputRecoveryKeys.count > 0,
              originRecoveryKeys.count == userInputRecoveryKeys.count else {
            userInputModel?.items.enumerated().forEach { index, item in
                wrongWords.append((index, item))
            }
            return wrongWords
        }
        
        for (index, item) in userInputRecoveryKeys.enumerated() {
            let originInputItem = originRecoveryKeys[index]
            if (item.isEmpty || item == "") || !(originInputItem == item) {
                wrongWords.append((index, item))
            }
        }
        return wrongWords
    }
    
    /**
     判断用户输入的12 个助记词是否都存在于助记词词库中
      - Parameters:
         - userInputModel：用户输入的助记词 model
      - Returns：用户输入的12 个助记词是否都存在于助记词词库中，都存在则为 true，只要有一个不存在于词库中则为 false
     */
    public static func isUserInputRecoveryKeyAllInMnemonicList (userInputModel: LXRecoveryKeyModel?) -> Bool {
        guard let recoveryKeys = userInputModel?.items, recoveryKeys.count > 0 else {
            return false
        }
        let mnemonicList = MnemonicWordList.english
        let allValid = recoveryKeys.allSatisfy { word in
            mnemonicList[word] != nil
        }
        return allValid
    }
    
    
    /**
     判断用户准备粘贴的文案里是否包含 12 个助记词
      - Parameters:
         - userInputModel：用户输入的助记词 model
      - Returns：用户输入的12 个助记词是否都存在于助记词词库中，都存在则为 true，只要有一个不存在于词库中则为 false
     */
    public static func isUserPasteTextContainRecoveryKeyModel (toPateText: String?) -> (isValid: Bool, words: LXRecoveryKeyModel?) {
        guard let toPateText = toPateText else { return (false, nil) }
        // 找到中括号的范围
        guard let startRange = toPateText.range(of: "["),
              let endRange = toPateText.range(of: "]"),
              startRange.upperBound < endRange.lowerBound else {
            return (false, nil)
        }
        
        // 确保只有一个[和一个]
        let leftCount = toPateText.components(separatedBy: "[").count - 1
        let rightCount = toPateText.components(separatedBy: "]").count - 1
        guard leftCount == 1, rightCount == 1 else {
            return (false, nil)
        }
        
        // 获取中括号内的内容
        let inner = toPateText[startRange.upperBound..<endRange.lowerBound]
        let tokens = inner.split(separator: " ")
        guard tokens.count == 12 else {
            return (false, nil)
        }
        
        let strings = tokens.map(String.init)
        let model = LXRecoveryKeyModel(items: strings)
        let mnemonicList = MnemonicWordList.english
        let allValid = model.items.allSatisfy { word in
            mnemonicList[word] != nil
        }
        return (allValid, (allValid ? model : nil))
    }
}
