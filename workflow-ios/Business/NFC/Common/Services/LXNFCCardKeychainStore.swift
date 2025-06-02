//
//  LXNFCCardKeychainStore.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/2.
//

import Foundation
import Security

class LXNFCCardKeychainStore {
    static let shared = LXNFCCardKeychainStore()
    private let service = "com.example.myapp.nfccard"
    private let keychainGroup = "group.com.example.myapp.sharedkeychain"
    private let userDefaults = UserDefaults(suiteName: "group.com.example.myapp.sharedkeychain")!
    private let keyListKey = "lxnfccard_id_list"
    private let defaultKey = "lxnfccard_default"

    private init() {}

    private func key(for id: Int64) -> String {
        return "lxnfccard_\(id)"
    }

    // MARK: - Save
    func save(_ card: LXNFCCardModel) -> Bool {
        do {
            let data = try JSONEncoder().encode(card)
            let key = key(for: card.id)
            let saved = saveToKeychain(data: data, forKey: key)
            if saved {
                addIDToList(card.id)
            }
            return saved
        } catch {
            print("Encoding error: \(error)")
            return false
        }
    }

    // MARK: - Load
    func load(id: Int64) -> LXNFCCardModel? {
        let key = key(for: id)
        guard let data = loadFromKeychain(forKey: key) else { return nil }
        return try? JSONDecoder().decode(LXNFCCardModel.self, from: data)
    }

    // MARK: - Delete
    func delete(id: Int64) -> Bool {
        let key = key(for: id)
        let deleted = deleteFromKeychain(forKey: key)
        if deleted {
            removeIDFromList(id)
        }
        return deleted
    }

    // MARK: - Load All
    func loadAll() -> [LXNFCCardModel] {
        getIDList().compactMap { load(id: $0) }
    }

    // MARK: - Default Card
    func setDefault(id: Int64) -> Bool {
        let idString = String(id)
        return saveToKeychain(data: Data(idString.utf8), forKey: defaultKey)
    }

    func getDefault() -> LXNFCCardModel? {
        guard let data = loadFromKeychain(forKey: defaultKey),
              let idString = String(data: data, encoding: .utf8),
              let id = Int64(idString)
        else {
            return nil
        }
        return load(id: id)
    }

    // MARK: - Private: ID List Handling
    private func getIDList() -> [Int64] {
        return userDefaults.array(forKey: keyListKey) as? [Int64] ?? []
    }

    private func saveIDList(_ list: [Int64]) {
        userDefaults.set(list, forKey: keyListKey)
    }

    private func addIDToList(_ id: Int64) {
        var list = getIDList()
        if !list.contains(id) {
            list.append(id)
            saveIDList(list)
        }
    }

    private func removeIDFromList(_ id: Int64) {
        var list = getIDList()
        if let index = list.firstIndex(of: id) {
            list.remove(at: index)
            saveIDList(list)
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
        SecItemDelete(query as CFDictionary)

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
