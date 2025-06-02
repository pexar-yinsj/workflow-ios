//
//  LXNFCSetPasswordVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/15.
//

class LXNFCSetPasswordVC: LXNFCBaseVC {
    
    // MARK: - Properties
    var cardName: String?  // SSD 的名称，如在绑定的流程里，前一步起的名称
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back, rightItemsType: .r_close)
        }
    }
    
    // MARK: - Private Methods
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back, rightItemsType: .r_close)
        }
        
        let setPwView = LXNFCSetPasswordView(frame: CGRect(x: 0, y: 0, width: 0, height: 0), title: "Set a Password".lx_localized(), subTitle: "set a 6-digit password for your device.".lx_localized())
        view.addSubview(setPwView)
        setPwView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        
        setPwView.clickNextClosure = { [weak self] password -> Void in
            guard let self = self else { return }
            self.clickNextAction(password: password)
        }
        
        setPwView.clickForgetClosure = { [weak self] in
            guard let self = self else { return }
            self.clickForgetPasswordAction()
        }
        
        view.layoutIfNeeded()
    }
    
    // MARK: - Actions
    
    // 点击了下一步
    private func clickNextAction (password: String?) {
        guard let toConfirmPassword = password else { return }
        let confirmVC = LXNFCConfirmPasswordVC(toConfirmPassword: toConfirmPassword)
        confirmVC.cardName = self.cardName
        self.navigationController?.pushViewController(confirmVC, animated: true)
    }
    
    // 点击了忘记密码
    private func clickForgetPasswordAction () {
        LXNFCAddDeviceService.shared.addDrvicetype = .nfc_bind
        self.navigationController?.pushViewController(LXVerifyRecoveryKeyVC(), animated: true)
    }
}
