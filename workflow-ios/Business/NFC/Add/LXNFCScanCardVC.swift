//
//  LXNFCScanCardVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/20.
//

import CoreNFC

class LXNFCScanCardVC: LXNFCBaseVC, LXNFCSessionDelegate {
    // MARK: - Properties
    private let cardName: String?
    private var toVerifySecretKey: Data  // 待校验的 secretKey
    private var toUpdateSecretKey: Data? = nil   // 待更新的 secretKey
    private var currentProccess: LXNFCProcessType // 当前扫描卡对应的流程（绑卡、解密、更改密码、删除密码等）
    private var selectedCardModel: LXNFCCardModel? = nil // 前一步传入的卡 model，如解锁和修改密码等流程，需要校验从 SSD 里读取出的序列号和传入的 model 的序列号是否一致
    private var scanView: LXNFCScanCardView?
    
    // MARK: - Init
    init(cardName: String?, toUpdateSecretKey: Data? = nil, toVerifySecretKey: Data, proccess: LXNFCProcessType, selectedCardModel: LXNFCCardModel? = nil) {
        self.cardName = cardName
        self.toUpdateSecretKey = toUpdateSecretKey
        self.toVerifySecretKey = toVerifySecretKey
        self.currentProccess = proccess
        self.selectedCardModel = selectedCardModel
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
    }
    
    // MARK: - Public Methods
    
    // 开始扫描
    public func startScanAction () {
        if NFCNDEFReaderSession.readingAvailable {
            LXNFCSessionManager.shared.lxNFCDelegate = self
            LXNFCSessionManager.shared.startSession(process: self.currentProccess, toVerifySecretKey: self.toVerifySecretKey, toUpdateSecretKey: self.toUpdateSecretKey, selectedCardModel: self.selectedCardModel)
        }
    }
    
