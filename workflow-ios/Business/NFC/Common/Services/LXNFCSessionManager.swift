//
//  LXNFCSessionManager.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/27.
//

import Foundation
import CoreNFC
import ProgressHUD
import UIKit

/**
 *  NFC 读取 → 写入 → 再次读取的 session 设计思路：
 *  第一步：读取标签数据
 *  第二步：写入数据
 *  第三步：重新轮询读取：调用 restartpolling
 *        * 如果 5 秒内没有再次读取到数据 → 判定为成功，调用 session.invalidate()
 *        * 如果再次读取到了数据 → 代表失败或异常
 */


// NFC session 读取或写入结果的状态
@objc enum LXNFCSessionResultState: Int {
    case nfc_session_stateUnknow = 0              // 未知状态
    case nfc_session_lastSessionExist             // 上一次的会话还未结束
    case nfc_session_userCancle                   // NFC 用户取消
    case nfc_session_overtime_lost_connect        // NFC 读取超时或者连接中断
    case nfc_session_invalidData                  // 读取 NFC tag 时报错，如不是 Lexar 的 SSD
    case nfc_session_locked                       // 当前 SSD 还在锁定时间内
    case nfc_session_not_lexar_device             // 非 Lexar 的 SSD
    case nfc_session_encrypted                    // NFC SSD 已经设置密码
    case nfc_session_encrypted_inList             // NFC SSD 已经设置密码，且在首页列表中
    case nfc_session_unencrypted                  // NFC SSD 未设置密码
    case nfc_session_success                      // session 第二次读取读不到数据，单次 session 成功
    case nfc_session_password_verify_fail         // 密钥校验不通过
    case nfc_session_serialNumber_verify_fail     // 序列号校验不通过，如解锁和修改密码等流程，从 SSD 里读取出的序列号和传入的 model 的序列号不一致
}

@objc protocol LXNFCSessionDelegate: AnyObject {
    @objc optional func lxNFCSessionFinish(process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?, randomCode: Data?)
}

class LXNFCSessionManager: NSObject {
    
    // MARK: - Properties
    weak var lxNFCDelegate: LXNFCSessionDelegate?
    static let shared = LXNFCSessionManager()                         
    private var isSessionActive: Bool = false                         // 标记 session 是否已经调用了 begin 方法，如果已经调用了 begin 且还未将其 invalidate 时，需要先将其 invalidate 才能再次调用 begin 否则会出现系统错误
    private var isInvalidateCancelled = false                         // 因为用户点击取消与读取到 tag 调用 invalidate() 方法都会触发 didInvalidateWithError，且 error.code 都为 readerSessionInvalidationErrorUserCanceled，为了区分这两种情况用 isInvalidateCancelled 标记是调用 invalidate() 触发的 didInvalidateWithError
    private var nfcSession: NFCNDEFReaderSession?
    private var currentProcess: LXNFCProcessType = .nfc_unknow
    private var readNFCMsgModel: LXNFCParsedNDEFMsgModel?             // 记录从 SSD 中读取出来的 model 数据
    private var sessionResultState: LXNFCSessionResultState?          // session 流程的结果，包括成功或错误等等
    private var toVerifySecretKey: Data? = nil                        // 待校验的密钥
    private var toUpdateSecretKey: Data? = nil                        // 待更新的密钥
    private var selectedCardModel: LXNFCCardModel? = nil              // 前一步传入的卡 model，如解锁和修改密码等流程，需要校验从 SSD 里读取出的序列号和传入的 model 的序列号是否一致
    private var isAlreadyWritedData: Bool = false                     // 单次 session 中是否写入数据成功
    private var readTimeoutTimer: Timer?                              // 写如成功后利用 restartpolling 发起第二次读取并启动定时器，如果在 1 秒内没有接收到返回数据则代表第二次读不到数据
    private let sessionDebouncer = LXDebouncer(delay: 1.0)            // 防抖，防止短时间内多次调用 startSession
    
