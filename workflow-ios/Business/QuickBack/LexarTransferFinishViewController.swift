//
//  LexarTransferFinishViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/31.
//

import UIKit

class LexarTransferFinishViewController: LexarViewController {
    
    var finishStatus: Bool = false
    var source: String = ""
    var des: String = ""
    var folder: String = "/"
    
    private var finishView = LexarTransferFinish()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        initView()
    }
    
    func initView() {
        titleView.rightBarType = .r_exit
        titleView.leftBarType = .l_back
        titleView.title = ""
        view.addSubview(titleView)
        
        finishView = LexarTransferFinish(frame: CGRectZero)
        finishView.finish_status = finishStatus
        finishView.setContent(finishTime: "2024/7/31", source: "---", des: "===", folder: "/2024/7/31")
        view.addSubview(finishView)
        finishView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(titleView.snp.bottom).offset(32)
        }
    }
    
}
