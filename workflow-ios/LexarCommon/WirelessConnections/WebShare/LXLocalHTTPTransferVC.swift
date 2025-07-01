//
//  LXLocalHTTPTransferVC.swift
//  workflow-ios
//
//  Created by Comic Zhang on 6/30/25.
//

import UIKit
import Network

class LXLocalHTTPTransferVC: LXBaseViewController {
    private let statusLabel = UILabel()
    private let discoveredLabel = UILabel()
    private var discoveredHosts: [(name: String, host: String, port: Int)] = []
    private var scanTimer: Timer?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        title = "HTTP局域网传输"

        setupUI()

        // 启动本地服务
        LXLocalHTTPTransferService.shared.delegate = self
//        LXLocalHTTPTransferService.shared.startServer()

        // 显示本机 IP 状态
        updateLocalIPStatus()

        // 启动定时扫描
        startScanning()
    }
    
     

    private func setupUI() {
        titleView.rightBarType = .r_exit
        titleView.leftBarType = .l_back
        titleView.title = NSLocalizedString("Http Transfer", comment: "")
        titleView.dismissClosure = { [weak self] in
            guard let self = self else { return }
            print("[LXLocalHTTPTransferVC]-- dismissClosure")
            self.dismiss(animated: true)
        }
            
        view.addSubview(titleView)
        
        statusLabel.font = UIFont.systemFont(ofSize: 16)
        statusLabel.numberOfLines = 0
        view.addSubview(statusLabel)
        
        discoveredLabel.font = UIFont.systemFont(ofSize: 14)
        discoveredLabel.numberOfLines = 0
        view.addSubview(discoveredLabel)
        
        statusLabel.snp.makeConstraints { make in
//            make.top.equalTo(view.safeAreaLayoutGuide.snp.top).offset(20)
            make.top.equalTo(titleView.snp.bottom).offset(20)
            make.left.right.equalToSuperview().inset(16)
        }
        
        discoveredLabel.snp.makeConstraints { make in
            make.top.equalTo(statusLabel.snp.bottom).offset(20)
            make.left.right.equalTo(statusLabel)
        }
    }

    private func updateLocalIPStatus() {
        if let ip = getWiFiAddress() {
            statusLabel.text = "本机服务运行中：\nhttp://\(ip):8080"
        } else {
            statusLabel.text = "⚠️ 无法获取 IP 地址，可能未连接 Wi-Fi"
        }
    }

    private func startScanning() {
        scanTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            
            // 仅显示“扫描中”，不立即清空 discoveredLabel，避免 flicker
            
            // ✅ 只有在未发现任何设备时，才显示“扫描中...”
            if self.discoveredHosts.isEmpty {
                self.discoveredLabel.text = "扫描中..."
            }
            
            LXLocalHTTPTransferService.shared.scanForPeers()
        }
    }

    deinit {
        scanTimer?.invalidate()
    }

    private func getWiFiAddress() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        if getifaddrs(&ifaddr) == 0 {
            var ptr = ifaddr
            while ptr != nil {
                if let interface = ptr?.pointee {
                    let addrFamily = interface.ifa_addr.pointee.sa_family
                    if addrFamily == UInt8(AF_INET),
                       let name = String(validatingUTF8: interface.ifa_name),
                       name == "en0" {
                        var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                        getnameinfo(interface.ifa_addr, socklen_t(interface.ifa_addr.pointee.sa_len),
                                    &hostname, socklen_t(hostname.count),
                                    nil, socklen_t(0), NI_NUMERICHOST)
                        address = String(cString: hostname)
                        break
                    }
                }
                ptr = ptr?.pointee.ifa_next
            }
            freeifaddrs(ifaddr)
        }
        return address
    }
}

extension LXLocalHTTPTransferVC: LXHTTPTransferDelegate {
//    func didDiscoverHost(name: String, host: String, port: Int) {
//        print("[LXLocalHTTPTransferVC]-- didDiscoverHost name: \(name) host \(host) port:\(port)")
//        DispatchQueue.main.async {
//            // 避免重复添加同一个 host:port
//            if !self.discoveredHosts.contains(where: { $0.host == host && $0.port == port }) {
//                self.discoveredHosts.append((name, host, port))
//            }
//
//            let list = self.discoveredHosts.map { "\($0.name): \($0.host):\($0.port)" }
//                .joined(separator: "\n")
//            
//            if self.discoveredHosts.isEmpty {
//                self.discoveredLabel.text = "暂无设备发现"
//            } else {
//                self.discoveredLabel.text = "发现的设备：\n\(list)"
//            }
//        }
//    }

    func didDiscoverHost(name: String, host: String, port: Int) {
        print("[LXLocalHTTPTransferVC]-- didDiscoverHost name: \(name) host \(host) port:\(port)")
        DispatchQueue.main.async {
            let newHost = (name, host, port)
            
            // ✅ 查找已有项
            if !self.discoveredHosts.contains(where: { $0.host == host && $0.port == port }) {
                self.discoveredHosts.append(newHost)
            }

            // ✅ 更新 UI
            let list = self.discoveredHosts.map { "\($0.name): \($0.host):\($0.port)" }
                .joined(separator: "\n")
            self.discoveredLabel.text = self.discoveredHosts.isEmpty
                ? "暂无设备发现"
                : "发现的设备：\n\(list)"
        }
    }
    
    func didUploadFile(success: Bool, toHost: String) {
        print("[LXLocalHTTPTransferVC]-- success \(success) toHost \(toHost)")
    }
}


