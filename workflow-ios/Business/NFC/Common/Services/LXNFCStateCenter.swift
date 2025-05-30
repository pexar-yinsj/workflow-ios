//
//  LXNFCStateCenter.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/27.
//

import Foundation
import CoreNFC

// NFC 的流程类型
@objc enum LXNFCProcessType: Int {
    case nfc_unknow            // 未知
    case nfc_bind              // 绑定
    case nfc_unlock            // 解锁上盘
    case nfc_modify_password   // 修改密码
    case nfc_delete_password   // 删除密码
}

// NFC 读取或写入结果的状态
@objc enum LXNFCState: Int {
    case nfc_stateUnknow = 0     // 未知状态
    case nfc_lastSessionExist    // 上一次的会话还未结束
    case nfc_unavailable         // NFC 开关未开启
    case nfc_userCancle          // NFC 用户取消
    case nfc_invalidData         // 读取 NFC tag 时报错，如不是 Lexar 的 SSD
    case nfc_encrypted           // NFC SSD 已经设置密码
    case nfc_unencrypted         // NFC SSD 未设置密码
    case nfc_writeTagSuccess     // NFC 写入数据成功
    case nfc_writeTagFail        // NFC 写入数据失败
    case nfc_bindSuccess
    case nfc_unlockSuccess
    case nfc_unlockFailed
    
    var notificationName: Notification.Name {
        switch self {
        case .nfc_stateUnknow: return Notification.Name("LXNFCEvent_nfc_stateUnknow")
        case .nfc_lastSessionExist: return Notification.Name("LXNFCEvent_nfc_lastSessionExist")
        case .nfc_unavailable: return Notification.Name("LXNFCEvent_nfc_unavailable")
        case .nfc_userCancle: return Notification.Name("LXNFCEvent_nfc_unavailable")
        case .nfc_invalidData: return Notification.Name("LXNFCEvent_nfc_invalidData")
        case .nfc_encrypted: return Notification.Name("LXNFCEvent_nfc_encrypted")
        case .nfc_unencrypted: return Notification.Name("LXNFCEvent_nfc_unencrypted")
        case .nfc_writeTagSuccess: return Notification.Name("LXNFCEvent_nfc_writeTagSuccess")
        case .nfc_writeTagFail: return Notification.Name("LXNFCEvent_nfc_writeTagFail")
        case .nfc_bindSuccess: return Notification.Name("LXNFCEvent_nfc_bindSuccess")
        case .nfc_unlockSuccess: return Notification.Name("LXNFCEvent_nfc_unlockSuccess")
        case .nfc_unlockFailed: return Notification.Name("LXNFCEvent_nfc_unlockFailed")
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
    public func post(_ state: LXNFCState, object: Any? = nil) {
        NotificationCenter.default.post(name: state.notificationName, object: object)
    }
    
    // 添加监听器
    public func addObserve(_ state: LXNFCState, observer: Any, selector: Selector) {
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
            NotificationCenter.default.post(name: LXNFCState.nfc_unavailable.notificationName, object: nil)
        }
    }
}
