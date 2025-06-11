//
//  LXNFCCardKeychainStore.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/2.
//

/**
 LXNFCCardKeychainStore 的设计思路：
 1. 通过 Keychain Sharing （对应 Keychain  Group）在  App 与 App Clip 共享 LXNFCCardModel 单个对象的增删改查
 2. 因为 Keychain 不支持枚举所有键，即不支持一次性获取所有的对象，所以这里还需要使用 App Group 的 UserDefaults(suiteName: "group.xxx") 来记录保存过的卡片列表，即 使用 UserDefaults(suiteName:) 共享一个 keyListKey，这样我们就可以：
        # 在每次添加/删除单个卡片时，同步更新这份 sn 序列号列表；
        # 读取所有卡片时，先遍历获取 sn 序列号列表，再从 Keychain 中读取每张卡片；
 */

// ====================== !!!: - 注意：以下代码请勿删除，保留作为 keychain 存储的方案 ========================================
// ====================== !!!: - 注意：以下代码请勿删除，保留作为 keychain 存储的方案 ========================================
// ====================== !!!: - 注意：以下代码请勿删除，保留作为 keychain 存储的方案 ========================================
/**
 import Foundation
 import Security

 class LXNFCCardKeychainStore {
     static let shared = LXNFCCardKeychainStore()
     private let service = "lexar.workflow-ios.nfccard"
     private let keychainGroup = "Y8HM6WR2DV.lexar.workflow-ios.sharedkeychain"  // TODO: - taco 确认这里是否要区分测试环境和生产环境。主 App 和 App Clip 需使用同一个 App Group ID
     private let userDefaults = UserDefaults(suiteName: "group.lexar.workflow-ios")! // 通过 App Group 来维护一个存储过的卡片 sn 序列号列表（因为 Keychain 本身 不支持枚举所有键）
     private let keyListKey = "lxnfccard_sn_list"
     private let defaultKey = "lxnfccard_default"

     private init() {}

     private func key(for sn: String) -> String {
         return "lxnfccard_\(sn)"
     }

     // MARK: - 单个 LXNFCCardModel 对应到 keychain 的增删查
     
     // 保存单个 LXNFCCardModel
     func save(_ card: LXNFCCardModel) -> Bool {
         do {
             let data = try JSONEncoder().encode(card)
             let key = key(for: card.serialNumber)
             let saved = saveToKeychain(data: data, forKey: key)
             if saved {
                 addSNToList(card.serialNumber) // 保存到 keychain 后将序列号同步到 UserDefaults 序列号列表
             }
             return saved
         } catch {
             logInfo("NFC save error: \(error)")
             return false
         }
     }

     // 通过序列号删除 keychain 中某个 LXNFCCardModel
     func delete(sn: String) -> Bool {
         let key = key(for: sn)
         let deleted = deleteFromKeychain(forKey: key)
         if deleted {
             removeSNFromList(sn)
         }
         return deleted
     }
     
     // 通过 sn 序列号更新某个 LXNFCCardModel
     /**
      调用举例：
      LXNFCCardKeychainStore.shared.update(sn: "1234567890") { card in
          card.card_name = "新名字"
          card.secret_key = Data([0x01, 0x02, 0x03])
      }
      */
     func update(sn: String, modify: (inout LXNFCCardModel) -> Void) -> Bool {
         guard var card = load(sn: sn) else { return false }
         modify(&card)
         return save(card)
     }

     // 通过序列号获取保存在 keychain 中的 LXNFCCardModel
     func load(sn: String) -> LXNFCCardModel? {
         let key = key(for: sn)
         guard let data = loadFromKeychain(forKey: key) else { return nil }
         return try? JSONDecoder().decode(LXNFCCardModel.self, from: data)
     }
     
     // MARK: - Load All
     
     func loadAll() -> [LXNFCCardModel] {
         getSNList().compactMap { load(sn: $0) }
     }

     // MARK: - Default Card
     
     func setDefault(sn: String) -> Bool {
         return saveToKeychain(data: Data(sn.utf8), forKey: defaultKey)
     }

     func getDefault() -> LXNFCCardModel? {
         guard let data = loadFromKeychain(forKey: defaultKey),
               let snString = String(data: data, encoding: .utf8)
         else {
             return nil
         }
         return load(sn: snString)
     }

     // MARK: - Private: SN List Handling
     
     private func getSNList() -> [String] {
         return userDefaults.array(forKey: keyListKey) as? [String] ?? []
     }

     private func saveSNList(_ list: [String]) {
         userDefaults.set(list, forKey: keyListKey)
     }

     private func addSNToList(_ sn: String) {
         var list = getSNList()
         if !list.contains(sn) {
             list.append(sn)
             saveSNList(list)
         }
     }

     private func removeSNFromList(_ sn: String) {
         var list = getSNList()
         if let index = list.firstIndex(of: sn) {
             list.remove(at: index)
             saveSNList(list)
         }
     }

     // MARK: - Keychain Helpers
     
     private func saveToKeychain(data: Data, forKey key: String) -> Bool {
         let query: [String: Any] = [
             kSecClass as String: kSecClassGenericPassword,
             kSecAttrService as String: service,
             kSecAttrAccount as String: key,
             kSecAttrAccessGroup as String: keychainGroup
         ]
         SecItemDelete(query as CFDictionary) // 避免重复插入

         var attributes = query
         attributes[kSecValueData as String] = data

         let status = SecItemAdd(attributes as CFDictionary, nil)
         return status == errSecSuccess
     }

     private func loadFromKeychain(forKey key: String) -> Data? {
         let query: [String: Any] = [
             kSecClass as String: kSecClassGenericPassword,
             kSecAttrService as String: service,
             kSecAttrAccount as String: key,
             kSecAttrAccessGroup as String: keychainGroup,
             kSecReturnData as String: true,
             kSecMatchLimit as String: kSecMatchLimitOne
         ]

         var dataTypeRef: AnyObject?
         let status = SecItemCopyMatching(query as CFDictionary, &dataTypeRef)

         guard status == errSecSuccess, let data = dataTypeRef as? Data else {
             return nil
         }
         return data
     }

     private func deleteFromKeychain(forKey key: String) -> Bool {
         let query: [String: Any] = [
             kSecClass as String: kSecClassGenericPassword,
             kSecAttrService as String: service,
             kSecAttrAccount as String: key,
             kSecAttrAccessGroup as String: keychainGroup
         ]
         let status = SecItemDelete(query as CFDictionary)
         return status == errSecSuccess
     }
 }
 */
// ====================== !!!: - 注意：以上代码请勿删除，保留作为 keychain 存储的方案 ========================================
// ====================== !!!: - 注意：以上代码请勿删除，保留作为 keychain 存储的方案 ========================================
// ====================== !!!: - 注意：以上代码请勿删除，保留作为 keychain 存储的方案 ========================================
