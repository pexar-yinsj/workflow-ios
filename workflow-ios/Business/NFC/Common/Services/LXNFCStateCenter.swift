//
//  LXNFCStateCenter.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/27.
//

import Foundation
import CoreNFC
import UIKit

// NFC 的流程类型
@objc enum LXNFCProcessType: Int {
    case nfc_unknow = 0                    // 未知
    case nfc_bind                          // 绑定
    case nfc_password_recover              // 密码恢复
    case nfc_recoveryKey_recover           // 助记词恢复
    case nfc_unlock                        // 解锁
    case nfc_modify_password               // 修改密码
    case nfc_delete_card                   // 删除 SSD
}

// NFC 卡发生变化的枚举，如：新增、删除、更新卡名、更新默认卡
@objc enum LXNFCCardEvent: Int {
    case nfc_event_Unknow = 0     // 未知状态
    case nfc_unavailable         // NFC 开关未开启
    case nfc_cardAddSuccess      // 在新增成功时调用
    case nfc_cardNameExist       // 卡的名称已经存在
    case nfc_cardSNExist         // 卡的序列号已经存在
    
    var notificationName: Notification.Name {
        switch self {
        case .nfc_event_Unknow: return Notification.Name("LXNFCCardEvent_nfc_event_Unknow")
        case .nfc_cardAddSuccess: return Notification.Name("LXNFCCardEvent_nfc_cardAddSuccess")
        case .nfc_unavailable: return Notification.Name("LXNFCCardEvent_nfc_unavailable")
        case .nfc_cardNameExist: return Notification.Name("LXNFCCardEvent_nfc_cardNameExist")
        case .nfc_cardSNExist: return Notification.Name("LXNFCCardEvent_nfc_cardSNExist")
        }
    }
}

class LXNFCStateCenter: NSObject {
    // MARK: - Properties
    static let shared = LXNFCStateCenter()
    
    // MARK: - Init
    private override init() {
        super.init()
        // App 进入前台时检查状态
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(checkNFCStatus),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Public Methods
    
    // 判断 NFC 是否可用，即系统设置里 NFC 开关是否打开
    public func isNFCEnable () -> Bool {
        return NFCNDEFReaderSession.readingAvailable
    }
    
    // 发送某个 NFC 事件
    public func post(_ state: LXNFCCardEvent, object: Any? = nil) {
        NotificationCenter.default.post(name: state.notificationName, object: object)
    }
    
    // 添加监听器
    public func addObserve(_ state: LXNFCCardEvent, observer: Any, selector: Selector) {
        NotificationCenter.default.addObserver(observer, selector: selector, name: state.notificationName, object: nil)
    }
    
    // 移除监听器
    public func removeObserve(_ observer: Any) {
        NotificationCenter.default.removeObserver(observer)
    }
    
    // MARK: - Private Methods
    
    
    // MARK: - Actions & Notifications
    
    @objc func checkNFCStatus() {
        if !NFCNDEFReaderSession.readingAvailable {
            NotificationCenter.default.post(name: LXNFCCardEvent.nfc_unavailable.notificationName, object: nil)
        }
    }
}
