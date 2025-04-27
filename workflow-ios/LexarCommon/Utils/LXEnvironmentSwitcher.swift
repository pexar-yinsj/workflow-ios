//
//  LXEnvironmentSwitcher.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/27.
//

import UIKit

#if canImport(UIKit)
final class LXEnvironmentSwitcher {

    static let shared = LXEnvironmentSwitcher()
    private var tapCount = 0
    private var lastTapTime: TimeInterval = 0

    private init() {}

    public func setup() {
        guard let window = UIWindow.getTopMostWindow(), isDebugOrTestFlight() else { return }
        let tripleTap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        tripleTap.numberOfTouchesRequired = 3
        tripleTap.numberOfTapsRequired = 1
        window.addGestureRecognizer(tripleTap)
    }

    @objc private func handleTap() {
        let currentTime = Date().timeIntervalSince1970
        if currentTime - lastTapTime > 2 { // 超过2秒清零
            tapCount = 0
        }
        lastTapTime = currentTime

        tapCount += 1
        print("lexar ========== tapCount = \(tapCount)")

        if tapCount >= 8 {  // 2秒内点击 8 次就会弹出
            tapCount = 0
            showEnvironmentSwitcher()
        }
    }

    private func showEnvironmentSwitcher() {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let topWindow = windowScene.windows.first(where: { $0.isKeyWindow }) {
            var topController = topWindow.rootViewController
            while let presentedViewController = topController?.presentedViewController {
                topController = presentedViewController
            }
            
            var alert =  UIAlertController(title: "切换环境", message: nil, preferredStyle: .alert)
            if LXAPIConstants.baseURL == LXAppBaseURL.lx_test {
                alert.title = "当前环境为测试环境，切换到生产环境"
                alert.message = "注意：切换后 App 会退出，重启后生产环境生效！！！"
                alert.addAction(UIAlertAction(title: "立即切换", style: .default, handler: { _ in
                    LXAPIConstants.switchToEnvironment(LXAppBaseURL.lx_production)
                }))
            } else {
                alert.title = "当前环境为生产环境，切换到测试环境"
                alert.message = "注意：切换后 App 会退出，重启后测试环境生效！！！"
                alert.addAction(UIAlertAction(title: "立即切换", style: .default, handler: { _ in
                    LXAPIConstants.switchToEnvironment(LXAppBaseURL.lx_test)
                }))
            }
            alert.addAction(UIAlertAction(title: "暂时不切换", style: .cancel))
            topController?.present(alert, animated: true)
        }
    }
    
    /// 判断是那种类型的包（Debug、Testflight、Release）
    private func isDebugOrTestFlight() -> Bool {
#if DEBUG
        return true
#else
        if LXAPIConstants.environment == .testflight {
            // TestFlight 包
            return true
        }
        return false
#endif
    }
}
#endif
