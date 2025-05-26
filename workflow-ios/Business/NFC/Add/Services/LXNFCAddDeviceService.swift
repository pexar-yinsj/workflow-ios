//
//  LXNFCAddDeviceService.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/26.
//

class LXNFCAddDeviceService: LXBaseService {
    
    // 添加新卡的方式
    enum LXNFCAddDeviceType {
        case add_new_card                // 增加新卡
        case recovery_from_password      // 通过密码恢复
        case recovery_from_recoveryKey   // 通过助记词恢复
    }
    
    // MARK: - Properties
    
    static let shared = LXNFCAddDeviceService()
    private var _newNFCCardModel: LXNFCCardModel?
    
    // 供外部设置添加新卡的方式
    var addDrvicetype: LXNFCAddDeviceType = .add_new_card {
        didSet {
        }
    }
    
    // 供外部设置新添加的 NFC Card Model
    var newNFCCardModel: LXNFCCardModel {
        if _newNFCCardModel == nil {
            _newNFCCardModel = LXNFCCardModel()
        }
        return _newNFCCardModel!
    }
     
    // MARK: - Init
    
    private override init() {}
    
    // MARK: - Public Methods
}


