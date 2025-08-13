//
//  LXNFCSaveKeySheet.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/8.
//

class LXNFCSaveKeySheet: UIView, UITableViewDelegate, UITableViewDataSource {
    
    // MARK: - Properties
    private var models: [LXNFCSaveKeySheetModel?] = []
    private var isSelected: Bool = false // 标记是否有 cell 被选中，选中后点击其他 cell 无效了，防止重复点击
    
    // MARK: - UI Elements
    private let tableView = UITableView(frame: .zero, style: .plain)
    
    // MARK: - Init
    init(models: [LXNFCSaveKeySheetModel?] = []) {
        super.init(frame: .zero)
        self.models = models
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: - Private Methods
    private func setupUI() {
        self.backgroundColor = getLexarColor(type:.color_card0)
        self.snp.makeConstraints { make in
            make.width.equalTo(kScreenWidth)
            make.height.equalTo(338)
        }
        
        tableView.delegate = self
        tableView.dataSource = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 92 // 预估值，不是最终高度
        tableView.isScrollEnabled = true
        tableView.separatorStyle = .none
        tableView.tableHeaderView = UIView(frame: .zero)
        tableView.sectionHeaderTopPadding = 0
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.register(LXNFCSaveKeySheetCell.self, forCellReuseIdentifier: LXNFCSaveKeySheetCell.identifier)
        self.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        self.layoutIfNeeded()
    }
    
    
    // MARK: - TableView DataSource and Delegate Methods
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return self.models.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let view = UIView()
        view.backgroundColor = getLexarColor(type:.color_background0)
        return view
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return 24
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: LXNFCSaveKeySheetCell.identifier, for: indexPath) as? LXNFCSaveKeySheetCell,
              let model = self.models[indexPath.section] else {
            return UITableViewCell()
        }
        
        cell.configure(iconName: model.iconName, title: model.title, description: model.description, hideStar: !(indexPath.section == 0))
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard (isSelected == false), let model = self.models[indexPath.section], let tappedAction = model.clickedClosure else { return }
        isSelected = true
        let cell = tableView.cellForRow(at: indexPath) as? LXNFCSaveKeySheetCell
        cell?.doClickedCell(selectedIconName: model.selectedIconName)
        // 展示 0.1 秒后再退出
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            tappedAction()
        }
    }
}
