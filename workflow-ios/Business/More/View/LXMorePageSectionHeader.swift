//
//  LXMorePageSectionHeader.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/22.
//

import UIKit
import SnapKit

class LXMorePageSectionHeader: UITableViewHeaderFooterView {
    static let reuseIdentifier = "LXMorePageSectionHeader"
    
    private var titleLabel = UILabel()
    
    override init(reuseIdentifier: String?) {
        super.init(reuseIdentifier: reuseIdentifier)
        setupView()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupView() {
        contentView.backgroundColor = getLexarColor(type: .color_background0)

        titleLabel.backgroundColor = getLexarColor(type: .color_background0)
        titleLabel.textColor = getLexarColor(type:.color_text3)
        titleLabel.font = UIFont.systemFont(ofSize: 13, weight: .medium)
        titleLabel.textAlignment = .left
        titleLabel.numberOfLines = 0
        titleLabel.lineBreakMode = .byWordWrapping
        titleLabel.adjustsFontSizeToFitWidth = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(titleLabel)
        
        updateUIConstraints()
    }
    
    private func updateUIConstraints () {
        titleLabel.snp.makeConstraints { make in
            make.top.left.right.equalTo(0)
        }
        
        contentView.snp.makeConstraints { make in
            make.bottom .equalTo(titleLabel.snp.bottom).offset(12)
        }
    }
    
    func configSectionHeaderWithTitle (title: String?) {
        guard let text = title else { return }
        titleLabel.text = text.lx_localized()
        updateUIConstraints()
    }
}
