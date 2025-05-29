//
//  LXNFCSetNameVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/12.
//

class LXNFCSetNameVC: LXNFCBaseVC {
    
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
                let alert = UIAlertController(title: "", message: "Are you sure you want to exit?".lx_localized(), preferredStyle: .alert)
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
        
        let setNameView = LXNFCSetNameView()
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
                                    title: "Device Name Conflict",
                                    description: "A device with the same name already exists. please try again.",
                                    attributedDescription: nil,
                                    allowBtnTitle: "ok".lx_localized(),
                                    cancleBtnTitle: nil,
                                    allowCallback: nil,
                                    cancleCallBack: nil)
    }
    
    // 判断 SSD name 是否重复
    private func isNameRepeted (ssdName: String) -> Bool {
        let allSSDModels = LXNFCCardManager.shared.getAllNFCCardModels()
        if let repeated = allSSDModels.first(where: {$0.card_name == ssdName}) {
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
        
        LXNFCAddDeviceService.shared.newNFCCardModel.card_name = name // 设置准备添加的 card 的名称
        self.navigationController?.pushViewController(LXNFCSetPasswordVC(), animated: true)
    }
}
