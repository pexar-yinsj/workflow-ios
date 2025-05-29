//
//  LXDebugger.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/27.
//

import UIKit

#if canImport(UIKit)
final class LXDebugger: NSObject, UIDocumentPickerDelegate {

    static let shared = LXDebugger()
    private var tapCount = 0
    private var lastTapTime: TimeInterval = 0

    private override init() {}

    public func setup() {
        guard isDebugOrTestFlight(), let window = UIWindow.getTopMostWindow() else { return }
        
        let enviromentSwitchTap = UITapGestureRecognizer(target: self, action: #selector(handleEnviromentSwitchTap))
        enviromentSwitchTap.numberOfTouchesRequired = 3
        enviromentSwitchTap.numberOfTapsRequired = 1
        
        let exportLocalLogTap = UITapGestureRecognizer(target: self, action: #selector(handleExportLogTap))
        exportLocalLogTap.numberOfTouchesRequired = 4
        exportLocalLogTap.numberOfTapsRequired = 1
        
        window.addGestureRecognizer(enviromentSwitchTap)
        window.addGestureRecognizer(exportLocalLogTap)
    }

    // 切换正式环境和生成环境
    @objc private func handleEnviromentSwitchTap() {
        let currentTime = Date().timeIntervalSince1970
        if currentTime - lastTapTime > 2 { // 超过2秒清零
            tapCount = 0
        }
        lastTapTime = currentTime

        tapCount += 1
        print("lexar ========== tapCount = \(tapCount)")

        if tapCount >= 8 {  // 2秒内3指点击 8 次就会弹出
            tapCount = 0
            showEnvironmentSwitcher()
        }
    }
    
    // 展示本地日志
    @objc private func handleExportLogTap() {
        let currentTime = Date().timeIntervalSince1970
        if currentTime - lastTapTime > 2 { // 超过2秒清零
            tapCount = 0
        }
        lastTapTime = currentTime

        tapCount += 1
        print("lexar ========== tapCount = \(tapCount)")

        if tapCount >= 8 {  // 2秒内4指点击 8 次就会弹出
            tapCount = 0
            exportLog()
        }
    }

    private func showEnvironmentSwitcher() {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let topWindow = windowScene.windows.first(where: { $0.isKeyWindow }) {
            var topController = topWindow.rootViewController
            while let presentedViewController = topController?.presentedViewController {
                topController = presentedViewController
            }
            
            let alert =  UIAlertController(title: "切换环境", message: nil, preferredStyle: .alert)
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
    
    private func exportLog() {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let topWindow = windowScene.windows.first(where: { $0.isKeyWindow }) {
            var topController = topWindow.rootViewController
            while let presentedViewController = topController?.presentedViewController {
                topController = presentedViewController
            }
            
            // 获取当前日志文件的路径
            let logFileURL = LXLogger.getLogFileURL()
            
            // 目标路径：复制到 Documents 或 tmp
            let fileManager = FileManager.default
            let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
            let targetURL = documentsURL.appendingPathComponent(logFileURL.lastPathComponent)
            if fileManager.fileExists(atPath: targetURL.path) {
                try? fileManager.removeItem(at: targetURL)
            }
            
            // 拷贝文件
            do {
                try fileManager.copyItem(at: logFileURL, to: targetURL)
                // 确认文件存在
                guard fileManager.fileExists(atPath: targetURL.path) else {
                    print("文件拷贝失败或不存在")
                    return
                }
                
                let documentPicker = UIDocumentPickerViewController(forExporting: [targetURL], asCopy: true)
                documentPicker.delegate = self
                documentPicker.modalPresentationStyle = .formSheet
                topController?.present(documentPicker, animated: true, completion: nil)
            } catch {
                print("❌ 拷贝文件失败: \(error.localizedDescription)")
            }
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
