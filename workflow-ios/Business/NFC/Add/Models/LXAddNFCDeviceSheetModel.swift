//
//  LXAddNFCDeviceSheetModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/15.
//

struct LXAddNFCDeviceSheetModel {
    var title: String = ""               // 展示的标题
    var description: String = ""         // 描述
    var clickedClosure: (() -> Void)?    // 点击后的回调
}
