//
//  LXMediaFilterView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/20.
//

import UIKit

protocol LXMediaFilterViewDelegate: AnyObject {
    func clearAllSelectedItems()
    func getCurrentFilterType() -> FilterRuleType.RawValue
}

class LXMediaFilterView: UIView {
    weak var delegate: LXMediaFilterViewDelegate? // Add a delegate property
    var filterActionClosure: (() -> Void)?
    var clearSelectionClosure: (() -> Void)? // Closure to handle clearing the selected items
    private let filterButton = UIButton()
    var listType: PhotosListType // Default to phone, but will be set upon initialization
    
    // 展示选中设备的 Label
    private lazy var deviceLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 1
        label.lineBreakMode = .byTruncatingTail
        label.font = getLexarFont(type: .font_body_semibold2)
        label.textColor = getLexarColor(type: .color_text0)
        label.textAlignment = .left
        label.isUserInteractionEnabled = false
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal) // 允许被压缩
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return label
    }()
    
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
        button.addTarget(self, action: #selector(clearSelection), for: .touchUpInside)
        
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.setContentHuggingPriority(.required, for: .horizontal)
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
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal) // 不允许被压缩
        label.isHidden = true
        return label
    }()
    
    init(listType: PhotosListType) {
        self.listType = listType
        super.init(frame: .zero)
        createSubViews()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_background0)
        filterButton.setImage(UIImage(named: "photos_filter"), for: .normal)
        filterButton.enlargeEdgeInsets = UIEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        filterButton.addTarget(self, action: #selector(filterAction), for: .touchUpInside)
        
        addSubview(deviceLabel)
        addSubview(filterButton)
        addSubview(filterContentLabel)
        addSubview(selectedCountButton) // Add the selected count button
        
        if listType == .phone {
            deviceLabel.text = "app_album_phone_albums".lx_localized()
        }
        
        updateFilterContentText(with: FilterRuleType.filter_type_all.rawValue)
        
        filterButton.snp.makeConstraints { make in
            make.right.equalToSuperview().inset(24)
            make.top.equalToSuperview()
            make.width.height.equalTo(20)
        }
        
        filterContentLabel.snp.makeConstraints { make in
            make.right.equalTo(filterButton.snp.left).offset(-8)
            make.top.equalToSuperview()
            make.height.equalTo(20)
            make.width.lessThanOrEqualToSuperview().multipliedBy(0.5)
        }
        
        selectedCountButton.snp.makeConstraints { make in
            make.right.equalToSuperview().inset(24)
            make.top.equalToSuperview()
            make.height.equalTo(20)
        }
        
        deviceLabel.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(24)
            make.top.equalToSuperview()
            make.height.equalTo(20)
            make.right.lessThanOrEqualTo(selectedCountButton.snp.left).offset(-12).priority(.required)
            make.right.lessThanOrEqualTo(filterContentLabel.snp.left).offset(-12).priority(.low)
        }
    }
    
    // Use layoutSubviews to set frames based on view size
