//
//  LXClipNFCMainVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/12.
//

import CoreNFC
import UIKit
import StoreKit

class LXClipNFCMainVC: UIViewController {
    
    // MARK: - Properties
    private var allNFCCards: [LXNFCCardModel]?
    
    // MARK: - UI Elements
    private var guideView: LXClipNFCGuideView?
    private var cardListView: LXClipNFCDeviceListView?
    private var overlay: SKOverlay?
    private var isOverlayPresented = false
    private lazy var scanView = {
        let view = LXNFCScanCardView(frame: CGRect(x: 0, y: 0, width: 0, height: 0), hideScanBtn: true)
        return view
    }()
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = getLexarColor(type: .color_background0)
        // 第一次 push 到 LXNFCMainVC
        updateView(needUnlock: true)
        
        // 监控从后台回到前台
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if !isMovingToParent {
            // 从其他页面返回 LXNFCMainVC
            updateView(needUnlock: false)
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        showAppDownloadOverlay()
    }
    
    // MARK: - Private Methods
    
    @objc private func appWillEnterForeground() {
        updateView(needUnlock: false)
    }
    
    private func updateView (needUnlock: Bool) {
        self.allNFCCards = LXNFCCardManager.shared.getAllNFCCardModels()
        if let cards = self.allNFCCards, cards.count > 0 {
            guideView?.removeFromSuperview()
            guideView = nil
            presentCardListView(needUnlock: needUnlock)
        } else {
            cardListView?.removeFromSuperview()
            cardListView = nil
            presentGuideView()
        }
    }
    
    // 展示 guide View
    private func presentGuideView () {
        guard self.guideView == nil else {
            self.guideView?.updateWithAppInstallStatus(isMainAppInstalled())
            return
        }
        let guideView = LXClipNFCGuideView(isAppInstalled: isMainAppInstalled())
        self.guideView = guideView
        view.addSubview(guideView)
        guideView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.left.right.equalToSuperview()
            make.bottom.equalToSuperview()
        }
        guideView.clickedClosure = { [weak self] in
            guard let self = self else { return }
            self.clickBottomBtnAction()
        }
    }
    
    // 展示设备列表的页面
    private func presentCardListView (needUnlock: Bool = false) {
        guard self.cardListView == nil else {
            self.cardListView?.updateDeviceListView(self.allNFCCards, isMainAppInstalled())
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
            self.cardListView?.updateDeviceListView(self.allNFCCards, isMainAppInstalled())
            return
        }
        
        let cardListView = LXClipNFCDeviceListView(allNFCCards: self.allNFCCards, isAppInstalled: isMainAppInstalled())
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
        cardListView.clickedOpenClosure = { [weak self] in
            guard let self = self else { return }
            self.clickBottomBtnAction()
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
        if let nav = navigationController as? LXNFCNavigationController {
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
        if let nav = navigationController as? LXNFCNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_title, rightItemsType: .r_none, leftTitle: "app_lexar_nfc_pssd_default_name".lx_localized())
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
    
    // 展示下载 App 的弹窗
    private func showAppDownloadOverlay() {
        guard !isMainAppInstalled(),
              let windowScene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene else {
            return
        }
        let config = SKOverlay.AppConfiguration(appIdentifier: LXNFCConst.appId, position: .bottom)
        let overlay = SKOverlay(configuration: config)
        overlay.delegate = self
        overlay.present(in: windowScene)
        self.overlay = overlay
    }
    
    private func hideDownloadOverlay() {
        guard let windowScene = self.view.window?.windowScene else {
            return
        }
        SKOverlay.dismiss(in: windowScene)
    }
    
    // MARK: - Actions
    
    // 判断主 App 是否下载安装了
    private func isMainAppInstalled () -> Bool {
        return UIApplication.shared.canOpenURL(LXNFCConst.appURL)
    }
    
    
    private func clickBottomBtnAction () {
        if isMainAppInstalled() {
            // 打开 App 事件，跳转到 NFC 首页
            UIApplication.shared.open(LXNFCConst.nfcMainVCURL) 
        } else {
            // 下载 App
            if isOverlayPresented {
                hideDownloadOverlay()
            } else {
                let appStoreURL = LXNFCConst.appStoreURL
                UIApplication.shared.open(appStoreURL)
            }
        }
    }
}

extension LXClipNFCMainVC: LXNFCSessionDelegate, SKOverlayDelegate {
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
            LXNFCResultHandler.presentErrorAlert(title: "app_nfc_fail_to_read_title".lx_localized(),
                                                 description: "app_nfc_fail_to_read_desc".lx_localized(),
                                                 allowCallback: nil)
            return
        }
        
        if resultState == .nfc_session_success, let serialNumber = serialNumber, serialNumber != "" {
            // 如果是解锁流程，需要弹出灯灭的指示
            LXNFCCardLockManager.shared.resetLock(serialNumber: serialNumber)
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
    
    
    // MARK: - SKOverlayDelegate
    func storeOverlayWillStartPresentation(_ overlay: SKOverlay) {
        print("SKOverlay 开始显示")
    }
    
    func storeOverlayDidFinishPresentation(_ overlay: SKOverlay) {
        print("SKOverlay 显示完成")
        isOverlayPresented = true
    }
    
    func storeOverlayWillStartDismissal(_ overlay: SKOverlay) {
        print("SKOverlay 将关闭")
    }
    
    func storeOverlayDidFinishDismissal(_ overlay: SKOverlay) {
        print("SKOverlay 已关闭")
        isOverlayPresented = false
    }
}
