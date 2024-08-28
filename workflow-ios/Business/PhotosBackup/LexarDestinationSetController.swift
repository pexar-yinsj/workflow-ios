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
            if stepper.getCurrentPage() <= 0 {
                self.titleView.dissmiss()
            } else {
                stepper.backAction()
            }
        }
        
        let selectDrive = LexarSelectDriveView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
        selectDrive.selectDriveClosure = {
            print(message: "selectDriveAction")
        }
        
        let selectPhotos = LexarSelectPhotosView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
        
        let setup = LexarBackupSetupView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
        setup.setRulesClosure = {
            print(message: "setRulesClosure")
        }
        
        view.addSubview(stepper)
        stepper.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(32)
        }
        
        stepper.titleChangedClosure = { title in
            self.titleView.title = title
        }
        
        stepper.configureScrollView(with: [selectDrive, selectPhotos, setup], titles: ["Backup Destination", "Select Phone Albums", "Backup Setup"])
        
        print(message: "")
    }
    
}