    // MARK: - Private Methods
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNFCNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back, rightItemsType: .r_close)
        }
        
        self.scanView = LXNFCScanCardView(frame: CGRect(x: 0, y: 0, width: 0, height: 0), hideScanBtn: false)
        view.addSubview(self.scanView!)
        scanView?.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        scanView?.clickStartScanClosure = { [weak self] in
            guard let self = self else { return }
            self.startScanAction()
        }
        
        view.layoutIfNeeded()
    }
    
    // 判断是否已经在 NFC 首页列表里
    private func isSSDAlreadyInHomePageList (serialNumber: String?) -> Bool {
        guard !(serialNumber.isNilOrEmpty) else {
            return false
        }
        let allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
        return allNFCCards.contains { $0.serialNumber == serialNumber }
    }
    
    // 密码恢复和助记词恢复时生成默认的卡名称
    private func generateUniqueCardName () -> String {
        let baseName = "app_lexar_nfc_pssd_default_name".lx_localized()
        // 找出所有以 baseName 开头的 card_name，并提取出末尾数字
        var existingNumbers = Set<Int>()
        
        let allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
        for card in allNFCCards {
            let name = card.card_name
            if name == baseName {
                existingNumbers.insert(0)
            } else if name.hasPrefix(baseName + " ") {
                let suffix = name.dropFirst((baseName + " ").count)
                if let number = Int(suffix) {
                    existingNumbers.insert(number)
                }
            }
        }
        
        // 特殊处理 index == 0，保留 baseName 本体
        if !existingNumbers.contains(0) {
            return baseName
        }
        
        // 从 2 开始查找未使用的编号，跳过 1
        var index = 2
        while existingNumbers.contains(index) {
            index += 1
        }
        
        return "\(baseName) \(index)"
    }
        
    // MARK: - Private: Handle Session Finish
    
    // 处理绑定流程 NFC 会话返回
    private func handleBindProcessSessionFinish (process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?) {
        guard process == .nfc_bind else { return }

        if isSSDAlreadyInHomePageList(serialNumber: serialNumber) {
            let okAction = { [weak self] in
                guard let self = self else { return }
                self.navigationController?.popToRootViewController(animated: true)
            }
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_card_device_exist_title".lx_localized(),
                                                 description: "app_nfc_card_device_exist_desc".lx_localized(),
                                                 allowCallback: okAction)
            return
        }
        
        if resultState == .nfc_session_success, let serialNumber = serialNumber, serialNumber != "" {
            // 绑定成功
            let newNFCCardModel = LXNFCCardModel()
            newNFCCardModel.serialNumber = serialNumber
            newNFCCardModel.create_time = Int64(Int(Date().timeIntervalSince1970))
            newNFCCardModel.card_name = self.cardName ?? serialNumber
            newNFCCardModel.secret_key = self.toVerifySecretKey
            LXNFCCardLockManager.shared.resetLock(serialNumber: serialNumber)
            self.navigationController?.pushViewController(LXNFCBindSuccessVC(model: newNFCCardModel, proccess: .nfc_bind), animated: true)
            return
        }
        
        if resultState == .nfc_session_encrypted, !(serialNumber.isNilOrEmpty) {
            // 已经加密了
            let okAction = { [weak self] in
                guard let self = self else { return }
                // 点击了重新添加后进入密码恢复的流程
                if let nav = self.navigationController,
                   let rootVC = nav.viewControllers.first {
                    let newVC = LXNFCSetPasswordVC(proccess: .nfc_password_recover, hideBack: true)
                    nav.viewControllers = [rootVC, newVC]
                }
            }
            let cancleAction = { [weak self] in
                guard let self = self else { return }
                self.navigationController?.popToRootViewController(animated: true)
            }
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_card_added_title".lx_localized(),
                                                 description: "app_nfc_card_added_desc".lx_localized(),
                                                 allowBtnTitle: "app_nfc_recover_device".lx_localized(),
                                                 cancleBtnTitle: "cancel".lx_localized(),
                                                 cancleBtnType: LXAlertButtonType.light,
                                                 allowCallback: okAction,
                                                 cancleCallBack: cancleAction)
            return
        }
        
        if (resultState == .nfc_session_not_lexar_device) {
            // 非 lexar 的卡报错不兼容的设备
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_worng_card_title".lx_localized(),
                                                 description: "app_nfc_worng_card_desc".lx_localized(),
                                                 allowCallback: nil)
            return
        }
        
        // 来到这里说明失败，产品规定统一兜底展示 Fail 的弹窗
        LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_default_title".lx_localized(),
                                             description: "app_nfc_fail_to_read_default_desc".lx_localized(),
                                             allowCallback: nil)
    }
    
    // 处理解锁流程 NFC 会话返回
    private func handleUnlockProcessSessionFinish (process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?) {
        guard process == .nfc_unlock else { return }
        // 现在解锁流程的不会走到这里
    }
    
    // 处理通过密码恢复流程 NFC 会话返回
    private func handleRecoveryWithPwProcessSessionFinish (process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?, randomCode: Data?) {
        guard process == .nfc_password_recover else { return }
        
        if resultState == .nfc_session_success, let serialNumber = serialNumber, serialNumber != "" {
            // 密码恢复走的是解锁的流程，成功直接跳转展示灯只有页面
            let newNFCCardModel = LXNFCCardModel()
            newNFCCardModel.serialNumber = serialNumber
            newNFCCardModel.create_time = Int64(Int(Date().timeIntervalSince1970))
            newNFCCardModel.card_name = self.cardName ?? generateUniqueCardName()
            newNFCCardModel.secret_key = self.toVerifySecretKey
            LXNFCCardLockManager.shared.resetLock(serialNumber: serialNumber)
            self.navigationController?.pushViewController(LXNFCLightGuideVC(model: newNFCCardModel, proccess: self.currentProccess), animated: true)
            return
        }
        
        if resultState == .nfc_session_unencrypted, !(serialNumber.isNilOrEmpty) {
            // 该卡还未加密
            let okAction = { [weak self] in
                guard let self = self else { return }
                self.navigationController?.popToRootViewController(animated: true)
            }
            let descriptionStr = "app_nfc_card_not_added_desc".lx_localized()
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_card_not_added_title".lx_localized(),
                                                 description: descriptionStr,
                                                 allowCallback: okAction)
            return
        }
        
        if resultState == .nfc_session_encrypted_inList, !(serialNumber.isNilOrEmpty) {
            // 设置过密码，且在 App 首页列表中
            let okAction = { [weak self] in
                guard let self = self else { return }
                self.navigationController?.popToRootViewController(animated: true)
            }
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_card_device_exist_title".lx_localized(),
                                                 description: "app_nfc_card_device_exist_desc".lx_localized(),
                                                 allowCallback: okAction)
            return
        }
        
        if resultState == .nfc_session_password_verify_fail ||
            resultState == .nfc_session_locked,
           !(serialNumber.isNilOrEmpty) {
            // 设置过密码，不在 App 首页列表中，且密码校验不通过
            // 或者检测到还在锁定期间
            
            let unLockAction = { [weak self] in
                guard let self = self else { return }
                DispatchQueue.main.async {
                    // 通知密码设置页面
                    NotificationCenter.default.post(name: LXNFCConst.lxNFCPwErrorNotification, object: nil)
                }
                self.navigationController?.popViewController(animated: true)
            }
            
            let lockAction = { [weak self] in
                guard let self = self else { return }
                DispatchQueue.main.async {
                    // 通知密码设置页面
                    NotificationCenter.default.post(name: LXNFCConst.lxNFCPwErrorNotification, object: nil)
                }
                // 回到 NFC 首页
                if let targetVC = navigationController?.viewControllers.first(where: { $0 is  LXNFCMainVC }) {
                    navigationController?.popToViewController(targetVC, animated: true)
                }
            }
            
//            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_pw_error".lx_localized(),
//                                                 description: "app_nfc_reenter_pw".lx_localized(),
//                                                 allowCallback: okAction)
            LXNFCCrackProtectionHelper.shared.handlePwdError(serialNumber: serialNumber,
                                                             randomCode: randomCode,
                                                             resultState: resultState,
                                                             alertTitle: "app_nfc_pw_error".lx_localized(),
                                                             alertDescription: "app_nfc_reenter_pw".lx_localized(),
                                                             unLockcompletion: unLockAction,
                                                             lockcompletion: lockAction)
            return
        }
        
        if (resultState == .nfc_session_not_lexar_device) {
            // 非 lexar 的卡报错不兼容的设备
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_worng_card_title".lx_localized(),
                                                 description: "app_nfc_worng_card_desc".lx_localized(),
                                                 allowCallback: nil)
            return
        }
        
        // 来到这里说明失败，产品规定统一兜底展示 Fail 的弹窗
        LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_default_title".lx_localized(),
                                             description: "app_nfc_fail_to_read_default_desc".lx_localized(),
                                             allowCallback: nil)
    }
    
    // 处理根据助记词恢复流程 NFC 会话返回
    private func handleRecoveryWithRecoveryKeyProcessSessionFinish (process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?, randomCode: Data?) {
        guard process == .nfc_recoveryKey_recover else { return }
        
        if resultState == .nfc_session_success, let serialNumber = serialNumber, serialNumber != "" {
            // 助记词恢复成功，直接跳转展示灯只有页面
            let newNFCCardModel = LXNFCCardModel()
            newNFCCardModel.serialNumber = serialNumber
            newNFCCardModel.create_time = Int64(Int(Date().timeIntervalSince1970))
            newNFCCardModel.card_name = self.cardName ?? generateUniqueCardName()
            newNFCCardModel.secret_key = self.toUpdateSecretKey ?? Data()
            LXNFCCardLockManager.shared.resetLock(serialNumber: serialNumber)
            self.navigationController?.pushViewController(LXNFCLightGuideVC(model: newNFCCardModel, proccess: self.currentProccess), animated: true)
            return
        }
        
        if resultState == .nfc_session_unencrypted, !(serialNumber.isNilOrEmpty) {
            // 该卡还未加密
            let okAction = { [weak self] in
                guard let self = self else { return }
                self.navigationController?.popToRootViewController(animated: true)
            }
            let descriptionStr = "app_nfc_card_not_added_desc".lx_localized()
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_card_not_added_title".lx_localized(),
                                                 description: descriptionStr,
                                                 allowCallback: okAction)
            return
        }
        
        if resultState == .nfc_session_encrypted_inList, !(serialNumber.isNilOrEmpty) {
            // 设置过密码，且在 App 首页列表中
            let okAction = { [weak self] in
                guard let self = self else { return }
                self.navigationController?.popToRootViewController(animated: true)
            }
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_card_device_exist_title".lx_localized(),
                                                 description: "app_nfc_card_device_exist_desc".lx_localized(),
                                                 allowCallback: okAction)
            return
        }
        
        
        
        
        if resultState == .nfc_session_password_verify_fail ||
            resultState == .nfc_session_locked,
           !(serialNumber.isNilOrEmpty) {
            // 设置过密码，不在 App 列表，且密码校验不通过
            // 或者检测到还在锁定期间
            let unLockAction = { [weak self] in
                guard let self = self else { return }
                // 回到助记词输入页面
                if let targetVC = navigationController?.viewControllers.first(where: { $0 is LXVerifyRecoveryKeyVC }) {
                    navigationController?.popToViewController(targetVC, animated: true)
                }
            }
            
            let lockAction = { [weak self] in
                guard let self = self else { return }
                // 回到 NFC 首页
                if let targetVC = navigationController?.viewControllers.first(where: { $0 is  LXNFCMainVC }) {
                    navigationController?.popToViewController(targetVC, animated: true)
                }
            }
            
//            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_recovery_key_error".lx_localized(),
//                                                 description: "app_nfc_reenter_recovery_key".lx_localized(),
//                                                 allowCallback: okAction)
            LXNFCCrackProtectionHelper.shared.handlePwdError(serialNumber: serialNumber,
                                                             randomCode: randomCode,
                                                             resultState: resultState,
                                                             alertTitle: "app_nfc_recovery_key_error".lx_localized(),
                                                             alertDescription: "app_nfc_reenter_recovery_key".lx_localized(),
                                                             unLockcompletion: unLockAction,
                                                             lockcompletion: lockAction)
            return
        }
        
        if (resultState == .nfc_session_not_lexar_device) {
            // 非 lexar 的卡报错不兼容的设备
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_worng_card_title".lx_localized(),
                                                 description: "app_nfc_worng_card_desc".lx_localized(),
                                                 allowCallback: nil)
            return
        }
        
        // 来到这里说明失败，产品规定统一兜底展示 Fail 的弹窗
        LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_default_title".lx_localized(),
                                             description: "app_nfc_fail_to_read_default_desc".lx_localized(),
                                             allowCallback: nil)
    }
    
    // 处理更改密码流程 NFC 会话返回
    private func handleModifyPwProcessSessionFinish (process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?, randomCode: Data?) {
        guard process == .nfc_modify_password else { return }
        if resultState == .nfc_session_success, let serialNumber = serialNumber, serialNumber != "" {
            // 修改密码成功，成功直接跳转展示灯只有页面
            let newNFCCardModel = LXNFCCardModel()
            newNFCCardModel.serialNumber = serialNumber
            newNFCCardModel.create_time = self.selectedCardModel?.create_time ?? Int64(Int(Date().timeIntervalSince1970))
            newNFCCardModel.card_name = self.selectedCardModel?.card_name ?? serialNumber
            newNFCCardModel.secret_key = self.toUpdateSecretKey ?? Data()
            LXNFCCardLockManager.shared.resetLock(serialNumber: serialNumber)
            self.navigationController?.pushViewController(LXNFCLightGuideVC(model: newNFCCardModel, proccess: self.currentProccess), animated: true)
            return
        }
        
        if resultState == .nfc_session_unencrypted, !(serialNumber.isNilOrEmpty) {
            // 该卡还未加密
            let descriptionStr = "app_nfc_card_not_added_desc".lx_localized()
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_card_not_added_title".lx_localized(),
                                                 description: descriptionStr,
                                                 allowCallback: nil)
            return
        }
        
        if (resultState == .nfc_session_serialNumber_verify_fail), !(serialNumber.isNilOrEmpty) {
            // 设置过密码，序列号校验不通过
            // 如果 LXVerifyRecoveryKeyVC 在导航栈内，则代表前面的步骤用户输入的是助记词
            if let targetVC = navigationController?.viewControllers.first(where: { $0 is LXVerifyRecoveryKeyVC }) {
                let okAction = { [weak self] in
                    guard let self = self else { return }
                    navigationController?.popToViewController(targetVC, animated: true)
                }
                LXNFCResultHandler.presentErrorAlert(title: "app_nfc_device_mismatch".lx_localized(),
                                                     description: "app_nfc_card_fail_to_unlock_desc".lx_localized(),
                                                     allowCallback: okAction)
                return
            }
            
            if let targetVC = navigationController?.viewControllers.first(where: { $0 is LXNFCSetPasswordVC }) {
                let okAction = { [weak self] in
                    guard let self = self else { return }
                    DispatchQueue.main.async {
                        // 通知密码设置页面
                        NotificationCenter.default.post(name: LXNFCConst.lxNFCPwErrorNotification, object: nil)
                    }
                    navigationController?.popToViewController(targetVC, animated: true)
                }
                LXNFCResultHandler.presentErrorAlert(title: "app_nfc_device_mismatch".lx_localized(),
                                                     description: "app_nfc_card_fail_to_unlock_desc".lx_localized(),
                                                     allowCallback: okAction)
                return
            }
        }
        
        if (resultState == .nfc_session_password_verify_fail ||
            resultState == .nfc_session_locked) {
            // 设置过密码，密码校验不通过
            // 或者检测到还在锁定期间
            // 如果 LXVerifyRecoveryKeyVC 在导航栈内，则代表前面的步骤用户输入的是助记词
            if let targetVC = navigationController?.viewControllers.first(where: { $0 is LXVerifyRecoveryKeyVC }) {
                // 前面步骤用户输入的是助记词
                let unLockAction = { [weak self] in
                    guard let self = self else { return }
                    navigationController?.popToViewController(targetVC, animated: true)
                }
                
                let lockAction = { [weak self] in
                    guard let self = self else { return }
                    // 回到 NFC Card 信息设置界面
                    if let targetVC = navigationController?.viewControllers.first(where: { $0 is  LXNFCSettingCardInfoVC }) {
                        navigationController?.popToViewController(targetVC, animated: true)
                    }
                }
                
//                LXNFCResultHandler.presentErrorAlert(title: "app_nfc_recovery_key_error".lx_localized(),
//                                                     description: "app_nfc_reenter_recovery_key".lx_localized(),
//                                                     allowCallback: okAction)
                LXNFCCrackProtectionHelper.shared.handlePwdError(serialNumber: serialNumber,
                                                                 randomCode: randomCode,
                                                                 resultState: resultState,
                                                                 alertTitle: "app_nfc_recovery_key_error".lx_localized(),
                                                                 alertDescription: "app_nfc_reenter_recovery_key".lx_localized(),
                                                                 unLockcompletion: unLockAction,
                                                                 lockcompletion: lockAction)
                return
            }
            
            if let targetVC = navigationController?.viewControllers.first(where: { $0 is LXNFCSetPasswordVC }) {
                // 前面步骤用户输入的是密码
                let unLockAction = { [weak self] in
                    guard let self = self else { return }
                    DispatchQueue.main.async {
                        // 通知密码设置页面
                        NotificationCenter.default.post(name: LXNFCConst.lxNFCPwErrorNotification, object: nil)
                    }
                    navigationController?.popToViewController(targetVC, animated: true)
                }
                
                let lockAction = { [weak self] in
                    guard let self = self else { return }
                    // 回到 NFC Card 信息设置界面
                    if let targetVC = navigationController?.viewControllers.first(where: { $0 is  LXNFCSettingCardInfoVC }) {
                        navigationController?.popToViewController(targetVC, animated: true)
                    }
                }
                
//                LXNFCResultHandler.presentErrorAlert(title: "app_nfc_pw_error".lx_localized(),
//                                                     description: "app_nfc_reenter_pw".lx_localized(),
//                                                     allowCallback: okAction)
                LXNFCCrackProtectionHelper.shared.handlePwdError(serialNumber: serialNumber,
                                                                 randomCode: randomCode,
                                                                 resultState: resultState,
                                                                 alertTitle: "app_nfc_pw_error".lx_localized(),
                                                                 alertDescription: "app_nfc_reenter_pw".lx_localized(),
                                                                 unLockcompletion: unLockAction,
                                                                 lockcompletion: lockAction)
                return
            }
        }
        
        if (resultState == .nfc_session_not_lexar_device) {
            // 非 lexar 的卡报错不兼容的设备
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_worng_card_title".lx_localized(),
                                                 description: "app_nfc_worng_card_desc".lx_localized(),
                                                 allowCallback: nil)
            return
        }
        
        // 来到这里说明失败，产品规定统一兜底展示 Fail 的弹窗
        LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_default_title".lx_localized(),
                                             description: "app_nfc_fail_to_read_default_desc".lx_localized(),
                                             allowCallback: nil)
    }
        
    // MARK: - LXNFCSessionDelegate
    
    func lxNFCSessionFinish(process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?, randomCode: Data?) {
        if resultState == .nfc_session_userCancle {
            // 用户取消等操作啥也不干
            return
        }
        
        if resultState == .nfc_session_stateUnknow {
            // 未知错误
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_default_title".lx_localized(),
                                                 description: "app_nfc_fail_to_read_default_desc".lx_localized(),
                                                 allowCallback: nil)
            return
        }
        
        if resultState == .nfc_session_overtime_lost_connect {
            // 连接超时或连接中断
            logInfo("===== NFC scan overtime")
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_title".lx_localized(),
                                                 description: "app_nfc_fail_to_read_desc".lx_localized(),
                                                 allowCallback: nil)
            return
        }
        
        switch process {
        case .nfc_unknow:
            logDebug("lxNFCSessionFinish nfc_unknow")
        case .nfc_bind:
            self.handleBindProcessSessionFinish(process: process, resultState: resultState, serialNumber: serialNumber)
        case .nfc_unlock:
            self.handleUnlockProcessSessionFinish(process: process, resultState: resultState, serialNumber: serialNumber)
        case .nfc_password_recover:
            self.handleRecoveryWithPwProcessSessionFinish(process: process, resultState: resultState, serialNumber: serialNumber, randomCode: randomCode)
        case .nfc_recoveryKey_recover:
            self.handleRecoveryWithRecoveryKeyProcessSessionFinish(process: process, resultState: resultState, serialNumber: serialNumber, randomCode: randomCode)
        case .nfc_modify_password:
            self.handleModifyPwProcessSessionFinish(process: process, resultState: resultState, serialNumber: serialNumber, randomCode: randomCode)
        case .nfc_delete_card:
            logDebug("lxNFCSessionFinish nfc_delete_card")
        }
    }
}
