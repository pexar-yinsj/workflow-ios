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
    private static let didInitialize = false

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
            return
        }

        try? FileManager.default.createDirectory(atPath: rootDir, withIntermediateDirectories: true)
        MMKV.initialize(rootDir: rootDir)
    }
}
