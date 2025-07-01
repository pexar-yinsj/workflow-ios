//
//  LXLocalHTTPTransferService.swift
//  workflow-ios
//
//  Created by Comic Zhang on 6/30/25.
//

// LXLocalHTTPTransferService.swift

import Foundation
import GCDWebServer
import Network

protocol LXHTTPTransferDelegate: AnyObject {
    func didDiscoverHost(name: String, host: String, port: Int)
    func didUploadFile(success: Bool, toHost: String)
}

class LXLocalHTTPTransferService: NSObject {
    static let shared = LXLocalHTTPTransferService()

    private var webServer = GCDWebServer()
    private let port: UInt = 8080
    private let sharedFolderURL: URL
    private var browser: NetServiceBrowser?
    private var discoveredServices: [NetService] = []
    // 在类中添加属性
    private var resolvedServices: Set<String> = []

    weak var delegate: LXHTTPTransferDelegate?

    private override init() {
        sharedFolderURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!.appendingPathComponent("SharedPhotos")
        super.init()
    }

    // MARK: - 启动本地 HTTP Server
//    func startServer() {
//        try? FileManager.default.createDirectory(at: sharedFolderURL, withIntermediateDirectories: true, attributes: nil)
//
//        webServer.addHandler(forMethod: "POST", pathRegex: "/upload/.*", request: GCDWebServerDataRequest.self) { request in
//            guard let dataRequest = request as? GCDWebServerDataRequest else {
//                return GCDWebServerResponse(statusCode: 400)
//            }
//            let fileName = request.url.lastPathComponent
//            let fileURL = self.sharedFolderURL.appendingPathComponent(fileName)
//            try? dataRequest.data.write(to: fileURL)
//            return GCDWebServerResponse(statusCode: 200)
//        }
//
//        do {
//            try webServer.start(options: [
//                GCDWebServerOption_Port: port,
//                GCDWebServerOption_BonjourName: UIDevice.current.name,
//                GCDWebServerOption_BonjourType: "_http._tcp.",
//                GCDWebServerOption_AutomaticallySuspendInBackground: false
//            ])
//            print("[LXLocalHTTPTransferService]-- 本地服务启动: \(webServer.serverURL?.absoluteString ?? "无效地址")")
//        } catch {
//            print("[LXLocalHTTPTransferService]-- ❌ 启动失败: \(error)")
//        }
//    }

    func startServer() {
        DispatchQueue.global(qos: .default).async { [weak self] in
            guard let self = self else { return }

            // 确保共享文件夹存在
            try? FileManager.default.createDirectory(at: self.sharedFolderURL, withIntermediateDirectories: true, attributes: nil)

            self.webServer.addHandler(forMethod: "POST", pathRegex: "/upload/.*", request: GCDWebServerDataRequest.self) { request in
                guard let dataRequest = request as? GCDWebServerDataRequest else {
                    return GCDWebServerResponse(statusCode: 400)
                }
                let fileName = request.url.lastPathComponent
                let fileURL = self.sharedFolderURL.appendingPathComponent(fileName)
                try? dataRequest.data.write(to: fileURL)
                return GCDWebServerResponse(statusCode: 200)
            }

            do {
                try self.webServer.start(options: [
                    GCDWebServerOption_Port: self.port,
                    GCDWebServerOption_BonjourName: UIDevice.current.name,
                    GCDWebServerOption_BonjourType: "_http._tcp.",
                    GCDWebServerOption_AutomaticallySuspendInBackground: false
                ])
                DispatchQueue.main.async {
                    print("[LXLocalHTTPTransferService]-- ✅ 本地服务启动: \(self.webServer.serverURL?.absoluteString ?? "无效地址")")
                }
            } catch {
                DispatchQueue.main.async {
                    print("[LXLocalHTTPTransferService]-- ❌ 启动失败: \(error)")
                }
            }
        }
    }
    
    func stopServer() {
        webServer.stop()
    }

    // MARK: - 局域网扫描其他设备
    func scanForPeers() {
        browser = NetServiceBrowser()
        browser?.delegate = self
        browser?.searchForServices(ofType: "_http._tcp.", inDomain: "local.")
    }

    // MARK: - 上传数据到指定主机
    func upload(data: Data, toHost host: String, port: Int, fileName: String) {
        guard let url = URL(string: "http://\(host):\(port)/upload/\(fileName)") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")

        let task = URLSession.shared.uploadTask(with: request, from: data) { _, response, error in
            if let error = error {
                print("[LXLocalHTTPTransferService]-- ❌ 上传失败: \(error)")
                self.delegate?.didUploadFile(success: false, toHost: host)
            } else {
                print("[LXLocalHTTPTransferService]-- ✅ 上传成功")
                self.delegate?.didUploadFile(success: true, toHost: host)
            }
        }
        task.resume()
    }
}

