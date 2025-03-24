//
//  LexarMiniTitleView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/26.
//

import UIKit

class LexarMiniTitleView: UIView {

    var rightBarType: rightBarItemsType? {
        didSet {
            settingButton.removeFromSuperview()
            dismissButton.removeFromSuperview()
            closeButton.removeFromSuperview()
            
            switch rightBarType {
            case .r_exit_setting:
                addSubview(settingButton)
                addSubview(dismissButton)
                addSubview(dismissButton)
                settingButton.isHidden = false
                dismissButton.isHidden = false
                closeButton.isHidden = true
                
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
                settingButton.isHidden = true
                dismissButton.isHidden = false
                closeButton.isHidden = true
                dismissButton.snp.makeConstraints { make in
                    make.right.equalToSuperview().offset(-15)
                    make.width.equalTo(28)
                    make.top.bottom.equalTo(0)
                }
                
            case .r_close:
                addSubview(closeButton)
                settingButton.isHidden = true
                dismissButton.isHidden = true
                closeButton.isHidden = false
                closeButton.snp.makeConstraints { make in
                    make.right.equalToSuperview().offset(-15)
                    make.width.equalTo(28)
                    make.top.bottom.equalTo(0)
                }
                
            case .r_none:
                // Hide the setting and dismiss buttons
                settingButton.isHidden = true
                dismissButton.isHidden = true
                closeButton.isHidden = true
                
            default:
                break
            }
        }
    }

    // TODO:Comic
    var leftBarType: leftBarItemsType? {
        didSet {
            backButton.removeFromSuperview()
            if leftBarType == .l_back_title {
                addSubview(backButton)
                backButton.snp.makeConstraints { make in
                    make.left.equalTo(24)
                    make.width.equalTo(28)
                    make.top.bottom.equalTo(0)
                }
            }
        }
    }

    var dismissClosure: (() -> Void)?
    var settingClosure: (() -> Void)?
    var closeClosure: (() -> Void)?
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
        label.font = UIFont.boldSystemFont(ofSize: 15)
        label.textColor = .black
        return label
    }()

    // Subtitle label for two-line layout
    lazy var subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 11)
        label.textColor = getLexarColor(type: .color_text2)
        return label
    }()

    private lazy var dismissButton: UIButton = {
        let button = UIButton()
        button.enlargeEdgeInsets = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        button.setImage(UIImage(named: "Dismiss_dot"), for: .normal)
        button.addTarget(self, action: #selector(dismiss), for: .touchUpInside)
        return button
    }()
    
    private lazy var closeButton: UIButton = {
        let button = UIButton()
        button.enlargeEdgeInsets = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        button.setImage(UIImage(named: "Close_dot"), for: .normal)
        button.addTarget(self, action: #selector(closeAction), for: .touchUpInside)
        return button
    }()

    private lazy var settingButton: UIButton = {
        let button = UIButton()
        button.enlargeEdgeInsets = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        button.setImage(UIImage(named: "setting"), for: .normal)
        button.addTarget(self, action: #selector(settings), for: .touchUpInside)
        return button
    }()

    private lazy var backButton: UIButton = {
        let button = UIButton()
        button.enlargeEdgeInsets = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        button.setImage(UIImage(named: "lx_back"), for: .normal)
        button.imageView?.contentMode = .center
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
                    make.left.equalTo(backButton.snp.right).offset(0)
                } else {
                    make.left.equalTo(24)
                }
                make.top.bottom.equalToSuperview()
                make.right.equalTo(self.snp.right).offset(-86)
            }
            titleLabel.text = title
        }
    }

    // Method for setting a two-line title
    func setTwoLineTitle(mainTitle: String, subtitle: String) {
        titleLabel.removeFromSuperview()
        mainTitleLabel.text = mainTitle
        subtitleLabel.text = subtitle
        if dismissButton.superview == nil {
            addSubview(dismissButton)
            dismissButton.snp.makeConstraints { make in
                make.right.equalToSuperview().offset(-15)
                make.width.equalTo(28)
                make.top.bottom.equalTo(0)
            }
        }
        
        if backButton.superview == nil {
            addSubview(backButton)
            backButton.snp.makeConstraints { make in
                make.top.equalToSuperview().offset(23 + 3)
                make.left.equalToSuperview().offset(24)
                make.width.height.equalTo(28)
            }
        }

        if mainTitleLabel.superview == nil {
            addSubview(mainTitleLabel)
        }
        if subtitleLabel.superview == nil {
            addSubview(subtitleLabel)
        }

        mainTitleLabel.snp.remakeConstraints { make in
            make.left.equalTo(backButton.snp.right).offset(0)
            make.top.equalToSuperview().offset(23)
            make.height.equalTo(20)
            make.right.equalTo(self.snp.right).offset(-86)
        }

        subtitleLabel.snp.remakeConstraints { make in
            make.left.equalTo(mainTitleLabel.snp.left)
            make.top.equalTo(mainTitleLabel.snp.bottom).offset(0)
            make.right.equalTo(mainTitleLabel.snp.right)
            make.height.equalTo(15)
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

    @objc func closeAction() {
        closeClosure?()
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
