//
//  LXListEmptyView.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/5.
//

import UIKit
import SnapKit

class LXListEmptyView: UIView {
    
    private let emptyImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "empty_list_page_img") // Ensure this image is added to your assets
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private let messageLabel: UILabel = {
        let label = UILabel()
        label.text = "app_album_empty_tip".lx_localized() // Customize this text as needed
        label.font = UIFont.systemFont(ofSize: 15)
        label.textColor = getLexarColor(type:.color_text3)
        label.textAlignment = .center
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    private func setupView() {
        self.addSubview(emptyImageView)
        self.addSubview(messageLabel)
        
        emptyImageView.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview().offset(-20)
            make.width.equalTo(200)
            make.height.equalTo(120)
        }
        
        messageLabel.snp.makeConstraints { make in
            make.top.equalTo(emptyImageView.snp.bottom).offset(16)
            make.height.equalTo(20)
            make.centerX.equalToSuperview()
        }
    }
}
