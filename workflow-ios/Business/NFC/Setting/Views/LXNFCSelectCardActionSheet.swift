//
//  LXNFCSelectCardActionSheet.swift
//  workflow-ios
//
//  Created by taco yan on 2025/6/6.
//

class LXNFCSelectCardActionSheet: UIView, UITableViewDelegate, UITableViewDataSource {
    
    // MARK: - Properties
    var clickedNewDefaultCardClosure: ((LXNFCCardModel) -> Void)?
    private var dataSource: [LXNFCCardModel?] = []
    
    // MARK: - UI Elements
    private let tableView = UITableView(frame: .zero, style: .plain)
    private var selectedIndex = 0 // 当前选中的 item  下标
    
    // MARK: - Init
    init(models: [LXNFCCardModel?] = []) {
        super.init(frame: .zero)
        self.dataSource = models
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: - Private Methods
    private func setupUI() {
        self.backgroundColor = getLexarColor(type:.color_background0)
        self.snp.makeConstraints { make in
            make.width.equalTo(kScreenWidth)
            make.height.greaterThanOrEqualTo(136)
        }
        
        tableView.delegate = self
        tableView.dataSource = self
        tableView.isScrollEnabled = true
        tableView.separatorStyle = .none
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.register(LXNFCSelectSheetCell.self, forCellReuseIdentifier: LXNFCSelectSheetCell.identifier)
        self.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.top.left.equalTo(16)
            make.right.equalTo(-24)
            make.bottom.equalTo(0)
        }
        
        self.layoutIfNeeded()
    }
    
    
    // MARK: - TableView DataSource and Delegate Methods
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return self.dataSource.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: LXNFCSelectSheetCell.identifier, for: indexPath) as? LXNFCSelectSheetCell,
              let model = self.dataSource[indexPath.row] else {
            return UITableViewCell()
        }
        cell.configure(title: model.card_name, isSelected: (selectedIndex == indexPath.row))
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard (selectedIndex != indexPath.row),
              let model = self.dataSource[indexPath.row] else {
            return
        }
        selectedIndex = indexPath.row
        clickedNewDefaultCardClosure?(model)
        tableView.reloadData()
    }
}
