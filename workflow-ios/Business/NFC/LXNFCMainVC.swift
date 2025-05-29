//
//  LXNFCMainVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/9.
//

class LXNFCMainVC: LXNFCBaseVC {
    
    // MARK: - Properties
    private var actionSheetVC: LXActionSheetVC?
    private var allNFCCards: [LXNFCCardModel]?
    
    // MARK: - UI Elements
    private var addCardView: LXAddNFCDeviceView?
    private var cardListView: LXNFCDeviceListView?
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = getLexarColor(type: .color_background0)
        logDebug("Enter LXNFCMainVC")
        // 开启 NFC 会话预热
        LXNFCSessionManager.shared.preheatSession()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
//        if let cards = self.allNFCCards, cards.count == 0 {
        if let cards = self.allNFCCards, cards.count > 0 {
            // 设置 NavigationBar
            if let nav = navigationController as? LXNavigationController {
                let rightSettingBtnTapClosure = { [weak self] in
                    guard let self = self else { return }
                    self.navigationController?.pushViewController(LXNFCSettingVC(), animated: true)
                }
                nav.lx_setNavBar(viewController: self, leftItemsType: .l_title, rightItemsType: .r_exit_setting, leftTitle: "NFC Encryption SSD", rightSettingBtnTapClosure: rightSettingBtnTapClosure)
            }
            addCardView?.removeFromSuperview()
            addCardView = nil
            presentCardListView()
        } else {
            // 设置 NavigationBar
            if let nav = navigationController as? LXNavigationController {
                nav.lx_setNavBar(viewController: self, leftItemsType: .l_title, rightItemsType: .r_exit, leftTitle: "NFC Encryption SSD")
            }
            cardListView?.removeFromSuperview()
            cardListView = nil
            presentAddNFCCardView()
        }
    }
    
    // MARK: - Private Methods
    
    // 展示添加 NFC card 的 View
    private func presentAddNFCCardView () {
        guard self.addCardView == nil else { return }
        let addCardView = LXAddNFCDeviceView()
        self.addCardView = addCardView
        view.addSubview(addCardView)
        addCardView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalToSuperview()
            make.bottom.equalToSuperview()
        }
        addCardView.clickedAddDeviceClosure = { [weak self] in
            guard let self = self else { return }
            self.presentAddDeviceActionSheet()
        }
    }
    
    // 展示设备列表的页面
    private func presentCardListView () {
        guard self.cardListView == nil else { return }
        let cardListView = LXNFCDeviceListView(allNFCCards: self.allNFCCards)
        self.cardListView = cardListView
        view.addSubview(cardListView)
        cardListView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalToSuperview()
            make.bottom.equalToSuperview()
        }
        cardListView.clickedAddDeviceClosure = { [weak self] in
            guard let self = self else { return }
            self.presentAddDeviceActionSheet()
        }
    }
    
    // MARK: - Actions
    
    // 展示 Add Device & Re-add Device 对应的 ActionSheet
    private func presentAddDeviceActionSheet () {
        let models = [
            LXAddNFCDeviceSheetModel(title: "Add New NFC Encryption SSD".lx_localized(),
                                     description: "Set up a new device.".lx_localized(),
                                     clickedClosure: { [weak self] in
                                         guard let self = self else { return }
                                         DispatchQueue.main.async {
                                             self.actionSheetVC?.dismissAnimate({
                                                 // 点击 Action Sheet 中的 Add New NFC Encryption SSD 后跳转至 LXNFCSetNameVC
                                                 LXNFCAddDeviceService.shared.addDrvicetype = .nfc_bind
                                                 self.navigationController?.pushViewController(LXNFCSetNameVC(), animated: true)
                                             })
                                         }
                                     }),
            LXAddNFCDeviceSheetModel(title: "Re-add NFC Encryption SSD".lx_localized(),
                                     description: "Re-add an already set up device".lx_localized(),
                                     clickedClosure: { [weak self] in
                                         guard let self = self else { return }
                                         DispatchQueue.main.async {
                                             self.actionSheetVC?.dismissAnimate({
                                                 // 点击 Action Sheet 中的 Re-Add NFC Encryption SSD 后跳转至 LXNFCSetPasswordVC
                                                 LXNFCAddDeviceService.shared.addDrvicetype = .nfc_unlock
                                                 self.navigationController?.pushViewController(LXNFCSetPasswordVC(), animated: true)
                                             })
                                         }
                                     })
        ]
        let actionSheet = LXAddNFCDeviceActionSheet(models: models)
        let actionSheetVC = LXActionSheetVC(customContentView: actionSheet, topViewType: LXActionSheetTopViewType.k_title_close, topTitleText: "Add Device".lx_localized())
        self.actionSheetVC = actionSheetVC
        self.present(actionSheetVC, animated: false)
    }
}
