//
//  LXActionSheetVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

import UIKit
import SnapKit

enum LXActionSheetTopViewType {
    case k_none                  // 不显示头部 TopView
    case k_close                 // 头部 TopView 左侧空白，右侧为 close Button
    case k_title_close           // 头部 TopView 左侧为 title 右侧为 close Button
}

class LXActionSheetVC: UIViewController, UIGestureRecognizerDelegate {

    // MARK: - Properties
    var clickedTopCloseButtonClosure: (() -> Void)?    // 可选，供外部设置点击了头部右侧 close button 的回调
    var clickedBackTransparentViewClosure: (() -> Void)?    // 可选，供外部设置点击了背景蒙层的回调
    private let topViewType: LXActionSheetTopViewType
    private let topTitleText: String
    private let customContentView: UIView
    
    // 供外部更新边框
    var backgroundColor: UIColor = getLexarColor(type:.color_card0) {
        didSet {
            headerView.backgroundColor = backgroundColor
            backgroundView.backgroundColor = backgroundColor
            containerView.backgroundColor = backgroundColor
        }
    }
    
    // MARK: - UI Components
    private let transparentView = UIView()  // 背景蒙层
    private let backgroundView = UIView()
    private let containerView = UIView()
    
    // headerView
    private let headerView: UIView = {
        let headerView = UIView(frame: .zero)
        return headerView
    }()
    
