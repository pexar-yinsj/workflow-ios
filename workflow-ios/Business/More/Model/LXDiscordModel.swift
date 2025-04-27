//
//  LXDiscordModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/21.
//

// discord Model
class LXDiscordModel: LXBaseModel {
    var logo: String = "" // lexar logo 图的 url
    var content: String = ""  // 文案"加入官方 discord 服务吧"
    var url: String = ""  // 点击后跳转的 url
    var icon: String = "" // icon 的 url
    var bgColour: String = "" // 背景的颜色
    var fontColour: String = "" // 背景的颜色
    var arrow: String = "" // 小箭头的图 url
    var eventKey: String = "" // 数据上报的 key

    required init() {
        super.init()
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.logo = try container.decode(String.self, forKey: .logo) // 允许 null 值
        self.content = try container.decode(String.self, forKey: .content)     // 允许 null 值
        self.url = try container.decode(String.self, forKey: .url)
        self.icon = try container.decode(String.self, forKey: .icon)
        self.bgColour = try container.decode(String.self, forKey: .bgColour)
        self.fontColour = try container.decode(String.self, forKey: .fontColour)
        self.arrow = try container.decode(String.self, forKey: .arrow)
        self.eventKey = try container.decode(String.self, forKey: .eventKey)
        try super.init(from: decoder)
    }
    
    // MARK: - Encoding

    override func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(logo, forKey: .logo)
        try container.encode(content, forKey: .content)
        try container.encode(url, forKey: .url)
        try container.encode(icon, forKey: .icon)
        try container.encode(bgColour, forKey: .bgColour)
        try container.encode(fontColour, forKey: .fontColour)
        try container.encode(arrow, forKey: .arrow)
        try container.encode(eventKey, forKey: .eventKey)
        try super.encode(to: encoder)
    }

    private enum CodingKeys: String, CodingKey {
        case logo
        case content
        case url
        case icon
        case bgColour
        case fontColour
        case arrow
        case eventKey
    }
}
