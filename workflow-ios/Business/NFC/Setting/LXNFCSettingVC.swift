//
//  LXNFCSettingVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/26.
//

class LXNFCSettingVC: LXNFCBaseVC {
    
    // MARK: - Properties
    private let settingView = LXNFCSettingView()
    private var selectedDefaultCard: LXNFCCardModel?
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateSettingView()
    }
    
    // MARK: - Private Methods
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNFCNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back_title, rightItemsType: .r_none, leftTitle: "settings".lx_localized())
        }
        
        view.addSubview(settingView)
        settingView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        settingView.clickedCellClosure = { [weak self] (actionType, model) in
            guard let self = self else { return }
            if actionType == .nfc_setting_modify {
                self.modifyCardInfoAction(model)
                return
            }
            
            if actionType == .nfc_setting_set_default {
                self.setDefaultCardAction(model)
                return
            }
        }
        view.layoutIfNeeded()
    }
    
    // 更新页面
    private func updateSettingView () {
        // 先组装页面需要的数据
        let allCards = LXNFCCardManager.shared.getAllNFCCardModels()
        
        let firstSectionData: (LXNFCSettingCellActionType, [LXNFCCardModel?])? = (.nfc_setting_modify, allCards)
        let defaultCard = LXNFCCardManager.shared.getDefaultCard()
        
        let secondSectionData: (LXNFCSettingCellActionType, [LXNFCCardModel?])? = (.nfc_setting_set_default, [defaultCard])
        let dataSource: [(LXNFCSettingCellActionType, [LXNFCCardModel?])?] = (allCards.count > 0) ? [firstSectionData, secondSectionData] : []

        settingView.configSettingViewWithDataSource(dataSource: dataSource)
    }
    
    // MARK: - Actions
    
    // 点击了某个 cell，去到卡信息界面去更改信息
    private func modifyCardInfoAction (_ model: LXNFCCardModel?) {
        guard let cardModel = model else { return }
        let infoVC = LXNFCSettingCardInfoVC(cardModel: cardModel)
        self.navigationController?.pushViewController(infoVC, animated: true)
    }
    
    // 点击了默认的 cell ，更改默认的卡
    private func setDefaultCardAction (_ model: LXNFCCardModel?) {
        guard model != nil else { return }
        let allCards = LXNFCCardManager.shared.getAllNFCCardModels()
        let actionSheet = LXNFCSelectCardActionSheet(models: allCards)
        self.selectedDefaultCard = LXNFCCardManager.shared.getDefaultCard()
        actionSheet.clickedNewDefaultCardClosure = { [weak self] model in
            guard let self = self else { return }
            self.selectedDefaultCard = model
        }
        
        let actionSheetVC = LXActionSheetVC(customContentView: actionSheet, topViewType: LXActionSheetTopViewType.k_title_close, topTitleText: "app_nfc_set_default_device".lx_localized())
        actionSheetVC.backgroundColor = getLexarColor(type:.color_background0)
        actionSheetVC.clickedBackTransparentViewClosure = { [weak actionSheetVC] in
            if let card = self.selectedDefaultCard,
               LXNFCCardManager.shared.setDefaultCard(model: card) {
                actionSheetVC?.dismissAnimate({ [weak self] in
                    guard let self = self else { return }
                    self.updateSettingView()
                })
            }
        }
        actionSheetVC.clickedTopCloseButtonClosure = { [weak actionSheetVC] in
            if let card = self.selectedDefaultCard,
               LXNFCCardManager.shared.setDefaultCard(model: card) {
                actionSheetVC?.dismissAnimate({ [weak self] in
                    guard let self = self else { return }
                    self.updateSettingView()
                })
            }
        }
        self.present(actionSheetVC, animated: false)
    }
}

