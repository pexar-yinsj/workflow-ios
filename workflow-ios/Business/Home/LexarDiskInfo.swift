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
    
    public var diskId: NSObject                       // diskId 唯一标识
    public var diskName: String = ""                    // 主磁盘名
    public var name: String = ""                        // name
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
    
    enum CodingKeys: String, CodingKey {
        case diskId
        case diskName
        case name
        case path
        case format
        case total
        case available
        case isSourceUrl
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(diskId as! String, forKey: .diskId)
        try container.encode(diskName, forKey: .diskName)
        try container.encode(name, forKey: .name)
        try container.encode(path, forKey: .path)
        try container.encode(format, forKey: .format)
        try container.encode(total, forKey: .total)
        try container.encode(available, forKey: .available)
        try container.encode(isSourceUrl, forKey: .isSourceUrl)
    }
    
    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let diskIdString = try container.decode(String.self, forKey: .diskId)
           diskId = diskIdString as NSObject
        diskName = try container.decode(String.self, forKey: .diskName)
        name = try container.decode(String.self, forKey: .name)
        path = try container.decode(URL.self, forKey: .path)
        format = try container.decode(String.self, forKey: .format)
        total = try container.decode(Int64.self, forKey: .total)
        available = try container.decode(Int64.self, forKey: .available)
        isSourceUrl = try container.decode(Bool.self, forKey: .isSourceUrl)
        
        print(message: "[diskIdString] \(diskIdString)")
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
        
    // 找根目录 todo
    func findRootDirectory() -> URL {
        var currentURL = self.path
        
        while true {
            do {
                let resourceValues = try currentURL.resourceValues(forKeys: [.localizedNameKey, .volumeNameKey])
                // 检查是否为可移除卷，并且没有父目录，即为根目录
                if let volumeName = resourceValues.volumeName, let localizedName = resourceValues.localizedName {
                    if volumeName == localizedName {
                        return currentURL // Found the root directory and return it
                    }
                }
            } catch {
                print("Error retrieving resource values:", error)
                return currentURL // Return the current URL if there's an error
            }
            
            // Check if the current URL is already at the root to avoid infinite loop
            if currentURL.pathComponents.count <= 1 {
                break
            }
            
            // Move up one directory level
            currentURL = currentURL.deletingLastPathComponent()
        }
        
        return currentURL // Return the highest level reached if no explicit root matched
    }
    
    func findRootDirectory_V2() -> URL? {
        var currentURL = self.path

        // 添加最大遍历深度防止死循环
        let maxDepth = 50
        var depth = 0

        while depth < maxDepth {
            do {
                let resourceValues = try currentURL.resourceValues(forKeys: [
                    .volumeNameKey,
                    .localizedNameKey,
                    .isVolumeKey,  // 添加判断是否为卷的标志
                    .volumeIsRemovableKey  // 添加判断是否为可移除设备
                ])

                // 检查是否为外接存储设备
                if let isVolume = resourceValues.isVolume,
                   let isRemovable = resourceValues.volumeIsRemovable,
                   let volumeName = resourceValues.volumeName,
                   let localizedName = resourceValues.localizedName {

                    // 确认是可移除的卷设备
                    if isVolume && isRemovable && volumeName == localizedName {
                        return currentURL
                    }
                }
            } catch {
                print("Error accessing path \(currentURL): \(error)")
                return nil  // 发生错误时返回nil而不是不确定的URL
            }

            // 检查是否已经到达根目录
            if currentURL.pathComponents.count <= 1 {
                break
            }

            currentURL = currentURL.deletingLastPathComponent()
            depth += 1
        }

        // 如果超过最大深度或未找到，返回nil
        return nil
    }
    
    
    // Generate a backup directory URL by appending a subpath to the root directory
    func generateBackupDirectoryPath(subpath: String) -> URL {
        let rootDirectory = findRootDirectory()
        let backupDirectoryPath = rootDirectory.appendingPathComponent(subpath, isDirectory: true)
        
        // Ensure the directory exists
        do {
            try FileManager.default.createDirectory(at: backupDirectoryPath, withIntermediateDirectories: true, attributes: nil)
        } catch {
            print("Failed to create directory at \(backupDirectoryPath): \(error)")
        }
        
        return backupDirectoryPath
    }
    
}

internal func loadDiskSize(url: URL) -> LexarDiskInfo? {
    var volumeId: NSObject?
    var mainVolumeName: String = "", name: String = "", format: String = "", total: Int64 = 0, available: Int64 = 0
    do {
        let resourceValues = try url.resourceValues(forKeys: [.localizedNameKey,
                                                              .volumeTypeNameKey,
                                                              .volumeTotalCapacityKey,
                                                              .volumeAvailableCapacityKey,
                                                              .volumeNameKey,
                                                              .volumeIdentifierKey,
                                                              .volumeIsRemovableKey])
        
        if let volumeIdentifier: NSObject = resourceValues.volumeIdentifier as? NSObject {
            volumeId = volumeIdentifier
        }
        
        if let volumeName = resourceValues.volumeName {
            mainVolumeName = volumeName
        }
        
        if let localizedName = resourceValues.localizedName {
            name = localizedName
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
        
        // 检查是否为可移除卷，并且没有父目录，即为根目录
        if let isRemovable = resourceValues.volumeIsRemovable,!isRemovable {
            print(message: "选择了非外接硬盘")
            LexarAlertController.alert("", message: "Unsupported Volume, Please choose external drive.")
            return nil
        }
        print(message: "[DestinationSet] 磁盘信息：volumeName:\(mainVolumeName) localizedName:\(name)")
        
    } catch {
        print(message: "获取资源值出错：\(error.localizedDescription)")
        LexarAlertController.alert("", message: NSLocalizedString("do_not_select_icloud", comment: ""))
        return nil
    }
    
    if format.lowercased() == "ntfs" {
        LexarAlertController.alert("", message: NSLocalizedString("file_manager_backup_drive_unsupported", comment: ""))
        return nil
    }
    
    let diskInfo = LexarDiskInfo(diskId: volumeId ?? NSObject(), diskName: mainVolumeName, name: name, path: url, format: format, total: total, available: available, isSourceUrl: false)
    print(message: diskInfo)
    
    return diskInfo
}
