//
//  LXNFCBaseVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/28.
//

class LXNFCBaseVC: LXBaseVC {

    // 在系统设置里 NFC 开关未开启时需要在拉起 NFC 功能时弹窗提示
    // 如果需要新增只需要将 LXNFCBaseVC 的子类 class 配置到这里就可以了，不需要在子类实现展示 NFC 开关关闭的逻辑
    static let needNotifySubclasses: [AnyClass] = [
        LXNFCMainVC.self,
        LXNFCScanCardVC.self
    ]
    
    // MARK: - Init
    
    deinit {
        LXNFCStateCenter.shared.removeObserve(self)
    }
    
    // MARK: - Life Cycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // 添加监听，如果 NFC 的开关关闭了，在拉起 NFC 功能时弹窗提示
        LXNFCStateCenter.shared.addObserve(.nfc_unavailable, observer: self, selector: #selector(presentNFCClosedAlert))
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        (navigationController as? LXNFCNavigationController)?.markAppearTime()
    }
    
    // MARK: - Private Methods
    
    // 判断是否时需要弹窗 NFC 关闭的 ViewController
    private func isNeedNotifySubclasses () -> Bool {
        return Self.needNotifySubclasses.contains(where: { type(of: self) == $0 })
    }
    
    // 展示 NFC 关闭的弹窗
    @objc private func presentNFCClosedAlert () {
        DispatchQueue.main.async {
            let descriptionStr = "app_nfc_closed_desc".lx_localized()
            let settingAction = {
                // 跳转到系统设置
                if let settingsURL = URL(string: UIApplication.openSettingsURLString),
                   UIApplication.shared.canOpenURL(settingsURL) {
                    UIApplication.shared.open(settingsURL)
                }
            }
            
            let cancleAction = { [weak self] in
                guard let self = self else { return }
                // 回到 App 首页
                self.navigationController?.dismiss(animated: true, completion: nil)
            }
            
            LXAlertView.showLXAlertView(topImageName: "common_error",
                                        title: "app_nfc_closed_title".lx_localized(),
                                        description: descriptionStr,
                                        attributedDescription: nil,
                                        allowBtnTitle: "app_go_to_setting".lx_localized(),
                                        cancleBtnTitle: "cancel".lx_localized(),
                                        cancleBtnType: LXAlertButtonType.light_border,
                                        allowCallback: settingAction,
                                        cancleCallBack: cancleAction)
        }
    }
}
