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
    
    private lazy var selectedCountButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle("0", for: .normal)
        button.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        button.titleLabel?.font = getLexarFont(type: .font_body_semibold2)
        button.setImage(UIImage(named: "filter_close_btn"), for: .normal)
        button.contentHorizontalAlignment = .left
        button.imageEdgeInsets = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 8) // Space between image and title
        button.isHidden = true // Initially hidden, shown in selectable mode
        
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
        label.text = " Photos Only "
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
        self.backgroundColor = .white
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
        selectButton.setTitle("Select", for: .normal)
        selectButton.setTitleColor(getLexarColor(type: .color_text0), for: .normal)
        selectButton.titleLabel?.font = getLexarFont(type: .font_body_semibold2)
        selectButton.addTarget(self, action: #selector(selectAction), for: .touchUpInside)
        
        // Add subviews
        addSubview(filterButton)
        addSubview(selectButton)
        addSubview(filterContentLabel)
        addSubview(selectedCountButton) // Add the selected count button
        
        // Initialize filter text using helper method
        updateFilterContentText(with: getCurrentFilterTypeTitle())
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
        let filterContentWidth = filterContentLabel.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: buttonHeight)).width + 2 * padding
        
        // Center the filterContent label between the filterButton and selectButton
        let availableWidth = bounds.width - (filterButtonWidth + selectButtonWidth + 2 * padding)
        let filterContentX = filterButton.frame.maxX + 4
        
        filterContentLabel.frame = CGRect(x: filterContentX, y: 0, width: filterContentWidth, height: buttonHeight)
        
        // Set the frame for the selectedCountButton
        let selectedCountButtonWidth = selectedCountButton.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: buttonHeight)).width + 50 // Leave extra space for easy tapping
        selectedCountButton.frame = CGRect(x: 24, y: 0, width: selectedCountButtonWidth, height: buttonHeight)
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
    
    // Helper method to fetch the filter type title from MMKV
    private func getCurrentFilterTypeTitle() -> String {
        let mmkv = LexarMMKVManager().MMKV_Module_Files()
        let type = mmkv.int32(forKey: Module_FilesManager_keys.k_photos_backup_filter_type)
        return titleFromRuleType(type: filterRuleType.RawValue(type))
    }
    
    // Unified method to update either the selection count or the filter content
    private func updateFilterContentOrSelectionCount() {
        if isSelectable {
            selectedCountButton.setTitle("\(selectedCount)", for: .normal)
            updateSelectedCountButtonSize() // Update button size dynamically
        } else {
            // Return to the default filter content using the helper method
            updateFilterContentText(with: getCurrentFilterTypeTitle())
        }
        setNeedsLayout() // Trigger layoutSubviews to update the frame
    }
    
    // Function to update the text in filterContent and adjust its size
    func updateFilterContentText(with newText: String) {
        filterContentLabel.text = " \(newText) " // Add spaces for padding
        setNeedsLayout() // Trigger layoutSubviews to recalculate the size
    }
    
    // Dynamically adjust the size of the selectedCountButton based on the title
    func updateSelectedCountButtonSize() {
        let buttonWidth = selectedCountButton.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: bounds.height)).width + 50 // Extra space for tap area
        selectedCountButton.frame.size.width = buttonWidth
    }
    
//    // Toggle between selectable and normal mode
//    func toggleSelectableMode() {
//        let showSelectionCount = isSelectable
//        
//        // Hide filterButton, selectButton, and filterContent when selectable mode is active
//        filterButton.isHidden = showSelectionCount
//        selectButton.isHidden = showSelectionCount
//        filterContentLabel.isHidden = showSelectionCount
//        
//        // Show or hide the selectedCountButton based on selectable mode
//        selectedCountButton.isHidden = !showSelectionCount
//        
//        delegate?.didToggleSelectionMode(isSelectable: isSelectable)
//        
//        updateFilterContentOrSelectionCount()
//    }
    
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
}

