//
//  LXAlertView.swift
//  workflow-ios
//
//  Created by Lexar on 2024/12/12.
//

class LXAlertView: UIView {
    // 展示自定弹窗
    public func showCustomContentAlertView (_ customContentView: UIView) {
        runOnMainThread { [self] in
            self.isUserInteractionEnabled = true
            self.backgroundColor = .black.withAlphaComponent(0.7)
            self.alertGetCurrentWindow()?.addSubview(self)
            self.snp.makeConstraints{ make in
                make.edges.equalToSuperview()
            }
            
            self.addSubview(customContentView)
            customContentView.snp.makeConstraints { make in
                make.center.equalTo(self.snp.center)
            }
        }
    }
    
    // 隐藏自定义弹窗
    public func dismissCustomContentAlertView () {
        runOnMainThread { [self] in
            self.isUserInteractionEnabled = false
            self.endEditing(true)
            self.removeFromSuperview()
        }
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    func alertGetCurrentWindow() -> UIWindow? {
        if Thread.isMainThread {
            let connectedScenes = UIApplication.shared.connectedScenes
                .filter({ $0.activationState == .foregroundActive })
                .compactMap({$0 as? UIWindowScene})
            let window = connectedScenes.first?
                .windows
                .first { $0.isKeyWindow }
            return window
        }
        return nil
    }
}
