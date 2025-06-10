//
//  LXNFCBindSuccessView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/20.
//

class LXNFCBindSuccessView: LXBaseView {
    
    // MARK: - Properties
    var clickedOKClosure: (() -> Void)?
    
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
    
    // card icon 的图
    private let successImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "backup_success")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    // 标题 Label
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.text = "Completed".lx_localized()
        label.lineBreakMode = .byWordWrapping
        label.font = UIFont.systemFont(ofSize: 22, weight: .semibold)
        label.textAlignment = .center
        label.textColor = getLexarColor(type:.color_text0)
        return label
    }()
    
    // 描述 Label
    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.text = "The Lexar NFC Portacble SSD is ready to use now!".lx_localized()
        label.lineBreakMode = .byWordWrapping
        label.font = UIFont.systemFont(ofSize: 15)
        label.textAlignment = .center
        label.textColor = getLexarColor(type:.color_text1)
        return label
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
        contentView.addSubview(successImageView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(descriptionLabel)
        
        backScrollView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview().inset(100)
        }
        
        contentView.snp.makeConstraints { make in
            make.edges.equalTo(backScrollView.contentLayoutGuide)
            make.width.equalTo(backScrollView.frameLayoutGuide) // 横向不滚动
        }
        
        successImageView.snp.makeConstraints { make in
            make.top.equalTo(120)
            make.centerX.equalToSuperview()
        }
        
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(successImageView.snp.bottom).offset(8)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        descriptionLabel.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(16)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
                
        contentView.snp.makeConstraints { make in
            make.bottom.equalTo(descriptionLabel.snp.bottom).offset(20)
        }
        
        let okButton = LXEntityButton(title: "ok".lx_localized(), actionHandler: { [weak self] button in
            guard let self = self else { return }
            self.handleClickedOK()
        })
        okButton.entityButtonType = .black_gray
        self.addSubview(okButton)
        okButton.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(24)
            make.trailing.equalToSuperview().inset(24)
            make.bottom.equalToSuperview().offset(-34)
        }
    }
    
    // MARK: - Actions
    private func handleClickedOK() {
        clickedOKClosure?()
    }
}
