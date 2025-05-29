//
//  LXRetellRecoveryKeyVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

class LXRetellInputsCache {
    // 用于从 LXRetellRecoveryKeyVC 返回到上一级页面是保留 LXRetellRecoveryKeyVC 当前页面的输入框已输入的内容
    var inputTexts: LXRecoveryKeyModel = LXRecoveryKeyModel(items: Array(repeating: "", count: 12))
    var wrongWords: [(index: Int, word: String?)] = []
}

class LXRetellRecoveryKeyVC: LXNFCBaseVC {
    
    // MARK: - Properties
    var recoveryKeysModel: LXRecoveryKeyModel?
    var retellInputsCache: LXRetellInputsCache?
    var gobackClosure: ((LXRetellInputsCache?) -> Void)?
    private var enterView: LXRetellRecoveryKeyView?
    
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
                // 点击左上角返回时，将输入框中已经输入的内容回传
                gobackClosure?(self.retellInputsCache)
            }
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back, rightItemsType: .r_close, leftBackBtnTapClosure: onClickLeftBack)
        }
    }
        
    // MARK: - Private Methods
    
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        
        if let recoveryKeysModel = self.recoveryKeysModel {
            let enterView = LXRetellRecoveryKeyView(bttonsRecoveryKeyModel: recoveryKeysModel, retellInputsCache: self.retellInputsCache ?? LXRetellInputsCache())
            view.addSubview(enterView)
            self.enterView = enterView
            enterView.snp.makeConstraints { make in
                make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
                make.bottom.left.right.equalToSuperview()
            }
            
            enterView.editedClosure = { [weak self] retellInputsCache in
                guard let self = self else { return }
                // 销毁的时候将输入框中的内容回传
                self.retellInputsCache = retellInputsCache
            }
            
            enterView.clickNextClosure = { [weak self] recoveryKeyModel in
                guard let self = self else { return }
                self.clickNextAction(model: recoveryKeyModel)
            }
        }
        view.layoutIfNeeded()
    }
    
    // 判断输入的助记词是否匹配
    private func getNotMatchWords (model: LXRecoveryKeyModel?) -> ([(index: Int, word: String?)]?) {
        return LXRecoveryKeyService.checkUserInputRecoveryKeyCompatibility(userInputModel: model, originModel: self.recoveryKeysModel)
    }
    
    // 展示添加助记词成功的弹窗
    private func presentCompleteAlert () {
        let okAction = { [weak self] in
            guard let self = self else { return }
            self.navigationController?.popToRootViewController(animated: true)
        }
        LXAlertView.showLXAlertView(topImageName: "backup_alert_success",
                                    title: "Completed",
                                    description: "Your Recovery Key has been successfully verified. Your NFC Encryption SSD is now securely ready to use.",
                                    attributedDescription: nil,
                                    allowBtnTitle: "ok".lx_localized(),
                                    cancleBtnTitle: nil,
                                    allowCallback: okAction,
                                    cancleCallBack: nil)
    }
    
    // MARK: - Actions
    
    private func clickNextAction (model: LXRecoveryKeyModel?) {
        guard let model = model else { return }
        let wrongWords = getNotMatchWords(model: model)
        if let words = wrongWords, words.count == 0 {
            // 助记词匹配成功则展示成功的弹窗
            presentCompleteAlert()
        } else {
            // 助记词匹配失败
            self.enterView?.highlightWrongInputWithWords(wrongWords: wrongWords)
        }
    }
}
