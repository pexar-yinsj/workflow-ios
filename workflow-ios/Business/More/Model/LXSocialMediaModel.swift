//
//  LXSocialMediaModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/21.
//

// social media Model
class LXSocialMediaModel: LXBaseModel {
    var name: String = "" // 媒体名称，如： Facebook
    var url: String = "" // 跳转地址

    required init() {
        super.init()
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try container.decode(String.self, forKey: .name)
        self.url = try container.decode(String.self, forKey: .url)
        try super.init(from: decoder)
    }
    
    // MARK: - Encoding
    override func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(url, forKey: .url)
        try super.encode(to: encoder)
    }

    private enum CodingKeys: String, CodingKey {
        case name
        case url
    }
}
