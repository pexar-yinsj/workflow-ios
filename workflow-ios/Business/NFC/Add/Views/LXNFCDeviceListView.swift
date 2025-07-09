//
//  LXNFCDeviceListView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/26.
//

class LXNFCDeviceListView: LXBaseView {
    
    // MARK: - Properties
    
    var clickedAddDeviceClosure: (() -> Void)?
    var clickedCardClosure: ((LXNFCCardModel) -> Void)?
    private var allNFCCards: [LXNFCCardModel]?
    
    // MARK: - UI Elements
    
    // card list tableview
    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: CGRectZero, style: .plain)
        tableView.register(LXNFCCardCell.self, forCellReuseIdentifier: LXNFCCardCell.k_identifier)
        tableView.sectionHeaderTopPadding = 0
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = true
        tableView.separatorInset = .zero
        tableView.estimatedRowHeight = 401; // 预估高度
        tableView.rowHeight = UITableView.automaticDimension;
        return tableView
    }()
        
    // MARK: - Life Cycle
    
    init(allNFCCards: [LXNFCCardModel]?) {
        super.init(frame: .zero)
        self.allNFCCards = allNFCCards
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: - Public Methods
    public func updateDeviceListView (_ allNFCCards: [LXNFCCardModel]?) {
        self.allNFCCards = allNFCCards
        tableView.reloadData()
    }
    
    // MARK: - Private Methods
    
    private func setupUI() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(tableView)
        
        tableView.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.bottom.equalToSuperview().offset(-36)
        }
        
        var config = UIButton.Configuration.plain()
        config.title = ""
        config.image = UIImage(named: "nfc_add")
        config.imagePlacement = .trailing
        config.imagePadding = 0
        config.background.backgroundColor = .clear
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)

        let button = UIButton(configuration: config)
        button.setImage(UIImage(named: "nfc_add"), for: .normal)
        button.contentHorizontalAlignment = .right
        button.contentVerticalAlignment = .center
        button.addTarget(self, action: #selector(handleAddDevice), for: .touchUpInside)
        self.addSubview(button)
        button.snp.remakeConstraints { make in
            make.right.equalToSuperview().offset(-24)
            make.bottom.equalToSuperview().offset(-58)
            make.width.height.equalTo(100)
        }
    }
    
    // MARK: - Actions
    
    @objc private func handleAddDevice() {
        clickedAddDeviceClosure?()
    }
}

extension LXNFCDeviceListView: UITableViewDelegate, UITableViewDataSource {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard let cardList = self.allNFCCards else {
            return 0
        }
        return cardList.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: LXNFCCardCell.k_identifier, for: indexPath) as! LXNFCCardCell
        cell.selectionStyle = .none
        if let cardList = self.allNFCCards,
           (cardList.count > indexPath.row) {
            let item = cardList[indexPath.row]
            cell.configureCellWithModel(cellModel: item)
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let cardList = self.allNFCCards, (cardList.count > indexPath.row) else {
            return
        }
        let item = cardList[indexPath.row]
        clickedCardClosure?(item)
    }
}
