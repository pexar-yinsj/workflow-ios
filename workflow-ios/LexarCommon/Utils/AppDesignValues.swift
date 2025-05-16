//
//  AppDesignValues.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/7/19.
//

import UIKit
import Foundation

enum Brightness {
    case light
    case dark
}

enum LexarColorType {
    // text color
    case color_text0
    case color_text1
    case color_text2
    case color_text3
    case color_text4
    // layer color
    case color_disabled0
    case color_boarder0
    case color_divider0
    case color_background0
    case color_background1
    case color_shadow0
    case color_card0
    // tips color
    case color_success_hover
    case color_success_active
    case color_success_disabled
    
    case color_danger_default
    case color_danger_hover
    case color_danger_active
    case color_danger_disabled
    
    case color_warning_hover
    case color_warning_active
    case color_warning_disabled
    
    case color_link_default
    case color_link_hover
    case color_link_active
    case color_link_visited
    
    case color_btn_pressed
    
    case color_view_clear
    
    case color_label_tertiary
    
    case color_primary_default
    
    case color_guide_title
    
    case color_page_control
    case color_success_default
    
    
}
// light brightness
func getLexarColor(type: LexarColorType) -> UIColor {
    var color = UIColor.white
    switch type {
    case .color_text0:
        color = kHexColor("#000000")
        break
    case .color_text1:
        color = kHexColor("#3A3A3A")
        break
    case .color_text2:
        color = kHexColor("#747474")
        break
    case .color_text3:
        color = kHexColor("#ADADAD")
        break
    case .color_text4:
        color = kHexColor("#8B8B8B")
        break
    case .color_disabled0:
        color = kHexColor("#B0B0B0")
        break
    case .color_divider0:
        color = kHexColor("#EDEDED")
        break
    case .color_boarder0:
        color = kHexColor("#E6E6E6")
        break
    case .color_background0:
        color = kHexColor("#F7F7F7")
        break
    case .color_background1:
        color = kHexColor("#EBEBEB")
        break
    case .color_shadow0:
        color = kHexColorA("#0000000", 0.02)
        break
    case .color_card0:
        color = kHexColor("#FFFFFF")
        break
    case .color_success_hover:
        color = kHexColor("#07720F")
        break
    case .color_success_active:
        color = kHexColor("#06590B")
        break
    case .color_success_disabled:
        color = kHexColor("#8DC391")
        break
    case .color_danger_hover:
        color = kHexColor("#A23B22")
        break
    case .color_danger_default:
        color = kHexColor("#B24125")
        break
    case .color_danger_active:
        color = kHexColor("#7E2E1A")
        break
    case .color_danger_disabled:
        color = kHexColor("#DCA89B")
        break
    case .color_warning_hover:
        color = kHexColor("#D55106")
        break
    case .color_warning_active:
        color = kHexColor("#A63F05")
        break
    case .color_warning_disabled:
        color = kHexColor("#F5B38D")
        break
    case .color_link_default:
        color = kHexColor("#076EF1")
        break
    case .color_link_hover:
        color = kHexColor("#0664DB")
        break
    case .color_link_active:
        color = kHexColor("#054EAB")
        break
    case .color_link_visited:
        color = kHexColor("#0664DB")
        break
    case .color_btn_pressed:
        color = kHexColor("#333333")
        break
        
    case .color_view_clear:
        color = kHexColorA("#000000", 0.5)
        break
        
    case .color_label_tertiary:
        color = kHexColorA("#3C434D", 0.3)
        break
        
    case .color_primary_default:
        color = kHexColor("#DA291C")
        break
        
    case .color_guide_title:
        color = kHexColor("#1F2024")
        break
    case .color_page_control:
        color = kHexColor("#D9D9D9")
        break
    case .color_success_default:
        color = kHexColor("#087D10")
        break
    default:
        
        break
    }
    return color
}

enum FontType {
    // heading font
    case font_heading1
    case font_heading2
    case font_heading3
    case font_heading4
    case font_heading5
    case font_heading6
    // 大字体 仅用在传输页面展示“好大一个progress”
    case font_big_progress
    // body font
    case font_body_regular1
    case font_body_regular2
    case font_body_regular3
    case font_body_regular4
    case font_body_semibold1
    case font_body_semibold2
    case font_body_semibold3
    case font_body_semibold4
}

func kSFTFontBoldSize(name: String, fontSize: CGFloat) -> UIFont {
    return UIFont(name: name, size: fontSize)!
}

//UIFont(name: "SanFranciscoText-Medium", size: 14)
func getLexarFont(type: FontType) -> UIFont {
    var font = UIFont.systemFont(ofSize: 14)
    switch type {
    case .font_heading1:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Bold", fontSize: 60)
        break
    case .font_heading2:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Bold", fontSize: 34)
        break
    case .font_heading3:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Bold", fontSize: 28)
        break
    case .font_heading4:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Bold", fontSize: 22)
        break
    case .font_heading5:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Bold", fontSize: 20)
        break
    case .font_big_progress:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Bold", fontSize: 46)
        break
    case .font_heading6:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Bold", fontSize: 15)
    case .font_body_regular1:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Regular", fontSize: 17)
        break
    case .font_body_regular2:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Regular", fontSize: 15)
        break
    case .font_body_regular3:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Regular", fontSize: 13)
        break
    case .font_body_regular4:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Regular", fontSize: 11)
        break
    case .font_body_semibold1:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Semibold", fontSize: 17)
        break
    case .font_body_semibold2:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Semibold", fontSize: 15)
        break
    case .font_body_semibold3:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Semibold", fontSize: 13)
        break
    case .font_body_semibold4:
        font = kSFTFontBoldSize(name: "SanFranciscoText-Semibold", fontSize: 11)
        break
    default:
        break
    }
    
    return font
}

// 扩展 UIView 添加阴影
extension UIView {
    func addShadow(color: UIColor = kHexColorA("#000000", 0.02),
                   opacity: Float = 0.5,
                   offset: CGSize = .zero,
                   radius: CGFloat = 5) {
        self.layer.shadowColor = color.cgColor
        self.layer.shadowOpacity = opacity
        self.layer.shadowOffset = offset
        self.layer.cornerRadius = radius
        self.layer.shadowRadius = radius
        self.layer.masksToBounds = false
    }
    
    func Lexar_shadow0() {
        self.layer.shadowColor = kHexColorA("#000000", 0.02).cgColor
        self.layer.shadowOpacity = 1.0
        self.layer.shadowOffset = CGSize(width: 2, height: 2)
        self.layer.cornerRadius = 8
        self.layer.shadowRadius = 8
        self.layer.masksToBounds = false
    }
}

struct lexarSpacePadding {
    static let spacing_none = 0
    static let spacing_super_tight = 2
    static let spacing_extra_tight = 4
    static let spacing_tight = 8
    static let spacing_base_tight = 12
    static let spacing_base = 16
    static let spacing_base_loose = 20
    static let spacing_loose = 24
    static let spacing_extra_loose = 32
    static let spacing_super_loose = 40
}
