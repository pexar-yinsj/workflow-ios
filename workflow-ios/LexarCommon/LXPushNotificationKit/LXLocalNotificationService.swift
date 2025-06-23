//
//  LXLocalNotificationService.swift
//  workflow-ios
//
//  Created by Lexar on 2024/12/12.
//

import UserNotifications

class LXLocalNotificationService {
    // 单例
    static let shared = LXLocalNotificationService()
    private init() {}
    
    // MARK: - Public Methods
    // 检查是否允许通知
    public func checkNotificationAccess (completion: @escaping (Bool) -> Void) {
        DispatchQueue.main.async { [self] in
            let mmkv = LXMMKVManager.shared.MMKV_Module_private()
            let accept = mmkv.bool(forKey: Module_private_keys.k_notificationPopupShowStatus)
            if accept == true {
                completion(true)
            } else {
                self.showNotificationAccessAlert(completion: completion)
            }
        }
    }
    
    // 清楚本地通知
    public func clearLocalNoitifications () {
        // 即将收到的
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        // 已经收到的
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
    }
    
    // 应用退到后台时发送通知
    public func pushLocalNotificationsWhenAppEnterBackground () {
        let model = LXLocalNotificationModel()
        model.notTitle = "Lexar"
        model.notBody = NSLocalizedString("app_filemanager_job_background_tip", comment: "")
        model.scheduleTimeInterval = 0.5
        model.isRepeat = false
        self.scheduleLocalNotificationWithModel(model)
    }
    
    // 备份完成后触发本地通知（包括备份成功、备份失败）
    public func pushLocalNotificationsWhenBackupFinish (backupSuccess: Bool?, msg: String?) {
        guard let sucess = backupSuccess else { return }
        let model = LXLocalNotificationModel()
        model.notBody = ""
        model.notTitle = "Lexar"
        model.scheduleTimeInterval = 0.5
        model.isRepeat = false
        if msg == nil {
            if (sucess) {
                model.notBody = NSLocalizedString("app_filemanager_offload_success_tip", comment: "")
            } else {
                model.notBody = NSLocalizedString("app_filemanager_offload_fail_tip", comment: "")
            }
        } else {
            model.notBody = msg!
        }
        self.scheduleLocalNotificationWithModel(model)
    }
    
    // MARK: - Private Methods
    
    // 发送本地通知
    private func scheduleLocalNotificationWithModel(_ model: LXLocalNotificationModel) {
        let mmkv = LXMMKVManager.shared.MMKV_Module_private()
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
    
    // 展示通知权限的弹窗
    private func showNotificationAccessAlert (completion: @escaping (Bool) -> Void) {
        DispatchQueue.main.async {
            let alertView = LXAlertView()
            let contentView = LXNotificationAlertView.init(frame:CGRect(x: 0, y: 0, width: 328, height: 370))
            contentView.allowClosure = {
                let mmkv = LXMMKVManager.shared.MMKV_Module_private()
                mmkv.set(true, forKey: Module_private_keys.k_notificationAcceptStatus)
                alertView.dismissCustomContentAlertView()
                self.requestNotificationAuthorizationWithCompletion {_ in
                    completion(true)
                }
            }
            contentView.cancleClosure = {
                let mmkv = LXMMKVManager.shared.MMKV_Module_private()
                mmkv.set(false, forKey: Module_private_keys.k_notificationAcceptStatus)
                alertView.dismissCustomContentAlertView()
                completion(false)
            }
            
            LXAlertView.showCustomContentAlertView(contentView)
        }
        let mmkv = LXMMKVManager.shared.MMKV_Module_private()
        mmkv.set(true, forKey: Module_private_keys.k_notificationPopupShowStatus)
    }
    
    // 请求本地通知授权
    private func requestNotificationAuthorizationWithCompletion(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                completion(true)
            } else {
                completion(false)
            }
        }
    }
}
