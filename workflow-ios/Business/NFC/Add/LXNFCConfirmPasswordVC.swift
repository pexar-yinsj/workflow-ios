//
//  LXNFCConfirmPasswordVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/19.
//

class LXNFCConfirmPasswordVC: LXNFCBaseVC {
    
    // MARK: - Properties
    var cardName: String?  // SSD 的名称，如在绑定的流程里，前一步起的名称
    private var toConfirmPassword: String // 上一步传入的密码
    private var currentProccess: LXNFCProcessType // 当前对应的流程（绑卡、解密、更改密码、删除密码等）
    private var oldSecretKey: Data? = nil        // 上一步传入的密钥，如助记词恢复和修改密码步骤里上一步需要将就的密码或助记词生成的密钥传入
    private var selectedCardModel: LXNFCCardModel? = nil // 前一步传入的卡 model，如解锁和修改密码等流程，需要校验从 SSD 里读取出的序列号和传入的 model 的序列号是否一致
    private var setPwView: LXNFCSetPasswordView?

    // MARK: - Init
    init(toConfirmPassword: String, proccess: LXNFCProcessType, oldSecretKey: Data? = nil, selectedCardModel: LXNFCCardModel? = nil) {
        self.toConfirmPassword = toConfirmPassword
        self.currentProccess = proccess
        self.oldSecretKey = oldSecretKey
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
        if let setPwView = self.setPwView {
            self.setPwView?.setTextFieldFirstResponder()
        }
    }
    
    // MARK: - Private Methods
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back, rightItemsType: .r_close)
        }
        
        self.setPwView = LXNFCSetPasswordView(frame: CGRect(x: 0, y: 0, width: 0, height: 0), proccess: self.currentProccess, title: "app_nfc_confirm_password_nfc_card".lx_localized(), subTitle: "app_nfc_confirm_password_nfc_card_desc".lx_localized())
        setPwView?.toVerifyPassword = self.toConfirmPassword
        view.addSubview(self.setPwView ?? LXNFCSetPasswordView(frame: CGRect(x: 0, y: 0, width: 0, height: 0), proccess: self.currentProccess, title: "app_nfc_confirm_password_nfc_card".lx_localized(), subTitle: "app_nfc_confirm_password_nfc_card_desc".lx_localized()))
        self.setPwView?.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        
        self.setPwView?.clickNextClosure = { [weak self] password -> Void in
            guard let self = self else { return }
            self.clickNextAction(password: password)
        }
        
        self.setPwView?.clickForgetClosure = { [weak self] in
            guard let self = self else { return }
            self.clickForgetPasswordAction()
        }
        
        view.layoutIfNeeded()
    }
    
    // MARK: - Actions
    
    private func clickNextAction (password: String?) {
        guard let pw = password, pw == self.toConfirmPassword else { return }
        if let newSecretKey = LXRecoveryKeyService.generateSecretKeyWithPassWord(password: pw) { // 利用用户输入的密码生成新的密钥
            if let oldSecretKey = self.oldSecretKey {
                // 如果上一步有传入 oldSecretKey，如助记词恢复或修改密码流程，则 oldSecretKey 为待验证的 toVerifySecretKey
                self.navigationController?.pushViewController(LXNFCScanCardVC(cardName: self.cardName,
                                                                              toUpdateSecretKey: newSecretKey,
                                                                              toVerifySecretKey: oldSecretKey,
                                                                              proccess: self.currentProccess,
                                                                              selectedCardModel: self.selectedCardModel), animated: true)
            } else {
                // 如果上一步没有传入 oldSecretKey 如绑定流程，则 newSecretKey 为待验证的 SecretKey
                self.navigationController?.pushViewController(LXNFCScanCardVC(cardName: self.cardName,
                                                                              toVerifySecretKey: newSecretKey,
                                                                              proccess: self.currentProccess), animated: true)
            }
        } else {
            logInfo("Error: secretKey is nil")
        }
    }
    
    // 点击了忘记密码
    private func clickForgetPasswordAction () {
        // 不存在确认密码页面展示忘记密码 button 的情况
    }
}
