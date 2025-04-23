//
//  LXBaseModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

import Foundation

class LXBaseModel: Codable {
    required init() {}
    
    required init(from decoder: Decoder) throws {
        // 基类的解码实现（如果有）
    }

    // 将模型编码为 JSON 字符串
    func toJSONString(prettyPrinted: Bool = false) -> String? {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        
        if prettyPrinted {
            encoder.outputFormatting = .prettyPrinted
        }

        do {
            let data = try encoder.encode(self)
            return String(data: data, encoding: .utf8)
        } catch {
            print("Failed to encode object to JSON string: \(error)")
            return nil
        }
    }

    // 将模型编码为字典
    func toDictionary() -> [String: Any]? {
        do {
            let data = try JSONEncoder().encode(self)
            let json = try JSONSerialization.jsonObject(with: data, options: .allowFragments)
            return json as? [String: Any]
        } catch {
            print("Error converting object to dictionary: \(error)")
            return nil
        }
    }
    
    // 解码字典数据
    func decode<T: Decodable>(_ dictionary: [String: Any]) -> T? {
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: dictionary, options: [])
            let decodedObject = try JSONDecoder().decode(T.self, from: jsonData)
            return decodedObject
        } catch {
            print("Failed to decode dictionary to \(T.self): \(error)")
            return nil
        }
    }
}
