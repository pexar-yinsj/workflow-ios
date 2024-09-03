//
//  LexarFilesInfo.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/19.
//

import UIKit

enum diskType {
    case folder
    case volume
}

struct byteFormatValue {
    static let format_KB = 1024
    static let format_MB = 1048576
    static let format_GB = 1048576
}

class LexarDiskInfo: NSObject, NSSecureCoding, Encodable, Decodable {
    static var supportsSecureCoding: Bool {
        return true
    }
    
    
    public var name: String = ""                        // name
    public var path: URL = URL(filePath: "")            // url
    public var format: String = ""                      // 磁盘格式
    public var total: Int64 = 0
    public var available: Int64 = 0
    public var isSourceUrl: Bool = false
    
        
    init(name: String,
         path: URL,
         format: String,
         total: Int64,
         available: Int64,
         isSourceUrl: Bool) {
        self.name = name
        self.path = path
        self.format = format
        self.total = total
        self.available = available
        self.isSourceUrl = isSourceUrl
        
    }
    
    func encode(with coder: NSCoder) {
        coder.encode(name, forKey: "name")
        coder.encode(path, forKey: "path")
        coder.encode(format, forKey: "format")
        coder.encode(total, forKey: "total")
        coder.encode(available, forKey: "available")
        coder.encode(isSourceUrl, forKey: "isSourceUrl")
    }
    
    enum CodingKeys: String, CodingKey {
        case name
        case path
        case format
        case total
        case available
        case isSourceUrl
    }
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(path, forKey: .path)
        try container.encode(format, forKey: .format)
        try container.encode(total, forKey: .total)
        try container.encode(available, forKey: .available)
        try container.encode(isSourceUrl, forKey: .isSourceUrl)
    }
    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        path = try container.decode(URL.self, forKey: .path)
        format = try container.decode(String.self, forKey: .format)
        total = try container.decode(Int64.self, forKey: .total)
        available = try container.decode(Int64.self, forKey: .available)
        isSourceUrl = try container.decode(Bool.self, forKey: .isSourceUrl)
    }
    
    required convenience init?(coder: NSCoder) {
        guard let name = coder.decodeObject(forKey: "name") as? String else { return nil }
        guard let path = coder.decodeObject(forKey: "path") as? URL else { return nil }
        guard let format = coder.decodeObject(forKey: "format") as? String else { return nil }
        let total = coder.decodeInt64(forKey: "total")
        let available = coder.decodeInt64(forKey: "available")
        let isSourceUrl = coder.decodeBool(forKey: "isSourceUrl")
        
        self.init(name: name, path: path, format: format, total: total, available: available, isSourceUrl: isSourceUrl)
    }
    
    public func formatString() -> String {
        return formatString(input: format)
    }
    
    public func totalCapacityString() -> String {
        return formatFileSize(bytes: String(total))
    }
    
    public func availableCapacity() -> String {
            return formatFileSize(bytes: String(available))
    }
    
    public func inUseCapacity() -> String {
        if available > 0 && total > 0 {
            return formatFileSize(bytes: String(total - available))
        }
        return "0"
    }
    
    public func diskUsePercent() -> Float {
        if available > 0 && total > 0 {
            return Float((total - available) / total)
        }
        return 0
    }
    
    func formatString(input: String) -> String {
        switch input.lowercased() {
        case "exfat":
            return "ExFat"
        case "ntfs":
            return "NTFS"
        case "hfs":
            return "HFS"
        case "msdos":
            return "MS-DOS"
        case "apfs":// 苹果系统文件 File App的“我的iPhone”
            return "APFS"
        default:
            return input
        }
    }
    
}

internal func loadDiskSize(url: URL) -> LexarDiskInfo? {
    var name: String = "", format: String = "", total: Int64 = 0, available: Int64 = 0
    do {
        let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey,
                                                              .volumeTypeNameKey,
                                                              .volumeTotalCapacityKey,
                                                              .volumeAvailableCapacityKey])
        if let volumeName = resourceValues.localizedName {
            name = volumeName
        }
        if let volumeTypeName = resourceValues.volumeTypeName {
            format = volumeTypeName
        }
        if let totalCapacity = resourceValues.volumeTotalCapacity {
            total = Int64(totalCapacity)
        }
        if let availableCapacity = resourceValues.volumeAvailableCapacity {
            available = Int64(availableCapacity)
        }
    } catch {
        print(message: "获取资源值出错：\(error.localizedDescription)")
        LexarAlertController.alert("", message: NSLocalizedString("do_not_select_icloud", comment: ""))
        return nil
    }
    
    if format.lowercased() == "ntfs" {
        LexarAlertController.alert("", message: "Unsupported file system, Please use FAT32 or exFAT.")
        return nil
    }
    
    let diskInfo = LexarDiskInfo(name: name, path: url, format: format, total: total, available: available, isSourceUrl: false)
    
    return diskInfo
}
