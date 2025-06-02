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

    // MARK: - Init
    init(toConfirmPassword: String) {
        self.toConfirmPassword = toConfirmPassword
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
    
    // MARK: - Private Methods
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back, rightItemsType: .r_close)
        }
        
        let setPwView = LXNFCSetPasswordView(frame: CGRect(x: 0, y: 0, width: 0, height: 0), title: "Confirm Your Password".lx_localized(), subTitle: "Re-enter the 6-digit password to confirm".lx_localized())
        setPwView.toVerifyPassword = self.toConfirmPassword
        view.addSubview(setPwView)
        setPwView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        
        setPwView.clickNextClosure = { [weak self] password -> Void in
            guard let self = self else { return }
            self.clickNextAction(password: password)
        }
    }
    
    // MARK: - Actions
    private func clickNextAction (password: String?) {
        guard let pw = password, pw == self.toConfirmPassword else { return }
        if let secretKey = LXRecoveryKeyService.generateSecretKeyWithPassWord(password: pw) { // 利用用户输入的密码生成密钥
            self.navigationController?.pushViewController(LXNFCScanCardVC(cardName: self.cardName, secretKey: secretKey), animated: true)
        } else {
            NSLog("Error: secretKey is nil")
        }
    }
}
