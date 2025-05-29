//
//  LXNFCSessionManager.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/27.
//

import Foundation
import CoreNFC

@objc protocol LXNFCSessionDelegate: AnyObject {
    @objc optional func lxNFCSessionFinish(process: LXNFCProcessType, resultState: LXNFCState, serialNumber: String?)
}

class LXNFCSessionManager: NSObject {
    
    // MARK: - Properties
    weak var lxNFCDelegate: LXNFCSessionDelegate?
    static let shared = LXNFCSessionManager()
    private var isPreheated = false   // 标记是否已预热
    private var isSessionActive: Bool = false // 标记 session 是否已经调用了 begin 方法，如果已经调用了 begin 且还未将其 invalidate 时，需要先将其 invalidate 才能再次调用 begin 否则会出现系统错请
    private var nfcSession: NFCNDEFReaderSession?
    private var currentProcess: LXNFCProcessType = .nfc_unknow
    private var securityKey: Data?
    
    // MARK: - Init
    
    private override init() {}
    
    // MARK: - Public Methods
    
    // 预热 NFC 会话
    func preheatSession() {
        guard LXNFCStateCenter.shared.isNFCEnable() else {
            LXNFCStateCenter.shared.post(LXNFCState.nfc_unavailable)
            return
        }
        
        if !isPreheated {
            isPreheated = true
            nfcSession = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
            nfcSession?.alertMessage = "Prepare to Scan..."
        }
    }
    
    // 开始会话
    func startSession (process: LXNFCProcessType, securityKey: Data) {
        guard LXNFCStateCenter.shared.isNFCEnable() else {
            LXNFCStateCenter.shared.post(LXNFCState.nfc_unavailable)
            return
        }
        // 保证在主线程启动
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if isSessionActive {
                // 如果当前有旧的会话正在进行且未调用 invalidate，需要先清理
                clearSession()
            }
            self.currentProcess = process
            self.securityKey = securityKey
            if self.nfcSession == nil {
                self.nfcSession = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
            }
            
            self.nfcSession?.alertMessage = "Bring your device close to the top area on the back of your phone and hold for a few seconds."
            self.nfcSession?.begin()
            self.isSessionActive = true
            self.isPreheated = false
        }
    }
    
    // 清除会话
    func clearSession (msg: String? = nil) {
        if let message = msg {
            nfcSession?.invalidate(errorMessage: message)
        } else {
            nfcSession?.invalidate()
        }
        nfcSession = nil
        currentProcess = .nfc_unknow
        securityKey = nil
        isSessionActive = false
        isPreheated = false
    }
    
    // MARK: - Private Methods
    
}


extension LXNFCSessionManager: NFCNDEFReaderSessionDelegate, LXNFCSessionDelegate {
    
    // MARK: - NFCNDEFReaderSessionDelegate
    
    // NFC 会话开始并且设备准备好进行读取时被调用。可以在这里更新 UI，如显示“正在扫描”提示
    func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {
        logInfo("===== NFC read 会话激活")
    }
    
