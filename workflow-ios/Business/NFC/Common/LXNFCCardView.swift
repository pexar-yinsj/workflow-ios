//
//  LXNFCCardView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2025/4/10.
//

class LXNFCCardView: UIView {

    // 点击右上角按钮的回调
    var onSettingsTapped: (() -> Void)?

    private let tagLabel = UILabel()
    private let nameLabel = UILabel()
    private let settingsButton = UIButton(type: .custom)
    private let backgroundImageView = UIImageView()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }

    private func setupViews() {
        
        // 模拟 SSD 背景
        backgroundImageView.image = UIImage(named: "img_ssd_card") // 可替换为纯色或渐变背景
        backgroundImageView.contentMode = .scaleAspectFill
        backgroundImageView.clipsToBounds = true
        
        addSubview(backgroundImageView)
        backgroundImageView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        layer.cornerRadius = 12
        layer.masksToBounds = true
        backgroundColor = UIColor.lightGray

        // “Default” 标签
        tagLabel.text = "Default"
        tagLabel.textColor = .white
        tagLabel.backgroundColor = .black
        tagLabel.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        tagLabel.textAlignment = .center
        tagLabel.layer.cornerRadius = 4
        tagLabel.layer.masksToBounds = true
        addSubview(tagLabel)
        tagLabel.snp.makeConstraints { make in
            make.top.left.equalToSuperview().inset(8)
            make.width.equalTo(50)
            make.height.equalTo(20)
        }

        // 右上角齿轮按钮
        settingsButton.setImage(UIImage(named: "icon_settings"), for: .normal)
        settingsButton.addTarget(self, action: #selector(handleSettingsTapped), for: .touchUpInside)
        addSubview(settingsButton)
        settingsButton.snp.makeConstraints { make in
            make.top.right.equalToSuperview().inset(8)
            make.width.height.equalTo(24)
        }

        // 设备名称 Label
        nameLabel.text = "Lexar NFC pSSD 2"
        nameLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        nameLabel.textColor = .black
        nameLabel.backgroundColor = UIColor.white.withAlphaComponent(0.8)
        nameLabel.textAlignment = .center
        nameLabel.layer.cornerRadius = 8
        nameLabel.layer.masksToBounds = true
        addSubview(nameLabel)
        nameLabel.snp.makeConstraints { make in
            make.bottom.equalToSuperview().inset(12)
            make.centerX.equalToSuperview()
            make.height.equalTo(32)
            make.width.greaterThanOrEqualTo(180)
        }
    }

    @objc private func handleSettingsTapped() {
        onSettingsTapped?()
    }
}
