//
//  UIColor+LXUIKit.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/3.
//

import UIKit

extension UIColor {
    /// 传入一个16进制的字符串，返回该16进制代表的颜色（默认alpha位1）
        ///
        /// - Parameter hexString: 代表颜色的16进制字符串
        /// - Returns: 该16进制表示的颜色
        static func colorWith(hexString: String) -> UIColor {
            return UIColor.colorWith(hexString: hexString, alpha: 1.0)
        }
        
        /// 传入一个16进制的字符串，返回该16进制代表的颜色
        ///
        /// - Parameter hexString: 代表颜色的16进制字符串,支持@“#123456”、 @“0X123456”、 @“123456”三种格式
        ///   - alpha: 颜色的透明度
        /// - Returns: 该16进制表示的颜色
        
        static func colorWith(hexString: String, alpha: CGFloat) -> UIColor {
            let hexInt = Int(hexString.replacingOccurrences(of: "#", with: ""), radix: 16) ?? 0
                    
            let red = CGFloat((hexInt & 0xFF0000) >> 16) / 255.0
            let green = CGFloat((hexInt & 0x00FF00) >> 8) / 255.0
            let blue = CGFloat(hexInt & 0x0000FF) / 255.0
            
            return UIColor(red: red, green: green, blue: blue, alpha: alpha)
        }
}
