//
//  LXPhotoFilterView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/20.
//

import UIKit

protocol LXPhotoFilterViewDelegate: AnyObject {
    func didToggleSelectionMode(isSelectable: Bool)
    func clearAllSelectedItems()
}

class LXPhotoFilterView: UIView {
    weak var delegate: LXPhotoFilterViewDelegate? // Add a delegate property
    
    var filterActionClosure: (() -> Void)?
    //    var selectActionClosure: (() -> Void)?
    var clearSelectionClosure: (() -> Void)? // Closure to handle clearing the selected items
    
    private let filterButton = UIButton()
    private let selectButton = UIButton()
    
    var listType: PhotosListType = .phone // Default to phone, can be set externally
    
    private lazy var selectedCountButton: UIButton = {
        var buttonConfig = UIButton.Configuration.plain()
        
        // 设置按钮的图片与标题之间的间距
        buttonConfig.imagePadding = 8 // 与 imageEdgeInsets.right 类似的效果
        
        // 设置按钮内容的边距
        buttonConfig.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)
        
        // 初始化按钮并应用配置
        let button = UIButton(configuration: buttonConfig, primaryAction: nil)
        
        button.setTitle("0", for: .normal)
        button.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        button.titleLabel?.font = getLexarFont(type: .font_body_semibold2)
        button.setImage(UIImage(named: "filter_close_btn"), for: .normal)
        button.contentHorizontalAlignment = .right
        button.isHidden = true // Initially hidden, shown in selectable mode
       
        // 设置按钮的对齐方式，使图片在右边，文本在左边
        button.semanticContentAttribute = .forceRightToLeft
        
        // Add target to handle button tap
        button.addTarget(self, action: #selector(clearSelection), for: .touchUpInside)
        
        return button
    }()
    
    var isSelectable = false {
        didSet {
            updateUIForSelectableMode()
        }
    }
    
    var selectedCount: Int = 0 {
        didSet {
            updateFilterContentOrSelectionCount()
        }
    }
    
    lazy var filterContentLabel: UILabel = {
        let label = UILabel()
        label.text = ""
        label.font = getLexarFont(type: .font_body_regular3)
        label.textColor = getLexarColor(type: .color_text0)
        label.backgroundColor = getLexarColor(type: .color_background1)
        label.textAlignment = .center
        label.layer.cornerRadius = 4
        label.clipsToBounds = true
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
        self.backgroundColor = getLexarColor(type: .color_background0)
        // Configure filter button
        filterButton.setImage(UIImage(named: "photos_filter"), for: .normal)
        filterButton.addTarget(self, action: #selector(filterAction), for: .touchUpInside)
        
        // Configure select button
        var buttonConfig = UIButton.Configuration.plain()
        buttonConfig.titleAlignment = .trailing
        buttonConfig.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)
        
        // Right-align the title in the select button
        selectButton.contentHorizontalAlignment = .right
        selectButton.configuration = buttonConfig
        //        selectButton.setTitle("Select", for: .normal)
        selectButton.setImage(UIImage(named: "filter_select_btn"), for: .normal)
        selectButton.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        selectButton.titleLabel?.font = getLexarFont(type: .font_body_semibold2)
        selectButton.addTarget(self, action: #selector(selectAction), for: .touchUpInside)
        
        // Add subviews
        addSubview(filterButton)
        addSubview(selectButton)
        addSubview(filterContentLabel)
        addSubview(selectedCountButton) // Add the selected count button
        
        // Initialize filter text using helper method
        updateFilterContentText(with: getCurrentFilterType())
    }
    
    // Use layoutSubviews to set frames based on view size
    override func layoutSubviews() {
        super.layoutSubviews()
        
        let buttonHeight = bounds.height
        let padding: CGFloat = 8
        let selectButtonWidth: CGFloat = 100
        let filterButtonWidth: CGFloat = 24
        
        // Set frame for the filter button
        filterButton.frame = CGRect(x: 24, y: 0, width: filterButtonWidth, height: buttonHeight)
        
        // Set frame for the select button
        selectButton.frame = CGRect(x: bounds.width - selectButtonWidth - 24, y: 0, width: selectButtonWidth, height: buttonHeight)

        // Dynamically calculate the width of filterContent
        var filterContentWidth: CGFloat = 0
        if let text = filterContentLabel.text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            filterContentWidth = filterContentLabel.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: buttonHeight)).width + 2 * padding
        }
        
        // Center the filterContent label between the filterButton and selectButton
        let filterContentX = filterButton.frame.maxX + 4
        filterContentLabel.frame = CGRect(x: filterContentX, y: 0, width: filterContentWidth, height: buttonHeight)
        
        // Set the frame for the selectedCountButton
        let selectedCountButtonWidth = selectedCountButton.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: buttonHeight)).width + 50 // Leave extra space for easy tapping
        selectedCountButton.frame = CGRect(x: bounds.width - selectedCountButtonWidth - 24, y: 0, width: selectedCountButtonWidth, height: buttonHeight)
    }
    
    @objc private func filterAction() {
        if let filter = filterActionClosure {
            filter()
        }
    }
    
    @objc private func selectAction() {
        //        isSelectable.toggle()
        //
        //        if let select = selectActionClosure {
        //            // If currently selectable, exit selection mode when "Select" is pressed again
        //            select()
        //        }
        
        // Notify LXMediaListBaseView about the selection mode toggle
        isSelectable.toggle()
        delegate?.didToggleSelectionMode(isSelectable: isSelectable)
    }
    
    // New method: Clear selection when selectedCountButton is clicked
    @objc private func clearSelection() {
        //        selectedCount = 0
        //        isSelectable = false
        //
        //        if let clearSelection = clearSelectionClosure {
        //            clearSelection() // Invoke the closure to refresh the page
        //        }
        
        selectedCount = 0
        isSelectable = false
        delegate?.clearAllSelectedItems() // Notify LXMediaListBaseView to clear all selected items
        clearSelectionClosure?() // Additional custom behavior if needed
    }
    