    // topTitleLabel
    private let topTitleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        label.textAlignment = .left
        label.textColor = getLexarColor(type:.color_text0)
        return label
    }()
    
    // topCloseButton
    private let topCloseButton: UIButton = {
        let button = UIButton()
        button.setImage(UIImage(named: "action_sheet_close"), for: .normal)
        return button
    }()

    // MARK: - Init

    /**
     提供外部展示 LXActionSheetVC 的接口

      - Parameters:
         - customContentView: 自定义的内容 view（从头部 headerView bootom 开始至底部安全区域的 top 的区域，安全区域部分已处理）
         - topViewType: 头部 header view 的样式
         - topTitleText: 头部 header view 中的 title
     */
    init(
        customContentView: UIView,
        topViewType: LXActionSheetTopViewType = .k_none,
        topTitleText: String = ""
    ) {
        self.topViewType = topViewType
        self.topTitleText = topTitleText
        self.customContentView = customContentView

        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.setupUI()
        }
    }

    // MARK: - Public Methods
    
    // 动画隐藏 ActionSheetVC
    public func dismissAnimate(_ completion: (() -> Void)? = nil) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            UIView.animate(withDuration: 0.3, animations: {
                self.backgroundView.transform = CGAffineTransform(translationX: 0, y: kScreenHeight)  // 回到原位
            }, completion: { _ in
                self.dismiss(animated: false)
                completion?()
            })
        }
    }
    
    
    // MARK: - Private Methods
    
    private func setupUI() {
        view.backgroundColor = .clear
        
        transparentView.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        view.addSubview(transparentView)
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(tapTransparentView))
        tapGesture.delegate = self
        transparentView.addGestureRecognizer(tapGesture)
        transparentView.snp.makeConstraints { $0.edges.equalToSuperview() }
        
        // backgroundView 与 containerView 区别仅在于 containerView 距离 backgroundView 底部高度为安全距离
        backgroundView.layer.cornerRadius = 16
        backgroundView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        backgroundView.clipsToBounds = true
        transparentView.addSubview(backgroundView)
        backgroundView.snp.makeConstraints { make in
            make.left.right.equalToSuperview()
        }
        
        // containerView 用来展示 sheet 的 container view
        containerView.layer.cornerRadius = 16
        containerView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        containerView.clipsToBounds = true
        backgroundView.addSubview(containerView)
        containerView.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview()
        }

        // 添加头部的视图
        addHeaderView()
        // 添加自定义内容视图
        addCustomContentView()
        
        // 更新整体的高度
        containerView.snp.makeConstraints { make in
            make.bottom.equalTo(self.customContentView.snp.bottom)
        }
        
        let bottomInset = view.safeAreaInsets.bottom > 0 ? view.safeAreaInsets.bottom : 34 // 使用 safeAreaInsets.bottom 作为底部间距，确保添加上来的的子控件不会遮挡安全区域
        backgroundView.snp.makeConstraints { make in
            make.bottom.equalTo(containerView.snp.bottom).offset(bottomInset)
        }
        self.backgroundView.transform = CGAffineTransform(translationX: 0, y: kScreenHeight) // 起始位置
        
        view.layoutIfNeeded()
        self.showAnimate()
    }

    // 添加头部的 header view
    private func addHeaderView () {
        containerView.addSubview(headerView)
        headerView.snp.makeConstraints { make in
            make.top.left.right.equalTo(0)
        }
        
        topTitleLabel.isHidden = true
        topCloseButton.isHidden = true
        
        let addTopCloseButton = { [weak self] in
            guard let self = self, self.topCloseButton.superview == nil else { return }
            self.topCloseButton.isHidden = false
            self.headerView.addSubview(self.topCloseButton)
            self.topCloseButton.addTarget(self, action: #selector(clickedCloseButton), for: .touchUpInside)
            self.topCloseButton.snp.makeConstraints { make in
                make.top.equalTo(24)
                make.right.equalTo(-24)
                make.width.height.equalTo(28)
            }
        }
        
        let addTopTitleLabel = { [weak self] in
            guard let self = self, self.topTitleLabel.superview == nil else { return }
            topTitleLabel.isHidden = false
            headerView.addSubview(topTitleLabel)
            topTitleLabel.text = self.topTitleText
            topTitleLabel.snp.makeConstraints { make in
                make.top.left.equalTo(24)
                make.right.equalTo(-24 - 28 - 10)
            }
        }
        
        switch self.topViewType {
        case .k_none:
            headerView.snp.makeConstraints { make in
                make.width.height.equalTo(0)
            }
            break
        case .k_close:
            addTopCloseButton()
            headerView.snp.makeConstraints { make in
                make.bottom.equalTo(self.topCloseButton.snp.bottom)
            }
            break
        case .k_title_close:
            addTopTitleLabel()
            addTopCloseButton()
            headerView.snp.makeConstraints { make in
                make.bottom.equalTo(self.topTitleLabel.snp.bottom)
            }
            break
        }
    }

    private func addCustomContentView () {
        containerView.addSubview(self.customContentView)
        self.customContentView.snp.makeConstraints { make in
            make.top.equalTo(headerView.snp.bottom)
            make.left.right.equalTo(0)
        }
    }
    
    // 动画展示 ActionSheetVC
    private func showAnimate() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            UIView.animate(withDuration: 0.3) {
                self.backgroundView.transform = CGAffineTransform(translationX: 0, y: self.view.bounds.height - self.backgroundView.height)
            }
        }
    }
    
    // MARK: - Actions
    
    // 点击了头部右侧的 close button
    @objc public func clickedCloseButton() {
        guard let closure = clickedTopCloseButtonClosure else {
            // 如果没有设置点击头部的回调，默认就是将 action sheet 收起
            self.dismissAnimate()
            return
        }
        closure()
    }
    
    // 点击了背景蒙层
    @objc private func tapTransparentView() {
        if let clickedBackTransparentViewClosure = clickedBackTransparentViewClosure {
            clickedBackTransparentViewClosure()
        } else {
            // 如果外部没有设置点击蒙层的回调则默认隐藏整个弹窗
            self.dismissAnimate()
        }
    }
    
    // MARK: - UIGestureRecognizerDelegate
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        // 如果点击发生在 transparentView 子视图上，返回 false 表示不响应
        if let view = touch.view,
           view != transparentView,
           transparentView.subviews.contains(view) || view.isDescendant(of: transparentView) {
            return false
        }
        return true
    }
}
