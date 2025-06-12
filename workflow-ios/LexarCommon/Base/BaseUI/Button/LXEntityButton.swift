//
//  LXEntityButton.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

import UIKit

/**
 * 统一封装的带圆角的实心 Button，
 */

class LXEntityButton: UIButton {
    
    // button 类型
    enum LXEntityButtonType {
        case black_gray      // enable 时黑色，disable 时灰色
        case successBlue     // 绿色
    }
    
    private var hasCustomCornerRadius = false
    private var highlightImage = UIImage(color: getLexarColor(type:.color_text0))
    private var disabledImage = UIImage(color: getLexarColor(type:.color_disabled0))
    private var normalImage = UIImage(color: getLexarColor(type:.color_text0))    
    
    // 供外部设置类型，更新 button 的颜色
    var entityButtonType: LXEntityButtonType = .black_gray {
        didSet {
            var textColor = getLexarColor(type:.color_card0)
            switch entityButtonType {
            case .black_gray :
                // 使用默认值
                textColor = getLexarColor(type:.color_card0)
            case .successBlue :
                highlightImage = UIImage(color: getLexarColor(type:.color_success_default))
                disabledImage = UIImage(color: getLexarColor(type:.color_success_default))
                normalImage = UIImage(color: getLexarColor(type:.color_success_default))
                textColor = getLexarColor(type:.color_card0)
            }
            self.setBackgroundImage(highlightImage, for: .highlighted)
            self.setBackgroundImage(disabledImage, for: .disabled)
            self.setBackgroundImage(normalImage, for: .normal)
            titleLabel?.textColor = textColor
        }
    }
    
    var actionHandler: ((LXEntityButton) -> Void)?
    
    var title: String = "" {
        didSet {
            setTitle(title, for: .normal)
        }
    }
    
    init(title: String? = "", titleFont: UIFont = UIFont.systemFont(ofSize: 17, weight: .medium), actionHandler: ((LXEntityButton) -> Void)? = nil) {
        self.actionHandler = actionHandler
        super.init(frame: .zero)
        setupUI(title: title, titleFont: titleFont)
        addTarget(self, action: #selector(buttonTapped), for: .touchUpInside)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI(title: "")
    }
    
    /// 圆角值，如果未设置，则默认为 10
    override func layoutSubviews() {
        super.layoutSubviews()
        // 应用默认圆角
        if !hasCustomCornerRadius {
            layer.cornerRadius = 10
            clipsToBounds = true
        }
    }
    
    /// 设置按钮图像（普通状态）
    public func setImage(_ image: UIImage?) {
        self.setImage(image, for: .normal)
    }
    
    /// 自定义设置圆角值，标记为已设置
    public func setCornerRadius(_ radius: CGFloat) {
        hasCustomCornerRadius = true
        self.layer.cornerRadius = radius
        self.clipsToBounds = true
    }
    
    private func setupUI(title: String?, titleFont: UIFont = UIFont.systemFont(ofSize: 17, weight: .medium)) {
        titleLabel?.textAlignment = .center
        setTitle(title, for: .normal)
        titleLabel?.font = titleFont
        
        // 可添加默认边框/背景色等
        imageView?.contentMode = .scaleAspectFit
        contentHorizontalAlignment = .center
        self.snp.makeConstraints { make in
            make.height.equalTo(52)
        }
    }
    
    @objc private func buttonTapped() {
        actionHandler?(self)
    }
}
