//
//  LXNFCSetPasswordVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/15.
//

/**
 * 进入 LXNFCSetPasswordVC 的情况梳理：
 * 1、绑定流程（nfc_bind）：
 *   * 不展示忘记密码；
 *   * 点击下一步进入密码确认流程；
 *   * 密码确认流程也不展示忘记密码；
 *   * 密码确认流程点击下一步进入扫盘流程；
 *   * 扫盘成功进入绑定成功的页面 LXNFCBindSuccessVC ，然后弹窗生成助记词界面 LXGenerateRecoveryKeyVC ；
 *   * 在 LXGenerateRecoveryKeyVC 点击 Next 后进入 LXRetellRecoveryKeyVC；
 *   * 在 LXRetellRecoveryKeyVC 点击 Next 后展示 Complete 弹窗并回到 NFC 首页
 * 2、密码恢复（nfc_password_recover）：
 *   * 展示忘记密码，点击忘记密码进入助记词恢复流程（nfc_recoveryKey_recover）LXVerifyRecoveryKeyVC，在 LXVerifyRecoveryKeyVC 点击 Next 只校验助记词是否在词库内；
 *   * 点击下一步生成密钥进入扫盘流程，不进入密码确认流程；
 *   * 扫盘成功进入扫盘成功灯指示界面 LXNFCLightGuideVC；
 *   * 在 LXNFCLightGuideVC 点击 Finish 后进入 NFC 首页；
 * 3、先进密码恢复流程（nfc_password_recover），点击忘记密码后进入助记词恢复流程（nfc_recoveryKey_recover）：
 *   * 不展示忘记密码；
 *   * 点击下一步进入密码确认流程；
 *   * 密码确认流程也不展示忘记密码；
 *   * 密码确认流程点击下一步进入扫盘流程；
 *   * 扫盘成功进入扫盘成功灯指示界面 LXNFCLightGuideVC；
 *   * 在 LXNFCLightGuideVC 点击 Finish 后弹窗生成助记词界面 LXGenerateRecoveryKeyVC ；
 *   * 在 LXGenerateRecoveryKeyVC 点击 OK 后回到 NFC 首页；
 * 4、更改密码流程（nfc_modify_password）：
 *   * 先进入解锁的流程 （nfc_unlock），展示忘记密码，点击忘记密码进入 nfc_modify_password 流程 LXVerifyRecoveryKeyVC；
 *   * 在 LXVerifyRecoveryKeyVC 点击 Next 后需要判断助记词与密钥生成的助记词是否匹配，匹配则进入 LXNFCSetPasswordVC 的 nfc_modify_password 流程；
 *   * 进入解锁的流程 （nfc_unlock）点击 Next 后需要验证密钥是否匹配，解锁成功后，进入 nfc_modify_password 流程 LXNFCSetPasswordVC；
 *   * 更改密码的 nfc_modify_password 流程 LXNFCSetPasswordVC 不展示忘记密码；
 *   * nfc_modify_password 流程 LXNFCSetPasswordVC 点击下一进入密码确认流程，密码确认流程也不展示忘记密码；
 *   * 密码确认流程点击下一步进入扫盘流程；
 *   * 扫盘成功进入扫盘成功灯指示界面 LXNFCLightGuideVC；
 *   * 在 LXNFCLightGuideVC 点击 Finish 后进入 LXGenerateRecoveryKeyVC；
 *   * 在 LXGenerateRecoveryKeyVC 点击 OK 后回到 LXNFCSettingCardInfoVC；
 */



class LXNFCSetPasswordVC: LXNFCBaseVC, UIGestureRecognizerDelegate {
    
    // MARK: - Properties
    var cardName: String?  // SSD 的名称，如在绑定的流程里，前一步起的名称
    private var currentProccess: LXNFCProcessType // 当前对应的流程（绑卡、解密、更改密码、删除密码等）
    private var cardModel: LXNFCCardModel? = nil  // 上一步传入的 LXNFCCardModel
    private var oldSecretKey: Data? = nil        // 上一步传入的密钥，如助记词恢复和修改密码步骤里上一步需要将就的密码或助记词生成的密钥传入
    private var setPwView: LXNFCSetPasswordView?
    private var hideBack: Bool = false
    
