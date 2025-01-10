//
//  LXCustomToast.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/30.
//

import UIKit

public class LXCustomToast: UIView {

    static let shared = LXCustomToast()

    private var messageLabel: UILabel!
    private var iconImageView: UIImageView!
    private var backgroundView: UIView!
    private var interactionBlockedView: UIView?
    private var customIndicatorView: LXCrescentActivityIndicator?

    private var isShowing = false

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

        // Icon Image View (for success/error)
        iconImageView = UIImageView()
        iconImageView.contentMode = .scaleAspectFit
        iconImageView.isHidden = true // Hide initially; only show for static icons
        backgroundView.addSubview(iconImageView)

        // Custom Indicator View (for loading animation)
        customIndicatorView = LXCrescentActivityIndicator()
        customIndicatorView?.configure(size: 32, color: .white)
        customIndicatorView?.isHidden = true // Hide initially; only show when loading
        backgroundView.addSubview(customIndicatorView!)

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
            messageLabel.leadingAnchor.constraint(equalTo: iconImageView.trailingAnchor, constant: 8),
            messageLabel.leadingAnchor.constraint(equalTo: customIndicatorView!.trailingAnchor, constant: 8),
            messageLabel.trailingAnchor.constraint(equalTo: backgroundView.trailingAnchor, constant: -8),
            messageLabel.centerYAnchor.constraint(equalTo: backgroundView.centerYAnchor)
        ])
    }

    public func show(
        message: String,
        icon: UIImage? = nil,
        isLoading: Bool = false,
        duration: TimeInterval = 2.0,
        interaction: Bool = true,
        bottomOffset: CGFloat? = nil  // Optional parameter; nil means centered
    ) {
        guard let window = getActiveWindow() else { return }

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

    private func presentToast(
        message: String,
        icon: UIImage?,
        isLoading: Bool,
        duration: TimeInterval,
        interaction: Bool,
        bottomOffset: CGFloat?
    ) {
        guard let window = getActiveWindow() else { return }

        // Set up message
        messageLabel.text = message

        // Set icon or show loading indicator
        // Set icon or show loading indicator
        if icon == nil {
            iconImageView.isHidden = true
        } else {
            iconImageView.image = icon
            iconImageView.isHidden = false
        }
        
        if isLoading {
            customIndicatorView?.isHidden = false
            customIndicatorView?.startAnimating()
        } else {
            customIndicatorView?.isHidden = true
            customIndicatorView?.stopAnimating()
        }

        if icon == nil && !isLoading {
            NSLayoutConstraint.activate([
                messageLabel.leadingAnchor.constraint(equalTo: backgroundView.leadingAnchor, constant: 8),
                messageLabel.trailingAnchor.constraint(equalTo: backgroundView.trailingAnchor, constant: -8),
                messageLabel.centerYAnchor.constraint(equalTo: backgroundView.centerYAnchor)
            ])
        }
        
        // Block interactions if needed
        if !interaction {
            setupInteractionBlocker(in: window)
        }

        // Add to window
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

        // Update the background view position
        if let offset = bottomOffset {
            backgroundView.centerYAnchor.constraint(equalTo: window.bottomAnchor, constant: -offset).isActive = true
        } else {
            backgroundView.centerYAnchor.constraint(equalTo: window.centerYAnchor).isActive = true
        }

        // Show toast with animation
        self.alpha = 0
        UIView.animate(withDuration: 0.3, animations: {
            self.alpha = 1
        }) { _ in
            // Dismiss after duration
            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                self.dismissToast()
            }
        }
    }

    private func setupInteractionBlocker(in window: UIWindow) {
        interactionBlockedView = UIView(frame: window.bounds)
        interactionBlockedView?.backgroundColor = UIColor.black.withAlphaComponent(0.1)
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

    private func getActiveWindow() -> UIWindow? {
        if #available(iOS 13.0, *) {
            return UIApplication.shared.connectedScenes
                .filter { $0.activationState == .foregroundActive }
                .compactMap { $0 as? UIWindowScene }
                .first?.windows
                .first { $0.isKeyWindow }
        } else {
            return UIApplication.shared.keyWindow
        }
    }
}

//// Custom crescent-shaped loading indicator
//class CrescentActivityIndicator: UIView {
//
//    private let shapeLayer = CAShapeLayer()
//
//    override init(frame: CGRect) {
//        super.init(frame: frame)
//        setupIndicator()
//    }
//
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        setupIndicator()
//    }
//
//    private func setupIndicator() {
//        let radius: CGFloat = 12 // Radius to match 32x32 size with padding
//        let arcCenter = CGPoint(x: 16, y: 16) // Center of the 32x32 view
//        let startAngle: CGFloat = .pi * 1.25
//        let endAngle: CGFloat = .pi * 1.75
//
//        let path = UIBezierPath(arcCenter: arcCenter, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: true)
//
//        shapeLayer.path = path.cgPath
//        shapeLayer.strokeColor = UIColor.white.cgColor
//        shapeLayer.fillColor = UIColor.clear.cgColor
//        shapeLayer.lineWidth = 3
//        shapeLayer.lineCap = .round
//
//        layer.addSublayer(shapeLayer)
//        animate()
//    }
//
//    private func animate() {
//        let rotationAnimation = CABasicAnimation(keyPath: "transform.rotation")
//        rotationAnimation.toValue = 2 * Double.pi
//        rotationAnimation.duration = 0.5
//        rotationAnimation.repeatCount = .infinity
//
//        layer.add(rotationAnimation, forKey: "rotationAnimation")
//    }
//    
//    func startAnimating() {
//        isHidden = false
//        animate()
//    }
//    
//    func stopAnimating() {
//        isHidden = true
//        layer.removeAnimation(forKey: "rotationAnimation")
//    }
//}
