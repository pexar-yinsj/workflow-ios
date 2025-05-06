//
//  LXDiscordView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/18.
//

import UIKit
import SnapKit

protocol LXDiscordViewDelegate: AnyObject {
    // 点击了 discord view 后的回调
    func didClickedDiscord()
}

class LXDiscordView: UIView, UIGestureRecognizerDelegate {
    
    weak var delegate: LXDiscordViewDelegate?
    
    // 背景的 View
    private let containerView: UIView = {
        let containerView = UIView()
        return containerView
    }()
    
    // lexar logo 图
    private let logoImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.layer.cornerRadius = 4.5
        imageView.layer.masksToBounds = true
        imageView.image = UIImage(named: "more_logo")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    // icon 的图
    private let iconImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "more_icon")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    // 文案"加入官方 discord 服务吧" 的 UILabel
    private let contentLabel: UILabel = {
        let contentLabel = UILabel()
        contentLabel.numberOfLines = 5
        contentLabel.lineBreakMode = .byTruncatingTail
        contentLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        contentLabel.textAlignment = .left
        contentLabel.textColor = getLexarColor(type:.color_card0)
        return contentLabel
    }()
    
    // arrow 的图
    private let arrowImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "more_arrow")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    private func setupUI() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(containerView)
        containerView.addSubview(logoImageView)
        containerView.addSubview(iconImageView)
        containerView.addSubview(contentLabel)
        containerView.addSubview(arrowImageView)
        
        containerView.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview().offset(0)
            make.width.equalToSuperview()
        }
        
        logoImageView.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(18)
            make.left.equalToSuperview().offset(22)
            make.width.equalTo(72)
            make.height.equalTo(27)
        }
        
        iconImageView.snp.makeConstraints { make in
            make.bottom.equalToSuperview().offset(-18)
            make.right.equalToSuperview().offset(-22)
            make.width.equalTo(56)
            make.height.equalTo(41)
        }
        
        contentLabel.snp.makeConstraints { make in
            make.top.equalTo(logoImageView.snp.bottom).offset(8)
            make.left.equalToSuperview().offset(22)
            make.right.equalTo(iconImageView.snp.left).offset(-48)
        }
        
        arrowImageView.snp.makeConstraints { make in
            make.size.equalTo(CGSize(width: 16, height: 16))
            make.left.equalTo(contentLabel.snp.right).offset(8) // 初始挂钩，稍后动态调整
            make.bottom.equalTo(contentLabel) // 只是临时占位
        }
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(clickedDiscord))
        tapGesture.delegate = self
        self.addGestureRecognizer(tapGesture)
    }
    
    /// 点击事件
    @objc private func clickedDiscord () {
        DispatchQueue.main.async {
            self.delegate?.didClickedDiscord()
        }
    }
    
    /// 获取到数据后更新 UI
    func configUIWithModel (model: LXDiscordModel?, width: CGFloat) {
        guard let discordModel = model, !(discordModel.url == "") else {
            self.isHidden = true
            return
        }

        containerView.backgroundColor = UIColor.colorWith(hexString: discordModel.bgColour)
        logoImageView.lx_setImage(with: discordModel.logo, placeholder: "more_logo")
        iconImageView.lx_setImage(with: discordModel.icon, placeholder: "more_icon")
        arrowImageView.lx_setImage(with: discordModel.arrow, placeholder: "more_arrow")
        contentLabel.text = discordModel.content
        contentLabel.textColor = UIColor.colorWith(hexString: discordModel.fontColour)
        
        // 强制布局一次以便获取文本显示尺寸
        layoutIfNeeded()
        
        // 计算最后一个“可见字符”的 frame（包含 `.maxX` 和 `.midY`）
        let lastVisiblePoint = lastVisibleCharacterPosition(text: contentLabel.text ?? "", font: UIFont.systemFont(ofSize: 18, weight: .bold), width: (width - 22 - 56 - 22 - 48), maxLines: 5)
        // 计算最后一行的位置
        if let lastVisibleCharPoint = lastVisiblePoint {
            arrowImageView.snp.remakeConstraints { make in
                make.size.equalTo(CGSize(width: 16, height: 16))
                make.left.equalTo(contentLabel.snp.left).offset(lastVisibleCharPoint.x + 8)
                make.bottom.equalTo(contentLabel.snp.bottom).offset(-4)
            }
        } else {
            arrowImageView.snp.remakeConstraints { make in
                make.size.equalTo(CGSize(width: 16, height: 16))
                make.left.equalTo(contentLabel.snp.right).offset(8)
                make.centerY.equalTo(contentLabel.snp.centerY)
            }
        }
        
        containerView.snp.makeConstraints { make in
            make.width.equalToSuperview()
            make.bottom.equalTo(contentLabel.snp.bottom).offset(18)
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
            // 设置圆角
            self.containerView.lx_setCornerRadius(topLeft: 10, topRight: 40, bottomLeft: 40, bottomRight: 10)
        }
        
        self.snp.remakeConstraints { make in
            make.top.left.right.equalToSuperview().offset(0)
            make.width.equalToSuperview()
            make.bottom.equalTo(containerView.snp.bottom).offset(24)
        }
        self.layoutIfNeeded()
    }
    
    /// 计算 UILabel 最后一个“可见字符”的 frame（包含 `.maxX` 和 `.midY`）
    func lastVisibleCharacterPosition(
        text: String,
        font: UIFont,
        width: CGFloat,
        maxLines: Int
    ) -> CGPoint? {
        // 1. 构建 TextKit 组件
        let textStorage = NSTextStorage(string: text, attributes: [.font: font])
        
        let textContainer = NSTextContainer(size: CGSize(width: width, height: .greatestFiniteMagnitude))
        textContainer.maximumNumberOfLines = maxLines
        textContainer.lineBreakMode = .byTruncatingTail
        textContainer.lineFragmentPadding = 0

        let layoutManager = NSLayoutManager()
        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)

        // 2. 触发布局计算
        layoutManager.glyphRange(for: textContainer)

        // 3. 获取可见字符范围
        let visibleRange = layoutManager.characterRange(forGlyphRange: layoutManager.glyphRange(for: textContainer), actualGlyphRange: nil)

        guard visibleRange.length > 0 else { return nil }

        // 4. 最后一个字符索引
        let lastCharIndex = visibleRange.location + visibleRange.length - 1

        var glyphRange = NSRange(location: lastCharIndex, length: 1)

        // 5. 获取该字符的 rect
        let boundingRect = layoutManager.boundingRect(forGlyphRange: glyphRange, in: textContainer)

        // 6. 返回 CGPoint(x: maxX, y: midY)
        return CGPoint(x: boundingRect.maxX, y: boundingRect.midY)
    }
}
