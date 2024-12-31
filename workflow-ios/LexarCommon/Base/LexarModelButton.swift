//
//  LexarModelButton.swift
//  workflow-ios
//
//  Created by jasper.zang on 7/23/24.
//

import UIKit

class LexarModelButton: UIButton {

    public enum Defaults {
        public static var color = getLexarColor(type: .color_text0)
        public static var highlightedColor =  getLexarColor(type: .color_btn_pressed)
        public static var selectedColor =  getLexarColor(type: .color_btn_pressed)
        public static var disabledColor = getLexarColor(type: .color_disabled0)
        public static var cornerRadius: CGFloat = 6
        public static var font = getLexarFont(type: .font_body_semibold1)
    }
    
    public var color: UIColor = Defaults.color {
        didSet {
            setNeedsDisplay()
        }
    }
    
    
    public var highlightedColor: UIColor = Defaults.highlightedColor {
        didSet {
            setNeedsDisplay()
        }
    }
    
    
    public var selectedColor: UIColor = Defaults.selectedColor {
        didSet {
            setNeedsDisplay()
        }
    }
    
    
    public var disabledColor: UIColor = Defaults.disabledColor {
        didSet {
            setNeedsDisplay()
        }
    }
    
    
    public var cornerRadius: CGFloat = Defaults.cornerRadius {
        didSet {
            setNeedsDisplay()
        }
    }
    
    // MARK: - UIButton
    
    public override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
        setNeedsDisplay()
    }
    
    public required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        configure()
        setNeedsDisplay()
    }
    
    override open func draw(_ rect: CGRect) {
        updateBackgroundImages()
        super.draw(rect)
    }
    
    // MARK: - Internal methods
    
    fileprivate func configure() {
        adjustsImageWhenDisabled = false
        adjustsImageWhenHighlighted = false
    }
    
    fileprivate func updateBackgroundImages() {
        
        let normalImage = Utils.buttonImage(color: color, shadowHeight: 0, shadowColor: .clear, cornerRadius: cornerRadius)
        let highlightedImage = Utils.highlightedButtonImage(color: highlightedColor, shadowHeight: 0, shadowColor: .clear, cornerRadius: cornerRadius, buttonPressDepth: 0)
        let selectedImage = Utils.buttonImage(color: selectedColor, shadowHeight: 0, shadowColor: .clear, cornerRadius: cornerRadius)
        let disabledImage = Utils.buttonImage(color: disabledColor, shadowHeight: 0, shadowColor: .clear, cornerRadius: cornerRadius)
        
        setBackgroundImage(normalImage, for: .normal)
        setBackgroundImage(highlightedImage, for: .highlighted)
        setBackgroundImage(selectedImage, for: .selected)
        setBackgroundImage(disabledImage, for: .disabled)
    }
}

class BorderedButton: UIButton {
    public var borderColor: UIColor = getLexarColor(type: .color_text0)
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupButton()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupButton() {
        titleLabel?.textColor = borderColor
        layer.borderWidth = 1
        layer.borderColor = borderColor.cgColor
        layer.cornerRadius = 6
    }
    
    
    override var isHighlighted: Bool {
        get {
            return super.isHighlighted
        }

        set(isHighlighted) {
            if (isHighlighted) {
                layer.borderWidth = 2
            } else {
                layer.borderWidth = 1
            }
        }
    }
    
    override var isEnabled: Bool {
        get {
            return super.isEnabled
        }

        set(isEnabled) {
            super.isEnabled = isEnabled
            layer.borderWidth = 1
            if (isEnabled) {
                borderColor = getLexarColor(type: .color_text0)
            } else {
                borderColor = getLexarColor(type: .color_disabled0)
            }
            layoutSubviews()
        }
    }
    
    override func setTitle(_ title: String?, for state: UIControl.State) {
        titleLabel?.textColor = borderColor
        layer.borderColor = borderColor.cgColor
        layer.borderWidth = 1
        layer.cornerRadius = 6
        super.setTitle(title, for: state)
    }

    
    
    override func layoutSubviews() {
        super.layoutSubviews()
        setupButton()
    }
}

class SelectButton: UIButton {
    
    // 配置按钮的两种状态的图标
    var checkedImage = UIImage(named: "album_select_all") // 选中状态的图标
    var uncheckedImage = UIImage(named: "album_unselect_all") // 未选中状态的图标
    var buttonTitle: String = "app_album_select_all".lx_localized() {
        didSet {
            self.setTitle(buttonTitle, for: .normal)
        }
    }
//    var tint_color: UIColor = getLexarColor(type: .color_text0) {
//        didSet {
//            self.setTitleColor(tint_color, for: .normal)
//        }
//    }
    
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupButton()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupButton()
    }
    
    private func setupButton() {
        // 创建按钮的配置
        var config = UIButton.Configuration.plain()
        
        // 设置按钮的基础属性
//        config.title = "Select All"
        config.baseForegroundColor = getLexarColor(type: .color_text0)
        config.imagePlacement = .trailing
        config.imagePadding = 8
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)
        // 设置初始状态的图片
        config.image = uncheckedImage // 未选中状态的图片
        
        // 将配置应用到按钮
        self.configuration = config
        // 添加点击事件
        self.addTarget(self, action: #selector(buttonTapped), for: .touchUpInside)
    }
    
    @objc private func buttonTapped() {
        self.isSelected.toggle()
        
        let image = self.isSelected ? checkedImage : uncheckedImage
        self.setImage(image, for: .normal)
    }
}

