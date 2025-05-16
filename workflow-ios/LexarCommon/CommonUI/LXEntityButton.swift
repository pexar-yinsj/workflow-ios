//
//  LXEntityButton.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

/**
 * 统一封装的带圆角 Button， enable 时黑色，disable 时灰色
 */

class LXEntityButton: UIButton {
    private var actionHandler: (() -> Void)?
    
    init(title: String? = "", actionHandler: (() -> Void)? = nil) {
        super.init(frame: .zero)
        self.actionHandler = actionHandler
        setupUI(title: title)
        addTarget(self, action: #selector(buttonTapped), for: .touchUpInside)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI(title: "")
    }
    
    private func setupUI(title: String?) {
        titleLabel?.textAlignment = .center
        setTitle(title, for: .normal)
        titleLabel?.textColor = getLexarColor(type:.color_card0)
        titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .medium)

        let highlightImage = UIImage(color: getLexarColor(type:.color_text0))
        let disabledImage = UIImage(color: getLexarColor(type:.color_disabled0))
        let normalImage = UIImage(color: getLexarColor(type:.color_text0))
        self.setBackgroundImage(highlightImage, for: .highlighted)
        self.setBackgroundImage(disabledImage, for: .disabled)
        self.setBackgroundImage(normalImage, for: .normal)
        
        self.layer.cornerRadius = 10
        self.layer.masksToBounds = true
        self.snp.makeConstraints { make in
            make.height.equalTo(52)
        }
    }
    
    @objc private func buttonTapped() {
        actionHandler?()
    }
}
