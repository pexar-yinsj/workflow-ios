//
//  LXLocalNotificationService.swift
//  workflow-ios
//
//  Created by Lexar on 2024/12/12.
//

import UserNotifications

class LXLocalNotificationService {
    
    // MARK: - Public Methods
    
    // 检查是否允许通知
    open class func checkNotificationAccess (completion: @escaping (Bool) -> Void) {
        DispatchQueue.main.async { [self] in
            let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
            let accept = mmkv.bool(forKey: Module_private_keys.k_notificationPopupShowStatus)
            if accept == true {
                completion(true)
            } else {
                self.showNotificationAccessAlert(completion: completion)
            }
        }
    }
    
    // 发送本地通知
    open class func scheduleLocalNotificationWithModel(_ model: LXLocalNotificationModel) {
        let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
        let accept = mmkv.bool(forKey: Module_private_keys.k_notificationAcceptStatus)
        if accept != true {
            return
        }
        
        self.requestNotificationAuthorizationWithCompletion{ granted in
            if granted {
                let content = UNMutableNotificationContent()
                content.title = !(model.notTitle).isEmpty ? model.notTitle : "新消息"
                content.body = !(model.notBody).isEmpty ? model.notBody : ""
                content.sound = model.notSound
                
                // 推送触发条件
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: model.scheduleTimeInterval, repeats: model.isRepeat)
                let notiRequest = UNNotificationRequest(identifier: "localNotification", content: content, trigger: trigger)
                UNUserNotificationCenter.current().add(notiRequest) { (error) in
                    if let err = error {
                        print(message: "======= 推送失败：\(err.localizedDescription)")
                    } else {
                        print(message: "======= 推送成功")
                    }
                }
            } else {
                print(message: "======= 未开通本地通知权限")
            }
        }
    }
    
    // 清楚本地通知
    open class func clearLocalNoitifications () {
        // 即将收到的
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        // 已经收到的
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
    }
    
    // MARK: - Private Methods
    
    // 展示通知权限的弹窗
    private class func showNotificationAccessAlert (completion: @escaping (Bool) -> Void) {
        DispatchQueue.main.async {
            let alertView = LXAlertView()
            let contentView = LXNotificationAlertView.init(frame:CGRect(x: 0, y: 0, width: 328, height: 370))
            contentView.allowClosure = {
                let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
                mmkv.set(true, forKey: Module_private_keys.k_notificationAcceptStatus)
                alertView.dismissCustomContentAlertView()
                self.requestNotificationAuthorizationWithCompletion {_ in
                    completion(true)
                }
            }
            contentView.cancleClosure = {
                let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
                mmkv.set(false, forKey: Module_private_keys.k_notificationAcceptStatus)
                alertView.dismissCustomContentAlertView()
                completion(false)
            }
            
            alertView.showCustomContentAlertView(contentView)
        }
        let mmkv = LexarMMKVManager.shared.MMKV_Module_private()
        mmkv.set(true, forKey: Module_private_keys.k_notificationPopupShowStatus)
    }
    
    // 请求本地通知授权
    private class func requestNotificationAuthorizationWithCompletion(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                completion(true)
            } else {
                completion(false)
            }
        }
    }
}
