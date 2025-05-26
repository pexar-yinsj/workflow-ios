//
//  LXNFCSessionManager.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/27.
//

import Foundation
import CoreNFC

final class LXNFCSessionManager: NSObject {
    
    enum LXNFCProcessType {
        case nfc_bind              // 绑定
        case nfc_unlock            // 解锁上盘
        case nfc_modify_password   // 修改密码
        case nfc_delete_password   // 删除密码
    }
    
    // MARK: - Properties
    static let shared = LXNFCSessionManager()
    private var isPreheated = false   // 标记是否已预热
    private var nfcSession: NFCNDEFReaderSession?
    private var currentAction: LXNFCProcessType = .nfc_unlock
    
    // MARK: - Init
    
    private override init() {}
    
    // MARK: - Public Methods
    
    // 预热 NFC 会话
    func preheatSession() {
//        guard NFCNDEFReaderSession.readingAvailable else {
//            LXNFCCardStateCenter.nfc_unavailable.post()
//            return
//        }
//        
//        if !isPreheated {
//            isPreheated = true
//            nfcSession = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: true)
//            nfcSession?.alertMessage = "请准备贴近 NFC 标签..."
//        }
    }
    
    // 开始会话
    func startSession (action: LXNFCProcessType) {
        guard NFCNDEFReaderSession.readingAvailable else {
            LXNFCCardStateCenter.nfc_unavailable.post()
            return
        }
        // 保证在主线程启动
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.currentAction = action
            if self.nfcSession == nil {
                self.nfcSession = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: true)
            }
            
            self.nfcSession?.alertMessage = "将设备贴近 NFC 标签进行操作..."
            self.nfcSession?.begin()
            self.isPreheated = false
        }
    }
    
    // 取消会话
    func cancelSession () {
        nfcSession?.invalidate()
        nfcSession = nil
    }
    
    // MARK: - Private Methods
    
}


extension LXNFCSessionManager: NFCNDEFReaderSessionDelegate {
    
    // MARK: - NFCNDEFReaderSessionDelegate
    
    // NFC 会话开始并且设备准备好进行读取时被调用。可以在这里更新 UI，如显示“正在扫描”提示
    func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {
        print("===== NFC 会话激活")
    }
    
    // 会话无效（错误或用户取消操作），在此方法中处理清理工作，并提示用户
    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        print("===== NFC 会话结束：\(error.localizedDescription)")
        
        if let readerError = error as? NFCReaderError {
            switch readerError.code {
            case .readerSessionInvalidationErrorUserCanceled:
                print("用户取消")
            case .readerSessionInvalidationErrorSessionTimeout:
                print("会话超时")
            case .readerTransceiveErrorTagConnectionLost:
                print("连接中断")
            default:
                print("其他错误：\(readerError)")
            }
        }
        
        // 清理会话
        session.invalidate()
        self.nfcSession = nil
        LXNFCCardStateCenter.nfc_error.post(object: error)
    }

    // 检测到标签并读取成功，当成功读取一个 NDEF 标签并获取到 NDEF 消息时调用
    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        print("===== NFC 会话成功读取到信息")
        for message in messages {
            for record in message.records {
                let payload = record.payload
                if let text = String(data: payload.dropFirst(), encoding: .utf8) {
                    print("===== NFC 读取文本：\(text)")
                }
            }
        }
        
//        guard let payload = messages.first?.records.first?.payload,
//              let identifier = String(data: payload, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
//              !identifier.isEmpty else {
//            LXNFCCardStateCenter.nfc_invalidData.post()
//            return
//        }
//
//        DispatchQueue.main.async {
//            self.handleTag(identifier)
//        }
    }

    // MARK: - Private Methods
    
    private func handleTag(_ id: String) {
        switch currentAction {
        case .nfc_bind:
            print("===== NFC 绑定读取到 tag")
            LXNFCCardStateCenter.nfc_bindSuccess.post(object: id)
            
        case .nfc_unlock:
            print("===== NFC 解锁读取到 tag")
            // TODO: taco 在这里判断读取出来的内容是否跟用户点击的盘的标识、序列号匹配
            LXNFCCardStateCenter.nfc_unlockSuccess.post(object: id)
//            LXNFCCardStateCenter.nfc_unlockFailed.post(object: id)
        case .nfc_modify_password :
            print("===== NFC 修改密码读取到 tag")
        case .nfc_delete_password :
            print("===== NFC 删除密码读取到 tag")
        }

        nfcSession = nil
    }
}
