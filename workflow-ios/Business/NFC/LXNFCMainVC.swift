//
//  LXNFCMainVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/9.
//

import CoreNFC

@objc(LXNFCMainVC)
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
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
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
        guard self.cardListView == nil else {
            self.cardListView?.updateDeviceListView(self.allNFCCards)
            return
        }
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
        cardListView.clickedCardClosure = { [weak self] cardModel in
            guard let self = self else { return }
            self.startUnlockNFCCard(cardModel: cardModel)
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
                                                 self.navigationController?.pushViewController(LXNFCSetPasswordVC(proccess: .nfc_password_recover), animated: true)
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

extension LXNFCMainVC: LXNFCSessionDelegate {
    // MARK: - Handle NFC Unlock Related
    
    // 开始解锁
    private func startUnlockNFCCard (cardModel: LXNFCCardModel?) {
        guard let model = cardModel, NFCNDEFReaderSession.readingAvailable else { return }
        let secretKey = model.secret_key_value
        LXNFCSessionManager.shared.lxNFCDelegate = self
        LXNFCSessionManager.shared.startSession(process: .nfc_unlock, toVerifySecretKey: secretKey, selectedCardModel: model)
    }
    
    // MARK: - LXNFCSessionDelegate
    
    func lxNFCSessionFinish(process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?) {
        guard process == .nfc_unlock else { return }
        
        if resultState == .nfc_session_userCancle {
            // 用户取消等操作啥也不干
            logInfo("===== NFC unlock user cancle")
            return
        }
        
        if resultState == .nfc_session_overtime_lost_connect {
            // 连接超时或连接中断
            logInfo("===== NFC unlock overtime")
            LXNFCResultHandler.presentErrorAlert(title: "Failed to Read",
                                                 description: "Hold the NFC PSSD near your phone's scan area for a few seconds.",
                                                 allowCallback: nil)
            return
        }
        
        if resultState == .nfc_session_success, let serialNumber = serialNumber, serialNumber != "" {
            // 解锁成功
            logInfo("===== NFC unlock sucess")
            return
        }
        
        if resultState == .nfc_session_unencrypted, !(serialNumber.isNilOrEmpty) {
            // 该卡还未加密
            let descriptionStr = "The device is not set up. Please return to the homepage and select 'Add New NFC Encryption SSD' to add the device."
            LXNFCResultHandler.presentErrorAlert(title: "Device Not Setup",
                                                 description: descriptionStr,
                                                 allowCallback: nil)
            return
        }
        
        if (resultState == .nfc_session_password_verify_fail || resultState == .nfc_session_serialNumber_verify_fail), !(serialNumber.isNilOrEmpty) {
            // 设置过密码，且密码校验或序列号不通过
            LXNFCResultHandler.presentErrorAlert(title: "Failed to Unlock",
                                                 description: "Please verify that the device you have matches your app selection.",
                                                 allowCallback: nil)
            return
        }
        
        // 来到这里说明解锁失败，产品规定统一展示非 Lexar SSD 的弹窗
        LXNFCResultHandler.presentErrorAlert(title: "Incompatible Device",
                                             description: "Please use a Lexar NFC Encryption SSD and try again.",
                                             allowCallback: nil)
    }
}
