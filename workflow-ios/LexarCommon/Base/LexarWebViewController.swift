//
//  LexarWebViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/2.
//

import UIKit
import WebKit
import Network
import ProgressHUD

class LexarWebViewController: LexarViewController {
    
    public var urlString: String = ""
    
    private lazy var webView: WKWebView = {
        let webConfiguration = WKWebViewConfiguration()
        webConfiguration.allowsInlineMediaPlayback = true
        webView = WKWebView(frame: .zero, configuration: webConfiguration)
//        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.navigationDelegate = self
        
        return webView
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        titleView.rightBarType = .r_none
        titleView.leftBarType = .l_back_title
        titleView.title = ""
        titleView.backClosure = {
            self.dismiss(animated: true)
        }
        view.addSubview(titleView)
        view.addSubview(webView)
        webView.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.bottom.equalTo(-24)
            make.top.equalTo(titleView.snp.bottom)
        }
        
        LexarNetworkAccessibility.start()
        LexarNetworkAccessibility.configAlertStyle(type: .custom,closeEnable: false,tintColor: .black)
        LexarNetworkAccessibility.reachabilityUpdateCallBack = { state in
            guard let state = state else { return }
            switch state {
            case .available:
                if let url = URL(string: self.urlString) {
                    DispatchQueue.main.async {
                        let request = URLRequest(url: url)
                        self.webView.load(request)
                    }
                }
            case .restricted:
                LexarAlertController.alert("", message: "未允许访问网络", buttons: ["设置", NSLocalizedString("ok", comment: "")]) { UIAlertAction, index in
                    
                }
                break
            case .unknown:
                LexarAlertController.alert("", message: "无网络链接", buttons: ["设置", NSLocalizedString("ok", comment: "")]) { UIAlertAction, index in
                    
                }
                break
            default:
                break
            }
        }
    }
    
}

extension LexarWebViewController : WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        ProgressHUD.dismiss()
        webView.evaluateJavaScript("document.title") { (result, error) in
            if let title = result as? String {
                self.titleView.title = title
                self.titleView.titleLabel.snp.remakeConstraints { make in
                    make.top.bottom.equalTo(0)
                    make.centerX.equalTo(self.titleView.snp.centerX)
                }
            }
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        ProgressHUD.animate()
        print(message: "开始加载网页")
    }
}
