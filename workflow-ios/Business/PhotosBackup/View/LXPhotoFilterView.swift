//
//  LXPhotoFilterView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/20.
//

import UIKit

class LXPhotoFilterView: UIView {
    
    var filterActionClosure: (() -> Void)?
    var selectActionClosure: (() -> Void)?
    
    private let filterButton = UIButton()
    private let selectButton = UIButton()
    
    var isSelectable = false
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
        filterButton.frame = CGRect(x: 0, y: 0, width: 24, height: self.height)
        filterButton.setImage(UIImage(named: "photos_filter"), for: .normal)
        
        selectButton.frame = CGRect(x: self.width - 100, y: 0, width: 100, height: self.height)
        selectButton.setTitle("Select", for: .normal)
        selectButton.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        selectButton.titleLabel?.font = getLexarFont(type: .font_body_semibold2)
        
        filterButton.addTarget(self, action: #selector(filterAction), for: .touchUpInside)
        selectButton.addTarget(self, action: #selector(selectAction), for: .touchUpInside)
        
        filterContent.frame = CGRect(x: filterButton.width + 4, y: 0, width: 100, height: self.height)
        
        addSubview(filterButton)
        addSubview(selectButton)
        addSubview(filterContent)
       
        let mmkv = LexarMMKVManager().MMKV_Module_Files()
        let type = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
        filterContent.text = "\(titleFromRuleType(type: filterRuleType.RawValue(type)))"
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
