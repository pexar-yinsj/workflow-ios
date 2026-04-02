//
//  LXNFCLightGuideVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/3.
//

class LXNFCLightGuideVC: LXNFCBaseVC, UIGestureRecognizerDelegate {
    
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
        if let nav = navigationController as? LXNFCNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_none, rightItemsType: .r_none)
        }
        
        let guideView = LXNFCLightGuideView(proccess: self.currentProccess)
        view.addSubview(guideView)
        guideView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        guideView.clickedFinishClosure =  { [weak self] in
            guard let self = self else { return }
            self.clickFinishAction()
        }
        guideView.clickedTryAgainClosure =  { [weak self] in
            guard let self = self else { return }
            self.clickedTryAgainAction()
        }
        view.layoutIfNeeded()
    }
    
    // 展示添加助记词的弹窗
    private func presentAddRecoveryKeyAlert () {
        let descriptionStr = "app_nfc_create_recovery_key_dialog_tip".lx_localized()
        let createAction = { [weak self] in
            guard let self = self else { return }
            self.clickRecoveryKeyAction()
        }
        
        let skipAction = { [weak self] in
            guard let self = self else { return }
            self.clickSkipAction()
        }
        
        LXAlertView.showLXAlertView(topImageName: "nfc_alert",
                                    title: "app_nfc_create_recovery_key".lx_localized(),
                                    description: descriptionStr,
                                    attributedDescription: nil,
                                    allowBtnTitle: "app_nfc_create_now".lx_localized(),
                                    cancleBtnTitle: "skip".lx_localized(),
                                    cancleBtnType: LXAlertButtonType.light_border,
                                    allowCallback: createAction,
                                    cancleCallBack: skipAction)
    }
    
    // MARK: - Actions
    
    private func clickFinishAction () {
        guard let model  = self.currentModel else {
            logInfo("NFC clickOKAction model is nil")
            return
        }
        if self.currentProccess == .nfc_password_recover {
            // 密码恢复流程扫盘成功后，进入灯指示界面，点击 Finish 后回到 NFC 首页
            let (success, msg) = LXNFCCardManager.shared.saveNewNFCCardModel(model: model)
            if !success {
                // 保存本地失败
                LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_default_title".lx_localized(),
                                                     description: msg ?? "app_nfc_fail_to_read_default_desc".lx_localized(),
                                                     allowCallback: nil)
                return
            }
            self.navigationController?.popToRootViewController(animated: true)
            return
        }
        
        
        
        if self.currentProccess == .nfc_recoveryKey_recover {
            // 助记词恢复流程，点击 Finish 后弹窗生成助记词
            let (success, msg) = LXNFCCardManager.shared.saveNewNFCCardModel(model: model)
            if !success {
                // 保存本地失败
                LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_default_title".lx_localized(),
                                                     description: msg ?? "app_nfc_fail_to_read_default_desc".lx_localized(),
                                                     allowCallback: nil)
                return
            }
            self.presentAddRecoveryKeyAlert()
            return
        }
        
        if self.currentProccess == .nfc_modify_password {
            // 修改密码流程，点击 Finish 后弹窗生成助记词
            let (success, msg) = LXNFCCardManager.shared.updateNFCCardModel(serialNumber: model.serialNumber, model: model)
            if !success {
                // 保存本地失败
                LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_default_title".lx_localized(),
                                                     description: msg ?? "app_nfc_fail_to_read_default_desc".lx_localized(),
                                                     allowCallback: nil)
                return
            }
            self.presentAddRecoveryKeyAlert()
            return
        }
                
        // 兜底
        self.navigationController?.popToRootViewController(animated: true)
    }
    
    private func clickedTryAgainAction () {
        if let targetVC = navigationController?.viewControllers.last(where: { $0 is LXNFCScanCardVC }) as? LXNFCScanCardVC {
            navigationController?.popToViewController(targetVC, animated: true)
            // 使用 transitionCoordinator 在动画结束后执行
            navigationController?.transitionCoordinator?.animate(alongsideTransition: nil) { _ in
                targetVC.startScanAction()
            }
        } else {
            // 兜底
            self.navigationController?.popToRootViewController(animated: true)
        }
    }
    
    // 点击了 “跳过” 添加助记词
    private func clickSkipAction () {
        if let targetVC = navigationController?.viewControllers.first(where: { $0 is LXNFCSettingCardInfoVC }) {
            // 跳转到 LXNFCSettingCardInfoVC
            navigationController?.popToViewController(targetVC, animated: true)
        } else {
            self.navigationController?.popToRootViewController(animated: true)
        }
    }
    
    // 点击了 “立即添加” 助记词
    private func clickRecoveryKeyAction () {
        guard let model = self.currentModel else {
            logInfo("NFC clickRecoveryKeyAction currentModel is nil")
            return
        }
        self.navigationController?.pushViewController(LXGenerateRecoveryKeyVC(currentModel: model, proccess: self.currentProccess), animated: true)
    }
    
    // MARK: - UIGestureRecognizerDelegate
    
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        return false // 禁止手势开始，在单个页面不让手势左滑返回
    }
}
