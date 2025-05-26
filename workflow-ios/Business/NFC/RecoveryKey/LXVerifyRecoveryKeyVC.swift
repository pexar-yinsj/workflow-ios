//
//  LXVerifyRecoveryKeyVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

class LXVerifyRecoveryKeyVC: LXBaseVC {
    // MARK: - Properties
    private var enterView: LXVerifyRecoveryKeyView?
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNavigationController {
            let onClickLeftBack = { [weak self] in
                guard let self = self else { return }
                // 点击左上角返回时，将添加新卡的类型设置回去
                LXNFCAddDeviceService.shared.addDrvicetype = .recovery_from_password
                self.navigationController?.popViewController(animated: true)
            }
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back, rightItemsType: .r_close, leftBackBtnTapClosure: onClickLeftBack)
        }
    }
    
    // MARK: - Private Methods
    
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        let enterView = LXVerifyRecoveryKeyView()
        view.addSubview(enterView)
        self.enterView = enterView
        enterView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        enterView.clickNextClosure = { [weak self] recoveryKeys in
            guard let self = self else { return }
            self.clickNextAction(recoveryKeys: recoveryKeys)
        }
        view.layoutIfNeeded()
    }
    
    // 判断输入的助记词是否匹配
    private func isRecoveryKeyRight (recoveryKeys: LXRecoveryKeyModel?) -> Bool {
        guard let model = recoveryKeys else { return false }
        // 校验助记词是否合法，这里 仅仅只需要判断输入的 12 个助记词是否都在词库中，不做单个单词的合法性校验
        return LXRecoveryKeyService.isUserInputRecoveryKeyAllInMnemonicList(userInputModel: model)
    }
    
    // MARK: - Actions
    
    private func clickNextAction (recoveryKeys: LXRecoveryKeyModel?) {
        guard let model = recoveryKeys else { return }
        if isRecoveryKeyRight(recoveryKeys: model) {
            // 输入的助记词合法
            // TODO: taco 需要用输入的助记词生成密钥
            self.navigationController?.pushViewController(LXNFCSetPasswordVC(), animated: true)
        } else {
            // 助记词匹配失败
            self.enterView?.highlightWrongInputWithWords()
        }
    }
}