enum Utils {
    
    static func buttonImage(
        color: UIColor,
        shadowHeight: CGFloat,
        shadowColor: UIColor,
        cornerRadius: CGFloat) -> UIImage {
        return buttonImage(color: color, shadowHeight: shadowHeight, shadowColor: shadowColor, cornerRadius: cornerRadius, frontImageOffset: 0)
    }
    
    static func highlightedButtonImage(
        color: UIColor,
        shadowHeight: CGFloat,
        shadowColor: UIColor,
        cornerRadius: CGFloat,
        buttonPressDepth: Double) -> UIImage {
        
        return buttonImage(color: color, shadowHeight: shadowHeight, shadowColor: shadowColor, cornerRadius: cornerRadius, frontImageOffset: shadowHeight * CGFloat(buttonPressDepth))
    }
    
    static func buttonImage(
        color: UIColor,
        shadowHeight: CGFloat,
        shadowColor: UIColor,
        cornerRadius: CGFloat,
        frontImageOffset: CGFloat) -> UIImage {
        
        // Create foreground and background images
        let width = max(1, cornerRadius * 2 + shadowHeight)
        let height = max(1, cornerRadius * 2 + shadowHeight)
        let size = CGSize(width: width, height: height)
            
        let frontImage = image(color: color, size: size, cornerRadius: cornerRadius)
        var backImage: UIImage? = nil
        if shadowHeight != 0 {
            backImage = image(color: shadowColor, size: size, cornerRadius: cornerRadius)
        }
        
        let rect = CGRect(x: 0, y: 0, width: size.width, height: size.height + shadowHeight)
        
        // Draw background image then foreground image
        UIGraphicsBeginImageContextWithOptions(rect.size, false, 0)
        backImage?.draw(at: CGPoint(x: 0, y: shadowHeight))
        frontImage.draw(at: CGPoint(x: 0, y: frontImageOffset))
        let nonResizableImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        // Create resizable image
        let capInsets = UIEdgeInsets(top: cornerRadius + frontImageOffset, left: cornerRadius, bottom: cornerRadius + shadowHeight - frontImageOffset, right: cornerRadius)
        let resizableImage = nonResizableImage?.resizableImage(withCapInsets: capInsets, resizingMode: .stretch)
            
        return resizableImage ?? UIImage()
    }
    
    static func image(color: UIColor, size: CGSize, cornerRadius: CGFloat) -> UIImage {
        
        let rect = CGRect(origin: CGPoint(x: 0, y: 0), size: size)
        
        // Create a non-rounded image
        UIGraphicsBeginImageContextWithOptions(size, false, 0)
        let context = UIGraphicsGetCurrentContext()
        context?.setFillColor(color.cgColor)
        context?.fill(rect)
        let nonRoundedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        // Clip it with a bezier path
        UIGraphicsBeginImageContextWithOptions(size, false, 0)
        UIBezierPath(
            roundedRect: rect,
            cornerRadius: cornerRadius
        ).addClip()
        nonRoundedImage?.draw(in: rect)
        
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return image ?? UIImage()
    }
}

public func getLexarSwitch() -> UISwitch {
    let sw = UISwitch()
    sw.onTintColor = getLexarColor(type: .color_text0)
    sw.tintColor = getLexarColor(type: .color_background1)
    sw.isOn = false
    return sw
}

public enum buttonSizeType {
    case s_large
    case s_medium
    case s_small
}

private func getButtonFont(sizeType: buttonSizeType) -> UIFont {
    var font = getLexarFont(type: .font_body_semibold1)
    switch sizeType {
    case .s_large:
        font = getLexarFont(type: .font_body_semibold1)
        break
    case .s_medium:
        font = getLexarFont(type: .font_body_semibold2)
        break
    case .s_small:
        font = getLexarFont(type: .font_body_semibold2)
        break
        
    default:
        break
    }
    return font
}

///  黑底白字圆角
internal func getLexarPriaryButton(title: String, sizeType: buttonSizeType) -> UIButton {
    
    let button = LexarModelButton()
    button.color = getLexarColor(type: .color_text0)
    button.highlightedColor =  getLexarColor(type: .color_btn_pressed)
    button.selectedColor =  getLexarColor(type: .color_btn_pressed)
    button.disabledColor = getLexarColor(type: .color_disabled0)
    button.layer.cornerRadius = 10
    button.clipsToBounds = true
    button.titleLabel?.font = getButtonFont(sizeType: sizeType)
    
    button.setTitle(title, for: .normal)
    button.setTitleColor(getLexarColor(type: .color_card0), for: .normal)
    return button
}

///  黑框黑字圆角
internal func getLexarSecondaryButton(title: String, sizeType: buttonSizeType) -> UIButton {
    
    let button = BorderedButton()
    button.titleLabel?.font = getButtonFont(sizeType: sizeType)
    button.setTitle(title, for: .normal)
    
    return button
}


