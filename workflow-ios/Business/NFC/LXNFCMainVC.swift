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
    private lazy var scanView = {
        let view = LXNFCScanCardView(frame: CGRect(x: 0, y: 0, width: 0, height: 0), hideScanBtn: true)
        return view
    }()
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = getLexarColor(type: .color_background0)
        logDebug("Enter LXNFCMainVC")

        // 第一次 push 到 LXNFCMainVC
        updateView(needUnlock: true)
        
        // 监控从后台回到前台
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
        
        // 添加手势支持手势返回
        let edgePan = UIScreenEdgePanGestureRecognizer(
            target: self,
            action: #selector(handleEdgePan(_:))
        )
        edgePan.edges = .left
        view.addGestureRecognizer(edgePan)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if !isMovingToParent {
            // 从其他页面返回 LXNFCMainVC
            updateView(needUnlock: false)
        }
    }
    
    // MARK: - Private Methods
    
    @objc private func appWillEnterForeground() {
        updateView(needUnlock: false)
    }
    
    // 根据数据更新 view
    private func updateView(needUnlock: Bool) {
        self.allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
        if let cards = self.allNFCCards, cards.count > 0 {
            addCardView?.removeFromSuperview()
            addCardView = nil
            presentCardListView(needUnlock: needUnlock)
        } else {
            // 设置 NavigationBar
            if let nav = navigationController as? LXNFCNavigationController {
                nav.lx_setNavBar(viewController: self, leftItemsType: .l_title, rightItemsType: .r_exit, leftTitle: "app_lexar_nfc_pssd_default_name".lx_localized())
            }
            cardListView?.removeFromSuperview()
            cardListView = nil
            presentAddNFCCardView()
        }
    }
    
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
    private func presentCardListView (needUnlock: Bool = false) {
        guard self.cardListView == nil else {
            self.cardListView?.updateDeviceListView(self.allNFCCards)
            if needUnlock {
                let defaultCard = LXNFCCardManager.shared.getDefaultCard()
                addScanCardView(cardModel: defaultCard)
            } else {
                self.removeScanCardView()
            }
            unlockDefaultCard(needUnlock: needUnlock)
            return
        }
        
        if needUnlock {
            let defaultCard = LXNFCCardManager.shared.getDefaultCard()
            addScanCardView(cardModel: defaultCard)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                guard let self = self else { return }
                self.addDeviceListView(needUnlock: needUnlock)
            }
        } else {
            self.removeScanCardView()
            addDeviceListView(needUnlock: needUnlock)
        }
        unlockDefaultCard(needUnlock: needUnlock)
    }
    
    // 添加 LXNFCDeviceListView
    private func addDeviceListView (needUnlock: Bool = false) {
        guard self.cardListView == nil else {
            self.cardListView?.updateDeviceListView(self.allNFCCards)
            return
        }
        
        let cardListView = LXNFCDeviceListView(allNFCCards: self.allNFCCards)
        self.cardListView = cardListView
        if needUnlock {
            view.insertSubview(cardListView, belowSubview: self.scanView)
        } else {
            view.addSubview(cardListView)
        }
        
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
            addScanCardView(cardModel: cardModel)
            self.startUnlockNFCCard(cardModel: cardModel)
        }
    }
    
    // 添加带动画的扫描页面 LXNFCScanCardView
    private func addScanCardView (cardModel: LXNFCCardModel?) {
        guard let model = cardModel, NFCNDEFReaderSession.readingAvailable else { return }
        // 更新 NavigationBar
        if let nav = navigationController as? LXNFCNavigationController,
           let navBar = nav.navigationBar as? LXNFCNavigationBar {
            let rightCloseBtnTapClosure = { [weak self] in
                guard let self = self else { return }
                self.removeScanCardView()
            }
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_none, rightItemsType: .r_close, rightCloseBtnTapClosure: rightCloseBtnTapClosure)
        }
        
        self.view.addSubview(self.scanView)
        self.scanView.snp.makeConstraints { make in
            make.top.equalTo(self.view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
    }
    
    // 移除 LXNFCScanCardView
    private func removeScanCardView () {
        // 更新 NavigationBar
        if let nav = navigationController as? LXNFCNavigationController,
           let navBar = nav.navigationBar as? LXNFCNavigationBar {
            let rightSettingBtnTapClosure = { [weak self] in
                guard let self = self else { return }
                self.navigationController?.pushViewController(LXNFCSettingVC(), animated: true)
                
                navBar.onRightCloseBtnTapped = { [weak self] in
                    guard let self = self else { return }
                    if let topController = getTopMostViewController() {
                        topController.view.endEditing(true)
                    }
                    // 弹窗前稍作延迟，确保系统完成收起键盘动画
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        let alert = UIAlertController(title: "", message: "app_sure_to_exit_tip".lx_localized(), preferredStyle: .alert)
                        let noAction = UIAlertAction(title: "no".lx_localized(), style: .default) { _ in
                            // 停留在当前页面
                        }
                        alert.addAction(noAction)
                        let yesAction = UIAlertAction(title: "yes".lx_localized(), style: .default) { _ in
                            if let targetVC = self.navigationController?.viewControllers.first(where: { $0 is LXNFCSettingCardInfoVC }) as? LXNFCSettingCardInfoVC {
                                self.navigationController?.popToViewController(targetVC, animated: true)
                            } else {
                                // 兜底
                                self.navigationController?.popToRootViewController(animated: true)
                            }
                        }
                        alert.addAction(yesAction)
                        noAction.setValue(getLexarColor(type: .color_text0), forKey: "titleTextColor")
                        yesAction.setValue(getLexarColor(type: .color_text0), forKey: "titleTextColor")
                        self.present(alert, animated: true, completion: nil)
                    }
                }
            }
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_title, rightItemsType: .r_exit_setting, leftTitle: "app_lexar_nfc_pssd_default_name".lx_localized(), rightSettingBtnTapClosure: rightSettingBtnTapClosure)
        }
        
        self.scanView.removeFromSuperview()
    }

    // 默认卡解锁
    private func unlockDefaultCard (needUnlock: Bool = false) {
        guard needUnlock == true,
              let defaultCard = LXNFCCardManager.shared.getDefaultCard() else {
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.startUnlockNFCCard(cardModel: defaultCard)
        }
    }
    
    // 手势返回
    @objc private func handleEdgePan(_ gesture: UIScreenEdgePanGestureRecognizer) {
        if gesture.state == .recognized {
            self.dismiss(animated: true, completion: nil)
        }
    }
    
    // MARK: - Actions
    
    // 展示 Add Device & Re-add Device 对应的 ActionSheet
    private func presentAddDeviceActionSheet () {
        if let nav = navigationController as? LXNFCNavigationController,
           let navBar = nav.navigationBar as? LXNFCNavigationBar {
            // 在这里重新设置导航栏上右上角 X 的点击回调
            navBar.onRightCloseBtnTapped = { [weak self] in
                guard let self = self else { return }
                self.view.endEditing(true)
                if let topController = getTopMostViewController() {
                    topController.view.endEditing(true)
                }
                // 弹窗前稍作延迟，确保系统完成收起键盘动画
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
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
        }
        
        let models = [
            LXAddNFCDeviceSheetModel(title: "app_nfc_reader_add_new_pssd".lx_localized(),
                                     description: "app_nfc_reader_add_new_pssd_tip".lx_localized(),
                                     clickedClosure: { [weak self] in
                                         guard let self = self else { return }
                                         DispatchQueue.main.async {
                                             self.actionSheetVC?.dismissAnimate({
                                                 // 点击 Action Sheet 中的 Add New NFC Encryption SSD 后跳转至 LXNFCSetNameVC
                                                 self.navigationController?.pushViewController(LXNFCSetNameVC(), animated: true)
                                             })
                                         }
                                     }),
            LXAddNFCDeviceSheetModel(title: "app_nfc_reader_add_exist_pssd".lx_localized(),
                                     description: "app_nfc_reader_add_exist_pssd_tip".lx_localized(),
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
        let actionSheetVC = LXActionSheetVC(customContentView: actionSheet, topViewType: LXActionSheetTopViewType.k_title_close, topTitleText: "app_nfc_reader_add_device".lx_localized())
        actionSheetVC.backgroundColor = getLexarColor(type:.color_background0)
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
    
    func lxNFCSessionFinish(process: LXNFCProcessType, resultState: LXNFCSessionResultState, serialNumber: String?, randomCode: Data?) {
        guard process == .nfc_unlock else { return }
        self.removeScanCardView()
        if resultState == .nfc_session_userCancle {
            // 用户取消等操作啥也不干
            logInfo("===== NFC unlock user cancle")
            return
        }
        
        if resultState == .nfc_session_stateUnknow {
            // 未知错误
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_default_title".lx_localized(),
                                                 description: "app_nfc_fail_to_read_default_desc".lx_localized(),
                                                 allowCallback: nil)
            return
        }
        
        if resultState == .nfc_session_overtime_lost_connect {
            // 连接超时或连接中断
            logInfo("===== NFC unlock overtime")
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_title".lx_localized(),
                                                 description: "app_nfc_fail_to_read_desc".lx_localized(),
                                                 allowCallback: nil)
            return
        }
        
        if resultState == .nfc_session_success, let serialNumber = serialNumber, serialNumber != "" {
            // 解锁成功
            logInfo("===== NFC unlock sucess")
            LXNFCCardLockManager.shared.resetLock(serialNumber: serialNumber)
            // 如果是解锁流程，需要弹出灯灭的指示
            LXNFCResultHandler.presentLightGuideActionSheet(title: "app_nfc_device_unlocked".lx_localized(), description: "app_nfc_check_led_decrypt_tip".lx_localized())
            return
        }
        
        if resultState == .nfc_session_unencrypted, !(serialNumber.isNilOrEmpty) {
            // 该卡还未加密
            let descriptionStr = "app_nfc_card_not_added_desc".lx_localized()
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_card_not_added_title".lx_localized(),
                                                 description: descriptionStr,
                                                 allowCallback: nil)
            return
        }
        
        if (resultState == .nfc_session_password_verify_fail ||
            resultState == .nfc_session_locked) {
            // 设置过密码，且密码校验不通过或着还在锁定期间
//            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_pw_error".lx_localized(),
//                                                 description: "app_nfc_update_pw".lx_localized() ,
//                                                 allowCallback: nil)
            LXNFCCrackProtectionHelper.shared.handlePwdError(serialNumber: serialNumber,
                                                             randomCode: randomCode,
                                                             resultState: resultState,
                                                             alertTitle: "app_nfc_pw_error".lx_localized(),
                                                             alertDescription: "app_nfc_update_pw".lx_localized(),
                                                             unLockcompletion: nil,
                                                             lockcompletion: nil)
            return
        }
        
        if (resultState == .nfc_session_serialNumber_verify_fail), !(serialNumber.isNilOrEmpty) {
            // 设置过密码，且序列号不通过
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_device_mismatch".lx_localized(),
                                                 description: "app_nfc_card_fail_to_unlock_desc".lx_localized() ,
                                                 allowCallback: nil)
            return
        }
        
        if (resultState == .nfc_session_not_lexar_device) {
            // 非 lexar 的卡报错不兼容的设备
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_worng_card_title".lx_localized(),
                                                 description: "app_nfc_worng_card_desc".lx_localized(),
                                                 allowCallback: nil)
            return
        }
        
        // 来到这里说明解锁失败，产品规定统一兜底展示 Fail 的弹窗
        LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_default_title".lx_localized(),
                                             description: "app_nfc_fail_to_read_default_desc".lx_localized(),
                                             allowCallback: nil)
    }
}
