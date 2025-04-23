//
//  LXCommunityModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/18.
//

// 更多页面的数据信息 Model
class LXCommunityModel: LXBaseModel {
    var lastUpdateTs: Int64 = 0
    var socialMediaList: [LXSocialMediaModel] = []
    var discord: LXDiscordModel?

    required init() {
        super.init()
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        lastUpdateTs = try container.decodeIfPresent(Int64.self, forKey: .lastUpdateTs) ?? 0
        socialMediaList = try container.decodeIfPresent([LXSocialMediaModel].self, forKey: .socialMediaList) ?? []
        discord = try container.decodeIfPresent(LXDiscordModel.self, forKey: .discord)
        try super.init(from: decoder)
    }

    // MARK: - Encoding
    override func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(lastUpdateTs, forKey: .lastUpdateTs)
        try container.encode(socialMediaList, forKey: .socialMediaList)
        try container.encode(discord, forKey: .discord)
        try super.encode(to: encoder)
    }
    
    private enum CodingKeys: String, CodingKey {
        case lastUpdateTs
        case socialMediaList
        case discord
    }
}
