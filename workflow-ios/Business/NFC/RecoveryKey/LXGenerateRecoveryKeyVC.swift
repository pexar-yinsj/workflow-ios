//
//  LXGenerateRecoveryKeyVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

class LXGenerateRecoveryKeyVC: LXNFCBaseVC {
    
    // MARK: - Properties
    private var retellInputsCache = LXRetellInputsCache()
    private var recoveryKeysModel: LXRecoveryKeyModel?
        
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        self.recoveryKeysModel = LXRecoveryKeyService.generateRecoveryKeyModel(secretKey: LXNFCAddDeviceService.shared.newNFCCardModel.secret_key.bytes)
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
        if let recoveryKeysModel = self.recoveryKeysModel {
            let addView = LXGenerateRecoveryKeyView(recoveryKeyModel: recoveryKeysModel)
            view.addSubview(addView)
            addView.snp.makeConstraints { make in
                make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
                make.bottom.left.right.equalToSuperview()
            }
            addView.clickNextClosure = { [weak self] in
                guard let self = self else { return }
                self.clickNextAction()
            }
        }
        
        view.layoutIfNeeded()
    }
        
    // MARK: - Actions
    private func clickNextAction () {
        let retellRecoveryKeyVC = LXRetellRecoveryKeyVC()
        retellRecoveryKeyVC.recoveryKeysModel = self.recoveryKeysModel
        retellRecoveryKeyVC.retellInputsCache = retellInputsCache
        retellRecoveryKeyVC.gobackClosure = { [weak self] retellInputsCache in
            guard let self = self else { return }
            self.retellInputsCache = retellInputsCache ?? LXRetellInputsCache()
            self.navigationController?.popViewController(animated: true)
        }
        self.navigationController?.pushViewController(retellRecoveryKeyVC, animated: true)
    }
}
