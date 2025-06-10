//
//  LXNFCBindSuccessVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/20.
//

class LXNFCBindSuccessVC: LXNFCBaseVC, UIGestureRecognizerDelegate {
    
    // MARK: - Properties
    private var currentModel: LXNFCCardModel?  // 上一步传入的 model
    private var currentProccess: LXNFCProcessType // 当前扫描卡对应的流程（绑卡、解密、更改密码、删除密码等）
    
    // MARK: - Init
    init(model: LXNFCCardModel, proccess: LXNFCProcessType) {
        self.currentModel = model
        self.currentProccess = proccess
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
        // 设置手势代理
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // 恢复 delegate（避免影响其他页面）
        self.navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }
    
    // MARK: - Private Methods
    
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_none, rightItemsType: .r_none)
        }
        
        let successView = LXNFCBindSuccessView()
        view.addSubview(successView)
        successView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        successView.clickedOKClosure =  { [weak self] in
            guard let self = self else { return }
            self.clickOKAction()
        }
        view.layoutIfNeeded()
    }
    
    // 展示添加助记词的弹窗
    private func presentAddRecoveryKeyAlert () {
        let descriptionStr = "The Recovery Key allows you to restore acess to your NFC Encryption SSD if you forget your password. This is your only chance to create a Recovery Key. If you skip this step, you will not be able to generate it later. We strongly recommend creating it now to ensure you can always access your data."
        let createAction = { [weak self] in
            guard let self = self else { return }
            self.clickRecoveryKeyAction()
        }
        
        let skipAction = { [weak self] in
            guard let self = self else { return }
            self.clickSkipAction()
        }
        
        LXAlertView.showLXAlertView(topImageName: "nfc_alert",
                                    title: "Create a Recovery Key",
                                    description: descriptionStr,
                                    attributedDescription: nil,
                                    allowBtnTitle: "Create Now".lx_localized(),
                                    cancleBtnTitle: "Skip".lx_localized(),
                                    cancleBtnType: LXAlertButtonType.light_border,
                                    allowCallback: createAction,
                                    cancleCallBack: skipAction)
    }
    
    // MARK: - Actions
    
    private func clickOKAction () {
        guard let model  = self.currentModel else {
            logInfo("NFC clickOKAction model is nil")
            return
        }
        let (success, msg) = LXNFCCardManager.shared.saveNewNFCCardModel(model: model)
        if success {
            // 保存到本地成功
            self.presentAddRecoveryKeyAlert()
        } else {
            // 保存本地失败
            LXNFCResultHandler.presentErrorAlert(title: "Incompatible Device",
                                                 description: msg ?? "Add Fail",
                                                 allowCallback: nil)
        }
    }
    
    // 点击了 “跳过” 添加助记词
    private func clickSkipAction () {
        self.navigationController?.popToRootViewController(animated: true)
    }
    
    // 点击了 “立即添加” 助记词
    private func clickRecoveryKeyAction () {
        guard let secretKey = self.currentModel?.secret_key else {
            logInfo("NFC clickRecoveryKeyAction secretKey is nil")
            return
        }
        self.navigationController?.pushViewController(LXGenerateRecoveryKeyVC(secretKey: secretKey, proccess: self.currentProccess), animated: true)
    }
    
    // MARK: - UIGestureRecognizerDelegate
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        return false // 禁止手势开始，在单个页面不让手势左滑返回
    }
}
