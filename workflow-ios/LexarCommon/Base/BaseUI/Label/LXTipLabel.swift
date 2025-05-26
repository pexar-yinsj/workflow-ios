//
//  LXTipLabel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/16.
//

class LXTipLabel: UILabel {
    
    // 边框的状态
    enum LXTipType {
        case normal // 正常状态为黑色
        case sucess // 成功的提示为绿色
        case error  // 错误提示为红色
    }
    
    // 供外部更新文案颜色
    var lx_tipType: LXTipType = .normal {
        didSet {
            switch lx_tipType {
            case .normal :
                textColor = getLexarColor(type:.color_text0)
            case .sucess:
                textColor = getLexarColor(type:.color_success_default)
            case .error:
                textColor = getLexarColor(type:.color_danger_default)
            }
        }
    }
    
    init(title: String? = "") {
        super.init(frame: .zero)
        setupUI(title: title)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI(title: "")
    }
    
    var textInsets = UIEdgeInsets.zero {
        didSet {
            setNeedsDisplay()
            invalidateIntrinsicContentSize()
        }
    }
    
    convenience init(insets: UIEdgeInsets) {
        self.init()
        self.textInsets = insets
    }
    
    override func drawText(in rect: CGRect) {
        let insetRect = rect.inset(by: textInsets)
        super.drawText(in: insetRect)
    }
    
    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + textInsets.left + textInsets.right,
                      height: size.height + textInsets.top + textInsets.bottom)
    }
    
    override func sizeThatFits(_ size: CGSize) -> CGSize {
        let adjustedSize = super.sizeThatFits(size)
        return CGSize(width: adjustedSize.width + textInsets.left + textInsets.right,
                      height: adjustedSize.height + textInsets.top + textInsets.bottom)
    }
    
    private func setupUI(title: String?) {
        numberOfLines = 0
        lineBreakMode = .byWordWrapping
        font = UIFont.systemFont(ofSize: 13)
        textAlignment = .right
        text = title
    }
}
