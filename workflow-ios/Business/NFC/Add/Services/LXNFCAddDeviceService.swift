//
//  LXNFCAddDeviceService.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/26.
//

class LXNFCAddDeviceService: LXBaseService {
    
    // MARK: - Properties
    
    static let shared = LXNFCAddDeviceService()
    
    // 供外部设置添加新卡的方式
    var addDrvicetype: LXNFCProcessType = .nfc_unknow {
        didSet {
        }
    }
    
    // MARK: - Init
    
    private override init() {}
    
    // MARK: - Public Methods
}


