//
//  LXGenerateRecoveryKeyVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/21.
//

class LXGenerateRecoveryKeyVC: LXNFCBaseVC {
    
    // MARK: - Properties
    private var actionSheetVC: LXActionSheetVC?
    private var retellInputsCache = LXRetellInputsCache()
    private var recoveryKeysModel: LXRecoveryKeyModel?
    private var currentProccess: LXNFCProcessType // 当前扫描卡对应的流程（绑卡、解密、更改密码、删除密码等）
    
    // MARK: - Init
    init(secretKey: Data, proccess: LXNFCProcessType) {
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
        if let nav = navigationController as? LXNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back, rightItemsType: .r_close)
        }
    }
    
    // MARK: - Private Methods
    
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        if let recoveryKeysModel = self.recoveryKeysModel {
            let keyView = LXGenerateRecoveryKeyView(recoveryKeyModel: recoveryKeysModel, proccess: self.currentProccess)
            view.addSubview(keyView)
            keyView.snp.makeConstraints { make in
                make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
                make.bottom.left.right.equalToSuperview()
            }
            keyView.clickNextClosure = { [weak self] in
                guard let self = self else { return }
                self.clickNextAction()
            }
            keyView.clickSaveKeyClosure = { [weak self] in
                guard let self = self else { return }
                self.clickSaveKeyAction()
            }
        }
        
        view.layoutIfNeeded()
    }
        
    // MARK: - Actions
    private func clickNextAction () {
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
    private func clickSaveKeyAction () {
        let models = [
            LXNFCSaveKeySheetModel(iconName: "nfc_key_copy",
                                   title: "Copy".lx_localized(),
                                   description: "Copy the Key to your clipboard and paste it wherever you need".lx_localized(),
                                   clickedClosure: { [weak self] in
                                       guard let self = self else { return }
                                       DispatchQueue.main.async {
                                           self.actionSheetVC?.dismissAnimate({
                                               // 点击 Action Sheet 中的 Copy，将助记词拷贝至粘贴板
                                               self.copyRecoveryKeyToClipboard()
                                           })
                                       }
                                   }),
            LXNFCSaveKeySheetModel(iconName: "nfc_key_photo",
                                   title: "Save as photo".lx_localized(),
                                   description: "Save the Key as a photo in your albums".lx_localized(),
                                   clickedClosure: { [weak self] in
                                       guard let self = self else { return }
                                       DispatchQueue.main.async {
                                           self.actionSheetVC?.dismissAnimate({
                                               // 点击 Action Sheet 中的 Save as photo，将助记词内容生成图片保存至系统相册
                                               self.saveRecoveryKeyToAlbum()
                                           })
                                       }
                                   }),
            LXNFCSaveKeySheetModel(iconName: "nfc_key_share",
                                   title: "Send to".lx_localized(),
                                   description: "Share the key via email, SMS, or other tools".lx_localized(),
                                   clickedClosure: { [weak self] in
                                       guard let self = self else { return }
                                       DispatchQueue.main.async {
                                           self.actionSheetVC?.dismissAnimate({
                                               // 点击 Action Sheet 中的 send to，将助记词分享至第三方应用
                                               self.shareRecoveryKeyToThirdApp()
                                           })
                                       }
                                   })
        ]
        let actionSheet = LXNFCSaveKeySheet(models: models)
        let actionSheetVC = LXActionSheetVC(customContentView: actionSheet, topViewType: LXActionSheetTopViewType.k_title_close, topTitleText: "Save Key".lx_localized())
        self.actionSheetVC = actionSheetVC
        self.present(actionSheetVC, animated: false)
    }
    
    // 将助记词拷贝至粘贴板
    private func copyRecoveryKeyToClipboard () {
        guard self.recoveryKeysModel != nil,
              let copyStr = generateRecoveryKeyTextModel() else {
            self.showCustomToastWithText(text: "Failed to copy".lx_localized(), isSuccess: false)
            return
        }
        UIPasteboard.general.string = copyStr
        if UIPasteboard.general.string != nil {
            // 拷贝成功
            self.showCustomToastWithText(text: "Copied".lx_localized(), isSuccess: true)
        } else {
            // 拷贝失败
            self.showCustomToastWithText(text: "Failed to copy".lx_localized(), isSuccess: false)
        }
    }
    
    // 将助记词生成图片保存至本地相册
    private func saveRecoveryKeyToAlbum () {
        // 需要先判断相册权限
        LXPhotosAccess.requestSystemAlbumAccess { [weak self] status in
            guard let self = self else { return }
            if status == .authorized {
                // 允许完全访问
                runOnMainThread {
                    // TODO: taco 待实现生成截图并保存到相册
                }
            } else {
                // 受限访问或无权限
                // 引导用户去开启权限
                runOnMainThread {
                    // TODO: taco 待实现非首次询问权限引导去设置开启权限，首次询问相册权限时则弹窗报错保存失败
                }
            }
        }
    }
    
    // 将助记词分享至第三方应用
    private func shareRecoveryKeyToThirdApp () {
        guard self.recoveryKeysModel != nil,
              let shareStr = generateRecoveryKeyTextModel() else {
            self.showCustomToastWithText(text: "Failed to share".lx_localized(), isSuccess: false)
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
        let tip = "Make sure to save these words in order and keep them secure. If lost, you may be unable to reset your password or access your NFC Encryption SSD. Just paste the full phrase into the table to fill in your recovery words automatically."
        let words = model.items.compactMap { $0 }.joined(separator: " ")
        let result = "\(tip)\n\n【\(words)】"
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
                bottomOffset: 170
            )
        }
    }
}
