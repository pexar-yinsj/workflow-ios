//
//  LexarDestinationSetController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/23.
//

import UIKit

class LexarDestinationSetController: LexarViewController {
    
    private let stepper = LexarStepperView()

    override func viewDidLoad() {
        super.viewDidLoad()

        createSubViews()
    }
    
    private func createSubViews() {
        titleView.leftBarType = .l_back_title
        titleView.rightBarType = .r_exit
        titleView.backClosure = { [self] in
            if stepper.progressControl.currentPage <= 0 {
                self.titleView.dissmiss()
            } else {
                stepper.progressControl.currentPage = stepper.progressControl.currentPage - 1
            }
        }
        
        let selectView = LexarSelectDriveView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
        selectView.selectDriveClosure = {
            print(message: "selectDriveAction")
        }
        
        let v2 = UIView()
        v2.frame = CGRect(x: 0, y: 0, width: kScreenWidth, height: 300)
        v2.backgroundColor = .green
        let v3 = UIView()
        v3.frame = CGRect(x: 0, y: 0, width: kScreenWidth, height: 300)
        v3.backgroundColor = .systemPink
        
        view.addSubview(stepper)
        stepper.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(32)
        }
        stepper.configureScrollView(with: [selectView, v2, v3])
        
        print(message: "")
    }
    
}
