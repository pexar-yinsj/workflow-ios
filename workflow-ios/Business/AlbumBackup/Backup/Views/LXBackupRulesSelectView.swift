//
//  LXBackupRulesSelectView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/28.
//

import UIKit

enum FilterRuleType: Int32 {
    case unknown            = 0
    case rule_photo_video   = 1     // Backup Rules - Back up all photos and videos
    case rule_photo         = 2     // Backup Rules - Back up photos only
    case rule_video         = 3     // Backup Rules - Back up videos only
    
    case filter_view_day    = 10    // 视图 Day
    case filter_view_month  = 11    // 视图 Month
    case filter_view_year   = 12    // 视图 Year
    
    case filter_type_all    = 20    // filter all photos & videos
    case filter_type_photo  = 21    // filter photos
    case filter_type_video  = 22    // filter videos

    // 根据不同的枚举类型返回相应的描述文字
    func title() -> String {
        switch self {
        case .rule_photo_video:
            return "app_album_back_up_photos_and_videos".lx_localized()
        case .rule_photo:
            return "app_album_backup_photos".lx_localized()
        case .rule_video:
            return "app_album_back_up_videos".lx_localized()
            
        case .filter_view_day:
            return "day".lx_localized()
        case .filter_view_month:
            return "month".lx_localized()
        case .filter_view_year:
            return "year".lx_localized()
            
        case .filter_type_all:
            return "app_album_photos_and_videos".lx_localized()
        case .filter_type_photo:
            return "app_album_photos".lx_localized()
        case .filter_type_video:
            return "app_album_videos".lx_localized()
        case .unknown:
            return ""
        }
    }
    
    func toFilterType() -> FilterRuleType {
            switch self {
            case .rule_photo_video:
                return .filter_type_all
            case .rule_photo:
                return .filter_type_photo
            case .rule_video:
                return .filter_type_video
            default:
                return .unknown
            }
        }
}

// Function that receives RawValue (Int32) and returns the corresponding title
internal func titleFromRuleType(type: FilterRuleType.RawValue) -> String {
    if let rule = FilterRuleType(rawValue: type) {
        return rule.title()
    } else {
        return "Unknown" // Return a default value if the rule is not found
    }
}

// 扩展后，除了 FilterRuleType 的类型外还支持动态数据类型
enum LXBackUpToFilterData {
    case filter(FilterRuleType)
    case device(LXPhoneRecord)
}

// 选中的数据类型
enum SelectedFilterData {
    case filter(FilterRuleType)
    case index(Int)
}

struct ContentItem {
    var sectionTitle: String
    var itemTitles: Array<String>
    var toFilterData: [LXBackUpToFilterData]
//    var itemTypes: Array<FilterRuleType>
    var disable: Bool = false // 是否能被选中，默认为能被选中
}

class LXBackupRulesSelectView: UIView {

    var dismissClosure: (() -> Void)?
    var selectRuleClosure: (([LXBackUpToFilterData]) -> Void)?
    
    private var dataSource : [ContentItem] = []
    private var selectedMap: [Int: Set<Int>] = [:]

    lazy var tableView: UITableView = {
        let tableView = UITableView(frame: CGRectZero, style: .grouped)
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.register(LXBackupRuleOptionCell.self, forCellReuseIdentifier: "LXBackupRuleOptionCell")
        tableView.dataSource = self
        tableView.delegate = self
        tableView.isScrollEnabled = false
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 24, bottom: 0, right: 24)
        tableView.separatorStyle = .none
        
