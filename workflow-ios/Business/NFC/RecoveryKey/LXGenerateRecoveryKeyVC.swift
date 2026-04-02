//
//  LXGenerateRecoveryKeyVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

import Photos
import UIKit

class LXGenerateRecoveryKeyVC: LXNFCBaseVC, UIGestureRecognizerDelegate {
    
    // MARK: - Properties
    private var keyView: LXGenerateRecoveryKeyView?
    private var actionSheetVC: LXActionSheetVC?
    private var retellInputsCache = LXRetellInputsCache()
    private var recoveryKeysModel: LXRecoveryKeyModel?
    private var currentProccess: LXNFCProcessType // 当前扫描卡对应的流程（绑卡、解密、更改密码、删除密码等）
    private var currentModel: LXNFCCardModel?  // 上一步传入的 model
    private var isAlertShowed: Bool = false // 标记询问助记词保存的弹窗是否展示过
    
    // MARK: - Init
    init(currentModel: LXNFCCardModel, proccess: LXNFCProcessType) {
        self.currentModel = currentModel
        let secretKey = currentModel.secret_key_value
        self.recoveryKeysModel = LXRecoveryKeyService.generateRecoveryKeyModel(secretKey: secretKey.bytes)
        self.currentProccess = proccess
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
        // 设置 NavigationBar
        if let nav = navigationController as? LXNFCNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_none, rightItemsType: .r_close)
        }
        // 设置手势代理
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // 恢复 delegate（避免影响其他页面）
        self.navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }
    
    // MARK: - Private Methods
    
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        if let recoveryKeysModel = self.recoveryKeysModel {
            let keyView = LXGenerateRecoveryKeyView(recoveryKeyModel: recoveryKeysModel, proccess: self.currentProccess)
            self.keyView = keyView
            view.addSubview(keyView)
            keyView.snp.makeConstraints { make in
                make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
                make.bottom.left.right.equalToSuperview()
            }
            keyView.clickNextClosure = { [weak self] screenShotViewHeight in
                guard let self = self else { return }
                self.clickNextAction(height: screenShotViewHeight)
            }
            keyView.clickSaveKeyClosure = { [weak self] screenShotViewHeight in
                guard let self = self else { return }
                self.clickSaveKeyAction(height: screenShotViewHeight)
            }
        }
        
        view.layoutIfNeeded()
    }
        
    // MARK: - Actions
    private func clickNextAction (height: CGFloat) {
        guard isAlertShowed == false else {
            self.jumpToNextProcess()
            return
        }
        isAlertShowed = true
        
        let savedAction = { [weak self] in
            guard let self = self else { return }
            self.jumpToNextProcess()
        }
        
        let notYetAction = { [weak self] in
            guard let self = self else { return }
            self.clickSaveKeyAction(height: height)
        }
        // 弹窗询问是否保存助记词
        LXAlertView.showLXAlertView(topImageName: "backup_alert_connection_warning",
                                    title: "app_nfc_saved_recovery_key_title".lx_localized(),
                                    description: nil,
                                    attributedDescription: nil,
                                    allowBtnTitle: "saved".lx_localized(),
                                    cancleBtnTitle: "app_nfc_not_yet".lx_localized(),
                                    cancleBtnType: .light_border,
                                    allowCallback: savedAction,
                                    cancleCallBack: notYetAction)
    }
    
    // 点击过询问是否保存过助记词弹窗后的步骤
    private func jumpToNextProcess () {
        if self.currentProccess == .nfc_bind {
            // 绑定流程里点击 Next 后进入 LXRetellRecoveryKeyVC
            let retellRecoveryKeyVC = LXRetellRecoveryKeyVC()
            retellRecoveryKeyVC.recoveryKeysModel = self.recoveryKeysModel
            retellRecoveryKeyVC.retellInputsCache = retellInputsCache
            retellRecoveryKeyVC.gobackClosure = { [weak self] retellInputsCache in
                guard let self = self else { return }
                self.retellInputsCache = retellInputsCache ?? LXRetellInputsCache()
                self.navigationController?.popViewController(animated: true)
            }
            self.navigationController?.pushViewController(retellRecoveryKeyVC, animated: true)
            return
        }
        
        if self.currentProccess == .nfc_recoveryKey_recover {
            // 助记词恢复流程里点击 OK 后回到 NFC 首页
            self.navigationController?.popToRootViewController(animated: true)
            return
        }
        
        if self.currentProccess == .nfc_modify_password {
            // 修改密码流程，点击了 OK 后回到 LXNFCSettingCardInfoVC
            if let targetVC = navigationController?.viewControllers.first(where: { $0 is LXNFCSettingCardInfoVC }) as? LXNFCSettingCardInfoVC {
                navigationController?.popToViewController(targetVC, animated: true)
            } else {
                // 兜底
                self.navigationController?.popToRootViewController(animated: true)
            }
            return
        }
    }
    
    // 点击保存助记词
    private func clickSaveKeyAction (height: CGFloat) {
        let models = [
            LXNFCSaveKeySheetModel(iconName: "nfc_key_copy",
                                   selectedIconName: "nfc_key_copy_selected",
                                   title: "app_nfc_copy".lx_localized(),
                                   description: "app_nfc_save_to_clipboard".lx_localized(),
                                   clickedClosure: { [weak self] in
                                       guard let self = self else { return }
                                       DispatchQueue.main.async {
                                           self.actionSheetVC?.dismissAnimate({
                                               // 点击 Action Sheet 中的 Copy，将助记词拷贝至粘贴板
                                               self.copyRecoveryKeyToClipboard()
                                           })
                                       }
                                   }),
            LXNFCSaveKeySheetModel(iconName: "nfc_key_share",
                                   selectedIconName: "nfc_key_share_selected",
                                   title: "app_nfc_send_to".lx_localized(),
                                   description: "app_nfc_send_to_tip".lx_localized(),
                                   clickedClosure: { [weak self] in
                                       guard let self = self else { return }
                                       DispatchQueue.main.async {
                                           self.actionSheetVC?.dismissAnimate({
                                               // 点击 Action Sheet 中的 send to，将助记词分享至第三方应用
                                               self.shareRecoveryKeyToThirdApp()
                                           })
                                       }
                                   }),
            LXNFCSaveKeySheetModel(iconName: "nfc_key_photo",
                                   selectedIconName: "nfc_key_photo_selected",
                                   title: "app_nfc_save_as_photo".lx_localized(),
                                   description: "app_nfc_save_to_your_device_album".lx_localized(),
                                   clickedClosure: { [weak self] in
                                       guard let self = self else { return }
                                       DispatchQueue.main.async {
                                           self.actionSheetVC?.dismissAnimate({
                                               // 点击 Action Sheet 中的 Save as photo，将助记词内容生成图片保存至系统相册
                                               self.clickSaveToAlbum(view: self.keyView, height: height)
                                           })
                                       }
                                   })
        ]
        let actionSheet = LXNFCSaveKeySheet(models: models)
        let actionSheetVC = LXActionSheetVC(customContentView: actionSheet, topViewType: LXActionSheetTopViewType.k_title_close, topTitleText: "app_nfc_save_my_recovery_key".lx_localized())
        actionSheetVC.backgroundColor = getLexarColor(type:.color_background0)
        self.actionSheetVC = actionSheetVC
        self.present(actionSheetVC, animated: false)
    }
    
    // 将助记词拷贝至粘贴板
    private func copyRecoveryKeyToClipboard () {
        guard self.recoveryKeysModel != nil,
              let copyStr = generateRecoveryKeyTextModel() else {
            self.showCustomToastWithText(text: "app_nfc_failed_copy".lx_localized(), isSuccess: false)
            return
        }
        UIPasteboard.general.string = copyStr
        if UIPasteboard.general.string != nil {
            // 拷贝成功
            self.showCustomToastWithText(text: "app_nfc_copied".lx_localized(), isSuccess: true)
        } else {
            // 拷贝失败
            self.showCustomToastWithText(text: "app_nfc_failed_copy".lx_localized(), isSuccess: false)
        }
    }
    
    // 将助记词生成图片保存至本地相册
    private func clickSaveToAlbum (view: UIView?, height: CGFloat) {
        // 需要先判断相册权限
        let authorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch authorizationStatus {
        case .notDetermined:
            // 首次请求权限
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { newStatus in
                if newStatus == .authorized {
                    // 允许完全访问
                    self.generatePhotoAndSaveToAlbum(view: view, height: height)
                } else {
                    // 用户选择了受限访问或不允许访问时不保存
                    self.showCustomToastWithText(text: "app_nfc_save_fail_no_access".lx_localized())
                }
            }
        case .authorized:
            // 已授权，生成截图并保存到相册
            self.generatePhotoAndSaveToAlbum(view: view, height: height)
        case .denied, .limited, .restricted:
            // 弹出提示引导去设置
            DispatchQueue.main.async {
                let alert = UIAlertController(
                    title: nil,
                    message: "app_nfc_open_photo_access_in_setting".lx_localized(),
                    preferredStyle: .alert
                )
                
                alert.addAction(UIAlertAction(title: "cancel".lx_localized(), style: .default, handler: { _ in
                }))
                
                alert.addAction(UIAlertAction(title: "settings".lx_localized(), style: .default, handler: { _ in
                    if let appSettings = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(appSettings)
                    }
                }))
                self.present(alert, animated: true, completion: nil)
            }
            
        @unknown default:
            logInfo("PHPhotoLibrary status unknow")
        }
    }
    
    // 生成图片保存到本地相册
    private func generatePhotoAndSaveToAlbum(view: UIView?, height: CGFloat) {
        guard let view = view else { return }

        DispatchQueue.main.async {
            let targetSize = CGSize(width: view.bounds.width, height: height)
            let rendererFormat = UIGraphicsImageRendererFormat.default()
            rendererFormat.opaque = false // 设置不透明为 false，允许透明背景
            
            let renderer = UIGraphicsImageRenderer(size: targetSize, format: rendererFormat)

            let image = renderer.image { context in
                // 圆角裁剪路径
                let path = UIBezierPath(roundedRect: CGRect(origin: .zero, size: targetSize), cornerRadius: 12)
                path.addClip()

                // 绘制原始 view 内容
                view.drawHierarchy(in: CGRect(x: 0, y: 0, width: view.bounds.width, height: view.bounds.height), afterScreenUpdates: true)

                // 1. 绘制底部 container 区域
                let containerHeight: CGFloat = 36 + 24
                let containerBottomOffset: CGFloat = 0
                let containerY = targetSize.height - containerBottomOffset - containerHeight
                let containerRect = CGRect(x: 24, y: containerY, width: targetSize.width - 48, height: containerHeight)

                let contextRef = context.cgContext
                contextRef.setFillColor(getLexarColor(type: .color_background0).cgColor)
                contextRef.fill(containerRect)

                // 2. 绘制左侧 ImageView
                let imageSize: CGFloat = 36
                let imageX = containerRect.origin.x
                let imageY = containerRect.origin.y
                let imageRect = CGRect(x: imageX, y: imageY, width: imageSize, height: imageSize)

                if let logoImage = UIImage(named: "nfc_save_logo") {
                    logoImage.draw(in: imageRect)
                }

                // 3. 绘制 Lexar（文字）
                let labelAHeight: CGFloat = 20
                let labelAX = imageRect.maxX + 8
                let labelAY = containerRect.origin.y
                let labelAWidth = containerRect.maxX - labelAX
                let labelARect = CGRect(x: labelAX, y: labelAY, width: labelAWidth, height: labelAHeight)

                let labelAAttributes: [NSAttributedString.Key: Any] = [
                    .font: getLexarFont(type: .font_body_semibold3),
                    .foregroundColor: getLexarColor(type: .color_text0)
                ]
                let labelAText = "Lexar"
                labelAText.draw(in: labelARect, withAttributes: labelAAttributes)

                // 4. 绘制序列号（文字）
                let labelBHeight: CGFloat = 16
                let labelBY = labelARect.maxY
                let labelBRect = CGRect(x: labelAX, y: labelBY, width: labelAWidth, height: labelBHeight)

                let labelBAttributes: [NSAttributedString.Key: Any] = [
                    .font: getLexarFont(type: .font_body_regular4),
                    .foregroundColor: getLexarColor(type: .color_text3)
                ]
                var labelBText = "app_lexar_nfc_pssd_default_name".lx_localized()
                if let serialNumberStr = self.currentModel?.serialNumber {
                    labelBText = labelBText + serialNumberStr
                }
                labelBText.draw(in: labelBRect, withAttributes: labelBAttributes)
            }

            // 保存截图到相册
            let pngData = image.pngData()
            if let data = pngData {
                let timestamp = Date().timeIntervalSince1970
                let fileName = String(Int(timestamp)) + ".png"
                let tmpURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
                try? data.write(to: tmpURL)
                // 保存到相册（通过 Photos 框架保存透明 PNG）
                PHPhotoLibrary.shared().performChanges({
                    PHAssetChangeRequest.creationRequestForAssetFromImage(atFileURL: tmpURL)
                }, completionHandler: { success, error in
                    if let error = error {
                        logInfo("保存助记词图片失败: \(error.localizedDescription)")
                        self.showCustomToastWithText(text: "app_nfc_save_to_photo_fail".lx_localized(), isSuccess: false)
                    } else {
                        logInfo("保存助记词图片成功")
                        self.showCustomToastWithText(text: "app_nfc_save_to_photo_success".lx_localized(), isSuccess: true)
                    }
                })
            }
        }
    }
    
    // 将助记词分享至第三方应用
    private func shareRecoveryKeyToThirdApp () {
        guard self.recoveryKeysModel != nil,
              let shareStr = generateRecoveryKeyTextModel() else {
            self.showCustomToastWithText(text: "app_nfc_share_fail".lx_localized(), isSuccess: false)
            return
        }
        let activityVC = UIActivityViewController(activityItems: [shareStr], applicationActivities: nil)
        // ✅ 隐藏系统的分享选项（如打印等）——只保留 App 列表
        activityVC.excludedActivityTypes = [
            .addToReadingList,        // Safari 阅读列表
            .saveToCameraRoll,        // 存储到相册
            .assignToContact,         // 分配给联系人
            .print,                   // 打印
            .markupAsPDF,             // 标记为 PDF
            .postToFlickr,
            .addToHomeScreen         // 添加到主屏幕（仅限网页）
        ]
        self.present(activityVC, animated: true, completion: nil)
    }
    
    // 生成助记词文本
    private func generateRecoveryKeyTextModel () -> String? {
        guard let model = self.recoveryKeysModel else { return nil }
        let tip = "app_nfc_share_recovery_key_tip".lx_localized()
        let words = model.items.compactMap { $0 }.joined(separator: " ")
        let result = "\(tip)\n\n[\(words)]"
        return result
    }
    
    // 通过文本展示状态 toast
    private func showCustomToastWithText(text: String?, isSuccess: Bool = false) {
        guard let msg = text else { return }
        DispatchQueue.main.async {
            LXCustomToast.shared.show(
                message: msg,
                icon: isSuccess ? UIImage(named: "preview_operation_done") : nil,
                isLoading: false,
                duration: 1.5,
                interaction: true,
                isHideWhenTapped: true,
                bottomOffset: 170
            )
        }
    }
    
    // MARK: - UIGestureRecognizerDelegate
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        return false // 禁止手势开始，在单个页面不让手势左滑返回
    }
}
