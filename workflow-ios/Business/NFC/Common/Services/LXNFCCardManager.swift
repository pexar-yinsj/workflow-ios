//
//  LXNFCCardManager.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

class LXNFCCardManager: LXBaseService {

    // MARK: - Properties
    static let shared = LXNFCCardManager()
    var defaultCard: LXNFCCardModel?
     
    // MARK: - Init
    
    private override init() {}
    
    // MARK: - Public Methods
    
    // 获取所有已添加的 NFC card models
    public func getAllNFCCardModels () -> [LXNFCCardModel] {
        return []
    }
    
    // 添加一个新卡到本地
    public func saveNewNFCCardModel (model: LXNFCCardModel?) -> (saveSuccess: Bool, msg: String?) {
        let allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
        
        // 如果只有一个卡则将其设置为默认卡
        
        // 通知 list 等相关页面更新
        
        return (true, nil)
    }
    
    // 删除一个卡
    public func deleteNFCCardModel (serialNumber: String, model: LXNFCCardModel?) {
        
    }
    
    // 更新一个卡
    public func updateNFCCardModel (serialNumber: String, model: LXNFCCardModel?) {
        
    }
    
    // 更新某个卡的密码
    public func updateNFCCardPassword (serialNumber: String, model: LXNFCCardModel?) {
        
    }
    
    // 设置默认的卡
    public func setDefaultCard (model: LXNFCCardModel?) {
        
    }
}
