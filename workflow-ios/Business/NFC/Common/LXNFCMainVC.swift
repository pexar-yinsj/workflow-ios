//
//  LXNFCMainVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/10.
//

protocol LXNFCMainVCDelegate: AnyObject {
    func didRequestCleanupNFCModule()
}

class LXNFCMainVC: LexarViewController {
    
    weak var delegate: LXNFCMainVCDelegate?
    private let connectView = UIView()
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        createSubViews()
    }
    
    // MARK: - Private Methods
    private func createSubViews () {
        titleView.rightBarType = .r_exit
        titleView.leftBarType = .l_back
        titleView.title = "pSSD NFC Key".lx_localized()
        view.addSubview(titleView)
        
        titleView.dismissClosure = { [weak self] in
            guard let self = self else { return }
            self.delegate?.didRequestCleanupNFCModule()
        }
        
        connectView.isUserInteractionEnabled = true
        view.addSubview(connectView)
        connectView.backgroundColor = getLexarColor(type: .color_background0)
        connectView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(0)
        }
    }
}