    // MARK: - Init
    
    private override init() {}
    
    // MARK: - Public Methods
    
    // 开始会话
    func startSession (process: LXNFCProcessType, toVerifySecretKey: Data, toUpdateSecretKey: Data? = nil, selectedCardModel: LXNFCCardModel? = nil) {
        guard NFCNDEFReaderSession.readingAvailable else {
            return
        }
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
        
        sessionDebouncer.call {
            // 保证在主线程启动
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                
                if isSessionActive || nfcSession != nil  {
                    // 如果当前有旧的会话正在进行且未调用 invalidate，需要先清理
                    // 为了避免新的发起的一起 session 被上一次的 didInvalidateWithError 代理方法给 clear 了。所以这里强制等待 3.0 秒，且增加 loading 不让操作
#if !APPCLIP
        logInfo("===== NFC startSession isSessionActive: \(isSessionActive), nfcSession: \(nfcSession)")
#endif
                    LXActivityIndicator.shared.show()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
                        guard let self = self else { return }
                        LXActivityIndicator.shared.hide()
                        self.currentProcess = process
                        self.toVerifySecretKey = toVerifySecretKey
                        self.toUpdateSecretKey = toUpdateSecretKey
                        self.selectedCardModel = selectedCardModel
                        if isSessionActive || nfcSession != nil  {
                            // 3.0 秒后如果还未回调 didInvalidateWithError 则重新 clear，这种情况会在 didInvalidateWithError 里再次拉起 startANewSession
                            self.clearSession(.nfc_session_lastSessionExist)
#if !APPCLIP
        logInfo("===== NFC startSession1 isSessionActive: \(isSessionActive), nfcSession: \(nfcSession)")
#endif
                        } else {
                            // 3.0 秒后如果被 clear 了，则自动重新再次 startANewSession
                            self.startANewSession()
                        }
                    }
                } else {
                    self.currentProcess = process
                    self.toVerifySecretKey = toVerifySecretKey
                    self.toUpdateSecretKey = toUpdateSecretKey
                    self.selectedCardModel = selectedCardModel
                    startANewSession()
                }
            }
        }
    }
    
    // 清除会话
    func clearSession (_ resultState: LXNFCSessionResultState, msg: String? = nil) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.isInvalidateCancelled = true
            self.isAlreadyWritedData = false
            self.readTimeoutTimer?.invalidate()
            self.sessionResultState = resultState
            if let message = msg {
                self.nfcSession?.invalidate(errorMessage: message)
            } else {
                self.nfcSession?.invalidate()
            }
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Private Methods
    
    // 开启 session 会话
    private func startANewSession () {
        // 保证在主线程启动
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.readNFCMsgModel = nil
            self.sessionResultState = .nfc_session_stateUnknow
            self.nfcSession = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
            self.nfcSession?.alertMessage = "app_nfc_hold_device_tip".lx_localized()
            self.nfcSession?.begin()
            self.isSessionActive = true
            self.isInvalidateCancelled = false
            self.isAlreadyWritedData = false
            self.readTimeoutTimer?.invalidate()
        }
    }
    
    // 如果 NFC 的弹窗已经拉起来了，此时息屏让 App 会到后台时需要关闭 NFC 通讯
    @objc private func appEnterBackground () {
        if isSessionActive || nfcSession != nil  {
            self.nfcSession = nil
            self.isSessionActive = false
            
            self.sessionResultState = .nfc_session_userCancle
            self.clearSession(.nfc_session_userCancle)
            self.handleSessionFinish()
        }
    }
}

extension LXNFCSessionManager: NFCNDEFReaderSessionDelegate, LXNFCSessionDelegate {
    
    // MARK: - NFCNDEFReaderSessionDelegate
    
    // NFC 会话开始并且设备准备好进行读取时被调用。可以在这里更新 UI，如显示“正在扫描”提示
    func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {
#if !APPCLIP
        logInfo("===== NFC read 会话激活")
#endif
    }
    
