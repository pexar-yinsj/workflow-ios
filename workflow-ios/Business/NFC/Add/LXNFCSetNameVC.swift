//
//  LXNFCSetNameVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/12.
//

class LXNFCSetNameVC: LXNFCBaseVC {
    
    // MARK: - Properties
    private var oldCardModel: LXNFCCardModel?  // 旧的卡，只有更改卡名称时才有，给新卡设置名称时其值为空
    
    // MARK: - Init
    init(oldCardModel: LXNFCCardModel? = nil) {
        self.oldCardModel = oldCardModel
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
            let navBar = nav.navigationBar as? LXNavigationBar
            navBar?.onRightCloseBtnTapped = { [weak self] in
                guard let self = self else { return }
                let alert = UIAlertController(title: "", message: "app_sure_to_exit_tip".lx_localized(), preferredStyle: .alert)
                let noAction = UIAlertAction(title: "no".lx_localized(), style: .default) { _ in
                    // 停留在当前页面
                }
                alert.addAction(noAction)
                let yesAction = UIAlertAction(title: "yes".lx_localized(), style: .default) { _ in
                    self.navigationController?.popToRootViewController(animated: true)
                }
                alert.addAction(yesAction)
                noAction.setValue(getLexarColor(type: .color_text0), forKey: "titleTextColor")
                yesAction.setValue(getLexarColor(type: .color_text0), forKey: "titleTextColor")
                self.present(alert, animated: true, completion: nil)
            }
        }
        
        var oldCardName: String? = nil
        if let oldModel = self.oldCardModel {
            oldCardName = oldModel.card_name
        }
        let setNameView = LXNFCSetNameView(oldCardName: oldCardName)
        view.addSubview(setNameView)
        setNameView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        
        setNameView.clickNextClosure = { [weak self] name -> Void in
            guard let self = self else { return }
            self.clickNextAction(ssdName: name)
        }
    }
    
    // 展示名称重复的弹窗
    private func showNameRepetedAlert () {
        LXAlertView.showLXAlertView(topImageName: "common_error",
                                    title: "app_nfc_card_device_name_conflict_title".lx_localized(),
                                    description: "app_nfc_card_device_name_conflict_desc".lx_localized(),
                                    attributedDescription: nil,
                                    allowBtnTitle: "ok".lx_localized(),
                                    cancleBtnTitle: nil,
                                    allowCallback: nil,
                                    cancleCallBack: nil)
    }
    
    // 判断 SSD name 是否重复
    private func isNameRepeted (ssdName: String) -> Bool {
        let allSSDModels = LXNFCCardManager.shared.getAllNFCCardModels()
        if allSSDModels.first(where: {$0.card_name == ssdName}) != nil {
            return true
        }
        return false
    }
    
    // MARK: - Actions
    private func clickNextAction (ssdName: String?) {
        guard let name = ssdName else { return }
        if self.isNameRepeted(ssdName: name) {
            self.showNameRepetedAlert()
            return
        }
        
        if let oldModel = self.oldCardModel {
            // 给旧卡更改名称
            let sn = oldModel.serialNumber
            oldModel.card_name = name
            let (success, _) = LXNFCCardManager.shared.updateNFCCardModel(serialNumber: sn, model: oldModel)
            if success {
                self.navigationController?.popViewController(animated: true)
            } else {
                LXCustomToast.shared.show(
                    message: "app_nfc_change_name_fail".lx_localized(),
                    icon: nil,
                    isLoading: false,
                    duration: 1.0,
                    interaction: true,
                    bottomOffset: kScreenHeight/2
                )
            }
        } else {
            // 给新卡设置名称
            let setPwVC = LXNFCSetPasswordVC(proccess: .nfc_bind)
            setPwVC.cardName = name
            self.navigationController?.pushViewController(setPwVC, animated: true)
        }
    }
}
