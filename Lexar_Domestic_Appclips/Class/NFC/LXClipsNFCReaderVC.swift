//
//  LXClipsNFCReaderVC.swift
//  Lexar_Domestic_Appclips
//
//  Created by Comic Zhang on 2025/4/11.
//

import UIKit
import CoreNFC

class LXClipsNFCReaderVC: UIViewController, NFCNDEFReaderSessionDelegate {

    private var nfcSession: NFCNDEFReaderSession?
    var pendingWriteMessage: NFCNDEFMessage?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    private func setupUI() {
        view.backgroundColor = .black

        // 背景图
        let backgroundImageView = UIImageView()
        backgroundImageView.image = UIImage(named: "registration_welcome_page") // NFC 背景图可替换
        backgroundImageView.contentMode = .scaleAspectFill
        backgroundImageView.clipsToBounds = true
        backgroundImageView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backgroundImageView)

        NSLayoutConstraint.activate([
            backgroundImageView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundImageView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            backgroundImageView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundImageView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        // 提示标签
        let titleLabel = UILabel()
        titleLabel.text = "请靠近 NFC 标签"
        titleLabel.textColor = .white
        titleLabel.font = UIFont.boldSystemFont(ofSize: 22)
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleLabel)

        NSLayoutConstraint.activate([
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        // 开始按钮
        let startButton = UIButton(type: .system)
        startButton.setTitle("开始 NFC 读取", for: .normal)
        startButton.setTitleColor(.white, for: .normal)
        startButton.backgroundColor = UIColor(red: 0, green: 0.67, blue: 0.52, alpha: 1) // #00AB84
        startButton.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .medium)
        startButton.layer.cornerRadius = 12
        startButton.translatesAutoresizingMaskIntoConstraints = false
        startButton.addTarget(self, action: #selector(startNFCSession), for: .touchUpInside)
        view.addSubview(startButton)

        NSLayoutConstraint.activate([
            startButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            startButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            startButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -50),
            startButton.heightAnchor.constraint(equalToConstant: 56)
        ])
    }

    // MARK: - NFC 启动逻辑
    @objc private func startNFCSession() {
        guard NFCNDEFReaderSession.readingAvailable else {
            print("[AppClips_NFC]--该设备不支持 NFC")
            return
        }

        // 示例 URL Payload（可换为你自己的 App Clip 链接）
        if let url = URL(string: "https://rmac-test.lexar.com/clip/123"),
           let payload = NFCNDEFPayload.wellKnownTypeURIPayload(url: url) {
            pendingWriteMessage = NFCNDEFMessage(records: [payload])
        } else {
            print("[AppClips_NFC]--无法构造 URL Payload")
            return
        }

        nfcSession = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
        nfcSession?.alertMessage = "请将手机靠近 NFC 标签"
        nfcSession?.begin()
    }
    
    func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {
        print("[AppClips_NFC]--Reader session 已激活")
    }

    // MARK: - NFC Delegate
    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        print("[AppClips_NFC]--NFC 读取失败：\(error.localizedDescription)")
    }
    
    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        // 必选，默认代码
        print("[AppClips_NFC]--默认读取到了 NDEF，记录数：\(messages.count)")
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        guard let tag = tags.first else {
            session.invalidate(errorMessage: "未检测到标签")
            return
        }

