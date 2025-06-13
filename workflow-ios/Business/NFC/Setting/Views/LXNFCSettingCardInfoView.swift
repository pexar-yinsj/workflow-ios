//
//  LXNFCSettingCardInfoView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/8.
//

// 点击了更改设备信息的事件类型
enum LXNFCChangeCardInfoActionType {
    case nfc_change_card_info_name               // 点击了设备名称
    case nfc_change_card_info_pw                 // 点击了更改设备密码
    case nfc_change_card_info_remove             // 点击了移除设备
}

/**
 * title: cell 显示的标题
 * des： cell 显示的描述
 * clickActionType: 点击后的事件类型
 */
typealias LXNFCChangeCardInfoItem = (title: String?, des: String?, clickActionType: LXNFCChangeCardInfoActionType?)

class LXNFCSettingCardInfoView: LXBaseView {
    
    // MARK: - Properties
    var changeAtionClosure: ((_ actionType: LXNFCChangeCardInfoActionType, _ model: LXNFCCardModel) -> Void)?
    private var cardModel: LXNFCCardModel?
    private var dataSource: [LXNFCChangeCardInfoItem?] = []
    
    // MARK: - UI Elements
    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: CGRectZero, style: .plain)
        tableView.register(LXNFCSettingCardInfoCell.self, forCellReuseIdentifier: LXNFCSettingCardInfoCell.identifier)
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = true
        tableView.separatorInset = .zero
        tableView.estimatedRowHeight = 70; // 预估高度
        tableView.rowHeight = UITableView.automaticDimension;
        return tableView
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
    
    // MARK: - Public Methods
    public func configViewWithDataSource (dataSource: [LXNFCChangeCardInfoItem?], cardModel: LXNFCCardModel?) {
        self.dataSource = dataSource
        self.cardModel = cardModel
        tableView.reloadData()
    }
    
    // MARK: - Private Methods
    private func setupUI() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalToSuperview().offset(8)
            make.bottom.equalTo(-100)
        }
        
        let removeButton = LXBorderButton()
        removeButton.title = "app_nfc_remove_device".lx_localized()
        removeButton.font = UIFont.systemFont(ofSize: 17.0, weight: .medium)
        removeButton.cornerRadius = 10.0
        removeButton.borderButtonTyp = .light_border
        removeButton.actionHandler = { [weak self] _ in
            guard let self = self, let model = self.cardModel else { return }
            self.changeAtionClosure?(.nfc_change_card_info_remove, model)
        }
        self.addSubview(removeButton)
        removeButton.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(24)
            make.trailing.equalToSuperview().inset(24)
            make.bottom.equalToSuperview().offset(-34)
        }
    }
}

extension LXNFCSettingCardInfoView: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return dataSource.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: LXNFCSettingCardInfoCell.identifier, for: indexPath) as! LXNFCSettingCardInfoCell
        if (self.dataSource.count > indexPath.row),
           let rowData = self.dataSource[indexPath.row],
           let title = rowData.0,
           let des = rowData.1 {
            cell.configureCell(title: title, des: des)
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard (self.dataSource.count > indexPath.row),
              let rowData = self.dataSource[indexPath.row],
              let actionType = rowData.2,
              let model = self.cardModel else {
                  return
              }
        changeAtionClosure?(actionType, model)
    }
}
