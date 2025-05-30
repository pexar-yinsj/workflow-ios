//
//  LXNFCScanCardVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/20.
//

class LXNFCScanCardVC: LXNFCBaseVC, LXNFCSessionDelegate {
    // MARK: - Properties
    private let password: String
    
    // MARK: - Init
    init(password: String) {
        self.password = password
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
    
    // MARK: - Actions
    
    // 开始扫描
    private func startScanAction () {
        if LXNFCStateCenter.shared.isNFCEnable(), let securityKey = LXRecoveryKeyService.generateSecurityKeyWithPassWord(password: self.password) {
            LXNFCSessionManager.shared.lxNFCDelegate = self
            LXNFCSessionManager.shared.startSession(process: .nfc_bind, securityKey: securityKey)
        }
    }
    
    // 展示非 Lexar SSD 的弹窗
    private func presentNotLexarSSDAlert () {
        LXAlertView.showLXAlertView(topImageName: "common_error",
                                    title: "Incompatible Device",
                                    description: "Please use a Lexar NFC Encryption SSD and try again.",
                                    attributedDescription: nil,
                                    allowBtnTitle: "ok".lx_localized(),
                                    cancleBtnTitle: nil,
                                    allowCallback: nil,
                                    cancleCallBack: nil)
    }
    
    // 展示已经加密的弹窗
    private func presentEncryptedAlert (serialNumber: String?) {
        let okAction = { [weak self] in
            guard let self = self else { return }
            self.navigationController?.popToRootViewController(animated: true)
        }
        let descriptionStr = isSSDAlreadyInHomePageList(serialNumber: serialNumber) ? "Check it on the NFC homepage." : "Please go to 'Add Device' and click  'Re-add' to try again."
        LXAlertView.showLXAlertView(topImageName: "common_error",
                                    title: "Device Already Set Up",
                                    description: descriptionStr,
                                    attributedDescription: nil,
                                    allowBtnTitle: "ok".lx_localized(),
                                    cancleBtnTitle: nil,
                                    allowCallback: okAction,
                                    cancleCallBack: nil)
    }
    
    // 判断是否已经在 NFC 首页列表里
    private func isSSDAlreadyInHomePageList (serialNumber: String?) -> Bool {
        guard !(serialNumber.isNilOrEmpty) else {
            return false
        }
        let allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
        return allNFCCards.contains { $0.serialNumber == serialNumber }
    }
    
    // MARK: - LXNFCSessionDelegate
    
    func lxNFCSessionFinish(process: LXNFCProcessType, resultState: LXNFCState, serialNumber: String?) {
        guard process == .nfc_bind else { return }
        
        if resultState == .nfc_userCancle {
            // 用户取消等操作啥也不干
            return
        }
        
        if resultState == .nfc_bindSuccess, !(serialNumber.isNilOrEmpty) {
            // 绑定成功
            // TODO: taco 生成新的 newNFCCardModel 并保存，同时发出通知让设备列表页面更新
            self.navigationController?.pushViewController(LXNFCScanSuccessVC(), animated: true)
            return
        }
        
        if resultState == .nfc_encrypted, !(serialNumber.isNilOrEmpty) {
            // 已经加密了
            presentEncryptedAlert(serialNumber: serialNumber)
            return
        }
        
        // 来到这里说明绑卡失败，产品规定统一展示非 Lexar SSD 的弹窗，然后跳转到 NFC 首页
        presentNotLexarSSDAlert()
    }
}
