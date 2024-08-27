//
//  LexarBackupSetupView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/27.
//

import UIKit

class LexarBackupSetupView: UIView {

    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }
    
    private func createSubViews() {
        let sw = getLexarSwitch()
        sw.isOn = true
        let titleAuto = titleLabel()
        titleAuto.text = "Automatically Backup"
        
        
        
    }
    
    private func titleLabel() -> UILabel {
        let label = UILabel()
        label.textColor = .red
        label.font = getLexarFont(type: .font_body_semibold3)
        return label
    }
    
    private func desLabel() -> UILabel {
        let label = UILabel()
        label.textColor = .red
        label.font = getLexarFont(type: .font_body_semibold3)
        return label
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
}