        // Disable automatic dimension
        tableView.rowHeight = 36
        tableView.sectionFooterHeight = 8
        tableView.estimatedRowHeight = 36
        return tableView
    }()
    
    /// titleLabel
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 2
        label.font = getLexarFont(type: .font_body_semibold1)
        label.textColor = getLexarColor(type: .color_text0)
        label.text = "app_album_backup_rules".lx_localized()
        return label
    }()
    
    /// close button
    private lazy var closeButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "filter_close_btn"), for: .normal)
        button.enlargeEdgeInsets = UIEdgeInsets(top: 15, left: 15, bottom: 15, right: 15)
        button.addTarget(self, action: #selector(cancelActionSheet), for: .touchUpInside)
        return button
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }
    
    private func createSubViews() {
        loadMMKVIndexes()
        self.layer.cornerRadius = 10
        self.backgroundColor = getLexarColor(type: .color_background0)
        
        addSubview(closeButton)
        addSubview(titleLabel)
        addSubview(tableView)
        
        closeButton.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(28, 28))
            make.right.equalTo(-17.5)
            make.top.equalTo(24)
        }
        titleLabel.snp.makeConstraints { make in
            make.top.equalTo(24)
            make.left.equalTo(24)
            make.height.equalTo(28)
            make.right.equalTo(closeButton.snp.left).offset(-8)
        }
        tableView.snp.makeConstraints { make in
            make.left.right.equalToSuperview()
            make.top.equalTo(titleLabel.snp.bottom).offset(24)
            make.bottom.equalToSuperview().offset(-18)
            make.height.equalTo(140)
        }
    }
    
    private func loadMMKVIndexes() {
        
    }
    
    public func configDataSource(items: [ContentItem],
                                 acType: ActionSheetContentType,
                                 listType: PhotosListType,
                                 selectedFilterData: [SelectedFilterData]) {
        dataSource = items
        selectedMap.removeAll()
        
        
        if acType == .backupRules {
            let rule = LXAlbumBackupSetManager.shared.getAlbumBackupFileType()
            selectedMap[0] = [Int(rule.rawValue)]
            titleLabel.text = "app_album_backup_rules".lx_localized()
        }
        
        if acType == .filterTypes {
            // ===== 解析输入 =====
            var viewType: FilterRuleType?
            var mediaType: FilterRuleType?
            var deviceIndex: Int?
            for item in selectedFilterData {
                switch item {
                case .filter(let type):
                    switch type {
                    case .filter_view_day, .filter_view_month, .filter_view_year:
                        viewType = type
                    case .filter_type_all, .filter_type_photo, .filter_type_video:
                        mediaType = type
                    default:
                        break
                    }
                case .index(let idx):
                    deviceIndex = idx
                }
            }
            let finalView = viewType ?? .filter_view_day
            let finalType = mediaType ?? .filter_type_all
            
            for (sectionIndex, section) in dataSource.enumerated() {
                guard let firstItem = section.toFilterData.first else { continue }
                switch firstItem {
                case .filter(let type):
                    let target: FilterRuleType
                    switch type {
                    case .filter_view_day, .filter_view_month, .filter_view_year:
                        target = finalView
                    case .filter_type_all, .filter_type_photo, .filter_type_video:
                        target = finalType
                    default:
                        continue
                    }
                    
                    if let index = section.toFilterData.firstIndex(where: {
                        if case .filter(let t) = $0 { return t == target }
                        return false
                    }) {
                        selectedMap[sectionIndex] = [index]
                    }
                    
                case .device:
                    if let idx = deviceIndex {
                        selectedMap[sectionIndex] = [idx]
                    }
                }
            }
            titleLabel.text = "filter".lx_localized()
        }
        
        tableView.snp.updateConstraints { make in
            make.height.equalTo(items.count == 1 ? 140 : items.count * 155)
        }
        tableView.reloadData()
    }
    
    @objc func cancelActionSheet() {
        if let dismiss = dismissClosure {
            dismiss()
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
    // 回调
    private func notifySelection() {
        // 组装返回的数据
        var results: [LXBackUpToFilterData] = []
        for (section, rows) in selectedMap {
            let item = dataSource[section]
            for row in rows {
                let listItem = item.toFilterData[row]
                switch listItem {
                case .filter(let type):
                    results.append(.filter(type))
                case .device(let device):
                    results.append(.device(device))
                }
            }
        }
        selectRuleClosure?(results)
    }
    
}

extension LXBackupRulesSelectView: UITableViewDataSource, UITableViewDelegate {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return dataSource.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        let item = dataSource[section]
        return item.itemTitles.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "LXBackupRuleOptionCell", for: indexPath) as! LXBackupRuleOptionCell
        let item = dataSource[indexPath.section]
        let isSelected = selectedMap[indexPath.section]?.contains(indexPath.row) ?? false
        
        cell.configure(with: item.itemTitles[indexPath.row],
                       isSelected: isSelected,
                       disable: item.disable,
                       hideSelect: item.toFilterData.count < 2)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let item = dataSource[indexPath.section]
        guard !item.disable else {
            return
        }
        selectedMap[indexPath.section] = [indexPath.row]
        notifySelection()
        tableView.reloadData()
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let header = UIView()
        let titleLabel = UILabel()
        titleLabel.text = dataSource[section].sectionTitle
        titleLabel.font = getLexarFont(type: .font_body_semibold2)
        titleLabel.textColor = getLexarColor(type: .color_text0)
        header.addSubview(titleLabel)
        titleLabel.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.top.equalTo(0)
            make.height.equalTo(20)
        }
        return header
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        if dataSource[section].sectionTitle.count <= 0 {
            return 0
        }
        return 36
    }
    
    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 0
    }
    
    func tableView(_ tableView: UITableView, heightForRowAtIndexPath section: Int) -> CGFloat {
        return 36
    }
}
