//
//  LXNFCCardManager.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

import ObjectiveC

class LXNFCCardManager: NSObject {

    static let shared = LXNFCCardManager()
    var defaultCard: LXNFCCardModel?

    private override init() {}

    public func getAllNFCCardModels() -> [LXNFCCardModel] {
        var allCards = LXNFCCardStore.shared.getAllCards()
        allCards = allCards.sorted { $0.create_time < $1.create_time }
        for card in allCards {
            if isDefaultCard(card.serialNumber),
               let index = allCards.firstIndex(where: { $0.serialNumber == card.serialNumber }) {
                let defaultCard = allCards.remove(at: index)
                allCards.insert(defaultCard, at: 0)
            }
        }
        return allCards.count > 0 ? allCards : []
    }

    public func saveNewNFCCardModel(model: LXNFCCardModel?) -> (saveSuccess: Bool, msg: String?) {
        guard let newCard = model else { return (false, "Model is nil")}
        let allNFCCards = getAllNFCCardModels()
        for card in allNFCCards {
            if card.serialNumber == newCard.serialNumber ||
               card.card_name == newCard.card_name ||
               card.secret_key == newCard.secret_key {
                return (false, "Device Already in The App. Check it on the homepage.")
            }
        }
        let saveResult = LXNFCCardStore.shared.saveCard(newCard)
        if saveResult {
            if allNFCCards.count == 0 {
                let setDefault = setDefaultCard(model: newCard)
#if !APPCLIP
                logDebug("===== NFC set default result: \(setDefault)")
#endif
            }
        }
        return (saveResult, "Save Complete")
    }

    public func deleteNFCCardModel(serialNumber: String?, model: LXNFCCardModel?) -> (deleteSuccess: Bool, msg: String?) {
        guard let sn = serialNumber else {
            return (false, "serialNumber is nil")
        }
        let deleteResult = LXNFCCardStore.shared.deleteCard(sn: sn)
        if deleteResult {
            let allNFCCards = getAllNFCCardModels()
            if isDefaultCard(sn),
               allNFCCards.count > 0,
               let minTimeCard = allNFCCards.min(by: { $0.create_time < $1.create_time }) {
                let newDefaultCard = setDefaultCard(model: minTimeCard)
#if !APPCLIP
                logDebug("===== NFC set new default result: \(newDefaultCard)")
#endif
            }
        }
        return (deleteResult, "Delete Complete")
    }

    public func updateNFCCardModel(serialNumber: String?, model: LXNFCCardModel?) -> (deleteSuccess: Bool, msg: String?) {
        guard let sn = serialNumber, let newModel = model else {
            return (false, "model is nil")
        }
        let success = LXNFCCardStore.shared.updateCard(sn: sn) { newCard in
            newCard.serialNumber = sn
            newCard.create_time = newModel.create_time
            newCard.card_name = newModel.card_name
            newCard.secret_key = newModel.secret_key
        }
        return (success, "Update Complete")
    }

    public func getOneNFCCardModelWithSerialNumber(serialNumber: String?) -> LXNFCCardModel? {
        guard let sn = serialNumber else {
            return nil
        }
        return LXNFCCardStore.shared.getCard(sn: sn)
    }

    public func setDefaultCard(model: LXNFCCardModel?) -> Bool {
        guard let sn = model?.serialNumber else { return false }
        return LXNFCCardStore.shared.setDefaultCard(sn: sn)
    }

    public func getDefaultCard() -> LXNFCCardModel? {
        return LXNFCCardStore.shared.getDefaultCard()
    }

    private func isDefaultCard(_ serialNumber: String?) -> Bool {
        guard let sn = serialNumber,
              let defaultCard = LXNFCCardStore.shared.getDefaultCard() else { return false }
        return sn == defaultCard.serialNumber
    }
}

