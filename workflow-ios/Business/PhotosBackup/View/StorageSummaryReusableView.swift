//
//  StorageSummaryReusableView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/9/4.
//

import UIKit

class StorageSummaryReusableView: UIView {
    
    var filterActionClosure: (() -> Void)?
    var selectActionClosure: (() -> Void)?
    
    private let titleLabel = UILabel()
    private let storageLabel = UILabel()
    private let usedLabel = UILabel()
    private let itemCountLabel = UILabel()
    private let progressView = UIProgressView(progressViewStyle: .default)
    var filter = filterView()
    
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
    private func createSubViews() {
        
        titleLabel.text = "Storage"
        titleLabel.font = getLexarFont(type: .font_body_regular4)
        titleLabel.textColor = getLexarColor(type: .color_text1)

        storageLabel.text = "500 GB free of 1TB"
        storageLabel.font = getLexarFont(type: .font_body_semibold2)
        storageLabel.textColor = getLexarColor(type: .color_text0)

        usedLabel.text = "500 GB used"
        usedLabel.font = getLexarFont(type: .font_body_semibold2)
        usedLabel.textColor = getLexarColor(type: .color_text0)
        
        itemCountLabel.text = "12,386 items"
        itemCountLabel.textAlignment = .right
        itemCountLabel.font = getLexarFont(type: .font_body_regular4)
        itemCountLabel.textColor = getLexarColor(type: .color_text0)
        
        progressView.progress = 0.5
        progressView.trackTintColor = getLexarColor(type: .color_background1)
        progressView.progressTintColor = getLexarColor(type: .color_text0)
        
        let contain = UIView()
        contain.backgroundColor = getLexarColor(type: .color_card0)
        contain.layer.cornerRadius = 12
        addSubview(contain)
        contain.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.top.equalToSuperview()
        }
        
        contain.addSubview(titleLabel)
        contain.addSubview(storageLabel)
        contain.addSubview(usedLabel)
        contain.addSubview(itemCountLabel)
        contain.addSubview(progressView)
        addSubview(filter)
        
        titleLabel.snp.makeConstraints { make in
            make.left.top.equalTo(12)
            make.height.equalTo(15)
        }
        storageLabel.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(titleLabel.snp.bottom).offset(8)
            make.height.equalTo(20)
        }
        progressView.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.right.equalTo(-12)
            make.top.equalTo(storageLabel.snp.bottom).offset(4)
            make.height.equalTo(4)
        }
        usedLabel.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.top.equalTo(progressView.snp.bottom).offset(8)
            make.height.equalTo(15)
            make.bottom.equalTo(-12)
        }
        itemCountLabel.snp.makeConstraints { make in
            make.right.equalTo(-12)
            make.top.equalTo(progressView.snp.bottom).offset(8)
            make.height.equalTo(15)
        }
        filter.snp.makeConstraints { make in
            make.left.equalTo(24)
            make.right.equalTo(-24)
            make.height.equalTo(24)
            make.top.equalTo(contain.snp.bottom).offset(16)
            make.bottom.equalToSuperview()
        }
        
        filter.selectActionClosure = {
            if let select = self.selectActionClosure {
                select()
            }
        }
        
        filter.filterActionClosure = {
            if let filter = self.filterActionClosure {
                filter()
            }
        }
    }
    
    public func configDiskInfo() {
        
    }
}

class filterView: UIView {
    
    var filterActionClosure: (() -> Void)?
    var selectActionClosure: (() -> Void)?
    
    private let filterButton = UIButton()
    private let selectButton = UIButton()
    
    var isSelectable = false // Track whether we are in selectable mode
    var selectedCount: Int = 0 {
        didSet {
            updateSelectButtonText()
        }
    }
    
    lazy var filterContent: UILabel = {
        let label = UILabel()
        label.text = " Photos Only "
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text0)
        label.backgroundColor = getLexarColor(type: .color_background1)
        label.layer.cornerRadius = 4
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        createSubViews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
    private func createSubViews() {
        filterButton.setImage(UIImage(named: "photos_filter"), for: .normal)
        
        selectButton.setTitle("Select", for: .normal)
        selectButton.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        selectButton.titleLabel?.font = getLexarFont(type: .font_body_semibold2)
        
        filterButton.addTarget(self, action: #selector(filterAction), for: .touchUpInside)
        selectButton.addTarget(self, action: #selector(selectAction), for: .touchUpInside)
        
        addSubview(filterButton)
        addSubview(selectButton)
        
        addSubview(filterContent)
        
        filterButton.snp.makeConstraints { make in
            make.left.top.bottom.equalTo(0)
            make.size.equalTo(CGSizeMake(24, 24))
        }
        
        selectButton.snp.makeConstraints { make in
            make.top.right.bottom.equalTo(0)
        }
        filterContent.snp.makeConstraints { make in
            make.top.bottom.equalTo(0)
            make.left.equalTo(filterButton.snp.right).offset(4)
        }
        
        let mmkv = LexarMMKVManager().MMKV_Module_Files()
        let type = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_filter_type,defaultValue: FilterRuleType.rule_photo_video.rawValue)
        
        filterContent.text = " \(titleFromRuleType(type: FilterRuleType.RawValue(type))) "
    }
    
    @objc private func filterAction() {
        if let filter = filterActionClosure {
            filter()
        }
    }
    
    @objc private func selectAction() {
        if let select = selectActionClosure {
            select()
        }
    }
    
    func updateSelectButtonText() {
        if isSelectable {
            selectButton.setTitle("X (\(selectedCount))", for: .normal)
        } else {
            selectButton.setTitle("Select", for: .normal)
        }
    }
    
    func toggleSelectableMode() {
        isSelectable.toggle()
        updateSelectButtonText()
    }
}
