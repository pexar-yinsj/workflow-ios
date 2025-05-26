//
//  LXNFCDeviceListView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/26.
//

class LXNFCDeviceListView: LXBaseView {
    // MARK: - Properties
    var clickedAddDeviceClosure: (() -> Void)?
    private var allNFCCards: [LXNFCCardModel]?
    
    // MARK: - UI Elements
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
        
    // MARK: - Life Cycle
    init(allNFCCards: [LXNFCCardModel]?) {
        super.init(frame: .zero)
        setupUI()
        self.allNFCCards = allNFCCards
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
        
        backScrollView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        contentView.snp.makeConstraints { make in
            make.edges.equalTo(backScrollView.contentLayoutGuide)
            make.width.equalTo(backScrollView.frameLayoutGuide) // 横向不滚动
        }
        
//        contentView.snp.makeConstraints { make in
//            make.bottom.equalTo(descriptionLabel.snp.bottom).offset(20)
//        }
        
        let addButton = LXEntityButton(title: "".lx_localized(), actionHandler: { [weak self] button in
            guard let self = self else { return }
            self.handleAddDevice()
        })
        addButton.isEnabled = true
        addButton.setImage(UIImage(named: "nfc_add"))
        self.addSubview(addButton)
        addButton.snp.makeConstraints { make in
            make.right.equalToSuperview().offset(-29)
            make.bottom.equalToSuperview().offset(-58)
            make.width.height.equalTo(52)
        }
    }
    
    // MARK: - Actions
    private func handleAddDevice() {
        clickedAddDeviceClosure?()
    }
}
