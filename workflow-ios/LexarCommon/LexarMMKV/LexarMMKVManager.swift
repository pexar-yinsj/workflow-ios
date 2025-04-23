//
//  LexarMMKVManager.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/25.
//

import UIKit

class LexarMMKVManager: NSObject {
    public static var shared = LexarMMKVManager()
    
    var mmkvID: String = ""
    
    public var mmkv: MMKV!
    
    func mmkvInit(mmkvID: String = "default", cryptKey: Data? = nil, mode: MMKVMode = .singleProcess) {
        mmkv = MMKV.custom(mmkvID: mmkvID, cryptKey: cryptKey, mode: mode)
    }
    
    func MMKV_Module_Files() -> MMKV {
        mmkv = MMKV.custom(mmkvID:  Module_FilesManager_keys.module_id, cryptKey: nil, mode: .singleProcess)
        return mmkv
    }
    
    func MMKV_Module_UserCenter() -> MMKV {
        mmkv = MMKV.custom(mmkvID:  Module_UserCenter_keys.module_id, cryptKey: nil, mode: .singleProcess)
        return mmkv
    }
    
    func MMKV_Module_LoginStatus() -> MMKV {
        mmkv = MMKV.custom(mmkvID:  Module_LoginStatus_keys.module_id, cryptKey: nil, mode: .singleProcess)
        return mmkv
    }
    
    func MMKV_Module_AppStatus() -> MMKV {
        mmkv = MMKV.custom(mmkvID:  Module_AppStatus_keys.module_id, cryptKey: nil, mode: .singleProcess)
        return mmkv
    }
    
    func MMKV_Module_private() -> MMKV {
        mmkv = MMKV.custom(mmkvID:  Module_private_keys.module_id, cryptKey: nil, mode: .singleProcess)
        return mmkv
    }
    
    func MMKV_Module_local() -> MMKV {
        mmkv = MMKV.custom(mmkvID:  Module_user_local_keys.module_id, cryptKey: nil, mode: .singleProcess)
        return mmkv
    }

    func clear() {
        let manager = FileManager.default
        let path = MMKV.rootDir
        if manager.fileExists(atPath: path) {
            try! manager.removeItem(atPath: path.appending(mmkvID))
        }

        if manager.fileExists(atPath: path) {
            try! manager.removeItem(atPath: path.appending("\(mmkvID).crc"))
        }
    }
    
    public func convertDataToModel(data: Data) -> LexarDiskInfo? {
        do {
            let model = try NSKeyedUnarchiver.unarchivedObject(ofClass: LexarDiskInfo.self, from: data)
            return model
        } catch {
            print("Failed to convert Data to model: \(error)")
            return nil
        }
    }
    
    public func convertModelToData(model: LexarDiskInfo) -> Data? {
        do {
            let data = try NSKeyedArchiver.archivedData(withRootObject: model, requiringSecureCoding: true)
            return data
        } catch {
            print("Failed to convert model to Data: \(error)")
            return nil
        }
    }
}

extension MMKV {
    static let path: String = {
        let paths = NSSearchPathForDirectoriesInDomains(.libraryDirectory, .userDomainMask, true)
        return paths[0]
    }()

    static let rootDir = MMKV.path.appending("/MMKV")
    private static var didInitialize = false

    public static func custom(mmkvID: String? = "default", cryptKey: Data?, mode: MMKVMode = .singleProcess) -> MMKV {
        initializeMMKV()
        if let mmkvID = mmkvID, let mmkv = MMKV(mmapID: mmkvID, cryptKey: cryptKey, mode: mode) {
            return mmkv
        } else {
            return MMKV.default()!
        }
    }

    private static func initializeMMKV() {
        guard !didInitialize else {
            // 屏蔽重复调用的日志
//            print("[MMKV] Initialization already completed. Skipping.")
            return
        }
        
        // 创建根目录（仅当不存在时）
        do {
            let manager = FileManager.default
            if !manager.fileExists(atPath: rootDir) {
                try manager.createDirectory(atPath: rootDir, withIntermediateDirectories: true)
            }
        } catch {
            print("[MMKV] Failed to create root directory: \(error)")
        }
        
        // 初始化 MMKV
        MMKV.initialize(rootDir: rootDir)
        didInitialize = true // 更新标志位
        print("[MMKV] Successfully initialized.")
    }
    
    // 存储自定义对象数组到本地
    func saveCustomModelArrayToLocal<T: Codable>(_ array: [T], forKey key: String) {
        do {
            let data: Data
            if array.isEmpty {
                // 直接编码一个空数组，使得为空时也可以保存在本地
                data = try JSONEncoder().encode([T]())
            } else {
                data = try JSONEncoder().encode(array)
            }
            self.set(data, forKey: key)
        } catch {
            print("❌ Failed to encode array for key '\(key)': \(error)")
        }
    }
    
    // 从本地读取自定义对象数组
    func readLocalCustomModelArray<T: Codable>(of type: T.Type, forKey key: String) -> [T] {
        guard let data = self.data(forKey: key) else {
            return []
        }
        do {
            let array = try JSONDecoder().decode([T].self, from: data)
            return array
        } catch {
            return []
        }
    }
}
