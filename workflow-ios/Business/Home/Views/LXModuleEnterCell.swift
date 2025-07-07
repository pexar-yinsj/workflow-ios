//
//  LXModuleEnterCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/17.
//

import UIKit

class LXModuleEnterCell: UITableViewCell {

    static let identifier = "LXModuleEnterCell"
    
    private let iconImageView = UIImageView()
    private let titleLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let backgroundContainerView = UIView()
    private let labelsContainerView = UIView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        self.selectionStyle = .none
        self.backgroundColor = getLexarColor(type: .color_background0)
        setupViews()
        setupConstraints()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        backgroundContainerView.layer.cornerRadius = 16 // Set the corner radius to 16
        backgroundContainerView.clipsToBounds = true
        backgroundContainerView.backgroundColor = .white
        contentView.addSubview(backgroundContainerView)

        iconImageView.contentMode = .scaleAspectFit
        backgroundContainerView.addSubview(iconImageView)
        
        labelsContainerView.backgroundColor = .white
        backgroundContainerView.addSubview(labelsContainerView)

        titleLabel.font = UIFont.boldSystemFont(ofSize: 20)
        titleLabel.textColor = getLexarColor(type: .color_text0)
        titleLabel.numberOfLines = 0
        labelsContainerView.addSubview(titleLabel)

        descriptionLabel.font = UIFont.systemFont(ofSize: 13)
        descriptionLabel.textColor = getLexarColor(type: .color_text2)
        descriptionLabel.numberOfLines = 0
        labelsContainerView.addSubview(descriptionLabel)
    }

    private func setupConstraints() {
        backgroundContainerView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        labelsContainerView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            backgroundContainerView.heightAnchor.constraint(greaterThanOrEqualToConstant: 120), // 最小高度为 80
            backgroundContainerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            backgroundContainerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            backgroundContainerView.topAnchor.constraint(equalTo: contentView.topAnchor), // Adjusted top padding to 0
            
            iconImageView.leadingAnchor.constraint(equalTo: backgroundContainerView.leadingAnchor, constant: 20),
            iconImageView.centerYAnchor.constraint(equalTo: backgroundContainerView.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 80),
            iconImageView.heightAnchor.constraint(equalToConstant: 80),
            
            labelsContainerView.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 12),
            labelsContainerView.trailingAnchor.constraint(equalTo: backgroundContainerView.trailingAnchor, constant: -15),
            labelsContainerView.topAnchor.constraint(greaterThanOrEqualTo: backgroundContainerView.topAnchor, constant: 20),

            titleLabel.topAnchor.constraint(equalTo: labelsContainerView.topAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: labelsContainerView.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: labelsContainerView.trailingAnchor),
            
            descriptionLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            descriptionLabel.leadingAnchor.constraint(equalTo: labelsContainerView.leadingAnchor),
            descriptionLabel.trailingAnchor.constraint(equalTo: labelsContainerView.trailingAnchor),
            descriptionLabel.bottomAnchor.constraint(equalTo: labelsContainerView.bottomAnchor),
            labelsContainerView.bottomAnchor.constraint(lessThanOrEqualTo: backgroundContainerView.bottomAnchor, constant: -20),
            labelsContainerView.centerYAnchor.constraint(equalTo: backgroundContainerView.centerYAnchor),
            
            backgroundContainerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20) // Bottom padding 20
        ])
    }

    func configure(with icon: UIImage?, title: String, description: String) {
        iconImageView.image = icon
        titleLabel.text = title
        descriptionLabel.text = description
    }
}
