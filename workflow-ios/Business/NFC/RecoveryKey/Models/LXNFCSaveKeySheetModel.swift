//
//  LXNFCSaveKeySheetModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/6/8.
//

struct LXNFCSaveKeySheetModel {
    var iconName: String = ""            // 未选中情况下的图标的名称
    var selectedIconName: String = ""    // 选中情况下的图标的名称
    var title: String = ""               // 展示的标题
    var description: String = ""         // 描述
    var clickedClosure: (() -> Void)?    // 点击后的回调
}
