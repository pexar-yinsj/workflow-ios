//
//  LXNFCSetPasswordVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/15.
//

class LXNFCSetPasswordVC: LXBaseVC {
    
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
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_back, rightItemsType: .r_close)
        }
    }
}
