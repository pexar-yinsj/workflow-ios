//
//  LXLogger.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/18.
//

import SwiftyBeaver

class LXLogger {
    static let log = SwiftyBeaver.self

    /// **初始化 SwiftyBeaver 日志**
    static func setup() {
        let console = ConsoleDestination()  // 控制台输出
        console.format = "$Dyyyy-MM-dd HH:mm:ss.SSS$d $L [$N:$l] -> $M"
        
        let file = FileDestination()  // 文件存储

        // **设置日志存储路径**
        file.logFileURL = getLogFileURL()

        // **设置最大日志文件大小（10MB）**
        file.logFileMaxSize = 5 * 1024 * 1024  // 10MB

        // **设置最多保留 7 个日志文件**
        file.logFileAmount = 7
        
        
#if DEBUG
        file.minLevel = .debug
#elseif TESTFLIGHT
        file.minLevel = .debug
#elseif RELEASE
        // ✅ **只写入 INFO 及以上的日志**
        file.minLevel = .info
#else
        file.minLevel = .info
#endif

        log.addDestination(console)
        log.addDestination(file)
    }

    /// **获取日志文件路径**
    static var logFilePath: String? {
        if let fileDestination = log.destinations.first(where: { $0 is FileDestination }) as? FileDestination {
            return fileDestination.logFileURL?.path
        }
        return nil
    }

    /// **日志文件路径**
    static func getLogFileURL() -> URL {
        let fileManager = FileManager.default
        let logsDirectory = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!.appendingPathComponent("Logs")

        if !fileManager.fileExists(atPath: logsDirectory.path) {
            do {
                try fileManager.createDirectory(at: logsDirectory, withIntermediateDirectories: true, attributes: nil)
            } catch {
                print("⚠️ 无法创建日志目录: \(error)")
            }
        }
        
        let fileURL = logsDirectory.appendingPathComponent("lexar_app.log")
        if !fileManager.fileExists(atPath: fileURL.path) {
            fileManager.createFile(atPath: fileURL.path, contents: nil, attributes: nil)
        }
        return fileURL
    }
    
    /// **通用日志方法**
    static func logMessage(_ items: Any...,
                           level: SwiftyBeaver.Level,
                           file: String = #file,
                           function: String = #function,
                           line: Int = #line) {
        let message = items.map { "\($0)" }.joined(separator: " ")
        let fileName = (file as NSString).lastPathComponent
        let formattedMessage = "\(fileName) -> \(function) -> \(message)"
        // **SwiftyBeaver 负责控制台和文件日志**
        log.custom(level: level, message: formattedMessage, file: file, function: function, line: line)
    }
    
    /// JSON 格式化（对外可用），将 Codable 的对象转换成 Json 格式输出
    static func prettyPrintJSON<T: Encodable>(_ obj: T) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        
        guard let data = try? encoder.encode(obj),
              let json = String(data: data, encoding: .utf8) else {
            return "encode error"
        }
        return json
    }
}

/// **定义全局日志方法**
func logDebug(_ items: Any..., file: String = #file, function: String = #function, line: Int = #line) {
    LXLogger.logMessage(items, level: .debug, file: file, function: function, line: line)
}

func logInfo(_ items: Any..., file: String = #file, function: String = #function, line: Int = #line) {
    LXLogger.logMessage(items, level: .info, file: file, function: function, line: line)
}

func logWarning(_ items: Any..., file: String = #file, function: String = #function, line: Int = #line) {
    LXLogger.logMessage(items, level: .warning, file: file, function: function, line: line)
}

func logError(_ items: Any..., file: String = #file, function: String = #function, line: Int = #line) {
    LXLogger.logMessage(items, level: .error, file: file, function: function, line: line)
}
