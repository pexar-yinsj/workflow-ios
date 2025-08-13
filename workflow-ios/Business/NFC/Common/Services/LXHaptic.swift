//
//  LXHaptic.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/4.
//

import UIKit
import AudioToolbox

enum LXHaptic {
    static func notify(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        // 在主线程触发震动
        DispatchQueue.main.async {
            // 方法 1: UIFeedbackGenerator
            let generator = UIImpactFeedbackGenerator(style: style)
            generator.impactOccurred()
            // 方法 2: 系统震动 (短震)
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        }
    }
    
    static func resultFeedback(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        DispatchQueue.main.async {
            let generator = UINotificationFeedbackGenerator()
            generator.prepare()
            generator.notificationOccurred(type)
        }
    }
}
