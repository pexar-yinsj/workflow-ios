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
    private var secretKey: Data  // 上一步传入的 secretKey
    
    // MARK: - Init
    init(cardName: String?, secretKey: Data) {
        self.cardName = cardName
        self.secretKey = secretKey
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
    
    // MARK: - Private Methods
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back, rightItemsType: .r_close)
        }
        
        let scanView = LXNFCScanCardView()
        view.addSubview(scanView)
        scanView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        scanView.clickStartScanClosure = { [weak self] in
            guard let self = self else { return }
            self.startScanAction()
        }
        
        view.layoutIfNeeded()
        startScanAction()
    }
    
    // 处理绑定流程 NFC 会话返回
    private func handleBindProcessSessionFinish (process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?) {
        guard process == .nfc_bind else { return }
        
        if resultState == .nfc_userCancle {
            // 用户取消等操作啥也不干
            return
        }
        
        if resultState == .nfc_bindSuccess, let serialNumber = serialNumber, serialNumber != "" {
            // 绑定成功
            // TODO: taco 同时发出通知让设备列表页面更新
            let newNFCCardModel = LXNFCCardModel()
            newNFCCardModel.create_time = Int64(Int(Date().timeIntervalSince1970))
            newNFCCardModel.id = newNFCCardModel.create_time  // TODO: - taco 这里要跟安卓确认 id 的生产规则
            newNFCCardModel.serialNumber = serialNumber
            newNFCCardModel.card_name = self.cardName ?? String(Int(Date().timeIntervalSince1970))
            newNFCCardModel.secret_key = self.secretKey
            let (success, msg) = LXNFCCardManager.shared.saveNewNFCCardModel(model: newNFCCardModel)
            if success {
                // 保存到本地成功
                self.navigationController?.pushViewController(LXNFCScanSuccessVC(secretKey: self.secretKey), animated: true)
            } else {
                // 保存本地失败
                presentErrorAlert(topImageName: "common_error",
                                  title: "Incompatible Device",
                                  description: msg ?? "Add Fail",
                                  allowBtnTitle: "ok".lx_localized(),
                                  allowCallback: nil)
            }
            return
        }
        
        if resultState == .nfc_encrypted, !(serialNumber.isNilOrEmpty) {
            // 已经加密了
            let okAction = { [weak self] in
                guard let self = self else { return }
                self.navigationController?.popToRootViewController(animated: true)
            }
            let descriptionStr = isSSDAlreadyInHomePageList(serialNumber: serialNumber) ? "Check it on the NFC homepage." : "Please go to 'Add Device' and click  'Re-add' to try again."
            presentErrorAlert(topImageName: "common_error",
                              title: "Device Already Set Up",
                              description: descriptionStr,
                              allowBtnTitle: "ok".lx_localized(),
                              allowCallback: okAction)
            return
        }
        
        // 来到这里说明绑卡失败，产品规定统一展示非 Lexar SSD 的弹窗，然后跳转到 NFC 首页
        presentErrorAlert(topImageName: "common_error",
                          title: "Incompatible Device",
                          description: "Please use a Lexar NFC Encryption SSD and try again.",
                          allowBtnTitle: "ok".lx_localized())
    }
    
    // 处理解锁流程 NFC 会话返回
    private func handleUnlockProcessSessionFinish (process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?) {
        
    }
    
    // 处理更改密码流程 NFC 会话返回
    private func handleModifyPwProcessSessionFinish (process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?) {
        
    }
    
    // 处理删除密码流程 NFC 会话返回
    private func handleDeletePwProcessSessionFinish (process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?) {
        
    }
        
    // 判断是否已经在 NFC 首页列表里
    private func isSSDAlreadyInHomePageList (serialNumber: String?) -> Bool {
        guard !(serialNumber.isNilOrEmpty) else {
            return false
        }
        let allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
        return allNFCCards.contains { $0.serialNumber == serialNumber }
    }
    
    // 展示错误的弹窗
    private func presentErrorAlert (topImageName: String? = nil,
                                    title: String? = nil,
                                    description: String? = nil,
                                    attributedDescription: NSAttributedString? = nil,
                                    allowBtnTitle: String? = nil,
                                    cancleBtnTitle: String? = nil,
                                    allowCallback: LXAlertAllowCallBack? = nil,
                                    cancleCallBack: LXAlertCancleCallBack? = nil) {
        LXAlertView.showLXAlertView(topImageName: topImageName,
                                    title: title,
                                    description: description,
                                    attributedDescription: attributedDescription,
                                    allowBtnTitle: allowBtnTitle,
                                    cancleBtnTitle: cancleBtnTitle,
                                    allowCallback: allowCallback,
                                    cancleCallBack: cancleCallBack)
    }
    
    
    // MARK: - Actions
    
    // 开始扫描
    private func startScanAction () {
        if NFCNDEFReaderSession.readingAvailable {
            LXNFCSessionManager.shared.lxNFCDelegate = self
            LXNFCSessionManager.shared.startSession(process: .nfc_bind, secretKey: self.secretKey)
        }
    }
    
    // MARK: - LXNFCSessionDelegate
    
    func lxNFCSessionFinish(process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?) {
        switch process {
        case .nfc_unknow:
            logDebug("lxNFCSessionFinish nfc_unknow")
        case .nfc_bind:
            self.handleBindProcessSessionFinish(process: process, resultState: resultState, serialNumber: serialNumber)
        case .nfc_unlock:
            self.handleUnlockProcessSessionFinish(process: process, resultState: resultState, serialNumber: serialNumber)
        case .nfc_modify_password:
            self.handleModifyPwProcessSessionFinish(process: process, resultState: resultState, serialNumber: serialNumber)
        case .nfc_delete_password:
            self.handleModifyPwProcessSessionFinish(process: process, resultState: resultState, serialNumber: serialNumber)
        }
    }
}
