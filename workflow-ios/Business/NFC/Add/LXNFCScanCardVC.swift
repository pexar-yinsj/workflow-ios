//
//  LXNFCScanCardVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/20.
//

class LXNFCScanCardVC: LXBaseVC {
    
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
            nav.lx_setNavBar(viewController: self, leftItemsType: .l_none, rightItemsType: .r_none)
        }
        
        let scanView = LXNFCScanCardView()
        view.addSubview(scanView)
        scanView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.bottom.left.right.equalToSuperview()
        }
        view.layoutIfNeeded()
        
        LXNFCSessionManager.shared.startSession(action: .nfc_bind)
        
        // TODO: Taco 测试代码
        let tap = UITapGestureRecognizer(target: self, action: #selector(scanSuccessed))
        view.addGestureRecognizer(tap)
    }
    
    // MARK: - Actions
    private func goBack () {
        // 返回上一级页面
        
    }
    
    // 扫描成功
    @objc private func scanSuccessed () {
        self.navigationController?.pushViewController(LXNFCScanSuccessVC(), animated: true)
    }
}
