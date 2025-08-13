//
//  LXNFCScanCardView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/20.
//

class LXNFCScanCardView: LXBaseView {
    
    // MARK: - Properties
    var clickStartScanClosure: (() -> Void)?
    
    // MARK: - UI Elements

    // 背景的 scrollview
    private let backScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.isScrollEnabled = true
        return scrollView
    }()
    
    // content view
    private let contentView: UIView = {
        let contentView = UIView()
        return contentView
    }()
    
    // 标题 Label
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.text = "app_nfc_fail_to_read_desc".lx_localized()
        label.lineBreakMode = .byWordWrapping
        label.font = UIFont.systemFont(ofSize: 25, weight: .semibold)
        label.textAlignment = .center
        label.textColor = getLexarColor(type:.color_text0)
        return label
    }()
    
    // card icon 的图
    private let cardImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "nfc_add_card_scan")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    // MARK: - Life Cycle
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: - Private Methods
    private func setupUI() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(backScrollView)
        backScrollView.addSubview(contentView)
        contentView.addSubview(cardImageView)
        contentView.addSubview(titleLabel)
        
        backScrollView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview().inset(100)
        }
        
        contentView.snp.makeConstraints { make in
            make.edges.equalTo(backScrollView.contentLayoutGuide)
            make.width.equalTo(backScrollView.frameLayoutGuide) // 横向不滚动
        }
        
        titleLabel.snp.makeConstraints { make in
            make.top.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        cardImageView.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(20)
            make.centerX.equalToSuperview()
        }
        
        contentView.snp.makeConstraints { make in
            make.bottom.equalTo(cardImageView.snp.bottom).offset(20)
        }
        
        let nextButton = LXEntityButton(title: "app_nfc_start_scan".lx_localized(), actionHandler: { [weak self] button in
            guard let self = self else { return }
            self.startScan()
        })
        nextButton.entityButtonType = .black_gray
        nextButton.isEnabled = true
        self.addSubview(nextButton)
        nextButton.layer.zPosition = 1000
        nextButton.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(24)
            make.trailing.equalToSuperview().inset(24)
            make.bottom.equalToSuperview().offset(-34)
        }
        
        self.layoutIfNeeded()
    }
    
    // MARK: - Actions & Notifications
    
    // 点击了 Start Scan
    private func startScan() {
        clickStartScanClosure?()
    }
}
