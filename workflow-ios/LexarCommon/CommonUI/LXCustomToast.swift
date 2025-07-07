//
//  LXCustomToast.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/30.
//

import UIKit

public class LXCustomToast: UIView, UIGestureRecognizerDelegate {
    
    static let shared = LXCustomToast()

    private var messageLabel: UILabel!
    private var iconImageView: UIImageView!
    private var backgroundView: UIView!
    private var interactionBlockedView: UIView?
    private var customIndicatorView: UIImageView?
    private var shouldPassThroughTouches = false // 标记 toast 下方的控件是否可以交互
    // 记录当前激活的messageLabel水平约束
    private var currentMessageLabelConstraints: [NSLayoutConstraint] = []

    private var isShowing = false
    // 供外部设置点击了背景蒙层后是否移除整个 toast
    private var isHideWhenTapped: Bool = false
    
    private override init(frame: CGRect) {
        super.init(frame: frame)
        setupToastView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupToastView()
    }

    private func setupToastView() {
        backgroundColor = .clear
        alpha = 0

        // Background View
        backgroundView = UIView()
        backgroundView.backgroundColor = UIColor.black.withAlphaComponent(0.8)
        backgroundView.layer.cornerRadius = 10
        backgroundView.clipsToBounds = true
        addSubview(backgroundView)

        // iconImageView
        iconImageView = UIImageView()
        iconImageView.contentMode = .scaleAspectFit
        iconImageView.isHidden = true
        backgroundView.addSubview(iconImageView)

        // customIndicatorView
        customIndicatorView = UIImageView()
        customIndicatorView?.isHidden = true
        customIndicatorView?.contentMode = .scaleAspectFit
        backgroundView.addSubview(customIndicatorView!)
        setupLoadingAnimation()

        // Message Label
        messageLabel = UILabel()
        messageLabel.font = UIFont.systemFont(ofSize: 15)
        messageLabel.textColor = .white
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 1
        backgroundView.addSubview(messageLabel)

        // Layout Constraints
        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        customIndicatorView?.translatesAutoresizingMaskIntoConstraints = false
        messageLabel.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            // Background view constraints
            backgroundView.centerXAnchor.constraint(equalTo: centerXAnchor),
            backgroundView.heightAnchor.constraint(equalToConstant: 48),
            backgroundView.widthAnchor.constraint(lessThanOrEqualTo: widthAnchor, multiplier: 0.8), // Limit width to 80% of the screen

            // Icon constraints
            iconImageView.leadingAnchor.constraint(equalTo: backgroundView.leadingAnchor, constant: 8),
            iconImageView.centerYAnchor.constraint(equalTo: backgroundView.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 32),
            iconImageView.heightAnchor.constraint(equalToConstant: 32),

            // Custom Indicator constraints
            customIndicatorView!.leadingAnchor.constraint(equalTo: backgroundView.leadingAnchor, constant: 8),
            customIndicatorView!.centerYAnchor.constraint(equalTo: backgroundView.centerYAnchor),
            customIndicatorView!.widthAnchor.constraint(equalToConstant: 32),
            customIndicatorView!.heightAnchor.constraint(equalToConstant: 32),

            // Message label constraints
            messageLabel.centerYAnchor.constraint(equalTo: backgroundView.centerYAnchor),
        ])
    }
    
    /// 重写 hitTest 方法确保部分场景手势可以穿透
    public override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if shouldPassThroughTouches {
            if isHideWhenTapped {
                // 点击了背景蒙层，移除整个 toast
                DispatchQueue.main.async {
                    self.dismissToast()
                }
            }
            return nil // 返回 nil 表示触摸事件传递到下层视图
        } else {
            return super.hitTest(point, with: event)
        }
    }

    public func show(
        message: String,
        icon: UIImage? = nil,
        isLoading: Bool = false,
        duration: TimeInterval = 2.0,
        interaction: Bool = true,
        isHideWhenTapped: Bool = false,
        bottomOffset: CGFloat? = nil  // Optional parameter; nil means centered
    ) {
        guard let window = UIWindow.getTopMostWindow() else {
            return
        }
        
        self.isHideWhenTapped = isHideWhenTapped

        // Dismiss any current toast if showing
        if isShowing {
            dismissToast { [weak self] in
                self?.presentToast(
                    message: message,
                    icon: icon,
                    isLoading: isLoading,
                    duration: duration,
                    interaction: interaction,
                    bottomOffset: bottomOffset
                )
            }
        } else {
            presentToast(
                message: message,
                icon: icon,
                isLoading: isLoading,
                duration: duration,
                interaction: interaction,
                bottomOffset: bottomOffset
            )
        }
    }

    public func hide(timeInterval: TimeInterval = 0.3) {
        UIView.animate(withDuration: timeInterval, animations: {
            self.alpha = 0
        }) { _ in
            self.isShowing = false
            self.removeFromSuperview()
            self.interactionBlockedView?.removeFromSuperview()
            self.interactionBlockedView = nil
        }
    }
    
    private func presentToast(
        message: String,
        icon: UIImage?,
        isLoading: Bool,
        duration: TimeInterval,
        interaction: Bool,
        bottomOffset: CGFloat?
    ) {
        guard let window = UIWindow.getTopMostWindow() else { return }
        // 首先移除之前已激活的 messageLabel 水平方向约束（如果有）
        NSLayoutConstraint.deactivate(currentMessageLabelConstraints)
        currentMessageLabelConstraints.removeAll()
        
        messageLabel.text = message
        if icon == nil {
            iconImageView.isHidden = true
        } else {
            iconImageView.image = icon
            iconImageView.isHidden = false
            let leading = messageLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 8)
            let trailing = messageLabel.trailingAnchor.constraint(equalTo: backgroundView.trailingAnchor, constant: -8)
            currentMessageLabelConstraints.append(contentsOf: [leading, trailing])
        }
        
        if isLoading {
            customIndicatorView?.isHidden = false
            let leading = messageLabel.leadingAnchor.constraint(equalTo: customIndicatorView?.trailingAnchor ?? backgroundView.leadingAnchor, constant: 8)
            let trailing = messageLabel.trailingAnchor.constraint(equalTo: backgroundView.trailingAnchor, constant: -8)
            currentMessageLabelConstraints.append(contentsOf: [leading, trailing])
            self.startLoading()
        } else {
            customIndicatorView?.isHidden = true
            self.stopLoading()
        }

        if icon == nil && !isLoading {
            let leading = messageLabel.leadingAnchor.constraint(equalTo: backgroundView.leadingAnchor, constant: 8)
            let trailing = messageLabel.trailingAnchor.constraint(equalTo: backgroundView.trailingAnchor, constant: -8)
            currentMessageLabelConstraints.append(contentsOf: [leading, trailing])
        }
        NSLayoutConstraint.activate(currentMessageLabelConstraints)
        
        if !interaction {
            setupInteractionBlocker(in: window)
            shouldPassThroughTouches = false
        } else {
            interactionBlockedView?.removeFromSuperview()
            shouldPassThroughTouches = true
        }

        if !isShowing {
            window.addSubview(self)
            translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                self.leadingAnchor.constraint(equalTo: window.leadingAnchor),
                self.trailingAnchor.constraint(equalTo: window.trailingAnchor),
                self.topAnchor.constraint(equalTo: window.topAnchor),
                self.bottomAnchor.constraint(equalTo: window.bottomAnchor)
            ])
            isShowing = true
        }

        if let offset = bottomOffset {
            backgroundView.centerYAnchor.constraint(equalTo: window.bottomAnchor, constant: -offset).isActive = true
        } else {
            backgroundView.centerYAnchor.constraint(equalTo: window.centerYAnchor).isActive = true
        }

        self.alpha = 0
        UIView.animate(withDuration: 0.3, animations: {
            self.alpha = 1
        }) { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                self.dismissToast()
            }
        }
    }
    
    private func setupLoadingAnimation() {
        var animationImages: [UIImage] = []
        
        for i in 1...26 {
            guard let image = UIImage(named: "toast_loading_\(i).png") else {
                continue
            }
            animationImages.append(image)
        }
        
        if !animationImages.isEmpty {
            customIndicatorView?.animationImages = animationImages
            customIndicatorView?.animationDuration = 0.7 // Set animation duration
        } else {
            print("No images found for the animation!")
        }
    }
    
    private func startLoading() {
        // 确保 frame 设置正确
        if self.superview != nil {
            self.frame = self.superview?.bounds ?? .zero
        }
        
        guard let animationImages = customIndicatorView?.animationImages, !animationImages.isEmpty else {
            print("Cannot start loading animation: No animation images set.")
            return
        }
        
        customIndicatorView?.startAnimating()
    }
    
    private func stopLoading() {
        customIndicatorView?.stopAnimating()
    }

    private func setupInteractionBlocker(in window: UIWindow) {
        interactionBlockedView = UIView(frame: window.bounds)
        interactionBlockedView?.backgroundColor = getLexarColor(type: .color_view_clear)
        interactionBlockedView?.isUserInteractionEnabled = true
        window.addSubview(interactionBlockedView!)
    }

    private func dismissToast(completion: (() -> Void)? = nil) {
        // Hide toast with animation
        UIView.animate(withDuration: 0.3, animations: {
            self.alpha = 0
        }) { _ in
            self.isShowing = false
            self.removeFromSuperview()
            self.interactionBlockedView?.removeFromSuperview()
            self.interactionBlockedView = nil
            completion?()
        }
    }
}
