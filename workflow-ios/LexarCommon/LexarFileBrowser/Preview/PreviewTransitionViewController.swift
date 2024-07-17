//
//  PreviewTransitionViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/17.
//

import UIKit
import QuickLook

class PreviewTransitionViewController: LexarViewController {
    
    var containerView: UIView!
    
    let quickLookPreviewController = QLPreviewController()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        containerView = UIView(frame: CGRectMake(0, 0, kScreenWidth, kScreenHeight))
        self.view.addSubview(containerView)
        
        self.addChild(quickLookPreviewController)
        containerView.addSubview(quickLookPreviewController.view)
        quickLookPreviewController.view.frame = containerView.bounds
        quickLookPreviewController.didMove(toParent: self)
    }

}
