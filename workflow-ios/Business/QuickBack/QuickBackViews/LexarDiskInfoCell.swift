//
//  LexarDiskInfoCell.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/26.
//

import UIKit

class LexarDiskInfoCell: UITableViewCell {
    
    var onOpenFilesClosure: (() -> Void)?
    var onClearFilesClosure: (() -> Void)?
    
    private var diskInfoView = LexarDiskInfoView()
    private var containView = UIView()
    private var loadImgView: UIImageView?
        
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        createSubViews()
    }
    
    public func setDiskInfo(diskInfo : LexarDiskInfo) {
        diskInfoView.setDiskInfo(info: diskInfo)
        diskInfoView.backgroundColor = getLexarColor(type: .color_card0)
    }
    
    // 启动loading动画
    public func startLoadingAnimation()
    {
        diskInfoView.isHidden = true
        if let _ = loadImgView {
            print(message: "[loading动画] startLoadingAnimation --已经执行动画")
        } else {
            let imageNames = ["animation_loading_1", "animation_loading_2", "animation_loading_3", "animation_loading_4","animation_loading_5", "animation_loading_6","animation_loading_7", "animation_loading_8","animation_loading_9"] // Replace with your frame names
            var images = [UIImage]()
            
            for name in imageNames {
                if let img = UIImage(named: name) {
                    images.append(img)
                }
            }
            
            loadImgView = UIImageView(frame: CGRect(x: (containView.width - 48)/2, y: (containView.height - 48)/2, width: 48, height: 48))
            containView.addSubview(loadImgView!)
            loadImgView?.animationImages = images
            loadImgView?.animationDuration = 0.4 // Animation cycle duration
            loadImgView?.animationRepeatCount = 0 // Infinite loop
            containView.addSubview(imageView!)
            loadImgView?.startAnimating()
            
            print(message: "[loading动画] startLoadingAnimation")
        }
    }
    
    // 停止loading动画，并移除ImgView
    public func stopLoadingAnimation() {
        diskInfoView.isHidden = false
        if let _ = loadImgView {
            print(message: "[loading动画] stopLoadingAnimation")
        }
        
        loadImgView?.stopAnimating()
        loadImgView?.removeFromSuperview() // This removes the imageView from view hierarchy
        loadImgView = nil // Clear the imageView to release the memory
    }
    
        
    func createSubViews() {
        self.backgroundColor = getLexarColor(type: .color_card0)
        contentView.backgroundColor = getLexarColor(type: .color_card0)
        containView = UIView.init(frame: CGRectZero)
        contentView.addSubview(containView)
        containView.layer.cornerRadius = 6
        containView.layer.masksToBounds = true
        containView.backgroundColor = getLexarColor(type: .color_card0)
        containView.snp.makeConstraints { make in
            make.top.bottom.equalTo(0)
            make.left.equalTo(0)
            make.right.equalTo(-0)
        }
        
        diskInfoView = LexarDiskInfoView.init(frame: CGRectZero)
        containView.addSubview(diskInfoView)
        diskInfoView.snp.makeConstraints { make in
            make.edges.equalTo(0)
        }
        
        diskInfoView.onSelectDiskClosure = { [self] in
            if let openFiles = onOpenFilesClosure {
                openFiles()
            }
        }
        
        diskInfoView.onClearClosure = { [self] in
            if let clear = onClearFilesClosure {
                clear()
            }
        }
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        createSubViews()
    }
    
    

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

}
