//
//  LXNFCCardStore.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/11.
//

import Foundation

class LXNFCCardStore {
    static let shared = LXNFCCardStore()
    private let appGroupID = "group.lexar.workflow-ios"
    private let cardsKey = "lxnfccard_sn_list"
    private let defaultCardKey = "lxnfccard_default"
    private let secretKeyPrefix = "secret_key_"  // 存储 secret_key 的前缀

    private var userDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    // MARK: - 单个 LXNFCCardModel 的增删改查

    func saveCard(_ card: LXNFCCardModel) -> Bool {
        do {
            var cards = loadAllCards()
            if let index = cards.firstIndex(of: card) {
                cards[index] = card.withoutSecretKey() // 存储时去掉 secret_key
            } else {
                cards.append(card.withoutSecretKey())
            }
            try saveAllCards(cards)

            // 单独加密存储 secret_key
            if let secretKeyData = card.secret_key {
                try saveSecretKey(secretKeyData, for: card.serialNumber)
            } else {
                removeSecretKey(for: card.serialNumber)
            }
            return true
        } catch {
#if !APPCLIP
            logInfo("NFC save error: \(error)")
#endif
            return false
        }
    }

    func deleteCard(sn: String) -> Bool {
        do {
            var cards = loadAllCards()
            cards.removeAll { $0.serialNumber == sn }
            try saveAllCards(cards)
            removeSecretKey(for: sn)

            if getDefaultCard()?.serialNumber == sn {
                removeDefaultCard()
            }
            return true
        } catch {
#if !APPCLIP
            logInfo("NFC delete error: \(error)")
#endif
            return false
        }
    }

    func updateCard(sn: String, modify: (inout LXNFCCardModel) -> Void) -> Bool {
        guard var card = getCard(sn: sn) else { return false }
        modify(&card)
        return saveCard(card)
    }

    func getCard(sn: String) -> LXNFCCardModel? {
        let card = loadAllCards().first { $0.serialNumber == sn }
        if let card = card {
            let secretKeyData = try? loadSecretKey(for: card.serialNumber)
            let cardWithKey = card
            cardWithKey.secret_key = secretKeyData
            return cardWithKey
        }
        return nil
    }

    func getAllCards() -> [LXNFCCardModel] {
        let cards = loadAllCards()
        for i in 0..<cards.count {
            if let secretKeyData = try? loadSecretKey(for: cards[i].serialNumber) {
                cards[i].secret_key = secretKeyData
            }
        }
        return cards
    }

    // MARK: - Default Card

    func setDefaultCard(sn: String) -> Bool {
        guard let userDefaults = userDefaults else {
#if !APPCLIP
            logInfo("Failed to set default card: UserDefaults is nil")
#endif
            return false
        }
        userDefaults.set(sn, forKey: defaultCardKey)
        return true
    }

    func getDefaultCard() -> LXNFCCardModel? {
        guard let serial = userDefaults?.string(forKey: defaultCardKey) else { return nil }
        return getCard(sn: serial)
    }

    func removeDefaultCard() {
        userDefaults?.removeObject(forKey: defaultCardKey)
    }

    // MARK: - Private helpers

    private func saveAllCards(_ cards: [LXNFCCardModel]) throws {
        let cardsWithoutKeys = cards.map { $0.withoutSecretKey() }
        let data = try JSONEncoder().encode(cardsWithoutKeys)
        userDefaults?.set(data, forKey: cardsKey)
    }

    private func loadAllCards() -> [LXNFCCardModel] {
        guard let data = userDefaults?.data(forKey: cardsKey),
              let cards = try? JSONDecoder().decode([LXNFCCardModel].self, from: data) else {
            return []
        }
        return cards
    }

    // MARK: - secret_key 存储
    
    private func secretKeyUserDefaultsKey(for serialNumber: String) -> String {
        return secretKeyPrefix + serialNumber
    }
    
    private func saveSecretKey(_ keyData: Data, for serialNumber: String) throws {
        let encrypted = try AESGCMHelper.encrypt(keyData)
        userDefaults?.set(encrypted, forKey: secretKeyUserDefaultsKey(for: serialNumber))
    }
    
    private func loadSecretKey(for serialNumber: String) throws -> Data? {
        guard let encrypted = userDefaults?.data(forKey: secretKeyUserDefaultsKey(for: serialNumber)) else { return nil }
        let decrypted = try AESGCMHelper.decrypt(encrypted)
        return decrypted
    }
    
    private func removeSecretKey(for serialNumber: String) {
        userDefaults?.removeObject(forKey: secretKeyUserDefaultsKey(for: serialNumber))
    }
}

extension LXNFCCardModel {
    // 返回一个去掉 secret_key 的副本，用于存储
    func withoutSecretKey() -> LXNFCCardModel {
        let copy = LXNFCCardModel()
        copy.serialNumber = self.serialNumber
        copy.create_time = self.create_time
        copy.card_name = self.card_name
        copy.secret_key = nil
        return copy
    }
}
