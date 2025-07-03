//
//  LXBorderButton.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

/**
 * 统一封装的黑色边框 Button
 */

// button 的类型
enum LXBorderButtonType {
    case light_no_border  // 白底黑字无边框
    case light_border     // 白底黑字带黑边框
}

class LXBorderButton: UIButton {
    
    // MARK: - Properties
    
    var actionHandler: ((LXBorderButton) -> Void)?
    
    // 供外部设置类型，更新 button 的颜色
    var borderButtonTyp: LXBorderButtonType = .light_border {
        didSet {
            switch borderButtonTyp {
            case .light_no_border :
                self.backgroundColor = getLexarColor(type: .color_background0)
                self.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
            case .light_border :
                self.backgroundColor = getLexarColor(type: .color_background0)
                self.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
                self.layer.borderWidth = 1
                self.layer.borderColor = getLexarColor(type: .color_text0).cgColor
            }
        }
    }
    
    var cornerRadius: CGFloat = 10 {
        didSet {
            self.layer.cornerRadius = cornerRadius
            self.clipsToBounds = true
        }
    }
    
    var title: String = "ok".lx_localized() {
        didSet {
            setTitle(title, for: .normal)
        }
    }
    
    var font: UIFont = UIFont.systemFont(ofSize: 17.0, weight: .medium) {
        didSet {
            titleLabel?.font = font
        }
    }
    
    // MARK: - Init
    
    init() {
        super.init(frame: .zero)
        titleLabel?.textAlignment = .center
        contentHorizontalAlignment = .center
        self.snp.makeConstraints { make in
            make.height.equalTo(52)
        }
        addTarget(self, action: #selector(buttonTapped), for: .touchUpInside)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    // MARK: - Action
    @objc private func buttonTapped() {
        actionHandler?(self)
    }
}
