//
//  LexarProgressView.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/30.
//

import UIKit

class LexarProgressView: UIView {

    private let backgroundView = UIView() // Background for track
    private let gradientLayer = CAGradientLayer() // Gradient for progress
    private let maskLayer = CALayer() // Mask for progress

    private var lastUpdateTime: TimeInterval = 0 // 用于限制更新频率
    private let updateInterval: TimeInterval = 0.1 // 最小更新间隔（单位：秒）
    private var lastProgress: Float = 0 // 上一次更新的 progress 值
    private let progressThreshold: Float = 0.01 // 最小变化阈值

    // Progress value, from 0.0 to 1.0
    public var progress: Float = 0 {
        didSet {
            // 限制更新频率和最小变化值
            let currentTime = CACurrentMediaTime()
            if abs(progress - lastProgress) >= progressThreshold || currentTime - lastUpdateTime >= updateInterval {
                lastUpdateTime = currentTime
                lastProgress = progress
                updateProgress()
            }
        }
    }

    // Gradient colors for the progress view
    public var progressColors: [UIColor] = [] {
        didSet {
            updateGradientColors()
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }

    private func setupView() {
        // Setup background view (track)
        backgroundView.backgroundColor = UIColor.lightGray.withAlphaComponent(0.5)
        backgroundView.layer.cornerRadius = 4
        backgroundView.clipsToBounds = true
        addSubview(backgroundView)

        // Setup gradient layer for progress
        gradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
        gradientLayer.endPoint = CGPoint(x: 1, y: 0.5)
        gradientLayer.cornerRadius = 4
        gradientLayer.mask = maskLayer
        backgroundView.layer.addSublayer(gradientLayer)

        // Configure layout
        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            backgroundView.leadingAnchor.constraint(equalTo: leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: trailingAnchor),
            backgroundView.topAnchor.constraint(equalTo: topAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        updateGradientColors()
    }

    private func updateProgress() {
        // Update mask layer size based on progress
        let width = bounds.width * CGFloat(progress)
        maskLayer.frame = CGRect(x: 0, y: 0, width: width, height: bounds.height)
    }

    private func updateGradientColors() {
        guard !progressColors.isEmpty else {
            gradientLayer.colors = [UIColor.systemBlue.cgColor]
            return
        }
        gradientLayer.colors = progressColors.map { $0.cgColor }
        gradientLayer.frame = bounds // Ensure gradient layer matches bounds
        maskLayer.frame = CGRect(x: 0, y: 0, width: bounds.width * CGFloat(progress), height: bounds.height)
        maskLayer.backgroundColor = UIColor.black.cgColor // Ensure mask visibility
        gradientLayer.mask = maskLayer // Apply mask
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Ensure layers match the current view size
        backgroundView.layer.cornerRadius = bounds.height / 2
        gradientLayer.frame = backgroundView.bounds
        maskLayer.cornerRadius = bounds.height / 2
        updateProgress()
    }
}
