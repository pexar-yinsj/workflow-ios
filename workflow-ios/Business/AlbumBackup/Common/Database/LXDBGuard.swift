//
//  LXDBGuard.swift
//  workflow-ios
//
//  Created by Comic Zhang on 9/9/25.
//

import Foundation
import GRDB

// MARK: - 统一对外错误
enum LXDiskGuardError: Error {
    case notOpen
    case diskGone(String)      // 外置磁盘不可用/被拔
    case sqlite(DatabaseError) // 其他 SQLite 错
}

// MARK: - 识别“盘拔/不可用”的 SQLite 错误集合
extension DatabaseError {
    var isDiskGone: Bool {
        let p = resultCode.primaryResultCode
        // 一类：主错误码（直接判定为盘不可用/已拔）
        if p ~= .SQLITE_IOERR ||
           p ~= .SQLITE_CANTOPEN ||
           p ~= .SQLITE_READONLY ||
           p ~= .SQLITE_FULL ||
           p ~= .SQLITE_CORRUPT ||
           p ~= .SQLITE_NOTADB {
            return true
        }
        // 二类：扩展错误码（I/O/SHM/MMAP 等）
        switch extendedResultCode {
        case .SQLITE_IOERR_READ, .SQLITE_IOERR_SHORT_READ, .SQLITE_IOERR_WRITE,
             .SQLITE_IOERR_FSYNC, .SQLITE_IOERR_DIR_FSYNC, .SQLITE_IOERR_TRUNCATE,
             .SQLITE_IOERR_FSTAT, .SQLITE_IOERR_SEEK, .SQLITE_IOERR_DELETE,
             .SQLITE_IOERR_BLOCKED, .SQLITE_IOERR_SHMOPEN, .SQLITE_IOERR_SHMSIZE,
             .SQLITE_IOERR_SHMMAP, .SQLITE_IOERR_SHMLOCK, .SQLITE_IOERR_MMAP,
             .SQLITE_IOERR_CLOSE, .SQLITE_IOERR_DIR_CLOSE,
             .SQLITE_READONLY_DBMOVED:
            return true
        default:
            return false
        }
    }
}

// MARK: - 保持原接口：把熔断封装到 Optional<DatabasePool>.read / write 里
extension Optional where Wrapped == DatabasePool {
    @inline(__always)
    func read<T>(_ block: (Database) throws -> T) throws -> T {
        guard let pool = self else { throw LXDiskGuardError.notOpen }
        do {
            return try pool.read(block)
        } catch let e as DatabaseError {
            if e.isDiskGone {
                // 熔断：立刻关库，阻止后续 I/O
                LXDatabaseManager.shared.closeIfOpen()
                throw LXDiskGuardError.diskGone(e.message ?? "External storage is not available")
            }
            throw LXDiskGuardError.sqlite(e)
        }
    }

    @inline(__always)
    func write<T>(_ block: (Database) throws -> T) throws -> T {
        guard let pool = self else { throw LXDiskGuardError.notOpen }
        do {
            return try pool.write(block)
        } catch let e as DatabaseError {
            if e.isDiskGone {
                LXDatabaseManager.shared.closeIfOpen()
                throw LXDiskGuardError.diskGone(e.message ?? "External storage is not available")
            }
            throw LXDiskGuardError.sqlite(e)
        }
    }
}


extension Optional where Wrapped == DatabasePool {
    // 带默认值
    func safeRead<T>(
        defaultValue: @autoclosure () -> T,
        _ block: (Database) throws -> T
    ) -> T {
        do {
            return try self?.read(block) ?? defaultValue()   // ✅ 复用抛错版 read
        } catch LXDiskGuardError.diskGone {
            logError("[logError]-- ⚠️ 磁盘已拔出，停止查询")
            return defaultValue()
        } catch LXDiskGuardError.notOpen {
            logError("[logError]-- ⚠️ 数据库未打开")
            return defaultValue()
        } catch LXDiskGuardError.sqlite(let dbErr) {
            logError("[logError]-- ❌ SQLite error: \(dbErr)")
            return defaultValue()
        } catch {
            logError("[logError]-- ❌ Unknown error: \(error)")
            return defaultValue()
        }
    }

    // 可选返回
    func safeRead<T>(_ block: (Database) throws -> T) -> T? {
        do {
            return try self?.read(block)                    // ✅ 复用抛错版 read
        } catch LXDiskGuardError.diskGone {
            logError("[logError]-- ⚠️ 磁盘已拔出，停止查询")
            return nil
        } catch LXDiskGuardError.notOpen {
            logError("[logError]-- ⚠️ 数据库未打开")
            return nil
        } catch LXDiskGuardError.sqlite(let dbErr) {
            logError("[logError]-- ❌ SQLite error: \(dbErr)")
            return nil
        } catch {
            logError("[logError]-- ❌ Unknown error: \(error)")
            return nil
        }
    }

    func safeWrite<T>(
        defaultValue: @autoclosure () -> T,
        _ block: (Database) throws -> T
    ) -> T {
        do {
            return try self?.write(block) ?? defaultValue()  // ✅ 复用抛错版 write
        } catch LXDiskGuardError.diskGone {
            logError("[logError]-- ⚠️ 磁盘已拔出，停止写入")
            return defaultValue()
        } catch LXDiskGuardError.notOpen {
            logError("[logError]-- ⚠️ 数据库未打开")
            return defaultValue()
        } catch LXDiskGuardError.sqlite(let dbErr) {
            logError("[logError]-- ❌ SQLite error: \(dbErr)")
            return defaultValue()
        } catch {
            logError("[logError]-- ❌ Unknown error: \(error)")
            return defaultValue()
        }
    }

