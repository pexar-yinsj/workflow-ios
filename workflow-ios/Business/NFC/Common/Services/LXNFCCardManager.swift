//
//  LXNFCCardManager.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

class LXNFCCardManager: LXBaseService {
    
    // MARK: - Properties
    static let shared = LXNFCCardManager()
     
    // MARK: - Init
    
    private override init() {}
    
    // MARK: - Public Methods
    
    // 获取所有已添加的 NFC card models
    public func getAllNFCCardModels () -> [LXNFCCardModel] {
        return []
    }
}
