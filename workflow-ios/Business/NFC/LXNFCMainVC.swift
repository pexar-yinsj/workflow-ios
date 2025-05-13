//
//  LXNFCMainVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/9.
//

class LXNFCMainVC: LXBaseVC {
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        
        // 添加点击手势
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleViewTap))
        view.addGestureRecognizer(tap)
    }
    
    // MARK: - Private Methods
    private func setupUI () {
        view.backgroundColor = getLexarColor(type: .color_background0)
        // 设置 NavigationBar
        if let nav = navigationController as? LXNavigationController {
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_title, rightItemsType: .r_exit, leftTitle: "NFC Portable SSD")
        }
    }
    
    @objc private func handleViewTap() {
        DispatchQueue.main.async {
            self.navigationController?.pushViewController(LXNFCSetNameVC(), animated: true)
        }
    }
}
