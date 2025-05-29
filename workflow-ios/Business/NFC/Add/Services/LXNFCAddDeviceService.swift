//
//  LXNFCAddDeviceService.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/26.
//

class LXNFCAddDeviceService: LXBaseService {
    
    // MARK: - Properties
    
    static let shared = LXNFCAddDeviceService()
    private var _newNFCCardModel: LXNFCCardModel?
    
    // 供外部设置添加新卡的方式
    var addDrvicetype: LXNFCProcessType = .nfc_unknow {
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


