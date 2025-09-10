//
//  LXWebViewController.swift
//  workflow-ios
//
//  Created by jasper.zang on 2024/8/2.
//

import UIKit
import WebKit
import Network
import ProgressHUD

class LXWebViewController: LXBaseViewController {
    
    public var urlString: String = ""
    var isAlertPresenting: Bool = false
    var noNetView: UIView?
    
    private lazy var webView: WKWebView = {
        let webConfiguration = WKWebViewConfiguration()
        webView = WKWebView(frame: .zero, configuration: webConfiguration)
        webView.navigationDelegate = self
        
        return webView
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        titleView.rightBarType = .r_none
        titleView.leftBarType = .l_back_title
        titleView.title = ""
        titleView.backClosure = {[weak self] in
            guard let self = self else { return }
            if self.webView.canGoBack {
                self.webView.goBack()
            } else {
                self.dismiss(animated: true)
            }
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
                        var request = URLRequest(url: url)
                        request.cachePolicy = .reloadIgnoringLocalCacheData // 不使用缓存
                        self.webView.load(request)
                        // 确保无网络时移除了webView,此时要再添加一下
                        if self.webView.superview == nil {
                            self.view.addSubview(self.webView)
                        }
                        self.noNetView?.removeFromSuperview()
                    }
                }
            case .restricted:
                self.noNetworkView()
                break
            case .unknown:
                self.noNetworkView()
                break
            default:
                break
            }
        }
        
    }
        
    func noNetworkView() {
        webView.stopLoading()
        webView.removeFromSuperview()
        titleView.title = ""
        
        // Remove the existing noNetView if it exists
        noNetView?.removeFromSuperview()
        
        let noNetView = UIView()
        noNetView.backgroundColor = getLexarColor(type: .color_background0)
        self.noNetView = noNetView
        
        let img = UIImageView(image: UIImage(named: "net_error"))
        
        let netErrLabel = UILabel()
        netErrLabel.text = NSLocalizedString("connection_error_title", comment: "app_album_connection_error_title".lx_localized())
        netErrLabel.textColor = getLexarColor(type: .color_text0)
        netErrLabel.textAlignment = .center
        netErrLabel.font = getLexarFont(type: .font_heading4)
        
        let desLabel = UILabel()
        desLabel.text = NSLocalizedString("connection_error_desc", comment: "")
        desLabel.textColor = getLexarColor(type: .color_text1)
        desLabel.textAlignment = .center
        desLabel.numberOfLines = 0
        desLabel.font = getLexarFont(type: .font_body_regular2)
        
        noNetView.addSubview(img)
        noNetView.addSubview(netErrLabel)
        noNetView.addSubview(desLabel)
        
        view.addSubview(noNetView)
        
        // Calculate offset for center alignment considering status bar and titleView
        let offset = (kUIStatusBarHeight + titleView.frame.height) / 2
        
        // Centering noNetView
        noNetView.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview().offset(-offset) // Adjust vertically relative to titleView
            make.left.right.equalTo(0)
        }
        
        img.snp.makeConstraints { make in
            make.top.equalTo(0)
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview().offset(-offset)
        }
        
        netErrLabel.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(img.snp.bottom).offset(24)
            make.height.equalTo(28)
        }
        
        desLabel.snp.makeConstraints { make in
            make.left.right.equalTo(0)
            make.top.equalTo(netErrLabel.snp.bottom).offset(8)
        }
    }
    
    // 网络受限弹框
    func showNetworkSettingsAlert() {
        guard !isAlertPresenting else {
            return
        }
        
        let alert = UIAlertController(title: NSLocalizedString("network_restrict_issue_title", comment: ""), message: NSLocalizedString("network_restrict_issue_detail", comment: ""), preferredStyle: .alert)
        
        alert.addAction(UIAlertAction(title: NSLocalizedString("cancel", comment: ""), style: .cancel) { _ in
            self.isAlertPresenting = false
        })
        alert.addAction(UIAlertAction(title: NSLocalizedString("open_setting", comment: ""), style: .default, handler: { (_) in
            guard let settingsUrl = URL(string: UIApplication.openSettingsURLString) else {
                self.isAlertPresenting = false
                return
            }
            if UIApplication.shared.canOpenURL(settingsUrl) {
                UIApplication.shared.open(settingsUrl) { _ in
                    self.isAlertPresenting = false
                }
            } else {
                self.isAlertPresenting = false
            }
        }))
        
        isAlertPresenting = true
        present(alert, animated: true, completion: nil)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        ProgressHUD.dismiss()
        let websiteDataTypes = Set([WKWebsiteDataTypeCookies,
                                    WKWebsiteDataTypeLocalStorage,
                                    WKWebsiteDataTypeSessionStorage,
                                    WKWebsiteDataTypeIndexedDBDatabases,
                                    WKWebsiteDataTypeWebSQLDatabases])

        let dateFrom = Date(timeIntervalSince1970: 0)

        WKWebsiteDataStore.default().removeData(ofTypes: websiteDataTypes, modifiedSince: dateFrom) {
            print(message: "Cache cleared")
        }
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.removeFromSuperview()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let url = URL(string: self.urlString) {
            DispatchQueue.main.async {
                var request = URLRequest(url: url)
                request.cachePolicy = .reloadIgnoringLocalCacheData // 不使用缓存
                self.webView.load(request)
            }
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // 网络受限情况下，弹出自定义引导弹框
        if LexarNetworkAccessibility.isCurrentNetWorkRestricted() {
            showNetworkSettingsAlert()
        }
    }
    
}

extension LXWebViewController : WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        print(message: "网页加载成功")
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
    
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        ProgressHUD.dismiss()
        print(message: "网页加载失败:\(error.localizedDescription)")
    }
    
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
        ProgressHUD.dismiss()
        print(message: "网页加载失败:\(error.localizedDescription)")
        noNetworkView()
        print(message: "网页加载失败:\(error.localizedDescription)")
    }
}