//    override func layoutSubviews() {
//        super.layoutSubviews()
//        let buttonHeight = bounds.height
//        let padding: CGFloat = 8
//        let filterButtonWidth: CGFloat = 20
//        filterButton.frame = CGRect(x: bounds.width/2 - filterButtonWidth - 24, y: 0, width: filterButtonWidth, height: buttonHeight)
//
//        // Dynamically calculate the width of filterContent
//        var filterContentWidth: CGFloat = 0
//        if let text = filterContentLabel.text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
//            filterContentWidth = filterContentLabel.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: buttonHeight)).width + 2 * padding
//        }
//        
//        let filterContentX = filterButton.frame.origin.x - 4 - filterContentWidth
//        filterContentLabel.frame = CGRect(x: filterContentX, y: 0, width: filterContentWidth, height: buttonHeight)
//        
//        // Set the frame for the selectedCountButton
//        let selectedCountButtonWidth = selectedCountButton.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: buttonHeight)).width + 50 // Leave extra space for easy tapping
//        selectedCountButton.frame = CGRect(x: bounds.width/2 - selectedCountButtonWidth - 24, y: 0, width: selectedCountButtonWidth, height: buttonHeight)
//    }
    
    @objc private func filterAction() {
        if let filter = filterActionClosure {
            filter()
        }
    }
        
    // New method: Clear selection when selectedCountButton is clicked
    @objc private func clearSelection() {        
        selectedCount = 0
        isSelectable = false
        delegate?.clearAllSelectedItems() // Notify LXMediaListBaseView to clear all selected items
        clearSelectionClosure?() // Additional custom behavior if needed
    }
    
    private func getCurrentFilterType() -> FilterRuleType.RawValue {
        return delegate?.getCurrentFilterType() ?? FilterRuleType.filter_type_all.rawValue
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
            filterContentLabel.isHidden = true
//            updateSelectedCountButtonSize() // Update button size dynamically
        } else {
            // Return to the default filter content using the helper method
            updateFilterContentText(with: getCurrentFilterType())
        }
        setNeedsLayout() // Trigger layoutSubviews to update the frame
    }
    
    // 更新选中的 device
    func updateViewWithSelectedDevice(device: LXPhoneRecord?) {
        guard let device = device else {
            return
        }
        deviceLabel.text = device.displayTitle
    }
    
    func updateFilterContentText(with viewTypeRawValue: Int32) {
        let title = getFiltertTitleFromRuleType(type: viewTypeRawValue)
        guard !(title == "") else {
            filterContentLabel.isHidden = true
            return
        }
        filterContentLabel.isHidden = false
        filterContentLabel.text = "\(title)"
        // 左右各添加 4 的间隙
        let padding: CGFloat = 4
        let attachmentLeft = NSTextAttachment()
        attachmentLeft.bounds = CGRect(x: 0, y: 0, width: padding, height: 1)
        let attachmentRight = NSTextAttachment()
        attachmentRight.bounds = CGRect(x: 0, y: 0, width: padding, height: 1)
        let attr = NSMutableAttributedString()
        attr.append(NSAttributedString(attachment: attachmentLeft))
        attr.append(NSAttributedString(string: title))
        attr.append(NSAttributedString(attachment: attachmentRight))
        filterContentLabel.attributedText = attr

//        setNeedsLayout() // Trigger layoutSubviews to recalculate the size
    }
    
    // Dynamically adjust the size of the selectedCountButton based on the title
//    func updateSelectedCountButtonSize() {
//        let buttonWidth = selectedCountButton.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: bounds.height)).width + 50 // Extra space for tap area
//        selectedCountButton.frame.size.width = buttonWidth
//    }
    
    private func updateUIForSelectableMode() {
        let showSelectionCount = isSelectable
        filterButton.isHidden = showSelectionCount
        filterContentLabel.isHidden = showSelectionCount
        selectedCountButton.isHidden = !showSelectionCount
        if !isSelectable {
            delegate?.clearAllSelectedItems()
        }
    }
    
    private func getFiltertTitleFromRuleType(type: FilterRuleType.RawValue) -> String {
        switch type {
        case FilterRuleType.rule_photo_video.rawValue:
            return "app_album_back_up_photos_and_videos".lx_localized() // 当为 "Back up all photos and videos" 时，返回空字符串
        case FilterRuleType.rule_photo.rawValue:
            return "app_album_backup_photos".lx_localized()
        case FilterRuleType.rule_video.rawValue:
            return "app_album_back_up_videos".lx_localized()
        case FilterRuleType.filter_view_day.rawValue:
            return "day".lx_localized()
        case FilterRuleType.filter_view_month.rawValue:
            return "month".lx_localized()
        case FilterRuleType.filter_view_year.rawValue:
            return "year".lx_localized()
        case FilterRuleType.filter_type_all.rawValue:
            return ""
        case FilterRuleType.filter_type_photo.rawValue:
            return "app_album_photos_only".lx_localized()
        case FilterRuleType.filter_type_video.rawValue:
            return "app_album_videos_only".lx_localized()
        default:
            return "app_album_photos_and_videos".lx_localized()
        }
    }
}