    // （在 Lexar 的场景下这个方法不会调用到）检测到标签并读取成功，当成功读取一个 NDEF 标签并获取到 NDEF 消息时调用
    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        logInfo("===== NFC read 会话成功读取到 messages 信息")
    }
    
    // 检测到标签并读取成功
    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        logInfo("===== NFC read 会话成功读取到 tag 信息")
        if tags.count > 1 {
            // 读取到多个 tag 时，500 毫秒后自动重试
            let retryInterval = DispatchTimeInterval.milliseconds(500)
            DispatchQueue.global().asyncAfter(deadline: .now() + retryInterval, execute: {
                session.restartPolling()
            })
            return
        }
        
        let tag = tags.first!
        session.connect(to: tag, completionHandler: { [weak self] (error: Error?) in
            guard let self = self else { return }
            if nil != error {
                logInfo("===== NFC read Unable to connect to tag.")
                self.handleSessionFinish(resultState: .nfc_invalidData)
                return
            }
            
            LXNFCCardReader.readNFCTag(tag: tag) { model, state in
                guard let msgModel = model,
                      !(state == .nfc_stateUnknow || state == .nfc_unavailable || state == .nfc_invalidData || state == .nfc_unlockFailed) else {
                    self.handleSessionFinish(resultState: state ?? .nfc_stateUnknow)
                    return
                }
                
                switch self.currentProcess {
                case .nfc_unknow:
                    logInfo("===== NFC process unknow")
                    self.clearSession()
                case .nfc_bind:
                    logInfo("===== NFC process nfc_bind")
                    if state == .nfc_encrypted {
                        // 已经设置了密码
                        self.handleSessionFinish(resultState: .nfc_encrypted)
                    } else {
                        // 未设置密码，将 tag 写入到 SSD
                        LXNFCCardWriter.writeNFCTag(tag: tag, process: self.currentProcess, parsedModel: msgModel, securityKey: self.securityKey, newSecurityKey: nil) { writeModel, writeState in
                            guard let writeState = writeState else {
                                self.handleSessionFinish(resultState: .nfc_invalidData)
                                return
                            }
                            if writeState == .nfc_writeTagSuccess {
                                // 再次读取 NFC 数据
                                LXNFCCardReader.readNFCTag(tag: tag) { model, state in
                                    if let readModel = model,
                                       let lxnfcPayload = readModel.lxnfcPayload {
                                        // 再次读取数据时，如果读读取到了数据，则代表有错误
                                        let errorCode = lxnfcPayload.errorCode
                                        logInfo("===== NFC read again 成功！！！！，错误码：\(errorCode)")
                                        self.handleSessionFinish(resultState: .nfc_invalidData)
                                    } else {
                                        // 再次读取数据时，如果读不到数据就代表绑定成功，上盘成功
                                        logInfo("===== NFC read again 未读取到数据，代表绑定成功")
                                        self.handleSessionFinish(resultState: .nfc_bindSuccess)
                                    }
                                }
                            } else {
                                self.handleSessionFinish(resultState: writeState)
                            }
                        }
                    }
                case .nfc_unlock:
                    // TODO: taco 在这里判断读取出来的内容是否跟用户点击的盘的标识、序列号匹配
                    logInfo("===== NFC process nfc_unlock")
                case .nfc_modify_password :
                    logInfo("===== NFC process nfc_modify_password")
                case .nfc_delete_password :
                    logInfo("===== NFC process nfc_delete_password")
                }
            }
        })
    }
    
    // 会话无效（错误或用户取消操作），在此方法中处理清理工作，并提示用户
    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        var msg = ""
        if let readerError = error as? NFCReaderError {
            switch readerError.code {
            case .readerSessionInvalidationErrorUserCanceled:
                msg = "===== NFC 会话结束：用户取消"
            case .readerSessionInvalidationErrorSessionTimeout:
                msg = "===== NFC 会话结束：会话超时"
            case .readerTransceiveErrorTagConnectionLost:
                msg = "===== NFC 会话结束：连接中断"
            default:
                msg = "===== NFC 会话结束：其他错误：\(readerError)"
            }
        }
        
        logInfo(msg)
        // 清理会话
        clearSession()
    }
    
    // MARK: - Private Methods
    
    // 回调到业务调用方
    private func handleSessionFinish (resultState: LXNFCState, model: LXNFCParsedNDEFMsgModel? = nil, msg: String? = nil) {
        DispatchQueue.main.async {
            if let lxNFCDelegate = self.lxNFCDelegate,
               let lxNFCSessionFinish = lxNFCDelegate.lxNFCSessionFinish {
                var serialNumber = ""
                if let msgModel = model,
                   let lxnfcPayload = msgModel.lxnfcPayload {
                    serialNumber = String(data: lxnfcPayload.serialNumber, encoding: .utf8) ?? "" // 将 Data 类型的 serialNumber 转换成字符串
                }
                lxNFCSessionFinish(self.currentProcess, resultState, serialNumber)
            }
        }
        clearSession(msg: msg)
    }
}
