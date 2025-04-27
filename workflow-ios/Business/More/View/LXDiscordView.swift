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
        
    // 文案"加入官方 discord 服务吧" 的 UILabel 和小箭头封装的 view
    private let labelWithImageView: LXDiscordLabel = {
        let labelWithImageView = LXDiscordLabel()
        labelWithImageView.configure(
            text: "                    ",
            textColor: getLexarColor(type:.color_card0),
            image: UIImage(named: "more_arrow")
        )
        return labelWithImageView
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
        self.backgroundColor = getLexarColor(type:.color_text0)
        self.addSubview(logoImageView)
        self.addSubview(iconImageView)
        self.addSubview(labelWithImageView)
        
        updateUIConstraints()
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(clickedDiscord))
        tapGesture.delegate = self
        self.addGestureRecognizer(tapGesture)
    }
    
    private func updateUIConstraints () {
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
        
        labelWithImageView.snp.makeConstraints { make in
            make.top.equalTo(logoImageView.snp.bottom).offset(8)
            make.left.equalToSuperview().offset(22)
            make.right.equalTo(iconImageView.snp.left).offset(-48)
        }
        
        self.snp.makeConstraints { make in
            make.bottom.equalTo(labelWithImageView.snp.bottom).offset(18)
        }
        
        // 设置圆角
        self.layoutIfNeeded()
        self.lx_setCornerRadius(topLeft: 10, topRight: 40, bottomLeft: 40, bottomRight: 10)
    }
    
    /// 点击事件
    @objc private func clickedDiscord () {
        DispatchQueue.main.async {
            self.delegate?.didClickedDiscord()
        }
    }
    
    /// 获取到数据后更新 UI
    func configUIWithModel (model: LXDiscordModel?) {
        guard let discordModel = model, !(discordModel.url == "") else {
            self.isHidden = true
            return
        }
        
        self.backgroundColor = UIColor.colorWith(hexString: discordModel.bgColour)
        logoImageView.lx_setImage(with: discordModel.logo, placeholder: "more_logo")
        iconImageView.lx_setImage(with: discordModel.icon, placeholder: "more_icon")
        
        UIImage.lx_fromURL(discordModel.arrow) {[weak self] image in
            guard let self = self else { return }
            if let arrowImage = image {
                self.labelWithImageView.configure(
                    text: discordModel.content,
                    textColor: UIColor.colorWith(hexString: discordModel.fontColour),
                    image: arrowImage
                )
            } else {
                self.labelWithImageView.configure(
                    text: discordModel.content,
                    textColor: UIColor.colorWith(hexString: discordModel.fontColour),
                    image: UIImage(named: "more_arrow")
                )
            }
            // 异步设置
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { [weak self] in
                guard let self = self else { return }
                self.updateUIConstraints()
            }
        }
    }
}
