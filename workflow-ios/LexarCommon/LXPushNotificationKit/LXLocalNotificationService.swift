//
//  LXLocalNotificationService.swift
//  workflow-ios
//
//  Created by Lexar on 2024/12/12.
//

import UserNotifications

class LXLocalNotificationService {
    
    // 请求本地通知授权
    open class func requestNotificationAuthorizationWithCompletion(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                completion(true)
            } else {
                completion(false)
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
        
        requestNotificationAuthorizationWithCompletion{ granted in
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
    
    
}
