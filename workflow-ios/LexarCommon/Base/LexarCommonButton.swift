//
//  LexarCommonButton.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/22.
//

import Foundation

enum buttonCategory {
    case primary_standard
    case primary_secondary
    case primary_link
    case circle_standard
    case circle_secondary
    case circle_link
    
}

enum buttonSizeType {
    case s_large
    case s_medium
    case s_small
}

private func getFontWithButtonSizeTypeForStandard(st: buttonSizeType) -> UIFont {
    var font = getLexarFont(type: .font_body_semibold2)
    if st == .s_large {
        font = getLexarFont(type: .font_body_semibold1)
    }
    return font
}

private func getHeightWithButtonSizeTypeForStandard(st: buttonSizeType) -> CGFloat {
    var height = 28.0
    if st == .s_large {
        height = 52.0
    }
    if st == .s_medium {
        height = 40.0
    }
    return height
}

internal func getLexarStandardButton(title: String, sizeType: buttonSizeType) -> UIButton {
    let button = UIButton()
    let height = getHeightWithButtonSizeTypeForStandard(st: sizeType)
    let font = getFontWithButtonSizeTypeForStandard(st: sizeType)
    let color = getLexarColor(type: .color_text0)
    
    button.setTitle(title, for: .normal)
    button.setTitleColor(getLexarColor(type: .color_boarder0), for: .normal)
    button.titleLabel?.font = font
    button.backgroundColor = color
    button.frame.size.height = height
    
    return button
}

extension UIButton {
    
    
    
    
    
    internal func getLexarSmallButton(title: String, cate: buttonCategory, sizeType: buttonSizeType) -> UIButton {
        var button = UIButton()
        var height = 28.0 // 默认Small Default
        
        var font = getLexarFont(type: .font_body_semibold2) // 默认Small Default
        
        var color = getLexarColor(type: .color_text0) // 默认Small Default
        
        if cate == .primary_standard {
            switch sizeType {
            case .s_large:
                var height = 52
                var font = getLexarFont(type: .font_body_semibold1)
                break
            case  .s_medium:
                var height = 40
                var font = getLexarFont(type: .font_body_semibold2)
                break
            default: break
                
            }
        }
            
            button.setTitle(title, for: .normal)
            button.setTitleColor(getLexarColor(type: .color_boarder0), for: .normal)
            button.titleLabel?.font = font
            button.backgroundColor = color
            button.frame.size.height = height
            
            return button
        }
            
}
