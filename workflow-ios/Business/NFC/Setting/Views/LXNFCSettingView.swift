//
//  LXNFCSettingView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/26.
//

// 点击了 cell 的事件类型
enum LXNFCSettingCellActionType {
    case nfc_setting_modify               // 更改设备信息
    case nfc_setting_set_default          // 设置默认卡片
}

class LXNFCSettingView: LXBaseView {
    
    // MARK: - Properties
    var clickedCellClosure: ((_ actionType: LXNFCSettingCellActionType, _ model: LXNFCCardModel) -> Void)?
    private var dataSource: [(LXNFCSettingCellActionType, [LXNFCCardModel?]?)?] = []
    private var sectionHeaderData: [(String?, String?)?] = []
    
    // MARK: - UI Elements
    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: CGRectZero, style: .plain)
        tableView.register(LXNFCSettingViewCell.self, forCellReuseIdentifier: LXNFCSettingViewCell.identifier)
        tableView.register(LXNFCSettingSectionHeader.self, forHeaderFooterViewReuseIdentifier: LXNFCSettingSectionHeader.reuseIdentifier)
        tableView.sectionHeaderTopPadding = 0
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        tableView.isScrollEnabled = true
        tableView.separatorInset = .zero
        tableView.estimatedRowHeight = 36; // 预估高度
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
    public func configSettingViewWithDataSource (dataSource: [(LXNFCSettingCellActionType, [LXNFCCardModel?])?]) {
        self.dataSource = dataSource
        // 生成 header 的文案
        sectionHeaderData.removeAll()
        for (actionType, _) in dataSource.compactMap({ $0 }) {
            if actionType == .nfc_setting_modify {
                sectionHeaderData.append(("app_nfc_device_management_title".lx_localized(), nil))
            }
            if actionType == .nfc_setting_set_default {
                sectionHeaderData.append(("app_nfc_set_default_device".lx_localized(), "app_nfc_set_default_device_desc".lx_localized()))
            }
        }
        tableView.reloadData()
    }
    
    // MARK: - Private Methods
    private func setupUI() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalToSuperview().offset(8)
            make.bottom.equalTo(-34)
        }
    }
}

extension LXNFCSettingView: UITableViewDelegate, UITableViewDataSource {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return dataSource.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard let sectionData = self.dataSource[section], let sectionList = sectionData.1 else {
            return 0
        }
        return sectionList.count
    }

    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 17
    }
    
    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        let footerView = UIView()
        footerView.backgroundColor = getLexarColor(type: .color_background0)
        let lineView = UIView()
        lineView.backgroundColor = getLexarColor(type:.color_boarder0)
        footerView.addSubview(lineView)
        
        lineView.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.bottom.equalTo(-1)
            make.height.equalTo(1)
        }
        return footerView
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard let header = tableView.dequeueReusableHeaderFooterView(withIdentifier: LXNFCSettingSectionHeader.reuseIdentifier) as? LXNFCSettingSectionHeader,
              (sectionHeaderData.count > section),
              let sectionHeaderData = sectionHeaderData[section] else {
            return UIView(frame: .zero)
        }
        header.configSectionHeader(title: sectionHeaderData.0, des: sectionHeaderData.1)
        return header
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: LXNFCSettingViewCell.identifier, for: indexPath) as! LXNFCSettingViewCell
        cell.selectionStyle = .none
        if let sectionData = self.dataSource[indexPath.section],
           let sectionList = sectionData.1,
           (sectionList.count > indexPath.row),
           let item = sectionList[indexPath.row] {
            cell.configureCellWithModel(cellModel: item)
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let sectionData = self.dataSource[indexPath.section],
              let sectionList = sectionData.1,
              (sectionList.count > indexPath.row),
              let item = sectionList[indexPath.row] else {
            return
        }
        let actionType = sectionData.0
        clickedCellClosure?(actionType, item)
    }
}
