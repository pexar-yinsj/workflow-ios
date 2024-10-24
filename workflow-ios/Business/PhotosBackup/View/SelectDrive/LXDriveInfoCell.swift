//
//  LXDriveInfoCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/24.
//

import UIKit

class LXDriveInfoCell: UITableViewCell {
    
    var onOpenFilesClosure: (() -> Void)?
    var onClearFilesClosure: (() -> Void)?
    
    private var driveInfoView = LXDriveInfoView()
    private var containView = UIView()
    private var loadImgView: UIImageView?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createSubViews()
    }
    
    public func setDiskInfo(diskInfo: LexarDiskInfo) {
        driveInfoView.setDiskInfo(info: diskInfo)
        driveInfoView.backgroundColor = getLexarColor(type: .color_card0)
    }
    
    // 启动loading动画
//    public func startLoadingAnimation() {
//        driveInfoView.isHidden = true
//        if let _ = loadImgView {
//            print("[loading动画] startLoadingAnimation --已经执行动画")
//        } else {
//            var images = [UIImage]()
//            for i in 1...30 {
//                let imageName = "animation_loading_\(i)"
//                if let img = UIImage(named: imageName) {
//                    images.append(img)
//                }
//            }
//            loadImgView = UIImageView(frame: CGRect(x: (containView.width - 48) / 2, y: (containView.height - 48) / 2, width: 48, height: 48))
//            containView.addSubview(loadImgView!)
//            loadImgView?.animationImages = images
//            loadImgView?.animationDuration = 0.3
//            loadImgView?.animationRepeatCount = 0
//            loadImgView?.startAnimating()
//        }
//    }
    public func startLoadingAnimation() {
        driveInfoView.isHidden = true
        if let _ = loadImgView {
            print("[loading动画] startLoadingAnimation --已经执行动画")
        } else {
            var images = [UIImage]()
            for i in 1...30 {
                let imageName = "animation_loading_\(i)"
                if let img = UIImage(named: imageName) {
                    images.append(img)
                }
            }
            
            loadImgView = UIImageView()
            loadImgView?.translatesAutoresizingMaskIntoConstraints = false
            containView.addSubview(loadImgView!)
            loadImgView?.animationImages = images
            loadImgView?.animationDuration = 0.3
            loadImgView?.animationRepeatCount = 0
            
            // 使用自动布局约束 loadImgView
            loadImgView?.snp.makeConstraints { make in
                make.centerX.equalToSuperview()
                make.centerY.equalToSuperview()
                make.width.height.equalTo(48) // 固定宽高为 48
            }
            
            // 确保布局更新
            containView.layoutIfNeeded()
            
            // 启动动画
            loadImgView?.startAnimating()
        }
    }
    
    // 停止loading动画
    public func stopLoadingAnimation() {
        driveInfoView.isHidden = false
        loadImgView?.stopAnimating()
        loadImgView?.removeFromSuperview()
        loadImgView = nil
    }
    
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
//        contentView.backgroundColor = getLexarColor(type: .color_card0)
        contentView.backgroundColor = .clear
        
        containView = UIView()
        contentView.addSubview(containView)
        containView.layer.cornerRadius = 6
        containView.layer.masksToBounds = true
        containView.backgroundColor = getLexarColor(type: .color_card0)
        containView.snp.makeConstraints { make in
            make.top.bottom.equalTo(0)
            make.left.equalTo(0)
            make.right.equalTo(0)
        }
        
        driveInfoView = LXDriveInfoView()
        containView.addSubview(driveInfoView)
        driveInfoView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        driveInfoView.onSelectDiskClosure = { [self] in
            if let openFiles = onOpenFilesClosure {
                openFiles()
            }
        }
        
        driveInfoView.onClearClosure = { [self] in
            if let clear = onClearFilesClosure {
                clear()
            }
        }
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        containView.layoutIfNeeded()
        driveInfoView.layoutIfNeeded()
        self.contentView.frame.size.height = 90 // 强制设置单元格高度为 90
    }
}
