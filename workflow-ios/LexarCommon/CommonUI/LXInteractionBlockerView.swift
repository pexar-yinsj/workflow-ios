//
//  LXInteractionBlockerView.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/22.
//

/// 用于在屏幕上添加一个蒙层，阻止用户点击
class LXInteractionBlockerView {
    static let shared = LXInteractionBlockerView()
    private var blockerView: UIView?

    func show() {
        guard let window = UIWindow.getTopMostWindow() else { return }
        runOnMainThread { [self] in
            if blockerView == nil {
                let view = UIView(frame: window.bounds)
                view.backgroundColor = UIColor.clear
                view.isUserInteractionEnabled = true // 拦截交互
                blockerView = view
            }

            if let view = blockerView, view.superview == nil {
                window.addSubview(view)
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
                // 增加保护，最多阻止 30 秒
                self.dismiss()
            }
        }
    }

    func dismiss() {
        guard let blockerView = blockerView else { return }
        runOnMainThread {
            blockerView.removeFromSuperview()
        }
    }
}
