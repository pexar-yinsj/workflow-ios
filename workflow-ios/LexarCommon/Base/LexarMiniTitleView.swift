//
//  LexarMiniTitleView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/26.
//

import UIKit

//class LexarMiniTitleView: UIView {
//    
//    var rightBarType: rightBarItemsType? {
//        didSet {
//            settingButton.isHidden = false
//            dismissButton.isHidden = false
//            if rightBarType == .r_exit_setting {
//                addSubview(settingButton)
//                settingButton.snp.makeConstraints { make in
//                    make.right.equalTo(dismissButton.snp.left).offset(-6)
//                    make.width.equalTo(28)
//                    make.top.bottom.equalTo(0)
//                }
//            }
//            if rightBarType == .r_none {
//                settingButton.isHidden = true
//                dismissButton.isHidden = true
//            }
//        }
//    }
//    
//    var leftBarType: leftBarItemsType? {
//        didSet {
//            if leftBarType == .l_back_title {
//                addSubview(backButton)
//                backButton.snp.makeConstraints { make in
//                    make.left.equalTo(20)
//                    make.width.equalTo(24)
//                    make.top.bottom.equalTo(0)
//                }
//            }
//        }
//    }
//    
//    
//    var dismissClosure: (() -> Void)?
//    var settingClosure: (() -> Void)?
//    var backClosure: (() -> Void)?
//    
//    lazy var titleLabel: UILabel = {
//        let label = UILabel()
//        label.numberOfLines = 1
//        label.textAlignment = .left
//        label.font = getLexarFont(type: .font_heading4)
//        return label
//    }()
//    
//    private lazy var dismissButton: UIButton = {
//        let button = UIButton()
//        button.setImage(UIImage(named: "Close_dot"), for: .normal)
//        button.addTarget(self, action: #selector(dissmiss), for: .touchUpInside)
//        return button
//    }()
//    
//    private lazy var settingButton: UIButton = {
//        let button = UIButton()
//        button.setImage(UIImage(named: "setting"), for: .normal)
//        button.addTarget(self, action: #selector(settings), for: .touchUpInside)
//        return button
//    }()
//    
//    private lazy var backButton: UIButton = {
//        let button = UIButton()
//        button.setImage(UIImage(named: "chevron_left"), for: .normal)
//        button.addTarget(self, action: #selector(back), for: .touchUpInside)
//        return button
//    }()
//    
//    var title: String? {
//        didSet {
//            addSubview(titleLabel)
//            titleLabel.snp.makeConstraints { make in
//                if leftBarType == .l_back_title {
//                    make.left.equalTo(backButton.snp.right).offset(8)
//                } else {
//                    make.left.equalTo(24)
//                }
//                make.top.bottom.equalTo(0)
//                make.right.equalTo(dismissButton.snp.left)
//            }
//            titleLabel.text = title
//        }
//    }
//    
//    var font : UIFont? {
//        didSet {
//            titleLabel.font = font
//        }
//    }
//
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        
//        createSubViews()
//        
//    }
//    
//    private func createSubViews() {
//        self.backgroundColor = getLexarColor(type: .color_background0)
//        
//        addSubview(dismissButton)
//        
//        
//        dismissButton.snp.makeConstraints { make in
//            make.right.equalTo(-15)
//            make.width.equalTo(28)
//            make.top.bottom.equalTo(0)
//        }
//        
//    }
//    
//    
//    
//    @objc func dissmiss() {
////        dismissClosure?()
//        if let dismiss = dismissClosure {
//            dismiss()
//        }
//    }
//    
//    @objc func back() {
////        backClosure?()
//        if let back = backClosure {
//            back()
//        }
//    }
//    
//    @objc func settings() {
////        settingClosure?()
//        if let dismiss = settingClosure {
//            dismiss()
//        }
//    }
//    
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        createSubViews()
//    }
//    
//}

class LexarMiniTitleView: UIView {

    var rightBarType: rightBarItemsType? {
        didSet {
            // Ensure previous constraints are cleared before setting up new ones
            settingButton.removeFromSuperview()
            dismissButton.removeFromSuperview()
            
            switch rightBarType {
            case .r_exit_setting:
                addSubview(settingButton)
                addSubview(dismissButton)
                
                settingButton.snp.makeConstraints { make in
                    make.right.equalTo(dismissButton.snp.left).offset(-6)
                    make.width.equalTo(28)
                    make.top.bottom.equalTo(0)
                }
                
                dismissButton.snp.makeConstraints { make in
                    make.right.equalToSuperview().offset(-15)
                    make.width.equalTo(28)
                    make.top.bottom.equalTo(0)
                }
                
            case .r_exit:
                // Only display the dismiss button without the settings button
                addSubview(dismissButton)
                
                dismissButton.snp.makeConstraints { make in
                    make.right.equalToSuperview().offset(-15)
                    make.width.equalTo(28)
                    make.top.bottom.equalTo(0)
                }
                
            case .r_none:
                // Hide the setting and dismiss buttons
                settingButton.isHidden = true
                dismissButton.isHidden = true
                
            default:
                break
            }
        }
    }