//    private func getCurrentFilterType() -> FilterRuleType.RawValue {
//        let mmkv = LexarMMKVManager().MMKV_Module_Files()
//        return FilterRuleType.RawValue(mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_filter_type,defaultValue: FilterRuleType.filter_type_all.rawValue))
//    }
    
    private func getCurrentFilterType() -> FilterRuleType.RawValue {
        let mmkv = LexarMMKVManager().MMKV_Module_Files()
        let key = listType == .drive ? Module_FilesManager_keys.k_photos_backup_filter_type_drive : Module_FilesManager_keys.k_photos_backup_filter_type_phone
        return FilterRuleType.RawValue(mmkv.int32(forKey: key, defaultValue: FilterRuleType.filter_type_all.rawValue))
    }
    
    // Helper method to fetch the filter type title from MMKV
    private func getCurrentFilterTypeTitle() -> String {
        let type = getCurrentFilterType()
        return getFiltertTitleFromRuleType(type: type)
    }
    
    // Unified method to update either the selection count or the filter content
    private func updateFilterContentOrSelectionCount() {
        if isSelectable {
            selectedCountButton.setTitle("\(selectedCount)", for: .normal)
            updateSelectedCountButtonSize() // Update button size dynamically
        } else {
            // Return to the default filter content using the helper method
            updateFilterContentText(with: getCurrentFilterType())
        }
        setNeedsLayout() // Trigger layoutSubviews to update the frame
    }
    
    func updateFilterContentText(with viewTypeRawValue: Int32) {
        let title = getFiltertTitleFromRuleType(type: viewTypeRawValue)
        filterContentLabel.text = " \(title) " // Add spaces for padding
        setNeedsLayout() // Trigger layoutSubviews to recalculate the size
    }
    
    // Dynamically adjust the size of the selectedCountButton based on the title
    func updateSelectedCountButtonSize() {
        let buttonWidth = selectedCountButton.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: bounds.height)).width + 50 // Extra space for tap area
        selectedCountButton.frame.size.width = buttonWidth
    }
    
    private func updateUIForSelectableMode() {
        let showSelectionCount = isSelectable
        
        filterButton.isHidden = showSelectionCount
        selectButton.isHidden = showSelectionCount
        filterContentLabel.isHidden = showSelectionCount
        selectedCountButton.isHidden = !showSelectionCount
        
        // If we're exiting selectable mode, clear the selected items
        if !isSelectable {
            delegate?.clearAllSelectedItems() // Notify the delegate to clear selected items
        }
    }
    
    private func getFiltertTitleFromRuleType(type: FilterRuleType.RawValue) -> String {
        switch type {
        case FilterRuleType.rule_photo_video.rawValue:
            return "Back up all photos and videos" // 当为 "Back up all photos and videos" 时，返回空字符串
        case FilterRuleType.rule_photo.rawValue:
            return "Back up photos only"
        case FilterRuleType.rule_video.rawValue:
            return "Back up videos only"
        case FilterRuleType.filter_view_day.rawValue:
            return "Day"
        case FilterRuleType.filter_view_month.rawValue:
            return "Month"
        case FilterRuleType.filter_view_year.rawValue:
            return "Year"
        case FilterRuleType.filter_type_all.rawValue:
            return ""
        case FilterRuleType.filter_type_photo.rawValue:
            return "Photos Only"
        case FilterRuleType.filter_type_video.rawValue:
            return "Videos Only"
        default:
            return "All Photos & Videos"
        }
    }
    
    func updateForFilterType(_ filterType: FilterRuleType) {
        // Hide selectButton if the filter type is year
        selectButton.isHidden = (filterType == .filter_view_year)
    }
}

