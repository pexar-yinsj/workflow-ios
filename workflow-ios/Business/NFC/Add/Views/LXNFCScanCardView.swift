//
//  LXNFCScanCardView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/20.
//

import UIKit
import Lottie

class LXNFCScanCardView: UIView {
    
    // MARK: - Properties
    var clickStartScanClosure: (() -> Void)?

    // MARK: - UI Elements

    // 背景的 scrollview
    private let backScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.isScrollEnabled = true
        return scrollView
    }()
    
    // content view
    private let contentView: UIView = {
        let contentView = UIView()
        return contentView
    }()
    
    // 标题 Label
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.font = UIFont.systemFont(ofSize: 25, weight: .semibold)
        label.textAlignment = .center
        label.textColor = getLexarColor(type:.color_text0)
        return label
    }()
    
    // 动画
    private let animationView: LottieAnimationView = {
        // 加载本地 JSON 动画
        let animationView = LottieAnimationView(name: "nfc_scan_animation")
        animationView.loopMode = .loop
        animationView.contentMode = .scaleAspectFit
        return animationView
    }()
    
    // MARK: - Life Cycle
    
    // MARK: - Life Cycle
    
    init(frame: CGRect, hideScanBtn: Bool = false) {
        super.init(frame: frame)
        setupUI(hideScanBtn: hideScanBtn)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    deinit {
        animationView.stop()
    }
    
    // MARK: - Private Methods
    private func setupUI(hideScanBtn: Bool = false) {
        self.backgroundColor = getLexarColor(type: .color_background0)
        self.addSubview(backScrollView)
        backScrollView.addSubview(contentView)
        contentView.addSubview(animationView)
        contentView.addSubview(titleLabel)
        
        backScrollView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalToSuperview().inset(100)
        }
        
        contentView.snp.makeConstraints { make in
            make.edges.equalTo(backScrollView.contentLayoutGuide)
            make.width.equalTo(backScrollView.frameLayoutGuide) // 横向不滚动
        }
        
        titleLabel.text = hideScanBtn ? "app_nfc_fail_to_read_desc".lx_localized() : "app_nfc_tap_guide".lx_localized()
        titleLabel.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(0)
            make.left.equalToSuperview().offset(24)
            make.right.equalToSuperview().offset(-24)
        }
        
        animationView.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(20)
            make.height.width.equalTo(280)
            make.centerX.equalToSuperview()
        }
        
        contentView.snp.makeConstraints { make in
            make.bottom.equalTo(animationView.snp.bottom).offset(20)
        }
        
        if !hideScanBtn {
            let nextButton = LXEntityButton(title: "app_nfc_start_scan".lx_localized(), actionHandler: { [weak self] button in
                guard let self = self else { return }
                self.startScan()
            })
            nextButton.entityButtonType = .black_gray
            nextButton.isEnabled = true
            self.addSubview(nextButton)
            nextButton.layer.zPosition = 1000
            nextButton.snp.makeConstraints { make in
                make.leading.equalToSuperview().offset(24)
                make.trailing.equalToSuperview().inset(24)
                make.bottom.equalToSuperview().offset(-34)
            }
        }
        
        animationView.play()
        self.layoutIfNeeded()
    }
    
    // MARK: - Actions & Notifications
    
    // 点击了 Start Scan
    private func startScan() {
        clickStartScanClosure?()
        animationView.play()
    }
}
