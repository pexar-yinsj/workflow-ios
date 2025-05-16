//
//  LXErrorTipLabel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/16.
//

class LXErrorTipLabel: UILabel {
    
    init(title: String? = "") {
        super.init(frame: .zero)
        setupUI(title: title)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI(title: "")
    }
    
    private func setupUI(title: String?) {
        numberOfLines = 0
        lineBreakMode = .byWordWrapping
        font = UIFont.systemFont(ofSize: 13)
        textAlignment = .right
        textColor = getLexarColor(type:.color_danger_default)
        text = title
    }
}