    // （在 Lexar 的场景下这个方法不会调用到）检测到标签并读取成功，当成功读取一个 NDEF 标签并获取到 NDEF 消息时调用
    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
#if !APPCLIP
        logInfo("===== NFC read 会话成功读取到 messages 信息")
#endif
    }
    
    // 检测到标签并读取成功
    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        self.impactFeedbackNotify(.medium)
#if !APPCLIP
        logInfo("===== NFC read 会话成功读取到 tag 信息")
#endif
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
#if !APPCLIP
                logInfo("===== NFC read Unable to connect to tag.")
#endif
                self.clearSession(.nfc_session_invalidData)
                return
            }
            
            LXNFCCardReader.readNFCTag(tag: tag) { model, readState in
                guard let msgModel = model else {
                    if readState == .nfc_read_fail(.data_formart_error) {
                        self.clearSession(.nfc_session_not_lexar_device)
                    } else {
                        self.clearSession(.nfc_session_invalidData)
                    }
                    return
                }
                self.handleNFCReadResult(session: session, tag: tag, currentProcess: self.currentProcess, msgModel: msgModel, readState: readState)
            }
        })
    }
    
    // 会话无效（错误或用户取消操作），在此方法中处理清理工作，并提示用户
    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        self.nfcSession = nil
        self.isSessionActive = false
        
        guard self.sessionResultState != .nfc_session_lastSessionExist else {
            // 走到这里说明上一次的会话还未结束，调用了 invalidate 后再调用到这里的代理方法
            // 这种情况下要发起下一次的会话
            startANewSession()
            return
        }
        
        if !isInvalidateCancelled {
            // 如果在调用了 session.invalidate() 到未调用 didInvalidateWithError 期间用户手动点击了取消，这期间触发的两次 didInvalidateWithError 都以调用 session.invalidate() 触发时的 sessionResultState 为准
            self.sessionResultState = .nfc_session_userCancle
            var msg = ""
            if let readerError = error as? NFCReaderError {
                switch readerError.code {
                case .readerSessionInvalidationErrorUserCanceled:
                    msg = "===== NFC 会话结束：用户取消"
                    self.sessionResultState = .nfc_session_userCancle
                case .readerSessionInvalidationErrorSystemIsBusy:
                    msg = "===== NFC 会话结束：读取到的内容不支持，如读取了公交卡"
                    self.sessionResultState = .nfc_session_overtime_lost_connect
                case .readerErrorUnsupportedFeature:
                    msg = "===== NFC 会话结束：用户手机不支持 NFC 功能"
                case .readerErrorRadioDisabled:
                    msg = "===== NFC 会话结束：设置里 NFC 开关未打开或当前处于飞行模式"
                case .readerSessionInvalidationErrorSessionTimeout:
                    msg = "===== NFC 会话结束：会话超时"
                    self.sessionResultState = .nfc_session_overtime_lost_connect
                case .readerTransceiveErrorTagConnectionLost:
                    msg = "===== NFC 会话结束：连接中断"
                    self.sessionResultState = .nfc_session_overtime_lost_connect
                default:
                    msg = "===== NFC 会话结束：其他错误：\(readerError)"
                    self.sessionResultState = .nfc_session_overtime_lost_connect
                }
            }
#if !APPCLIP
            logInfo(msg)
#endif
        }
        self.handleSessionFinish()
    }
    
    // MARK: - Private Methods
    // 处理 NFC 读取成功的流程
    private func handleNFCReadResult (session: NFCNDEFReaderSession?,
                                      tag: NFCNDEFTag?,
                                      currentProcess: LXNFCProcessType,
                                      msgModel: LXNFCParsedNDEFMsgModel,
                                      readState: LXNFCReadResultCode?) {
#if !APPCLIP
        logInfo("===== NFC process \(currentProcess)")
#endif
        guard let session = session, let tag = tag else {
            self.clearSession(.nfc_session_invalidData)
            return
        }
        if self.isAlreadyWritedData == false {
            // 首次读取出来的数据要保存，后面用来取序列号
            self.readNFCMsgModel = msgModel
#if !APPCLIP
            logInfo("===== NFC 首次读取成功")
#endif
            if isInLockDuration() {
                // 首次读取到数据后判断是否在锁定期间
#if !APPCLIP
            logInfo("===== NFC 首次读取成功后判断在锁定期间")
#endif
                return
            } else {
#if !APPCLIP
            logInfo("===== NFC 首次读取成功后判断不在锁定期间")
#endif
            }
        }
        
        if (currentProcess == .nfc_unknow) {
            self.clearSession(.nfc_session_stateUnknow)
            return
        }
        
        if self.isAlreadyWritedData == true {
#if !APPCLIP
            logInfo("===== NFC 再次读取成功")
#endif
            self.readNFCMsgModel = msgModel
            // 说明再次读取时读到了数据，这里要取消定时器
            self.readTimeoutTimer?.invalidate()
            if let lxnfcPayload = msgModel.lxnfcPayload {
                // 再次读取数据时，如果读读取到了数据，则代表有错误
                let errorCode = lxnfcPayload.errorCode
#if !APPCLIP
                logInfo("===== NFC read again 成功！！！！，错误码：\(errorCode)")
#endif
            }
        }
        
        if (currentProcess == .nfc_bind) {
            let encryptStatus = (msgModel.lxnfcPayload?.encryptStatus[0] == 1) ? LXNFCSessionResultState.nfc_session_encrypted : LXNFCSessionResultState.nfc_session_unencrypted
            if encryptStatus == LXNFCSessionResultState.nfc_session_encrypted {
                // 已经设置过密码
                self.clearSession(.nfc_session_encrypted)
                return
            }
        }
        
        if (currentProcess == .nfc_password_recover ||
            currentProcess == .nfc_recoveryKey_recover ||
            currentProcess == .nfc_unlock ||
            currentProcess == .nfc_modify_password) {
            let encryptStatus = (msgModel.lxnfcPayload?.encryptStatus[0] == 1) ? LXNFCSessionResultState.nfc_session_encrypted : LXNFCSessionResultState.nfc_session_unencrypted
            if encryptStatus == LXNFCSessionResultState.nfc_session_unencrypted {
                // 未设置密码
                self.clearSession(.nfc_session_unencrypted)
                return
            }
        }
        
        if (currentProcess == .nfc_unlock ||
            currentProcess == .nfc_modify_password) {
            if msgModel.lxnfcPayload?.serialNumber.asciiString != self.selectedCardModel?.serialNumber {
                // 判断读取出来的序列号是否跟用户点击的盘的序列号匹配
                self.clearSession(.nfc_session_serialNumber_verify_fail)
                return
            }
        }
        
        if (currentProcess == .nfc_password_recover ||
            currentProcess == .nfc_recoveryKey_recover) {
            let msgModelSn = msgModel.lxnfcPayload?.serialNumber.asciiString
            let allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
            for card in allNFCCards {
                if card.serialNumber == msgModelSn {
                    // 设置过密码，且在 App 首页列表中
                    self.clearSession(.nfc_session_encrypted_inList)
                    return
                }
            }
        }
        
        if (self.isAlreadyWritedData != false) , case .nfc_read_error(_) = readState {
            // 如果是单次会话中的首次读取，且读取到了错误码，则不处理，只有第二次读取出了错误码才处理
            // 如密码恢复流程先输入一个错误密码，会失败，然后不拔盘的情况下输入正确密码读取时会读到错误码，这时要能写入，写入后就能成功了
            if readState == .nfc_read_error(.pw_invalid) {
                // 设置过密码，不在 App 首页列表中，且密码校验不通过
                self.clearSession(.nfc_session_password_verify_fail)
                return
            }
        }
        
        if self.isAlreadyWritedData == false &&
            (readState == .nfc_read_success ||
             readState == .nfc_read_error(.sn_invalid) ||
             readState == .nfc_read_error(.pw_invalid) ||
             readState == .nfc_read_error(.crc_verify_fail) ||
             readState == .nfc_read_error(.secretKey_exist) ||
             readState == .nfc_read_error(.secretKey_not_exist)) {
            // 单次会话中的首次读取，读取到了错误码或者成功就写入
            LXNFCCardWriter.writeNFCTag(tag: tag,
                                        process: self.currentProcess,
                                        parsedModel: msgModel,
                                        toVerifySecretKey: self.toVerifySecretKey ?? Data(),
                                        toUpdateSecretKey: self.toUpdateSecretKey) { writeModel, writeState, writedMessage in
                guard let writeState = writeState else {
                    self.clearSession(.nfc_session_invalidData)
                    return
                }
                
                if writeState != .nfc_write_success {
                    self.clearSession(.nfc_session_overtime_lost_connect)
                    return
                }
                
                if writeState == .nfc_write_success {
                    self.isAlreadyWritedData = true
                    DispatchQueue.main.async {
                        self.readTimeoutTimer?.invalidate() // 确保旧定时器清除
                        var leftSeconds = 3
                        self.readTimeoutTimer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] timer in
                            guard let self = self else { return }
#if !APPCLIP
                            logInfo("===== NFC 开启轮询")
#endif
                            var msg = "app_nfc_hold_device_tip".lx_localized()
                            if self.currentProcess == .nfc_bind {
                                msg = String(format: "app_nfc_bind_not_move_tip".lx_localized(), String(leftSeconds))
                            } else if self.currentProcess == .nfc_password_recover || self.currentProcess == .nfc_recoveryKey_recover {
                                msg = String(format: "app_nfc_readd_not_move_tip".lx_localized(), String(leftSeconds))
                            } else if self.currentProcess == .nfc_unlock {
                                msg = String(format: "app_nfc_unlocking_not_move_tip".lx_localized(), String(leftSeconds))
                            } else if self.currentProcess == .nfc_modify_password {
                                msg = String(format: "app_nfc_modifypw_not_move_tip".lx_localized(), String(leftSeconds))
                            }
                            session.alertMessage = msg
                            
                            leftSeconds -= 1
                            if leftSeconds <= 0 {
#if !APPCLIP
                            logInfo("===== NFC 开启轮询后 5.0 秒未检测到标签，视为成功")
#endif
                                timer.invalidate()
                                self.clearSession(.nfc_session_success)
                                self.resultFeedbackNotify(.success)
                            }
                        }
                    }
#if !APPCLIP
                    logInfo("===== NFC 开启再次读取轮询")
#endif
                    session.restartPolling()
                }
            }
        } else {
            if readState == .nfc_read_fail(.data_formart_error) {
                self.clearSession(.nfc_session_not_lexar_device)
            } else if (readState == .nfc_read_fail(.tag_invalid) ||
                       readState == .nfc_read_fail(.no_access) ||
                       readState == .nfc_read_fail(.data_message_nil) ||
                       readState == .nfc_read_fail(.crc_invalid)) {
                self.clearSession(.nfc_session_invalidData)
            } else {
                // 读取流程报错，统一报错读取错误超时
                self.clearSession(.nfc_session_overtime_lost_connect)
            }
            return
        }

    }
    
    // 回调到业务调用方
    private func handleSessionFinish () {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if let lxNFCDelegate = self.lxNFCDelegate,
               let lxNFCSessionFinish = lxNFCDelegate.lxNFCSessionFinish,
               toVerifySecretKey != nil {  // toVerifySecretKey != nil 保证了一次 session 会话只会回调一次 lxNFCS essionFinish。如调用了 session.invalidate() 到未调用 didInvalidateWithError 期间用户手动点击了取消，这时会多次调用 didInvalidateWithError。这里能避免这种情况下多次回调代理方法 lxNFCSessionFinish
                var serialNumber = ""
                if let msgModel = self.readNFCMsgModel,
                   let lxnfcPayload = msgModel.lxnfcPayload {
                    serialNumber = lxnfcPayload.serialNumber.asciiString // 将 Data 类型的 serialNumber 转换成字符串
                }
                lxNFCSessionFinish(self.currentProcess, self.sessionResultState ?? .nfc_session_stateUnknow, serialNumber, self.readNFCMsgModel?.lxnfcPayload?.randomCode)
            }
            currentProcess = .nfc_unknow
            toVerifySecretKey = nil
            toUpdateSecretKey = nil
            selectedCardModel = nil
            readNFCMsgModel = nil
            sessionResultState = .nfc_session_stateUnknow
            isAlreadyWritedData = false
            readTimeoutTimer?.invalidate()
        }
    }
    
    // 提供微震反馈
    private func impactFeedbackNotify (_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        LXHaptic.notify(style)
    }
    
    // 提供结果的反馈
    private func resultFeedbackNotify (_ type: UINotificationFeedbackGenerator.FeedbackType) {
        LXHaptic.resultFeedback(type)
    }
    
    // 判断是否在锁定期间
    private func isInLockDuration() -> Bool {
        // 修改密码、密码恢复、助记词恢复、解锁流程里新增防暴力破解流程
        if currentProcess == .nfc_modify_password ||
            currentProcess == .nfc_password_recover ||
            currentProcess == .nfc_recoveryKey_recover ||
            currentProcess == .nfc_unlock,
           let msgModel = self.readNFCMsgModel,
           let lxnfcPayload = msgModel.lxnfcPayload {
            
            let serialNumber = lxnfcPayload.serialNumber.asciiString
            let randomCode = lxnfcPayload.randomCode
            let localFailCount = LXNFCCardLockManager.shared.failedAttempts(serialNumber: serialNumber)  // 获取设备本地记录的失败的次数
            
            if LXNFCCrackProtectionHelper.shared.isAntiBF(randomCodeData: randomCode) {
#if !APPCLIP
            logInfo("===== NFC 首次读取成功后判断为新固件，序列号：\(serialNumber)")
#endif
                // 新固件
                let index = Int(randomCode[0])
                guard index < randomCode.count else {
                    // 校验 index 是否越界
                    self.clearSession(.nfc_session_not_lexar_device)
                    return true
                }
                let value = randomCode[index]
                let failCount = Int64(value)   // 读取固件中记录的失败次数
                
#if !APPCLIP
            logInfo("===== NFC 首次读取成功后判断为新固件，固件中记录的失败次数：\(failCount)，本地记录的失败次数：\(localFailCount)")
#endif
                if failCount >= LXNFCCrackProtectionHelper.min_start_lock_pwd_attepmts && LXNFCCardLockManager.shared.isLocked(serialNumber: serialNumber) {
#if !APPCLIP
                    logInfo("===== NFC 首次读取成功后判断为新固件，正在锁定期间，剩余秒数：\(LXNFCCardLockManager.shared.remainingTime(serialNumber: serialNumber))")
#endif
                    self.clearSession(.nfc_session_locked)
                    return true
                }
            } else {
#if !APPCLIP
            logInfo("===== NFC 首次读取成功后判断为旧固件，序列号：\(serialNumber)，本地记录的失败次数：\(localFailCount)")
#endif
                // 旧固件
                if localFailCount >= LXNFCCrackProtectionHelper.min_start_lock_pwd_attepmts && LXNFCCardLockManager.shared.isLocked(serialNumber: serialNumber) {
                    // 当前正在锁定期间
#if !APPCLIP
                    logInfo("===== NFC 首次读取成功后判断为旧固件，正在锁定期间，剩余秒数：\(LXNFCCardLockManager.shared.remainingTime(serialNumber: serialNumber))")
#endif
                    self.clearSession(.nfc_session_locked)
                    return true
                }
            }
        }
        return false
    }
}
