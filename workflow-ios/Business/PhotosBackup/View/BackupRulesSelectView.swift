//
//  BackupRulesSelectView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/28.
//

import UIKit

enum ruleType: Int32 {
    case rule_photo_video = 0
    case rule_photo = 1
    case rule_video = 2
}

class BackupRulesSelectView: UIView {

    var dismissClosure: (() -> Void)?
    var selectRuleClosure: ((ruleType) -> Void)?
    
    public let optionsTitles = ["Back up all photos and videos", "Back up photos only", "Back up videos only"]
    private var selectedIndexPath: Int?
    lazy var tableView: UITableView = {
        let tableView = UITableView(frame: CGRectZero, style: .plain)
        tableView.backgroundColor = getLexarColor(type: .color_background0)
        tableView.register(BackupOptionCell.self, forCellReuseIdentifier: "BackupOptionCell")
        tableView.dataSource = self
        tableView.delegate = self
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 24, bottom: 0, right: 24)
        tableView.separatorStyle = .singleLine
        tableView.separatorColor = getLexarColor(type: .color_divider0)
        return tableView
    }()
    
    /// titleLabel
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 2
        label.font = getLexarFont(type: .font_body_semibold1)
        label.textColor = getLexarColor(type: .color_text0)
        label.text = "Backup Rules"
        return label
    }()
    
    /// close button
    private lazy var closeButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "Close_line"), for: .normal)
        button.addTarget(self, action: #selector(cancelActionSheet), for: .touchUpInside)
        return button
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }
    
    private func createSubViews() {
        
        let mmkv = LexarMMKVManager().MMKV_Module_Files()
        let type = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_rules)
        selectedIndexPath = Int(type)
        
        self.layer.cornerRadius = 10
        self.backgroundColor = getLexarColor(type: .color_background0)
        
        addSubview(closeButton)
        addSubview(titleLabel)
        addSubview(tableView)
        
        closeButton.snp.makeConstraints { make in
            make.size.equalTo(CGSizeMake(28, 28))
            make.right.equalTo(-20)
            make.top.equalTo(24)
        }
        titleLabel.snp.makeConstraints { make in
            make.left.top.equalTo(24)
            make.right.equalTo(closeButton.snp.left).offset(-8)
        }
        tableView.snp.makeConstraints { make in
            make.left.right.equalToSuperview()
            make.top.equalTo(titleLabel.snp.bottom).offset(24)
            make.bottom.equalToSuperview().offset(-58)
            make.height.equalTo(160)
        }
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
    
}

extension BackupRulesSelectView: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return optionsTitles.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "BackupOptionCell", for: indexPath) as! BackupOptionCell
        let isSelected = selectedIndexPath == indexPath.row
        cell.configure(with: optionsTitles[indexPath.row], isSelected: isSelected)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        selectedIndexPath = indexPath.row
        if let rule = selectRuleClosure {
            let type = ruleTypeFromIndexPath(idxPath: indexPath)
            let mmkv = LexarMMKVManager().MMKV_Module_Files()
            mmkv.set(type.rawValue, forKey: Module_FilesManager_keys.k_photos_backup_rules)
            rule(type)
        }
        tableView.reloadData()
    }
    
    func ruleTypeFromIndexPath(idxPath: IndexPath) -> ruleType {
        switch idxPath.row {
        case 0:
            return .rule_photo_video
        case 1:
            return .rule_photo
        case 2:
            return .rule_video
        default:
            return .rule_photo_video
        }
    }
}
