//
//  LXMediaCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/9/19.
//

import Foundation
import UIKit
import AVFoundation

class LXMediaCell: UICollectionViewCell {
    var backupStatusBtnClickedClosure: ((MediaItem) -> Void)?
    var clickedDisableMaskViewClosure: (() -> Void)?
    private var imageRequestID: String?
    private var mediaItem: MediaItem?
    
    var isYearView: Bool = false {
        didSet {
            // Show only the image in year view by hiding other UI elements
            backupStatusBtn.isHidden = isYearView
            durationLabel.isHidden = isYearView
            durationBg.isHidden = isYearView
            livephoto.isHidden = isYearView
        }
    }
    
    var isSelectable: Bool = false {
        didSet {
            selectionIndicator.isHidden = !isSelectable
        }
    }
    
    private let backupStatusBtn: UIButton = {
        let button = UIButton()
        button.contentMode = .scaleAspectFit
        button.setImage(UIImage(named: "backup_status"), for: .normal)
        button.isHidden = true
        button.enlargeEdgeInsets = UIEdgeInsets(top: 0, left: 20, bottom: 20, right: 0)
        return button
    }()
    
    // 添加正在备份的动画的背景 View
    private let backupLoadingBgView: UIView = {
        let loadingBgView = UIView()
        return loadingBgView
    }()
    
    // 添加正在备份的动画
    private let loadingView: LXCrescentActivityIndicator = {
        let loadingView = LXCrescentActivityIndicator()
        loadingView.configure(size: 16.0, color: getLexarColor(type: .color_card0), lineWidth: 1.5)
        return loadingView
    }()
        