    // MARK: - Init
    init(proccess: LXNFCProcessType, model: LXNFCCardModel? = nil, oldSecretKey: Data? = nil, hideBack: Bool = false) {
        self.currentProccess = proccess
        self.cardModel = model
        self.oldSecretKey = oldSecretKey
        self.hideBack = hideBack
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: LXNFCConst.lxNFCPwErrorNotification, object: nil)
   }
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        NotificationCenter.default.addObserver(self, selector: #selector(scanResultPwError), name: LXNFCConst.lxNFCPwErrorNotification, object: nil)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if self.hideBack {
            // 设置手势代理
            self.navigationController?.interactivePopGestureRecognizer?.delegate = self
        }
        
        if let setPwView = self.setPwView {
            setPwView.setTextFieldFirstResponder()
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if self.hideBack {
            // 恢复 delegate（避免影响其他页面）
            self.navigationController?.interactivePopGestureRecognizer?.delegate = nil
        }
    }
    
    // MARK: - Private Methods
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNFCNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: self.hideBack ? .l_none : .l_back, rightItemsType: .r_close)
        }
        
        var title = "app_nfc_set_password_nfc_card".lx_localized()
        var subTitle = "app_nfc_set_password_nfc_card_desc".lx_localized()
        if self.currentProccess == .nfc_unlock {
            title = "app_nfc_recovery_enter_current_pw".lx_localized()
            subTitle = ""
        }
        
        if self.currentProccess == .nfc_modify_password {
            title = "app_nfc_set_new_password_nfc_card".lx_localized()
        }
        
        if self.currentProccess == .nfc_password_recover  {
            title = "app_nfc_enter_password_nfc_card".lx_localized()
            subTitle = "app_nfc_enter_password_nfc_card_desc".lx_localized()
        }
        self.setPwView = LXNFCSetPasswordView(frame: CGRect(x: 0, y: 0, width: 0, height: 0), proccess: self.currentProccess, title: title, subTitle: subTitle)
        view.addSubview(self.setPwView ?? LXNFCSetPasswordView(frame: CGRect(x: 0, y: 0, width: 0, height: 0), proccess: self.currentProccess, title: title, subTitle: subTitle))
        self.setPwView?.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        
        self.setPwView?.clickNextClosure = { [weak self] password -> Void in
            guard let self = self else { return }
            self.clickNextAction(password: password)
        }
        
        setPwView?.clickForgetClosure = { [weak self] in
            guard let self = self else { return }
            self.clickForgetPasswordAction()
        }
        
        view.layoutIfNeeded()
    }
    
    // MARK: - Notifications
    
    @objc private func scanResultPwError () {
        // 扫盘结果出现密码错误，则清除输入框内的内容
        guard let setPwView = self.setPwView else { return }
        setPwView.clearAllCodeTextFields()
    }
    
    // MARK: - Actions
    
    // 点击了下一步
    private func clickNextAction (password: String?) {
        if self.currentProccess == .nfc_bind {
            // 绑定流程点击下一步进入密码确认流程
            guard let toConfirmPassword = password else { return }
            let confirmVC = LXNFCConfirmPasswordVC(toConfirmPassword: toConfirmPassword, proccess: self.currentProccess)
            confirmVC.cardName = self.cardName
            self.navigationController?.pushViewController(confirmVC, animated: true)
            return
        }
        
        if self.currentProccess == .nfc_recoveryKey_recover {
            // 助记词恢复流程点击下一步进入密码确认流程
            guard let toConfirmPassword = password else { return }
            let confirmVC = LXNFCConfirmPasswordVC(toConfirmPassword: toConfirmPassword, proccess: self.currentProccess, oldSecretKey: self.oldSecretKey)
            self.navigationController?.pushViewController(confirmVC, animated: true)
            return
        }
        
        if self.currentProccess == .nfc_unlock {
           // 解锁流程（修改密码流程第一次展示 LXNFCSetPasswordVC，先解锁后进修改密码流程）点击下一步
            // 进入 nfc_modify_password 流程 LXNFCSetPasswordVC
            guard let pw = password else { return }
            if let secretKey = LXRecoveryKeyService.generateSecretKeyWithPassWord(password: pw) {
                let vc = LXNFCSetPasswordVC(proccess: .nfc_modify_password, model: self.cardModel, oldSecretKey: secretKey)
                vc.cardName = self.cardModel?.card_name
                self.navigationController?.pushViewController(vc, animated: true)
            } else {
                logInfo("Error: nfc_modify_password secretKey is nil")
            }
            return
        }
        
        if self.currentProccess == .nfc_modify_password {
            // 修改密码流程第二次展示 LXNFCSetPasswordVC 点击下一步进入密码确认流程
            guard let toConfirmPassword = password else { return }
            let confirmVC = LXNFCConfirmPasswordVC(toConfirmPassword: toConfirmPassword, proccess: self.currentProccess, oldSecretKey: self.oldSecretKey, selectedCardModel: self.cardModel)
            self.navigationController?.pushViewController(confirmVC, animated: true)
            return
        }
        
        if self.currentProccess == .nfc_password_recover {
            // 密码恢复的流程点击下一步进入扫盘的流程
            guard let pw = password else { return }
            if let secretKey = LXRecoveryKeyService.generateSecretKeyWithPassWord(password: pw) { // 利用用户输入的密码生成密钥
                let scanVC = LXNFCScanCardVC(cardName: nil, toVerifySecretKey: secretKey, proccess: self.currentProccess)
                self.navigationController?.pushViewController(scanVC, animated: true)
            } else {
                logInfo("Error: nfc_password_recover secretKey is nil")
            }
            return
        }
    }
    
    // 点击了忘记密码
    private func clickForgetPasswordAction () {
        if self.currentProccess == .nfc_password_recover {
            // 密码恢复流程 nfc_password_recover，点击忘记密码进入 LXVerifyRecoveryKeyVC，转变为助记词灰度流程 nfc_recoveryKey_recover
            self.navigationController?.pushViewController(LXVerifyRecoveryKeyVC(proccess: LXNFCProcessType.nfc_recoveryKey_recover), animated: true)
            return
        }
        
        if self.currentProccess == .nfc_unlock {
            // 解锁流程 nfc_unlock（先解锁后进修改密码流程），点击忘记密码进入 LXVerifyRecoveryKeyVC，，转变为修改密码流程
            self.navigationController?.pushViewController(LXVerifyRecoveryKeyVC(proccess: LXNFCProcessType.nfc_modify_password, model: self.cardModel), animated: true)
            return
        }
    }
    
    // MARK: - UIGestureRecognizerDelegate
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if self.hideBack {
            return false // 禁止手势开始，在单个页面不让手势左滑返回
        } else {
            return true
        }
    }
}
