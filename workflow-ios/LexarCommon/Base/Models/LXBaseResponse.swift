//
//  LXBaseResponse.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

import Foundation

// 定义一个枚举来包装不同类型的数据
enum ResponseData {
    case bool(Bool)
    case string(String)
    case int(Int)
    case double(Double)
    case array([Any])
    case dictionary([String: Any])
    case null
    case custom(Codable)
    
    // 提供便捷的类型转换方法
    var boolValue: Bool? {
        if case .bool(let value) = self { return value }
        return nil
    }
    
    var stringValue: String? {
        if case .string(let value) = self { return value }
        return nil
    }
    
    var intValue: Int? {
        if case .int(let value) = self { return value }
        return nil
    }
    
    var dictionaryValue: [String: Any]? {
        if case .dictionary(let value) = self { return value }
        return nil
    }
    
    var arrayValue: [Any]? {
        if case .array(let value) = self { return value }
        return nil
    }
        
    // 泛型方法用于转换自定义类型
    func decode<T: Decodable>() -> T? {
        if case .dictionary(let dictionary) = self {
            print("[decode]--Decoding ResponseData as dictionary for type: \(T.self)")
            print("[decode]--Raw dictionary: \(dictionary)")

            do {
                // 解决方案：判断 `T`类型
                let isTArray = isArrayType(T.self)
                if isTArray {
                    print("[decode]--T is an array type")

                    // 动态获取数组字段
                    if let key = dictionary.keys.first(where: { dictionary[$0] is [[String: Any]] }),
                       let listData = dictionary[key] as? [[String: Any]] {

                        print("[decode]--Found list under key: \(key), attempting to decode")
                        
                        let jsonData = try JSONSerialization.data(withJSONObject: listData, options: [])
                        let decodedArray = try JSONDecoder().decode(T.self, from: jsonData)

                        print("[decode]--Successfully decoded array: \(decodedArray)")
                        return decodedArray
                    } else {
                        print("[decode]--No valid array found in dictionary")
                    }
                } else {
                    print("[decode]--T is not an array type, decoding as normal object")
                }

                // 处理普通结构体类型
                let jsonData = try JSONSerialization.data(withJSONObject: dictionary, options: [])
                let decodedObject = try JSONDecoder().decode(T.self, from: jsonData)
                print("[decode]--Successfully decoded object: \(decodedObject)")
                return decodedObject

            } catch {
                print("Failed to decode dictionary to \(T.self): \(error)")
                return nil
            }
        }
        if case .array(let array) = self {
            print("[decode]--Decoding ResponseData as array for type: \(T.self)")
            print("[decode]--Raw array: \(array)")
            
            do {
                let jsonData = try JSONSerialization.data(withJSONObject: array, options: [])
                let decodedArray = try JSONDecoder().decode(T.self, from: jsonData)

                print("[decode]--Successfully decoded array: \(decodedArray)")
                return decodedArray
            } catch {
                print("Failed to decode array to \(T.self): \(error)")
                return nil
            }
        }
        if case .custom(let value) = self, let typedValue = value as? T {
            return typedValue
        }
        
        return nil
    }
    
    // 通用的数组类型检查函数
    func isArrayType<T>(_ type: T.Type) -> Bool {
        // 方法1：Collection 协议检查（最准确）
        let isCollectionType = (type as? any Collection.Type) != nil
        print("[isArrayType] Collection protocol check: \(isCollectionType)")
        
        // 方法2：字符串描述包含 "Array<"
        let typeDescription = String(describing: type)
        let containsArrayString = typeDescription.contains("Array<")
     
        let result = isCollectionType || containsArrayString
        print("[isArrayType] Final result: \(result)")
        
        return result
    }
 
}

// 基础响应类
class LXBaseResponse: LXBaseModel {
    var code: Int = 0
    var data: ResponseData?
    var msg: String = ""
    var ts: Int = 0
    var logId: String = ""
    
    required init() {
        super.init()
    }
    
    required init(from decoder: Decoder) throws {
        try super.init(from: decoder)
        
        let container = try decoder.container(keyedBy: CodingKeys.self)
        code = try container.decode(Int.self, forKey: .code)
        msg = try container.decode(String.self, forKey: .msg)
        ts = try container.decode(Int.self, forKey: .ts)
        logId = try container.decodeIfPresent(String.self, forKey: .logId) ?? ""
        
        // 动态解析data字段
        data = try decodeResponseData(from: container)
    }
    
    private func decodeResponseData(from container: KeyedDecodingContainer<CodingKeys>) throws -> ResponseData {
        // 如果data字段不存在或为null
        guard container.contains(.data) else {
            return .null
        }
        
        // 尝试解码不同类型
        if let boolValue = try? container.decode(Bool.self, forKey: .data) {
            return .bool(boolValue)
        }
        
        if let stringValue = try? container.decode(String.self, forKey: .data) {
            return .string(stringValue)
        }
        
        if let intValue = try? container.decode(Int.self, forKey: .data) {
            return .int(intValue)
        }
        
        if let doubleValue = try? container.decode(Double.self, forKey: .data) {
            return .double(doubleValue)
        }
        
        // 尝试解码数组
        if let arrayValue = try? container.decode([AnyCodable].self, forKey: .data) {
            return .array(arrayValue.map { $0.value })
        }
        
        // 尝试解码字典
        if let dictValue = try? container.decode([String: AnyCodable].self, forKey: .data) {
            let dict = dictValue.mapValues { $0.value }
            return .dictionary(dict)
        }
        
        return .null
    }
    
    private enum CodingKeys: String, CodingKey {
        case code, data, msg, ts, logId
    }
    
    var isSuccess: Bool {
        return code == 0
    }
}

// 用于处理任意类型的包装器
struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let value = try? container.decode(Bool.self) {
            self.value = value
        } else if let value = try? container.decode(Int.self) {
            self.value = value
        } else if let value = try? container.decode(Double.self) {
            self.value = value
        } else if let value = try? container.decode(String.self) {
            self.value = value
        } else if let value = try? container.decode([AnyCodable].self) {
            self.value = value.map { $0.value }
        } else if let value = try? container.decode([String: AnyCodable].self) {
            self.value = value.mapValues { $0.value }
        } else {
            self.value = NSNull()
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case let value as Bool:
            try container.encode(value)
        case let value as Int:
            try container.encode(value)
        case let value as Double:
            try container.encode(value)
        case let value as String:
            try container.encode(value)
        case let value as [Any]:
            try container.encode(value.map { AnyCodable($0) })
        case let value as [String: Any]:
            try container.encode(value.mapValues { AnyCodable($0) })
        default:
            try container.encodeNil()
        }
    }
}