    var leftBarType: leftBarItemsType? {
        didSet {
            backButton.removeFromSuperview()
            if leftBarType == .l_back_title {
                addSubview(backButton)
                backButton.snp.makeConstraints { make in
                    make.left.equalTo(20)
                    make.width.equalTo(24)
                    make.top.bottom.equalTo(0)
                }
            }
        }
    }

    var dismissClosure: (() -> Void)?
    var settingClosure: (() -> Void)?
    var backClosure: (() -> Void)?

    // One-line title label
    lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 1
        label.textAlignment = .left
        label.font = getLexarFont(type: .font_heading4)
        return label
    }()

    // Main title label for two-line layout
    lazy var mainTitleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.boldSystemFont(ofSize: 20)
        label.textColor = .black
        return label
    }()

    // Subtitle label for two-line layout
    lazy var subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 15)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()

    private lazy var dismissButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "Close_dot"), for: .normal)
        button.addTarget(self, action: #selector(dismiss), for: .touchUpInside)
        return button
    }()

    private lazy var settingButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "setting"), for: .normal)
        button.addTarget(self, action: #selector(settings), for: .touchUpInside)
        return button
    }()

    private lazy var backButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "chevron_left"), for: .normal)
        button.addTarget(self, action: #selector(back), for: .touchUpInside)
        return button
    }()

    // Single-line title
    var title: String? {
        didSet {
            // Remove or hide the two-line labels when setting the single-line title
            mainTitleLabel.removeFromSuperview()  // Added back
            subtitleLabel.removeFromSuperview()   // Added back

            // Add dismissButton if it isn't already in the view
            if dismissButton.superview == nil {
                addSubview(dismissButton)
                dismissButton.snp.makeConstraints { make in
                    make.right.equalToSuperview().offset(-15)
                    make.width.equalTo(28)
                    make.top.bottom.equalTo(0)
                }
            }

            // Add single-line title label
            addSubview(titleLabel)
            titleLabel.snp.remakeConstraints { make in
                if leftBarType == .l_back_title {
                    make.left.equalTo(backButton.snp.right).offset(8)
                } else {
                    make.left.equalTo(24)
                }
                make.top.bottom.equalToSuperview()
                make.right.equalTo(dismissButton.snp.left).offset(-8)
            }
            titleLabel.text = title
        }
    }

    // Method for setting a two-line title
    func setTwoLineTitle(mainTitle: String, subtitle: String) {
        // Hide or remove the single-line title
        titleLabel.removeFromSuperview()

        // Set text for the two-line labels
        mainTitleLabel.text = mainTitle
        subtitleLabel.text = subtitle
        
        // Add dismissButton if it isn't already in the view
        if dismissButton.superview == nil {
            addSubview(dismissButton)
            dismissButton.snp.makeConstraints { make in
                make.right.equalToSuperview().offset(-15)
                make.width.equalTo(28)
                make.top.bottom.equalTo(0)
            }
        }


        // Add two-line labels
        if mainTitleLabel.superview == nil {
            addSubview(mainTitleLabel)
        }
        if subtitleLabel.superview == nil {
            addSubview(subtitleLabel)
        }

        // Constraints for the mainTitleLabel and subtitleLabel
        mainTitleLabel.snp.remakeConstraints { make in
            if leftBarType == .l_back_title {
                make.left.equalTo(backButton.snp.right).offset(8)
            } else {
                make.left.equalTo(24)
            }
            make.top.equalToSuperview().offset(2)  // Top padding
            make.right.equalTo(dismissButton.snp.left).offset(-8)
            make.height.equalTo(20) // Explicitly set the height to 20 for mainTitle
        }

        subtitleLabel.snp.remakeConstraints { make in
            make.left.equalTo(mainTitleLabel.snp.left)
            make.top.equalTo(mainTitleLabel.snp.bottom).offset(2)
            make.right.equalTo(mainTitleLabel.snp.right)
            make.height.equalTo(15) // Explicitly set the height to 15 for subtitle
        }
    }

    var font: UIFont? {
        didSet {
            titleLabel.font = font
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubviews()
    }

    private func createSubviews() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        addSubview(dismissButton)

        dismissButton.snp.makeConstraints { make in
            make.right.equalTo(-15)
            make.width.equalTo(28)
            make.top.bottom.equalTo(0)
        }
    }

    @objc func dismiss() {
        dismissClosure?()
    }

    @objc func back() {
        backClosure?()
    }

    @objc func settings() {
        settingClosure?()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubviews()
    }
}