// ====================== !!!: - 注意：以下代码请勿删除，保留作为 keychain 存储的方案 ========================================
// ====================== !!!: - 注意：以下代码请勿删除，保留作为 keychain 存储的方案 ========================================
// ====================== !!!: - 注意：以下代码请勿删除，保留作为 keychain 存储的方案 ========================================
/**
 // !!!: - 注意：以下代码请勿删除，保留作为 keychain 存储的方案
 class LXNFCCardManager: LXBaseService {

     // MARK: - Properties
     static let shared = LXNFCCardManager()
     var defaultCard: LXNFCCardModel?
      
     // MARK: - Init
     
     private override init() {}
     
     // MARK: - Public Methods
     
     // 获取所有已添加的 NFC card models
     public func getAllNFCCardModels () -> [LXNFCCardModel] {
         var allCards = LXNFCCardKeychainStore.shared.loadAll()
         allCards = allCards.sorted { $0.create_time < $1.create_time } // 对数组重新排序
         for card in allCards {
             if isDefaultCard(card.serialNumber), let index = allCards.firstIndex(where: { $0.serialNumber == card.serialNumber }) {
                 // 将默认卡设置为数组的第一个元素
                 let defaultCard = allCards.remove(at: index)
                 allCards.insert(defaultCard, at: 0)
             }
         }
         return allCards.count > 0 ? allCards : []
     }
     
     // 添加一个新卡到本地
     public func saveNewNFCCardModel (model: LXNFCCardModel?) -> (saveSuccess: Bool, msg: String?) {
         guard let newCard = model else { return (false, "Model is nil")}
         let allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
         for card in allNFCCards {
             if card.serialNumber == newCard.serialNumber ||
                 card.card_name == newCard.card_name ||
                 card.secret_key == newCard.secret_key  {
                 return (false, "Device Already in The App. Check it on the homepage.")
             }
         }
         
         let saveResult = LXNFCCardKeychainStore.shared.save(newCard)
         if saveResult  {
             // 如果只有一个卡则将其设置为默认卡
             if allNFCCards.count == 0 {
                 let setDefault = LXNFCCardManager.shared.setDefaultCard(model: newCard)
                 logDebug("===== NFC set default result: \(setDefault)")
             }
             // TODO: - taco 通知 list 等相关页面更新
             
         }
         return (saveResult, "Save Complete")
     }
     
     // 删除一个卡
     public func deleteNFCCardModel (serialNumber: String?, model: LXNFCCardModel?) -> (deleteSuccess: Bool, msg: String?) {
         guard let sn = serialNumber else {
             return (false, "serialNumber is nil")
         }
         let deleteResult = LXNFCCardKeychainStore.shared.delete(sn: sn)
         if deleteResult {
             // 如果删除的是默认的卡，需要重新设置默认卡
             let allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
             if isDefaultCard(sn),
                allNFCCards.count > 0,
                let minTimeCard = allNFCCards.min(by: { $0.create_time < $1.create_time }) {
                 let newDefaultCard = LXNFCCardManager.shared.setDefaultCard(model: minTimeCard)
                 logDebug("===== NFC set new default result: \(newDefaultCard)")
             }
             // TODO: - taco 通知 list 等相关页面更新
             
         }
         return (deleteResult, "Delete Complete")
     }
     
     // 更新一个卡
     public func updateNFCCardModel (serialNumber: String?, model: LXNFCCardModel?) -> (deleteSuccess: Bool, msg: String?) {
         guard let sn = serialNumber, let newModel = model else {
             return (false, "model is nil")
         }
         let success = LXNFCCardKeychainStore.shared.update(sn: sn) { newCard in
             newCard.serialNumber = sn
             newCard.create_time = newModel.create_time
             newCard.card_name = newModel.card_name
             newCard.secret_key = newModel.secret_key
         }
         return (success, "Update Complete")
     }
     
     // 通过序列号获取某个 LXNFCCardModel
     public func getOneNFCCardModelWithSerialNumber (serialNumber: String?) -> LXNFCCardModel? {
         guard let sn = serialNumber else {
             return (nil)
         }
         return LXNFCCardKeychainStore.shared.load(sn: sn)
     }
     
     // 设置默认的卡
     public func setDefaultCard (model: LXNFCCardModel?) -> Bool {
         guard let sn = model?.serialNumber else { return false }
         return LXNFCCardKeychainStore.shared.setDefault(sn: sn)
     }
     
     // 获取默认的卡
     public func getDefaultCard () -> LXNFCCardModel? {
         return LXNFCCardKeychainStore.shared.getDefault()
     }
     
     // MARK: - Private Methods
     
     private func isDefaultCard (_ serialNumber: String?) -> Bool {
         guard let sn = serialNumber, let defaultCard = LXNFCCardManager.shared.getDefaultCard() else { return false }
         return sn == defaultCard.serialNumber
     }
 }
 */
// ====================== !!!: - 注意：以上代码请勿删除，保留作为 keychain 存储的方案 ========================================
// ====================== !!!: - 注意：以上代码请勿删除，保留作为 keychain 存储的方案 ========================================
// ====================== !!!: - 注意：以上代码请勿删除，保留作为 keychain 存储的方案 ========================================
