//
//  LXBackupDeviceFilterView.swift
//  workflow-ios
//
//  Created by Lexar on 2026/4/22.
//

//import Foundation
//import UIKit
//import SnapKit
//
//final class LXBackupDeviceFilterView: UIView {
//    
//    // 点击了 filterButton 的回调
//    var deviceFilterActionClosure: (() -> Void)?
//    
//    // 展示选中设备的 Label
//    private lazy var deviceLabel: UILabel = {
//        let label = UILabel()
//        label.numberOfLines = 1
//        label.lineBreakMode = .byTruncatingTail
//        label.font = getLexarFont(type: .font_body_semibold2)
//        label.textColor = getLexarColor(type: .color_text0)
//        label.textAlignment = .left
//        label.isUserInteractionEnabled = false
//        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal) // 允许被压缩
//        return label
//    }()
//
//    // 选择内容的 label，如“仅照片”
//    lazy var filterContentLabel: UILabel = {
//        let label = UILabel()
//        label.font = getLexarFont(type: .font_body_regular3)
//        label.textColor = getLexarColor(type: .color_text0)
//        label.backgroundColor = getLexarColor(type: .color_background1)
//        label.textAlignment = .center
//        label.layer.cornerRadius = 4
//        label.clipsToBounds = true
//        label.isHidden = true
//        label.setContentHuggingPriority(.required, for: .horizontal)
//        label.setContentCompressionResistancePriority(.required, for: .horizontal) // 不允许被压缩
//        return label
//    }()
//    
//    // filterButton 按钮
//    private lazy var filterButton: UIButton = {
//        let filterButton = UIButton(type: .custom)
//        filterButton.setImage(UIImage(named: "photos_filter"), for: .normal)
//        filterButton.enlargeEdgeInsets = UIEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
//        filterButton.addTarget(self, action: #selector(filterAction), for: .touchUpInside)
//        return filterButton
//    }()
//
//    // MARK: - Life Cycle
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        backgroundColor = getLexarColor(type: .color_background0)
//        setupUI()
//    }
//    
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//    }
//    
//    deinit {
//        
//    }
//    
//    // MARK: - Public Methods
//
//    // 更新选中的 device
//    func updateViewWithSelectedDevice(device: LXPhoneRecord?) {
//        guard let device = device else {
//            deviceLabel.isHidden = true
//            filterButton.isHidden = true
//            filterContentLabel.isHidden = true
//            return
//        }
//        
//        deviceLabel.isHidden = false
//        filterButton.isHidden = false
//        filterContentLabel.isHidden = false
//        
//        deviceLabel.text = device.displayTitle
//    }
//    
//    // 更新 filterContentLabel
//    func updateFilterContentLabel(with viewTypeRawValue: Int32) {
//        let text = getFiltertTitleFromRuleType(type: viewTypeRawValue)
//        guard !(text == "") else {
//            filterContentLabel.isHidden = true
//            return
//        }
//        filterContentLabel.isHidden = false
//        // 左右各添加 4 的间隙
//        let padding: CGFloat = 4
//        let attachmentLeft = NSTextAttachment()
//        attachmentLeft.bounds = CGRect(x: 0, y: 0, width: padding, height: 1)
//        let attachmentRight = NSTextAttachment()
//        attachmentRight.bounds = CGRect(x: 0, y: 0, width: padding, height: 1)
//        let attr = NSMutableAttributedString()
//        attr.append(NSAttributedString(attachment: attachmentLeft))
//        attr.append(NSAttributedString(string: text))
//        attr.append(NSAttributedString(attachment: attachmentRight))
//        filterContentLabel.attributedText = attr
//    }
//    
//    // 进入选择模式时隐藏右侧的 filterButton
//    func updateUIWithSelectionMode(isSelectionMode: Bool) {
//        filterButton.isHidden = isSelectionMode
//    }
//    
//    // MARK: - Private Methods
//    private func setupUI() {
//        addSubview(deviceLabel)
//        addSubview(filterButton)
//        addSubview(filterContentLabel)
//
//        filterButton.snp.makeConstraints { make in
//            make.right.equalToSuperview().inset(24)
//            make.width.height.equalTo(20)
//            make.centerY.equalToSuperview()
//        }
//
//        filterContentLabel.snp.makeConstraints { make in
//            make.right.equalTo(filterButton.snp.left).offset(-8)
//            make.centerY.equalToSuperview()
//            make.height.equalTo(20)
//            make.width.lessThanOrEqualToSuperview().multipliedBy(0.5)
//        }
//
//        deviceLabel.snp.makeConstraints { make in
//            make.left.equalToSuperview().offset(24)
//            make.top.bottom.equalToSuperview()
//            make.right.equalTo(filterContentLabel.snp.left).offset(-12)
//        }
//    }
//    
//    @objc private func filterAction() {
//        if let filter = deviceFilterActionClosure {
//            filter()
//        }
//    }
//    
//    private func getFiltertTitleFromRuleType(type: FilterRuleType.RawValue) -> String {
//        switch type {
//        case FilterRuleType.rule_photo_video.rawValue:
//            return "app_album_back_up_photos_and_videos".lx_localized() // 当为 "Back up all photos and videos" 时，返回空字符串
//        case FilterRuleType.rule_photo.rawValue:
//            return "app_album_backup_photos".lx_localized()
//        case FilterRuleType.rule_video.rawValue:
//            return "app_album_back_up_videos".lx_localized()
//        case FilterRuleType.filter_view_day.rawValue:
//            return "day".lx_localized()
//        case FilterRuleType.filter_view_month.rawValue:
//            return "month".lx_localized()
//        case FilterRuleType.filter_view_year.rawValue:
//            return "year".lx_localized()
//        case FilterRuleType.filter_type_all.rawValue:
//            return ""
//        case FilterRuleType.filter_type_photo.rawValue:
//            return "app_album_photos_only".lx_localized()
//        case FilterRuleType.filter_type_video.rawValue:
//            return "app_album_videos_only".lx_localized()
//        default:
//            return "app_album_photos_and_videos".lx_localized()
//        }
//    }
//}
