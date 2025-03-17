//
//  LXHomePageTableViewCell.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/17.
//

import UIKit

class LXHomePageTableViewCell: UITableViewCell {

    static let identifier = "LXHomePageTableViewCell"
    
    private let iconImageView = UIImageView()
    private let titleLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let backgroundContainerView = UIView()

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

        titleLabel.font = UIFont.boldSystemFont(ofSize: 20)
        titleLabel.textColor = .black
        titleLabel.numberOfLines = 0
        backgroundContainerView.addSubview(titleLabel)

        descriptionLabel.font = UIFont.systemFont(ofSize: 13)
        descriptionLabel.textColor = .gray
        descriptionLabel.numberOfLines = 0
        backgroundContainerView.addSubview(descriptionLabel)
    }

    private func setupConstraints() {
        backgroundContainerView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            // Background container view constraints
            backgroundContainerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            backgroundContainerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            backgroundContainerView.topAnchor.constraint(equalTo: contentView.topAnchor), // Adjusted top padding to 0
            backgroundContainerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20), // Bottom padding 20

            // Icon constraints
            iconImageView.leadingAnchor.constraint(equalTo: backgroundContainerView.leadingAnchor, constant: 20),
//            iconImageView.topAnchor.constraint(equalTo: backgroundContainerView.topAnchor, constant: 20),
            iconImageView.centerYAnchor.constraint(equalTo: backgroundContainerView.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 80),
            iconImageView.heightAnchor.constraint(equalToConstant: 80),

            // Title label constraints
            titleLabel.topAnchor.constraint(equalTo: backgroundContainerView.topAnchor, constant: 27),
            titleLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: backgroundContainerView.trailingAnchor, constant: -15),
            
//            titleLabel.heightAnchor.constraint(equalToConstant: 25),
            
            // Description label constraints
            descriptionLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4), // 4 points below titleLabel
            descriptionLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            descriptionLabel.trailingAnchor.constraint(equalTo: backgroundContainerView.trailingAnchor, constant: -15),
            descriptionLabel.bottomAnchor.constraint(lessThanOrEqualTo: backgroundContainerView.bottomAnchor, constant: -15)
        ])
    }

    func configure(with icon: UIImage?, title: String, description: String) {
        iconImageView.image = icon
        titleLabel.text = title
        descriptionLabel.text = description
    }
}
