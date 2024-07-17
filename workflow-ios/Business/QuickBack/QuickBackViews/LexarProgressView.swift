//
//  LexarProgressView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/2.
//

import UIKit

// 备份状态
enum backUpStatus {
    case backingUp
    case complete
    case failed
}

// 备份过程中的步骤状态
enum backUpProgressStatus {
    case scanning
    case duplicate
    case copying
    case fileCheck
}

class LexarProgressView: UIView {
    private var backUpTitleLabel: UILabel!
    private var backUpImageView: UIImageView!
    
    private var progressLabel: UILabel!                     // 75%
    private var backUpProgressStatusLabel: UILabel!         // -File Copying
    private var progressView:Progress!                      // 进度条
    private var backUpTimeLabel: UILabel!                   // Time Remaining: About 3 hours 45 Minutes
    
    private var backUpResultLabel: UILabel!                 // ----
    
    private var buttonCancel: UIButton!
    private var enjectCancel: UIButton!
    private var retryCancel: UIButton!
    private var exitCancel: UIButton!
    
    public var resultStatus: backUpStatus = .backingUp
    public var progressStatus: backUpProgressStatus = .scanning
    
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        self.backgroundColor = .white
        
    }
    
    
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    
}