    func safeWrite<T>(_ block: (Database) throws -> T) -> T? {
        do {
            return try self?.write(block)                    // ✅ 复用抛错版 write
        } catch LXDiskGuardError.diskGone {
            logError("[logError]-- ⚠️ 磁盘已拔出，停止写入")
            return nil
        } catch LXDiskGuardError.notOpen {
            logError("[logError]-- ⚠️ 数据库未打开")
            return nil
        } catch LXDiskGuardError.sqlite(let dbErr) {
            logError("[logError]-- ❌ SQLite error: \(dbErr)")
            return nil
        } catch {
            logError("[logError]-- ❌ Unknown error: \(error)")
            return nil
        }
    }

    func safeWriteVoid(_ block: (Database) throws -> Void) {
        _ = safeWrite(defaultValue: ()) { db in
            try block(db)
            return ()
        }
    }
}

// MARK: - DatabaseQueue 版（与 DatabasePool 版保持一致）

extension Optional where Wrapped == DatabaseQueue {
    @inline(__always)
    func read<T>(_ block: (Database) throws -> T) throws -> T {
        guard let queue = self else { throw LXDiskGuardError.notOpen }
        do {
            return try queue.read(block)
        } catch let e as DatabaseError {
            if e.isDiskGone {
                LXDatabaseManager.shared.closeIfOpen()
                throw LXDiskGuardError.diskGone(e.message ?? "External storage is not available")
            }
            throw LXDiskGuardError.sqlite(e)
        }
    }

    @inline(__always)
    func write<T>(_ block: (Database) throws -> T) throws -> T {
        guard let queue = self else { throw LXDiskGuardError.notOpen }
        do {
            return try queue.write(block)
        } catch let e as DatabaseError {
            if e.isDiskGone {
                LXDatabaseManager.shared.closeIfOpen()
                throw LXDiskGuardError.diskGone(e.message ?? "External storage is not available")
            }
            throw LXDiskGuardError.sqlite(e)
        }
    }
}

extension Optional where Wrapped == DatabaseQueue {
    func safeRead<T>(
        defaultValue: @autoclosure () -> T,
        _ block: (Database) throws -> T
    ) -> T {
        do {
            return try self?.read(block) ?? defaultValue()
        } catch LXDiskGuardError.diskGone {
            logError("[logError]-- ⚠️ 磁盘已拔出，停止查询")
            LXDatabaseManager.shared.markCorrupted()
            return defaultValue()
        } catch LXDiskGuardError.notOpen {
            logError("[logError]-- ⚠️ 数据库未打开")
            LXDatabaseManager.shared.markCorrupted()
            return defaultValue()
        } catch LXDiskGuardError.sqlite(let dbErr) {
            logError("[logError]-- ❌ SQLite error: \(dbErr)")
            LXDatabaseManager.shared.markCorrupted()
            return defaultValue()
        } catch {
            logError("[logError]-- ❌ Unknown error: \(error)")
            LXDatabaseManager.shared.markCorrupted()
            return defaultValue()
        }
    }

    func safeRead<T>(_ block: (Database) throws -> T) -> T? {
        do {
            return try self?.read(block)
        } catch LXDiskGuardError.diskGone {
            logError("[logError]-- ⚠️ 磁盘已拔出，停止查询")
            LXDatabaseManager.shared.markCorrupted()
            return nil
        } catch LXDiskGuardError.notOpen {
            logError("[logError]-- ⚠️ 数据库未打开")
            LXDatabaseManager.shared.markCorrupted()
            return nil
        } catch LXDiskGuardError.sqlite(let dbErr) {
            logError("[logError]-- ❌ SQLite error: \(dbErr)")
            LXDatabaseManager.shared.markCorrupted()
            return nil
        } catch {
            logError("[logError]-- ❌ Unknown error: \(error)")
            LXDatabaseManager.shared.markCorrupted()
            return nil
        }
    }

    func safeWrite<T>(
        defaultValue: @autoclosure () -> T,
        _ block: (Database) throws -> T
    ) -> T {
        do {
            return try self?.write(block) ?? defaultValue()
        } catch LXDiskGuardError.diskGone {
            logError("[logError]-- ⚠️ 磁盘已拔出，停止写入")
            return defaultValue()
        } catch LXDiskGuardError.notOpen {
            logError("[logError]-- ⚠️ 数据库未打开")
            return defaultValue()
        } catch LXDiskGuardError.sqlite(let dbErr) {
            logError("[logError]-- ❌ SQLite error: \(dbErr)")
            return defaultValue()
        } catch {
            logError("[logError]-- ❌ Unknown error: \(error)")
            return defaultValue()
        }
    }

    func safeWrite<T>(_ block: (Database) throws -> T) -> T? {
        do {
            return try self?.write(block)
        } catch LXDiskGuardError.diskGone {
            logError("[logError]-- ⚠️ 磁盘已拔出，停止写入")
            return nil
        } catch LXDiskGuardError.notOpen {
            logError("[logError]-- ⚠️ 数据库未打开")
            return nil
        } catch LXDiskGuardError.sqlite(let dbErr) {
            logError("[logError]-- ❌ SQLite error: \(dbErr)")
            return nil
        } catch {
            logError("[logError]-- ❌ Unknown error: \(error)")
            return nil
        }
    }

    func safeWriteVoid(_ block: (Database) throws -> Void) {
        _ = safeWrite(defaultValue: ()) { db in
            try block(db)
            return ()
        }
    }
}
