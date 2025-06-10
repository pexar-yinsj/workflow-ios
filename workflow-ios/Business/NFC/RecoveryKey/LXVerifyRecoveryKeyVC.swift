//
//  LXVerifyRecoveryKeyVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

class LXVerifyRecoveryKeyVC: LXNFCBaseVC {
    // MARK: - Properties
    private var enterView: LXVerifyRecoveryKeyView?
    private var currentProccess: LXNFCProcessType // 当前对应的流程（绑卡、解密、更改密码、删除密码等）
    private var cardModel: LXNFCCardModel? = nil
    
    // MARK: - Init
    init(proccess: LXNFCProcessType, model: LXNFCCardModel? = nil) {
        self.currentProccess = proccess
        self.cardModel = model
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
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNavigationController {
            let onClickLeftBack = { [weak self] in
                guard let self = self else { return }
                // 点击左上角返回时，将添加新卡的类型设置回去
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
        // 这里 仅仅只需要判断输入的 12 个助记词是否都在词库中，不做单个单词的合法性校验
        return LXRecoveryKeyService.isUserInputRecoveryKeyAllInMnemonicList(userInputModel: model)
        // 注意：如果当前是修改密码的流程，不需要判断用户输入的助记词是否跟密钥匹配，因为要防止攻击重放试出用户的密码
    }
    
    // MARK: - Actions
    
    private func clickNextAction (recoveryKeys: LXRecoveryKeyModel?) {
        guard let model = recoveryKeys else { return }
        if isRecoveryKeyRight(recoveryKeys: model), let secretKey = LXRecoveryKeyService.generateSecretKeyWithRecoveryModel(model: model) {
            // 输入的助记词合法
            self.navigationController?.pushViewController(LXNFCSetPasswordVC(proccess: self.currentProccess, model: self.cardModel, oldSecretKey: secretKey), animated: true)
        } else {
            // 助记词匹配失败
            self.enterView?.highlightWrongInputWithWords()
        }
    }
}
