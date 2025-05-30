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
    private var isSessionActive: Bool = false // 标记 session 是否已经调用了 begin 方法，如果已经调用了 begin 且还未将其 invalidate 时，需要先将其 invalidate 才能再次调用 begin 否则会出现系统错误
    private var isInvalidateCancelled = false // 因为用户点击取消与读取到 tag 调用 invalidate() 方法都会触发 didInvalidateWithError，且 error.code 都为 readerSessionInvalidationErrorUserCanceled，为了区分这两种情况用 isInvalidateCancelled 标记是调用 invalidate() 触发的 didInvalidateWithError
    private var nfcSession: NFCNDEFReaderSession?
    private var currentProcess: LXNFCProcessType = .nfc_unknow
    private var readNFCMsgModel: LXNFCParsedNDEFMsgModel? // 记录从 SSD 中读取出来的 model 数据
    private var sessionResultState: LXNFCState? // session 流程的结果，包括成功或错误等等
    private var securityKey: Data?
    
    // MARK: - Init
    
    private override init() {}
    
    // MARK: - Public Methods
    
    // 开始会话
    func startSession (process: LXNFCProcessType, securityKey: Data) {
        guard LXNFCStateCenter.shared.isNFCEnable() else {
            LXNFCStateCenter.shared.post(LXNFCState.nfc_unavailable)
            return
        }
        // 保证在主线程启动
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.currentProcess = process
            self.securityKey = securityKey
            if isSessionActive || nfcSession != nil  {
                // 如果当前有旧的会话正在进行且未调用 invalidate，需要先清理
                clearSession(.nfc_lastSessionExist)
            } else {
                startANewSession()
            }
        }
    }
    
    // 清除会话
    func clearSession (_ resultState: LXNFCState, msg: String? = nil) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.isInvalidateCancelled = true
            self.sessionResultState = resultState
            if let message = msg {
                self.nfcSession?.invalidate(errorMessage: message)
            } else {
                self.nfcSession?.invalidate()
            }
        }
    }
    
    // MARK: - Private Methods
    
    // 开启 session 会话
    private func startANewSession () {
        // 保证在主线程启动
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.readNFCMsgModel = nil
            self.sessionResultState = .nfc_stateUnknow
            self.nfcSession = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
            self.nfcSession?.alertMessage = "Bring your device close to the top area on the back of your phone and hold for a few seconds."
            self.nfcSession?.begin()
            self.isSessionActive = true
            self.isInvalidateCancelled = false
        }
    }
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
                self.clearSession(.nfc_invalidData)
                return
            }
            
            LXNFCCardReader.readNFCTag(tag: tag) { model, state in
                self.readNFCMsgModel = model
                guard let msgModel = model,
                      !(state == .nfc_stateUnknow || state == .nfc_unavailable || state == .nfc_invalidData || state == .nfc_unlockFailed) else {
                    self.clearSession(state ?? .nfc_stateUnknow)
                    return
                }
                
                switch self.currentProcess {
                case .nfc_unknow:
                    logInfo("===== NFC process unknow")
                    self.clearSession(.nfc_stateUnknow)
                    return
                case .nfc_bind:
                    logInfo("===== NFC process nfc_bind")
                    if state == .nfc_encrypted {
                        // 已经设置了密码
                        self.clearSession(.nfc_encrypted)
                        return
                    } else {
                        // 未设置密码，将 tag 写入到 SSD
                        LXNFCCardWriter.writeNFCTag(tag: tag, process: self.currentProcess, parsedModel: msgModel, securityKey: self.securityKey, newSecurityKey: nil) { writeModel, writeState in
                            guard let writeState = writeState else {
                                self.clearSession(.nfc_invalidData)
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
                                        self.clearSession(.nfc_invalidData)
                                        return
                                    } else {
                                        // 再次读取数据时，如果读不到数据就代表绑定成功，上盘成功
                                        logInfo("===== NFC read again 未读取到数据，代表绑定成功")
                                        self.clearSession(.nfc_bindSuccess)
                                        return
                                    }
                                }
                            } else {
                                self.clearSession(writeState)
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
        self.nfcSession = nil
        self.isSessionActive = false
        
        guard self.sessionResultState != .nfc_lastSessionExist else {
            // 走到这里说明上一次的会话还未结束，调用了 invalidate 后再调用到这里的代理方法
            // 这种情况下要发起下一次的会话
            startANewSession()
            return
        }
        
        if !isInvalidateCancelled {
            self.sessionResultState = .nfc_userCancle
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
        }
        self.handleSessionFinish()
    }
    
    // MARK: - Private Methods
    
    // 回调到业务调用方
    private func handleSessionFinish () {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if let lxNFCDelegate = self.lxNFCDelegate,
               let lxNFCSessionFinish = lxNFCDelegate.lxNFCSessionFinish {
                var serialNumber = ""
                if let msgModel = self.readNFCMsgModel,
                   let lxnfcPayload = msgModel.lxnfcPayload {
                    serialNumber = lxnfcPayload.serialNumber.hexString // 将 Data 类型的 serialNumber 转换成字符串
                }
                lxNFCSessionFinish(self.currentProcess, self.sessionResultState ?? .nfc_stateUnknow, serialNumber)
            }
            currentProcess = .nfc_unknow
            securityKey = nil
            readNFCMsgModel = nil
            sessionResultState = .nfc_stateUnknow
        }
    }
}
