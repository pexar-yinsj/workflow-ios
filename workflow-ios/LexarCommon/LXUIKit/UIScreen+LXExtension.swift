//
//  UIScreen+LXExtension.swift
//  workflow-ios
//
//  Created by Lexar on 2025/7/3.
//

import UIKit

extension UIScreen {
    /// 判断当前屏幕是否处于缩放模式（Display Zoom）
    var isZoomedMode: Bool {
        return nativeScale > scale
    }
}