//extension LXLocalHTTPTransferService: NetServiceBrowserDelegate, NetServiceDelegate {
//    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
//        print("[LXLocalHTTPTransferService]-- 👀 发现服务: \(service.name)")
//        
//        service.delegate = self
//
//        // 加入强引用列表，避免 resolve 期间释放
//        discoveredServices.append(service)
//        
//        // 加锁避免重复 resolve
//        if !resolvedServices.contains(service.name) {
//            resolvedServices.insert(service.name)
//            service.resolve(withTimeout: 3)
//        }
//    }
//    
////    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
////        print("[LXLocalHTTPTransferService]-- 👀 发现服务: \(service.name)")
////
////        service.delegate = self
////        discoveredServices.append(service)
////
////        // trick: 延迟执行以等待系统自动填充 addresses
////        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
////            self?.handleResolvedAddress(for: service)
////        }
////    }
//    
//    private func handleResolvedAddress(for service: NetService) {
//        guard let addresses = service.addresses else {
//            print("[LXLocalHTTPTransferService]-- ❌ 无地址: \(service.name)")
//            return
//        }
//
//        for addressData in addresses {
//            addressData.withUnsafeBytes { (pointer: UnsafeRawBufferPointer) in
//                guard let addr = pointer.baseAddress?.assumingMemoryBound(to: sockaddr.self) else { return }
//
//                var hostBuffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
//                var portBuffer = [CChar](repeating: 0, count: Int(NI_MAXSERV))
//
//                let result = getnameinfo(
//                    addr,
//                    socklen_t(addr.pointee.sa_len),
//                    &hostBuffer,
//                    socklen_t(hostBuffer.count),
//                    &portBuffer,
//                    socklen_t(portBuffer.count),
//                    NI_NUMERICHOST | NI_NUMERICSERV
//                )
//
//                if result == 0 {
//                    let ip = String(cString: hostBuffer)
//                    let port = Int(String(cString: portBuffer)) ?? service.port
//                    print("[LXLocalHTTPTransferService]-- ✅ 设备: \(service.name) \(ip):\(port)")
//                    delegate?.didDiscoverHost(name: service.name, host: ip, port: port)
//                }
//            }
//        }
//    }
//
//    func netServiceDidResolveAddress(_ sender: NetService) {
////        if let hostName = sender.hostName {
////            print("[LXLocalHTTPTransferService]-- ✅ 发现设备: \(sender.name) \(hostName):\(sender.port)")
////            delegate?.didDiscoverHost(name: sender.name, host: hostName, port: sender.port)
////        }
//        handleResolvedAddress(for: sender)
//    }
//
//    func netService(_ sender: NetService, didNotResolve errorDict: [String : NSNumber]) {
//        print("[LXLocalHTTPTransferService]-- ❌ 无法解析: \(sender.name)")
//    }
//
//    func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {
//        print("[LXLocalHTTPTransferService]-- ℹ️ 设备离开: \(service.name)")
//    }
//
//    func netServiceBrowserDidStopSearch(_ browser: NetServiceBrowser) {
//        print("[LXLocalHTTPTransferService]-- 🔍 停止扫描")
//    }
//
//    func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String : NSNumber]) {
//        print("[LXLocalHTTPTransferService]-- ❌ 浏览失败: \(errorDict)")
//    }
//}

extension LXLocalHTTPTransferService: NetServiceBrowserDelegate, NetServiceDelegate {
    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        print("[LXLocalHTTPTransferService]-- 👀 發現服務: \(service.name)")

        service.delegate = self

        // 利用 service.name + type + domain 作为唯一标识
        let uniqueKey = "\(service.type)-\(service.name)-\(service.domain)"
        guard !resolvedServices.contains(uniqueKey) else { return }
        resolvedServices.insert(uniqueKey)

        discoveredServices.append(service)

        // 延迟 resolve 是有必要的，并且能避免 crash
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            service.resolve(withTimeout: 3)
        }
    }

    func netServiceDidResolveAddress(_ sender: NetService) {
        handleResolvedAddress(for: sender)
    }

    private func handleResolvedAddress(for service: NetService) {
        guard let addresses = service.addresses, !addresses.isEmpty else {
            print("[LXLocalHTTPTransferService]-- ❌ 无地址: \(service.name)")
            return
        }

        for addressData in addresses {
            addressData.withUnsafeBytes { (pointer: UnsafeRawBufferPointer) in
                guard let addr = pointer.baseAddress?.assumingMemoryBound(to: sockaddr.self) else { return }

                var hostBuffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                var portBuffer = [CChar](repeating: 0, count: Int(NI_MAXSERV))

                let result = getnameinfo(
                    addr,
                    socklen_t(addr.pointee.sa_len),
                    &hostBuffer,
                    socklen_t(hostBuffer.count),
                    &portBuffer,
                    socklen_t(portBuffer.count),
                    NI_NUMERICHOST | NI_NUMERICSERV
                )

                if result == 0 {
                    let ip = String(cString: hostBuffer)
                    let port = Int(String(cString: portBuffer)) ?? service.port
                    print("[LXLocalHTTPTransferService]-- ✅ 设备: \(service.name) \(ip):\(port)")
                    delegate?.didDiscoverHost(name: service.name, host: ip, port: port)
                }
            }
        }
    }

    func netService(_ sender: NetService, didNotResolve errorDict: [String : NSNumber]) {
        print("[LXLocalHTTPTransferService]-- ❌ 无法解析: \(sender.name)")
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {
        print("[LXLocalHTTPTransferService]-- ℹ️ 设备离开: \(service.name)")
    }

    func netServiceBrowserDidStopSearch(_ browser: NetServiceBrowser) {
        print("[LXLocalHTTPTransferService]-- 🔍 停止扫描")
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String : NSNumber]) {
        print("[LXLocalHTTPTransferService]-- ❌ 浏览失败: \(errorDict)")
    }
}
