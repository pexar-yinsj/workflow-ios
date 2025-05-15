//
//  LXNFCCardModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/5/14.
//

// SSD Model
class LXNFCCardModel: LXBaseModel {
    var id: Int64 = 0                 // id
    var serial_number: String = ""    // 是序列号 serialNumber，是 String
    var create_time: Int64 = 0        // 添加的时间戳
    var card_name: String = ""        // card 名称
    var secret_key: [UInt8] = []      // 密钥

    required init() {
        super.init()
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(Int64.self, forKey: .id)
        self.serial_number = try container.decode(String.self, forKey: .serial_number)
        self.create_time = try container.decode(Int64.self, forKey: .create_time)
        self.card_name = try container.decode(String.self, forKey: .card_name)
        self.secret_key = try container.decode([UInt8].self, forKey: .secret_key)
        try super.init(from: decoder)
    }
    
    // MARK: - Encoding
    override func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(serial_number, forKey: .serial_number)
        try container.encode(create_time, forKey: .create_time)
        try container.encode(card_name, forKey: .card_name)
        try container.encode(secret_key, forKey: .secret_key)
        try super.encode(to: encoder)
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case serial_number
        case create_time
        case card_name
        case secret_key
    }
}
