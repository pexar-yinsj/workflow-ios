//
//  LXAboutItemModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/21.
//

class LXAboutItemModel: LXBaseModel {
    var name: String = "" // cell 左侧展示的标题
    var url: String = "" // 点击跳转的 url
    var info: String = "" // cell 右侧展示的信息，如 App 版本号
}