    private let selectionIndicator: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "select_album_cell_unselected")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    let imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()
    
    private let topMaskView: UIView = {
        let topMaskView = UIView()
        topMaskView.backgroundColor = .clear
        return topMaskView
    }()
    
    private let gradientLayer: CAGradientLayer = {
        let gradientLayer = CAGradientLayer()
        gradientLayer.colors = [
            UIColor.colorWith(hexString: "#000000", alpha: 0.3375).cgColor, // 底部透明度 0.3375
            UIColor.colorWith(hexString: "#000000", alpha: 0.0).cgColor      // 顶部透明
        ]
        // 设置渐变方向（从上到下）
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0.0) // 顶部中心
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1.0)   // 底部中心
        return gradientLayer
    }()
    
    private let durationLabel: UILabel = {
        let label = UILabel()
        label.textColor = getLexarColor(type: .color_card0)
        label.font = getLexarFont(type: .font_body_regular4)
        label.textAlignment = .right
        label.isHidden = true // 默认隐藏，只有视频时显示
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let durationBg: UIView = {
        let bg = UIView()
        bg.backgroundColor = .colorWith(hexString: "#000000", alpha: 0.65)
        bg.layer.cornerRadius = 4
        bg.isHidden = true
        return bg
    }()
    
    private let livephoto: UIImageView = {
        let imageView = UIImageView(image: UIImage(named: "type_livephoto"))
        imageView.contentMode = .scaleAspectFit
        imageView.isHidden = true // 默认隐藏，只有Live Photo时 显示
        return imageView
    }()
    
    lazy var disableMaskView: UIView = {
        let maskView = UIView()
        maskView.backgroundColor = .colorWith(hexString: "#FFFFFF", alpha: 0.8)
        maskView.isUserInteractionEnabled = true
        maskView.isHidden = true
        
        // 拦截点击
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        tap.cancelsTouchesInView = true
        
        maskView.addGestureRecognizer(tap)
        return maskView
    }()
        
    override init(frame: CGRect) {
        super.init(frame: frame)
        creatSubviews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        creatSubviews()
    }
    
    private func creatSubviews() {
        self.backgroundColor = getLexarColor(type: .color_boarder0)
        // TODO:Comic placeholder
        imageView.image = UIImage(named: "listview_thumbImage_placeholder")
        
        contentView.addSubview(imageView)
        contentView.addSubview(topMaskView)
        contentView.addSubview(livephoto)
        contentView.addSubview(backupStatusBtn)
        contentView.addSubview(durationBg)
        durationBg.addSubview(durationLabel)
        contentView.addSubview(selectionIndicator)
        contentView.addSubview(disableMaskView)
        
        imageView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        topMaskView.snp.makeConstraints { make in
            make.left.right.top.equalTo(0)
            make.height.equalTo(contentView.snp.height).multipliedBy(1.0 / 3.0) // 高度为父视图的 1/3
        }
        // 给 topMaskView 添加蒙层
        topMaskView.layer.insertSublayer(gradientLayer, at: 0)
        gradientLayer.frame = topMaskView.bounds
        
        selectionIndicator.snp.makeConstraints { make in
            make.left.top.equalTo(4)
            make.size.equalTo(CGSize(width: 19, height: 19))
        }
        durationBg.snp.makeConstraints { make in
            make.right.bottom.equalTo(-4)
            make.height.equalTo(16)
        }
        durationLabel.snp.makeConstraints { make in
            make.left.equalTo(4)
            make.right.equalTo(-4)
            make.top.bottom.equalTo(0)
        }
        
        livephoto.snp.makeConstraints { make in
            make.right.bottom.equalTo(-4)
        }
        
        backupStatusBtn.snp.makeConstraints { make in
            make.top.equalTo(4)
            make.right.equalTo(-4)
            make.size.equalTo(CGSize(width: 23, height: 23))
        }
        backupStatusBtn.addTarget(self, action: #selector(clickBackupBtn), for: .touchUpInside)
        
        backupStatusBtn.addSubview(backupLoadingBgView)
        backupLoadingBgView.snp.makeConstraints { make in
            make.width.height.equalTo(16.0)
            make.center.equalToSuperview()
        }
        
        disableMaskView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        // 完成布局刷新
        contentView.layoutIfNeeded()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = topMaskView.bounds
    }
    
    // 点击了备份的 button 开始备份
    @objc private func clickBackupBtn () {
        let currentStatus = LXPhotoBackupManager.shared?.currentBackupStatus
        let currentRestoreStatus = LXPhotosAccess.shared?.currentRestoreStatus
        let isBackupedSSDAccessible = LXPhotoBackupManager.shared?.isBackupedSSDAccessible() ?? false
        
        // 连接异常
        if !(isBackupedSSDAccessible) {
            // 提前弹框
            DispatchQueue.main.async {
                LXAlertView.showLXAlertView(topImageName: "connection_error",
                                            title: "app_album_connection_error_title".lx_localized(),
                                            description: "app_album_connection_error_dialog_tip".lx_localized(),
                                            attributedDescription: nil,
                                            allowBtnTitle: "ok".lx_localized(),
                                            cancleBtnTitle: "",
                                            allowCallback: nil,
                                            cancleCallBack: nil)
            }
            return
        }
        
        if self.isSelectable {
            // 多选模式下不能点击
            return
        }
        
        if !isBackupedSSDAccessible ||
            [.backuping, .checking].contains(currentStatus) ||
            (self.mediaItem == nil) {
            // 备份中、扫描中时不能点击备份
            let msg = (currentStatus == .backuping) ? "app_album_task_in_progress_tip".lx_localized() : "app_album_loading_try_later".lx_localized()
            DispatchQueue.main.async {
                LXCustomToast.shared.show(
                    message: msg.lx_localized(),
                    icon: nil,
                    isLoading: false,
                    duration: 3.0,
                    interaction: true,
                    bottomOffset: kScreenHeight/2 + 48
                )
            }
            return
        }
        
        if [.restoring].contains(currentRestoreStatus) {
            // 还原中时不能点击备份
            let msg = "app_album_restore_task_in_progress_tip".lx_localized()
            DispatchQueue.main.async {
                LXCustomToast.shared.show(
                    message: msg.lx_localized(),
                    icon: nil,
                    isLoading: false,
                    duration: 3.0,
                    interaction: true,
                    bottomOffset: kScreenHeight/2 + 48
                )
            }
            return
        }
        
        // 开始备份
        backupStatusBtnClickedClosure?(self.mediaItem!)
    }
        
    func configureMedia(mediaItem: MediaItem, targetSize: CGSize, desUrl: URL, isYearView: Bool) {
        self.mediaItem = mediaItem
        self.isYearView = isYearView  // Set year view mode
        imageRequestID = mediaItem.asset?.localIdentifier
        
        self.imageView.image = UIImage(named: "listview_thumbImage_placeholder")
        // Load thumbnail image
        if let asset = mediaItem.asset {
            LXPhotosAccess.shared?.getThumbnailImage(from: asset, targetSize: targetSize) { [weak self] image in
                guard let self = self, self.imageRequestID == mediaItem.asset?.localIdentifier else {
                    return // Ignore if this cell has been reused
                }
                self.imageView.image = image
            }
        }
        
        // If it's in year view, hide all additional UI elements and return
        if isYearView {
            backupStatusBtn.isHidden = true
            durationLabel.isHidden = true
            durationBg.isHidden = true
            livephoto.isHidden = true
            return
        }
        
        // 设置子控件的默认显示状态
        backupStatusBtn.isHidden = true
        backupLoadingBgView.isHidden = true
        loadingView.isHidden = true
        durationLabel.isHidden = true
        durationBg.isHidden = true
        livephoto.isHidden = true
                
        loadingView.stopAnimating()
        loadingView.removeFromSuperview()
        loadingView.isHidden = true
        backupLoadingBgView.isHidden = true
        backupStatusBtn.setImage(UIImage(named: "backup_status"), for: .normal)
        
        // If not in year view, configure the additional UI elements based on the media type
        if let asset = mediaItem.asset {
            let type = LXPhotosAccess.getAssetType(asset: asset)
            switch type {
            case .MediaItem_livephoto:
                livephoto.isHidden = false
            case .MediaItem_video:
                durationBg.isHidden = false
                durationLabel.isHidden = false
                durationLabel.text = formatTimelabelToString(seconds: Int64((asset.duration).rounded()), useUnit: false)
            default:
                break
            }
        }
    }
    
    /// 更新 backupStatusBtn 的状态
    func updateBackupStatusBtn(isYearView: Bool, showBackupStatusBtn: Bool = false, showBackupAnimation: Bool = false) {
        // 设置备份状态的 button
        if showBackupStatusBtn {
            backupStatusBtn.isHidden = false
        } else {
            backupStatusBtn.isHidden = true
        }
        
        if isYearView {
            backupStatusBtn.isHidden = true
        }
        
        loadingView.stopAnimating()
        loadingView.removeFromSuperview()
        loadingView.isHidden = true
        backupLoadingBgView.isHidden = true
        backupStatusBtn.setImage(UIImage(named: "backup_status"), for: .normal)
        
//        if showBackupAnimation {
//            backupStatusBtn.setImage(UIImage(named: "backup_status_start"), for: .normal)
//            // 添加正在备份的动画
//            loadingView.isHidden = false
//            backupLoadingBgView.isHidden = false
//            loadingView.startAnimating()
//            backupLoadingBgView.addSubview(loadingView)
//        } else {
//            loadingView.stopAnimating()
//            loadingView.removeFromSuperview()
//            loadingView.isHidden = true
//            backupLoadingBgView.isHidden = true
//            backupStatusBtn.setImage(UIImage(named: "backup_status"), for: .normal)
//        }
    }
    
    // External SSD展示
    func configureExternalMedia(mediaItem: MediaItem, targetSize: CGSize, desUrl: URL, isYearView: Bool,useCacheOnly: Bool = false) {
        self.mediaItem = mediaItem
        imageRequestID = mediaItem.imgUrl?.absoluteString ?? mediaItem.videoUrl?.absoluteString
        self.imageView.image = UIImage(named: "listview_thumbImage_placeholder")
        // Load thumbnail for external media
        LXExternalSSDMediaAccess.shared.loadThumbnail(from: mediaItem, targetSize: targetSize,useCacheOnly: useCacheOnly) { [weak self] thumbnail in
            guard let self = self, self.imageRequestID == (mediaItem.imgUrl?.absoluteString ?? mediaItem.videoUrl?.absoluteString) else {
                return // Ignore if this cell has been reused
            }
            self.imageView.image = thumbnail
        }
        
        // If it's in year view, hide all additional UI elements
        if isYearView {
            backupStatusBtn.isHidden = true
            durationLabel.isHidden = true
            durationBg.isHidden = true
            livephoto.isHidden = true
            return
        }
        
        // 设置子控件的默认显示状态
        backupStatusBtn.isHidden = true // 外接盘页面统一不显示备份状态的 button
        durationLabel.isHidden = true
        durationBg.isHidden = true
        livephoto.isHidden = true
        
        // Handle different media types
        switch mediaItem.mediaItemType {
        case .MediaItem_unknow: 
            break
        case .MediaItem_image: 
            break
        case .MediaItem_livephoto:
            livephoto.isHidden = false
            
        case .MediaItem_video:
            durationBg.isHidden = false
            durationLabel.isHidden = false
            // Set video duration (use appropriate duration value from the media item)
            durationLabel.text = "00:00"
            
            if let videoUrl = mediaItem.videoUrl {
                // 检查 videoDuration 是否已经被设置
                if mediaItem.videoDuration > 0 {
                    // 如果 videoDuration 已经有值，直接使用
                    durationLabel.text = formatTimelabelToString(seconds: Int64((mediaItem.videoDuration).rounded()), useUnit: false)
                } else {
                    // 如果没有保存时长，则异步加载并保存
                    let asset = AVAsset(url: videoUrl)
                    // TODO:Comic 将时间保存回 mediaItem ，减少系统计算时间
                    Task {
                        do {
                            let time = try await asset.load(.duration)
                            let duration = CMTimeGetSeconds(time)
                            mediaItem.videoDuration = duration // 保存时长到 mediaItem
                            // 更新 UI 显示时长
                            durationLabel.text = formatTimelabelToString(seconds: Int64(duration.rounded()), useUnit: false)
                        } catch {
                            print("Failed to load duration: \(error)")
                        }
                    }
                }
            }
        case .MediaItem_audio:
            break
            //print("Handle audio processing")
            
        default:
            break
        }
    }
    
    // 多选模式更新后更新 cell
    func updateCellAfterMultiSelectModeChanged (isInSelectMode: Bool) {
        self.isSelectable = isInSelectMode // 多选状态下才能被选择
        backupStatusBtn.isEnabled = !isInSelectMode
    }
    
    // 更新是否可以点击的（被选中）
    func updateDisableStatus (isInSelectMode: Bool, showDisable: Bool) {
        disableMaskView.isHidden = !(isInSelectMode && showDisable)
    }
    
    func updateSelection(isSelected: Bool) {
        if isSelected {
            selectionIndicator.image = UIImage(named: "select_album_cell_selected")
        } else {
            selectionIndicator.image = UIImage(named: "select_album_cell_unselected")
        }
    }
    
    var isShowingDisableMask: Bool {
        return !disableMaskView.isHidden
    }
    
    override var isSelected: Bool {
        didSet {
            updateSelection(isSelected: isSelected)
        }
    }
    
    @objc func handleTap() {
        print("点击了 disableMaskView")
        clickedDisableMaskViewClosure?()
    }
}
