//
//  LXActivityIndicator.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/19.
//

import UIKit

final class LXActivityIndicator {

    static let shared = LXActivityIndicator()

    private var activityIndicator: UIActivityIndicatorView?
    private var backgroundView: UIView?

    private init() {}

    var isShowing: Bool {
        return backgroundView != nil
    }
    
    func show() {
        runOnMainThread { [self] in
            // 如果已经存在，先隐藏
            if backgroundView != nil || activityIndicator != nil {
                hide()
            }

            guard let window = UIWindow.getTopMostWindow() else { return }

            let bgView = UIView()
            bgView.backgroundColor = UIColor(white: 0, alpha: 0.5)
            window.addSubview(bgView)
            bgView.snp.makeConstraints { make in
                make.edges.equalToSuperview()
            }

            let indicator = UIActivityIndicatorView(style: .large)
            indicator.color = .white
            indicator.hidesWhenStopped = true
            indicator.startAnimating()
            bgView.addSubview(indicator)
            indicator.snp.makeConstraints { make in
                make.center.equalToSuperview()
            }

            // 保存引用
            activityIndicator = indicator
            backgroundView = bgView
        }
    }

    func hide() {
        runOnMainThread { [self] in
            activityIndicator?.stopAnimating()
            activityIndicator?.removeFromSuperview()
            backgroundView?.removeFromSuperview()

            activityIndicator = nil
            backgroundView = nil
        }
    }
}
