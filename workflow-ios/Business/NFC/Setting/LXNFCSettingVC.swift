//
//  LXNFCSettingVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/26.
//

class LXNFCSettingVC: LXNFCBaseVC {
    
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
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back_title, rightItemsType: .r_none, leftTitle: "Settings")
        }
        
        let scanView = LXNFCSettingView()
        view.addSubview(scanView)
        scanView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        view.layoutIfNeeded()
    }
    
    // MARK: - Actions
    
}
