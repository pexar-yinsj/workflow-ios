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
    
    var OKButton = UIButton()
    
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
        
        let overView = LexarTransferOverView()
        overView.setContent(finish_status: true, totalSize: "100G", files: "2,346", duration: "8 min 4 sec", reason: "Integrity issues detected in 100 files, please verify the files and try again.")
        view.addSubview(overView)
        overView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalTo(finishView.snp.bottom)
        }
        
        OKButton = getLexarSecondaryButton(title: "OK", sizeType: .s_large)
        OKButton.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        OKButton.addTarget(self, action: #selector(OKAction), for: .touchUpInside)
        view.addSubview(OKButton)
        OKButton.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-34)
            make.height.equalTo(52)
        }
        
        
        
    }
    
    func buttonsView() {
        if finishStatus == true {
            let viewFilesButton = UIButton(frame: CGRectZero)
            viewFilesButton.setTitle("View Transferred Files", for: .normal)
            viewFilesButton.titleLabel?.font = getLexarFont(type: .font_body_regular1)
            viewFilesButton.setTitleColor(getLexarColor(type: .color_link_hover), for: .normal)
            viewFilesButton.addTarget(self, action: #selector(filesAction), for: .touchUpInside)
            view.addSubview(viewFilesButton)
            viewFilesButton.snp.makeConstraints { make in
                make.left.equalTo(24)
                make.right.equalTo(-24)
                make.bottom.equalTo(OKButton.snp.top).offset(-12)
                make.height.equalTo(52)
            }
        } else {
            let retryButton = getLexarPriaryButton(title: "Retry", sizeType: .s_large)
            retryButton.addTarget(self, action: #selector(retryAction), for: .touchUpInside)
            view.addSubview(retryButton)
            retryButton.snp.makeConstraints { make in
                make.left.equalTo(24)
                make.right.equalTo(-24)
                make.bottom.equalTo(OKButton.snp.top).offset(-12)
                make.height.equalTo(52)
            }
        }
    }
    
    @objc func filesAction() {
        
    }
    
    @objc func retryAction() {
        
    }
    
    @objc func OKAction() {
        
    }
    
}
