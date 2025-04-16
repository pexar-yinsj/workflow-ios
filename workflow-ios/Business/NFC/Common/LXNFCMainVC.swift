//
//  LXNFCMainVC.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/10.
//

import UIKit
import CoreNFC
import SnapKit
import MessageUI

protocol LXNFCMainVCDelegate: AnyObject {
    func didRequestCleanupNFCModule()
}

class LXNFCMainVC: LexarViewController, NFCNDEFReaderSessionDelegate {
    
    weak var delegate: LXNFCMainVCDelegate?
    private let contentView = UIView()
    private let cardView = LXNFCCardView()
    
    private var nfcSession: NFCNDEFReaderSession?
    private var pendingWriteMessage: NFCNDEFMessage?
    
    private let emailButton = UIButton(type: .system)
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        createSubViews()
    }
    
    // MARK: - Private Methods
    private func createSubViews () {
        titleView.rightBarType = .r_exit
        titleView.leftBarType = .l_back
        titleView.title = "pSSD NFC Key".lx_localized()
        view.addSubview(titleView)
        
        titleView.dismissClosure = { [weak self] in
            guard let self = self else { return }
            self.delegate?.didRequestCleanupNFCModule()
        }
        
        contentView.isUserInteractionEnabled = true
        view.addSubview(contentView)
        contentView.backgroundColor = getLexarColor(type: .color_background0)
        contentView.snp.makeConstraints { make in
            make.left.right.bottom.equalTo(0)
            make.top.equalTo(titleView.snp.bottom).offset(0)
        }
        
        contentView.addSubview(cardView)
        cardView.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(20)
            make.left.right.equalToSuperview().inset(16)
            make.height.equalTo(160)
        }
        
        //        cardView.onSettingsTapped = { [weak self] in
        //            // 跳转到详情页或设置页
        //            let nfcReaderVC = LXNFCReaderVC()
        ////            self?.navigationController?.pushViewController(detailVC, animated: true)
        //            nfcReaderVC.modalPresentationStyle = .fullScreen
        //            self?.present(nfcReaderVC, animated: true)
        //        }
        
        // ✅ 在 VC 中给 cardView 添加点击手势
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleCardTapped))
        cardView.addGestureRecognizer(tap)
        cardView.isUserInteractionEnabled = true // 确保可以响应
        
        
        // 添加发送邮件按钮
        emailButton.setTitle("发送邮件", for: .normal)
        emailButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        emailButton.addTarget(self, action: #selector(handleEmailButtonTapped), for: .touchUpInside)
        emailButton.backgroundColor = .systemBlue
        emailButton.setTitleColor(.white, for: .normal)
        emailButton.layer.cornerRadius = 8
        contentView.addSubview(emailButton)

        emailButton.snp.makeConstraints { make in
            make.top.equalTo(cardView.snp.bottom).offset(20)
            make.centerX.equalToSuperview()
            make.width.equalTo(120)
            make.height.equalTo(44)
        }
    }
    
    @objc private func handleCardTapped() {
        print("[handleCardTapped]--卡片被点击")
//        let nfcReaderVC = LXNFCReaderVC()
//        nfcReaderVC.modalPresentationStyle = .fullScreen
//        self.present(nfcReaderVC, animated: true)
        startNFCSession()
    }
    
    
    // MARK: - NFC
    @objc private func startNFCSession() {
        guard NFCNDEFReaderSession.readingAvailable else {
            print("该设备不支持 NFC")
            return
        }
        
        if let url = URL(string: "https://rmac-test.lexar.com/clip/123"),
           let payload = NFCNDEFPayload.wellKnownTypeURIPayload(url: url) {
            pendingWriteMessage = NFCNDEFMessage(records: [payload])
        } else {
            print("❌ 构造 URL Payload 失败")
            return
        }
        
        nfcSession = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
        nfcSession?.alertMessage = "请将手机靠近 NFC 标签"
        nfcSession?.begin()
    }
    
    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        print("[NFC] 会话终止：\(error.localizedDescription)")
    }
    
    
    
    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        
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
                    session.invalidate(errorMessage: "读取失败：\(error.localizedDescription)")
                    return
                }
                
                if let message = message {
                    for (i, record) in message.records.enumerated() {
                        print("[NFC] 📥 读取记录 #\(i + 1)")
                        if let content = self.parseReadablePayload(from: record) {
                            print("[NFC] 📦 内容: \(content)")
                        }
                    }
                } else {
                    print("[NFC] ⚠️ 标签无内容")
                }
                
                // 可选跳转
                // self.openAppClipLink()
                
                guard let writeMessage = self.pendingWriteMessage else {
                    session.invalidate(errorMessage: "没有要写入的数据")
                    return
                }
                
                tag.queryNDEFStatus { status, _, error in
                    if let error = error {
                        session.invalidate(errorMessage: "状态错误：\(error.localizedDescription)")
                        return
                    }
                    
                    guard status == .readWrite else {
                        session.invalidate(errorMessage: "标签不可写")
                        return
                    }
                    
                    tag.writeNDEF(writeMessage) { error in
                        if let error = error {
                            session.invalidate(errorMessage: "写入失败：\(error.localizedDescription)")
                        } else {
                            session.alertMessage = "✅ 写入成功"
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
        
        switch record.typeNameFormat {
        case .nfcWellKnown where typeString == "U":
            let prefixMap: [UInt8: String] = [
                0x00: "", 0x01: "http://www.", 0x02: "https://www.",
                0x03: "http://", 0x04: "https://"
            ]
            let prefix = prefixMap[payload[0]] ?? ""
            let body = String(data: payload.dropFirst(), encoding: .utf8) ?? "<Invalid URI>"
            return prefix + body
        case .nfcWellKnown where typeString == "T":
            let status = payload[0]
            let langLen = Int(status & 0x3F)
            let isUTF16 = (status & 0x80) != 0
            let encoding: String.Encoding = isUTF16 ? .utf16 : .utf8
            return String(data: payload.dropFirst(1 + langLen), encoding: encoding)
        default:
            return String(data: payload, encoding: .utf8)
        }
    }
    
    private func openAppClipLink() {
        let urlString = "https://apps.apple.com/cn/app/lexar/id6470340588?l=en-GB"
        guard let url = URL(string: urlString) else { return }
        DispatchQueue.main.async {
            UIApplication.shared.open(url)
        }
    }
    
    //MARK:-- Email
    @objc private func handleEmailButtonTapped() {
        guard MFMailComposeViewController.canSendMail() else {
            let alert = UIAlertController(title: "无法发送邮件", message: "请在设备上配置邮件账户", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "确定", style: .default))
            present(alert, animated: true)
            return
        }

        let mailVC = MFMailComposeViewController()
        mailVC.mailComposeDelegate = self
        mailVC.setSubject("关于NFC功能的反馈")
        mailVC.setToRecipients(["support@example.com"])
        mailVC.setMessageBody("你好，我在使用 NFC 功能时遇到一些问题，希望可以得到帮助。", isHTML: false)
        present(mailVC, animated: true)
    }
}

extension LXNFCMainVC: MFMailComposeViewControllerDelegate {
    func mailComposeController(_ controller: MFMailComposeViewController,
                                didFinishWith result: MFMailComposeResult,
                                error: Error?) {
        controller.dismiss(animated: true)
        
        switch result {
        case .sent:
            print("✅ 邮件已发送")
        case .saved:
            print("💾 邮件已保存草稿")
        case .cancelled:
            print("❌ 邮件已取消")
        case .failed:
            print("⚠️ 邮件发送失败：\(error?.localizedDescription ?? "未知错误")")
        @unknown default:
            break
        }
    }
}