        session.connect(to: tag) { [weak self] error in
            guard let self = self else { return }

            if let error = error {
                session.invalidate(errorMessage: "连接失败：\(error.localizedDescription)")
                return
            }

            tag.readNDEF { message, error in
                if let error = error {
                    session.invalidate(errorMessage: "读取失败: \(error.localizedDescription)")
                    return
                }

                if let message = message {
                    print("[AppClips_NFC]--读取成功 NDEF 记录数：\(message.records.count)")
                }
                
                
                if let message = message {
                    for (i, record) in message.records.enumerated() {
                        print("[AppClips_NFC] ✅ 读取成功 - 记录 #\(i + 1)")
                        print("[AppClips_NFC] Type: \(record.type)")
                        print("[AppClips_NFC] Payload: \(record.payload as NSData)")
                        if let text = self.parseReadablePayload(from: record) {
                            print("[AppClips_NFC] Payload (NDEF Text): \(text)")
                        }
                    }
                } else {
                    print("[AppClips_NFC] ⚠️ 标签没有 NDEF 内容")
                }

                guard let writeMessage = self.pendingWriteMessage else {
                    session.invalidate(errorMessage: "无写入内容")
                    return
                }

                tag.queryNDEFStatus { (status, _, error) in
                    if let error = error {
                        session.invalidate(errorMessage: "获取状态失败：\(error.localizedDescription)")
                        return
                    }

                    guard status == .readWrite else {
                        session.invalidate(errorMessage: "标签不可写")
                        return
                    }

                    tag.writeNDEF(writeMessage) { error in
                        if let error = error {
                            session.invalidate(errorMessage: "写入失败：\(error.localizedDescription)")
                            print("[AppClips_NFC]-- 写入失败")
                        } else {
                            print("[AppClips_NFC]-- 写入成功")
                            session.alertMessage = "写入成功 ✅"
                            session.invalidate()
                        }
                    }
                    
                }
            }
        }
    }
    
    
    private func parseReadablePayload(from record: NFCNDEFPayload) -> String? {
        let payload = record.payload
        guard payload.count > 0 else { return nil }

        let typeString = String(data: record.type, encoding: .utf8) ?? "<unknown>"
        print("[AppClips_NFC] Type: \(typeString)")

        switch record.typeNameFormat {
        case .nfcWellKnown:
            if typeString == "T" {
                // NDEF Text 格式解析（带语言码）
                let statusByte = payload[0]
                let isUTF16 = (statusByte & 0x80) != 0
                let langCodeLength = Int(statusByte & 0x3F)
                let textStartIndex = 1 + langCodeLength
                guard textStartIndex <= payload.count else { return nil }
                let textData = payload[textStartIndex...]
                let encoding: String.Encoding = isUTF16 ? .utf16 : .utf8
                return String(data: textData, encoding: encoding)
            } else if typeString == "U" {
                // NDEF URI 格式解析
                let prefixMap: [UInt8: String] = [
                    0x00: "", 0x01: "http://www.", 0x02: "https://www.",
                    0x03: "http://", 0x04: "https://", 0x05: "tel:",
                    0x06: "mailto:", 0x07: "ftp://anonymous:anonymous@",
                    0x08: "ftp://ftp.", 0x09: "ftps://", 0x0A: "sftp://",
                    0x0B: "smb://", 0x0C: "nfs://", 0x0D: "ftp://",
                    0x0E: "dav://", 0x0F: "news:", 0x10: "telnet://",
                    0x11: "imap:", 0x12: "rtsp://", 0x13: "urn:",
                    0x14: "pop:", 0x15: "sip:", 0x16: "sips:", 0x17: "tftp:",
                    0x18: "btspp://", 0x19: "btl2cap://", 0x1A: "btgoep://",
                    0x1B: "tcpobex://", 0x1C: "irdaobex://", 0x1D: "file://",
                    0x1E: "urn:epc:id:", 0x1F: "urn:epc:tag:", 0x20: "urn:epc:pat:",
                    0x21: "urn:epc:raw:", 0x22: "urn:epc:", 0x23: "urn:nfc:"
                ]
                let prefixCode = payload[0]
                let prefix = prefixMap[prefixCode] ?? ""
                let uriData = payload.dropFirst()
                let uriBody = String(data: uriData, encoding: .utf8) ?? "<Invalid URI Body>"
                return prefix + uriBody
            } else {
                // 其他类型尝试直接解 UTF-8
                return String(data: payload, encoding: .utf8)
            }

        case .media, .absoluteURI, .nfcExternal:
            // MIME 类型或自定义类型，尝试 UTF-8 解码
            return String(data: payload, encoding: .utf8)

        default:
            // unknown / unchanged
            return nil
        }
    }
    

    private func openAppClipLink() {
        let urlString = "https://rmac-test.lexar.com/clip/123" // 替换为你的 App Clip URL
        guard let url = URL(string: urlString) else {
            print("❌ 无效 URL")
            return
        }

        DispatchQueue.main.async {
            UIApplication.shared.open(url, options: [:], completionHandler: { success in
                if success {
                    print("✅ 打开链接成功：\(urlString)")
                } else {
                    print("❌ 无法打开链接")
                }
            })
        }
    }
}

