//
//  LXNFCSettingCardInfoVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/8.
//

class LXNFCSettingCardInfoVC: LXNFCBaseVC {
    
    // MARK: - Properties
    private let infoView = LXNFCSettingCardInfoView()
    private var cardModel: LXNFCCardModel?
    
    // MARK: - Init
    init(cardModel: LXNFCCardModel) {
        self.cardModel = cardModel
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
        updateInfoView()
    }
    
    // MARK: - Private Methods
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)        
        // 设置 NavigationBar
        if let nav = navigationController as? LXNavigationController,
           let cardName = self.cardModel?.card_name {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back_title, rightItemsType: .r_none, leftTitle: cardName)
        }
        
        view.addSubview(infoView)
        infoView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        infoView.changeAtionClosure = { [weak self] (actionType, model) in
            guard let self = self else { return }
            if actionType == .nfc_change_card_info_name {
                self.changeDeviceNameAction(model)
                return
            }
            
            if actionType == .nfc_change_card_info_pw {
                self.changeDevicePwAction(model)
                return
            }
            
            if actionType == .nfc_change_card_info_remove {
                self.deleteDeviceAction(model)
                return
            }
        }
        view.layoutIfNeeded()
    }
    
    // 更新页面
    private func updateInfoView () {
        // 组装页面所需数据
        guard let sn = self.cardModel?.serialNumber,
              let model = LXNFCCardManager.shared.getOneNFCCardModelWithSerialNumber(serialNumber: sn) else {
            return
        }
        if let nav = navigationController as? LXNavigationController {
            // 更新 NavigationBar 的 title
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back_title, rightItemsType: .r_none, leftTitle: model.card_name)
        }
        self.cardModel = model
        let nameItem: LXNFCChangeCardInfoItem = ("name".lx_localized(), model.card_name, LXNFCChangeCardInfoActionType.nfc_change_card_info_name)
        let pwItem: LXNFCChangeCardInfoItem = ("app_nfc_change_password".lx_localized(), "", LXNFCChangeCardInfoActionType.nfc_change_card_info_pw)
        let dataSource = [nameItem, pwItem]
        infoView.configViewWithDataSource(dataSource: dataSource, cardModel: self.cardModel)
    }
    
    // MARK: - Actions
    
    // 点击了设备名称的 cell
    private func changeDeviceNameAction (_ model: LXNFCCardModel?) {
        guard let cardModel = model else { return }
        self.navigationController?.pushViewController(LXNFCSetNameVC(oldCardModel: cardModel), animated: true)
    }
    
    // 点击了设备密码的 cell
    private func changeDevicePwAction (_ model: LXNFCCardModel?) {
        guard let cardModel = model else { return }
        // 这里更改密码先要进入解锁的流程，验证完密码或助记词后再正式进入更改密码的流程
        let setPwVC = LXNFCSetPasswordVC(proccess: .nfc_unlock, model: cardModel)
        self.navigationController?.pushViewController(setPwVC, animated: true)
    }
    
    // 点击了移除设备
    private func deleteDeviceAction (_ model: LXNFCCardModel?) {
        guard let cardModel = model else { return }
        
        let alert = UIAlertController(title: "", message: "app_remove_nfc_card_dialog_tip".lx_localized(), preferredStyle: .alert)
        let noAction = UIAlertAction(title: "no".lx_localized(), style: .default) { _ in
            // 停留在当前页面
        }
        alert.addAction(noAction)
        let yesAction = UIAlertAction(title: "yes".lx_localized(), style: .default) { _ in
            // 从本地移除设备
            let (success, msg) = LXNFCCardManager.shared.deleteNFCCardModel(serialNumber: cardModel.serialNumber, model: cardModel)
            if success {
//                let title = String(format:"%@ %@", cardModel.card_name,"app_nfc_delete_alert".lx_localized())
                let title = "app_nfc_delete_alert".lx_localized()
                
                let allowCallback = { [weak self] in
                    guard let self = self else { return }
                    if LXNFCCardManager.shared.getAllNFCCardModels().count != 0, let targetVC = navigationController?.viewControllers.first(where: { $0 is LXNFCSettingVC }) as? LXNFCSettingVC {
                        navigationController?.popToViewController(targetVC, animated: true)
                    } else {
                        self.navigationController?.popToRootViewController(animated: true)
                    }
                }
                
                LXAlertView.showLXAlertView(topImageName: "backup_alert_success",
                                            title: title,
                                            description: nil,
                                            attributedDescription: nil,
                                            allowBtnTitle: "ok".lx_localized(),
                                            cancleBtnTitle: nil,
                                            allowCallback: allowCallback,
                                            cancleCallBack: nil)
            } else {
                logInfo("deleteNFCCardModel fail: \(cardModel.serialNumber), msg: " + (msg ?? ""))
            }
        }
        alert.addAction(yesAction)
        noAction.setValue(getLexarColor(type: .color_text0), forKey: "titleTextColor")
        yesAction.setValue(getLexarColor(type: .color_text0), forKey: "titleTextColor")
        self.present(alert, animated: true, completion: nil)    }
}
