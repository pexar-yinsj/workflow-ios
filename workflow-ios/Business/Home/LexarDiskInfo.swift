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

class LexarDiskInfo: NSObject {
    
    public var name: String = ""                // name
    public var path: URL = URL(filePath: "")    // url
    private var _format: String = ""            // 磁盘格式
    private var _totalCapacity: String = ""     // 总容量 byte
    private var _availableCapacity: String = "" // 可用容量 byte
    private var _inUseCapacity: String = ""     // 已用容量 byte
    
    private var _total: Int64 = 0
    private var _available: Int64 = 0
    public var isSourceUrl: Bool = false
    
    private var _diskUsePercent: Double = 0
    
    public var format: String {
        get {
            return _format
        }
        set(newValue) {
            _format = formatString(input: newValue)
        }
    }
    
    public var totalCapacity: String {
        get {
            return _totalCapacity
        }
        set(newValue) {
            _total = Int64(newValue) ?? 0
            _totalCapacity = formatFileSize(bytes: newValue)
        }
    }
    
    public var availableCapacity: String {
        get {
            return _availableCapacity
        }
        set(newValue) {
            _available = Int64(newValue) ?? 0
            _availableCapacity = formatFileSize(bytes: newValue)
        }
    }
    
    public var inUseCapacity: String {
        if _available > 0 && _total > 0 {
            return formatFileSize(bytes: String(_total - _available))
        }
        return "0"
    }
    
    public var diskUsePercent: Float {
        get {
            if _available > 0 && _total > 0 {
                return Float((_total - _available) / _total)
            }
            return 0
        }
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
    
    func formatFileSize(bytes: String) -> String {
        var result = ""
        if let bytes = Int64(bytes) {
            let formatter = ByteCountFormatter()
            formatter.countStyle = .file

            if bytes >= byteFormatValue.format_GB { // 如果大于等于 1GB
                formatter.allowedUnits = [.useGB]
            } else if bytes >= byteFormatValue.format_MB { // 如果大于等于 1MB
                formatter.allowedUnits = [.useMB]
            } else if bytes >= byteFormatValue.format_KB {
                formatter.allowedUnits = [.useKB]
            } else { // 否则以字节为单位
                formatter.allowedUnits = [.useBytes]
            }
            result = formatter.string(fromByteCount: Int64(bytes))
        } else {
            result = ""
            print(message: "ERROR - LexarDiskInfo formatFileSize fail : \(bytes)")
        }
        return result
    }
}
