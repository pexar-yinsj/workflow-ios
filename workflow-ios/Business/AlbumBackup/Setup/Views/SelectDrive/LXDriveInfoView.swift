//
//  LXDriveInfoView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/24.
//

import UIKit

class LXDriveInfoView: UIView {

    var onSelectDiskClosure: (() -> Void)?
    var onClearClosure: (() -> Void)?

    private lazy var diskIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .center
        return imageView
    }()

    private lazy var diskNameLabel: UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = UIFont.boldSystemFont(ofSize: 15)
        contentLabel.textColor = getLexarColor(type: .color_text0)
        contentLabel.numberOfLines = 2
        return contentLabel
    }()

    private lazy var totalCapacityLabel: UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = UIFont.boldSystemFont(ofSize: 11)
        contentLabel.textColor = getLexarColor(type: .color_text0)
        contentLabel.textAlignment = .right
        return contentLabel
    }()

    private lazy var usedSpaceLabel: UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = UIFont.systemFont(ofSize: 11)
        contentLabel.textColor = getLexarColor(type: .color_text2)
        return contentLabel
    }()

    private lazy var freeSpaceLabel: UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = UIFont.systemFont(ofSize: 11)
        contentLabel.textColor = getLexarColor(type: .color_text2)
        contentLabel.textAlignment = .right
        return contentLabel
    }()

    private lazy var progressBar: UIProgressView = {
        let progressView = UIProgressView(progressViewStyle: .default)
        progressView.tintColor = getLexarColor(type: .color_text0)
        progressView.trackTintColor = getLexarColor(type: .color_background1)
        progressView.layer.cornerRadius = 4 // 设置圆角
        progressView.clipsToBounds = true // 确保圆角生效
        //        progressView.layer.sublayers?[1].cornerRadius = 4 // 进度条的内层圆角
        //        progressView.subviews[1].clipsToBounds = true // 确保进度条内容有圆角
        
        if let layers = progressView.layer.sublayers, layers.count > 0 {
            layers.last?.cornerRadius = 4
            layers.last?.masksToBounds = true
        }
        
        progressView.subviews.last?.layer.cornerRadius = 4
        progressView.subviews.last?.clipsToBounds = true
        return progressView
    }()

    private lazy var arrowIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "chevron_right")
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .black
        return imageView
    }()

    private lazy var diskInfoBackView: UIView = {
        let view = UIView()
        view.backgroundColor = .white
        return view
    }()

    private lazy var diskSelectBackView: UIView = {
        let view = UIView()
        view.backgroundColor = .white
        return view
    }()

    private lazy var selectDiskImg: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.image = UIImage(named: "add_disk")
        return imageView
    }()

    private lazy var noticeMsgLabel: UILabel = {
        let contentLabel = UILabel()
        contentLabel.font = UIFont.systemFont(ofSize: 15)
        contentLabel.numberOfLines = 0
        contentLabel.lineBreakMode = .byWordWrapping
        contentLabel.textAlignment = .center
        contentLabel.textColor = getLexarColor(type: .color_text0)
        return contentLabel
    }()

    private lazy var diskSelectButton: UIButton = {
        let button = UIButton()
        button.addTarget(self, action: #selector(selectDiskAction), for: .touchUpInside)
        return button
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    private func setupView() {
        self.backgroundColor = .white
        self.layer.cornerRadius = 10
        self.layer.masksToBounds = true
        
        addSubview(diskInfoBackView)
        addSubview(diskSelectBackView)
        diskInfoBackView.addSubview(diskIcon)
        diskInfoBackView.addSubview(diskNameLabel)
        diskInfoBackView.addSubview(totalCapacityLabel)
        diskInfoBackView.addSubview(usedSpaceLabel)
        diskInfoBackView.addSubview(freeSpaceLabel)
        diskInfoBackView.addSubview(progressBar)
        diskInfoBackView.addSubview(arrowIcon)

        diskSelectBackView.addSubview(selectDiskImg)
        diskSelectBackView.addSubview(noticeMsgLabel)
        diskSelectBackView.addSubview(diskSelectButton)

        // 默认显示选择磁盘的视图
        bringSubviewToFront(diskSelectBackView)
    }

    private func setupDiskInfoConstraints() {
        diskInfoBackView.snp.makeConstraints { make in
            make.left.top.right.equalTo(0)
        }

        diskIcon.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(12)
            make.centerY.equalToSuperview()
            make.width.height.equalTo(40)
        }

        diskNameLabel.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(16)
            make.left.equalTo(diskIcon.snp.right).offset(16)
            make.right.equalTo(totalCapacityLabel.snp.left).offset(-8)
            make.height.equalTo(20)
        }

        totalCapacityLabel.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(19)
            make.right.equalTo(arrowIcon.snp.left).offset(-8)
            make.width.equalTo(100)
            make.height.equalTo(15)
        }

        // 将 progressBar 移到中间，并且设置高度为 8
        progressBar.snp.makeConstraints { make in
            make.left.equalTo(diskIcon.snp.right).offset(12)
            make.right.equalTo(arrowIcon.snp.left).offset(-8)
            make.top.equalTo(diskNameLabel.snp.bottom).offset(8)
            make.height.equalTo(8) // 设置高度为 8
        }

        usedSpaceLabel.snp.makeConstraints { make in
            make.left.equalTo(diskIcon.snp.right).offset(12)
            make.top.equalTo(progressBar.snp.bottom).offset(8)
            make.width.equalTo(150)
            make.height.equalTo(15)
        }

        freeSpaceLabel.snp.makeConstraints { make in
            make.right.equalTo(arrowIcon.snp.left).offset(-8)
            make.top.equalTo(progressBar.snp.bottom).offset(8)
            make.width.equalTo(120)
            make.height.equalTo(15)
        }

        arrowIcon.snp.makeConstraints { make in
            make.centerY.equalTo(progressBar.snp.centerY)
            make.right.equalToSuperview().offset(-12)
            make.width.height.equalTo(20)
        }
        
        diskInfoBackView.snp.makeConstraints { make in
            make.bottom.equalTo(freeSpaceLabel.snp.bottom).offset(4)
        }
        
        self.snp.makeConstraints {make in
            make.bottom.equalTo(diskInfoBackView.snp.bottom).offset(0)
        }
    }
    
    private func setupDiskSelectConstraints() {
        diskSelectBackView.snp.makeConstraints { make in
            make.left.top.right.equalTo(0)
        }

        selectDiskImg.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.top.equalTo(9)
            make.width.height.equalTo(44)
        }

        noticeMsgLabel.snp.makeConstraints { make in
            make.left.equalTo(12)
            make.right.equalTo(-12)
            make.top.equalTo(selectDiskImg.snp.bottom).offset(8)
            make.bottom.equalTo(diskSelectBackView.snp.bottom).offset(0)
        }

        diskSelectButton.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        diskSelectBackView.snp.makeConstraints { make in
            make.bottom.equalToSuperview().offset(0)
        }
    }
    
    @objc private func selectDiskAction() {
        if let select = onSelectDiskClosure {
            select()
        }
    }
    
    public func setDiskInfo(info: LXDiskInfo) {
        let name = info.name
        if name.count > 0 {
            diskIcon.image = UIImage(named: "select_drive_icon") // 显示磁盘图标
            diskNameLabel.text = name
            
            let totalSizeString = formatBytesToGBOrTB(info.total)
            let availableSizeString = formatBytesToGBOrTB(info.available)
            let usedSizeString = formatBytesToGBOrTB(info.total - info.available)
            
            totalCapacityLabel.text = totalSizeString
            usedSpaceLabel.text = String(format: "app_filemanager_used_tip".lx_localized(), usedSizeString)
            freeSpaceLabel.text = String(format: "app_filemanager_free_tip".lx_localized(), availableSizeString)
            progressBar.progress = Float(info.total - info.available) / Float(info.total)
            
            bringSubviewToFront(diskInfoBackView)
            setupDiskInfoConstraints()
        } else {
            selectDiskImg.image = UIImage(named: "add_disk")
            noticeMsgLabel.text = info.isSourceUrl ?
            NSLocalizedString("app_album_tap_to_select_drive", comment: "") :
            NSLocalizedString("file_manager_choose_destination_data_tip", comment: "")
            bringSubviewToFront(diskSelectBackView)
            setupDiskSelectConstraints()
        }
    }
    
    // Helper method to format bytes into GB with one decimal precision
    private func formatBytesToGBOrTB(_ bytes: Int64) -> String {
        let gbSize = Double(bytes) / pow(1024, 3) // 1GB = 1024^3 bytes
        let tbSize = Double(bytes) / pow(1024, 4) // 1TB = 1024^4 bytes
        if tbSize >= 1 {
            return String(format: "%.1f TB", tbSize) // 保留1位小数
        } else {
            return String(format: "%.1f GB", gbSize)
        }
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
}
