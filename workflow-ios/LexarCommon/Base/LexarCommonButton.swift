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

enum buttonStatusType {
    case s_default
    case s_pressed
    case s_disabled
}



extension UIButton {
    
    internal func createLexarCommonButton(cate: buttonCategory, sizeType: buttonSizeType) -> UIButton {
        let button = UIButton()
        var frame = CGRectZero
        
        
        
        
        return button
    }
    
    
    
    
}
