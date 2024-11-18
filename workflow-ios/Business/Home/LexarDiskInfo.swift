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

class LexarDiskInfo: NSObject, NSSecureCoding {
    static var supportsSecureCoding: Bool {
        return true
    }
    
    public var diskId: NSObject                       // diskId 唯一标识
    public var diskName: String = ""                    // 主磁盘名
    public var name: String = ""                        // name 文件夹名(可能是主目录，也可能是子目录)
    public var path: URL = URL(filePath: "")            // url
    public var format: String = ""                      // 磁盘格式
    public var total: Int64 = 0
    public var available: Int64 = 0
    public var isSourceUrl: Bool = false
    public var isRemovable: Bool = false // 是否可移除磁盘，即是否是外接磁盘
    
        
    init(diskId: NSObject,
         diskName: String,
         name: String,
         path: URL,
         format: String,
         total: Int64,
         available: Int64,
         isSourceUrl: Bool) {
        self.diskId = diskId
        self.diskName = diskName
        self.name = name
        self.path = path
        self.format = format
        self.total = total
        self.available = available
        self.isSourceUrl = isSourceUrl
        
    }
    
    func encode(with coder: NSCoder) {
        coder.encode(diskId, forKey: "diskId")
        coder.encode(diskName, forKey: "diskName")
        coder.encode(name, forKey: "name")
        coder.encode(path, forKey: "path")
        coder.encode(format, forKey: "format")
        coder.encode(total, forKey: "total")
        coder.encode(available, forKey: "available")
        coder.encode(isSourceUrl, forKey: "isSourceUrl")
        coder.encode(isRemovable, forKey: "isRemovable")
    }
    
    required convenience init?(coder: NSCoder) {
        guard let diskId = coder.decodeObject(forKey: "diskId") as? NSObject else { return nil }
        guard let diskName = coder.decodeObject(forKey: "diskName") as? String else { return nil }
        guard let name = coder.decodeObject(forKey: "name") as? String else { return nil }
        guard let path = coder.decodeObject(forKey: "path") as? URL else { return nil }
        guard let format = coder.decodeObject(forKey: "format") as? String else { return nil }
        let total = coder.decodeInt64(forKey: "total")
        let available = coder.decodeInt64(forKey: "available")
        let isSourceUrl = coder.decodeBool(forKey: "isSourceUrl")
        
        self.init(diskId: diskId,diskName: diskName,name: name, path: path, format: format, total: total, available: available, isSourceUrl: isSourceUrl)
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

