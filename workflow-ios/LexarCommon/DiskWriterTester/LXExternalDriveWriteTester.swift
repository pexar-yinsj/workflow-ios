//
//  LXExternalDriveWriteTester.swift
//  Lexar
//
//  Created by Comic Zhang on 2024/11/18.
//

import Foundation

class LXExternalDriveWriteTester {
    private var timer: Timer?
    private let testFileName = ".write_test"
    private let testData: Data
    private let testFilePath: String
    private let writeQueue = DispatchQueue(label: "com.example.SSDWriteTester", qos: .background) // 后台队列

    init(ssdPath: String) {
        self.testFilePath = (ssdPath as NSString).appendingPathComponent(testFileName)
        self.testData = """
        This is a test file used to validate SSD write permissions.
        Temporary test content for SSD write verification.
        """.data(using: .utf8)!
    }

    func startTesting(interval: TimeInterval) {
        print(message: "[LXExternalDriveWriteTester] Starting write test to: \(testFilePath)")
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.performWriteTest()
        }
    }

    func stopTesting() {
        timer?.invalidate()
        timer = nil
        print(message: "[LXExternalDriveWriteTester] Write test stopped.")
    }

    private func performWriteTest() {
        writeQueue.async { [weak self] in
            guard let self = self else { return }
            do {
                // 写入测试文件
                try self.testData.write(to: URL(fileURLWithPath: self.testFilePath), options: .atomic)
                print(message: "[LXExternalDriveWriteTester] Write successful to \(self.testFilePath)")
            } catch {
                // 捕获写入错误
                print(message :"[LXExternalDriveWriteTester] Write failed to \(self.testFilePath): \(error.localizedDescription)")
            }
        }
    }
}
