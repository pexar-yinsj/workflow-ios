//
//  LXNFCMainVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/9.
//

class LXNFCMainVC: LXBaseVC {
    
    // MARK: - Properties
    private var actionSheetVC: LXActionSheetVC?
    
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
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_title, rightItemsType: .r_exit, leftTitle: "NFC Portable SSD")
        }
        
        presentAddNFCCardView()
    }
    
    // 展示添加 NFC card 的 View
    private func presentAddNFCCardView () {
        let addCardView = LXAddNFCDeviceView()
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
    
    // MARK: - Actions
    
    // 展示 Add Device & Re-add Device 对应的 ActionSheet
    private func presentAddDeviceActionSheet () {
        let models = [
            LXAddNFCDeviceSheetModel(title: "Add New NFC Portable SSD".lx_localized(),
                                     description: "Set up a new device.".lx_localized(),
                                     clickedClosure: { [weak self] in
                                         guard let self = self else { return }
                                         DispatchQueue.main.async {
                                             self.actionSheetVC?.dismissAnimate(completion: {
                                                 // 点击 Action Sheet 中的 Add New NFC Portable SSD 后跳转至 LXNFCSetNameVC
                                                 self.navigationController?.pushViewController(LXNFCSetNameVC(), animated: true)
                                             })
                                         }
                                     }),
            LXAddNFCDeviceSheetModel(title: "Re-add NFC Portable SSD".lx_localized(),
                                     description: "Re-add an already set up device".lx_localized(),
                                     clickedClosure: { [weak self] in
                                         guard let self = self else { return }
                                         DispatchQueue.main.async {
                                             self.actionSheetVC?.dismissAnimate(completion: {
                                                 // 点击 Action Sheet 中的 Re-Add NFC Portable SSD 后跳转至 LXNFCSetPasswordVC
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
