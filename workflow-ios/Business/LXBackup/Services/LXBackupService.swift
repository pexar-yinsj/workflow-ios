//
//  LXBackupService.swift
//  workflow-ios
//
//  Created by Nilson on 2024/12/13.
//

class LXBackupService {
    
    // 单例
    static let shared = LXBackupService()
    
    private init() {}
    
    // 应用退到后台时发送通知
    open func pushLocalNotificationsWhenAppEnterBackground () {
        let model = LXLocalNotificationModel()
        model.notTitle = "Lexar"
        model.notBody = NSLocalizedString("app_filemanager_job_background_tip", comment: "")
        model.scheduleTimeInterval = 0.5
        model.isRepeat = false
        LXLocalNotificationService.scheduleLocalNotificationWithModel(model)
    }
    
    // 备份完成后触发本地通知（包括备份成功、备份失败）
    open func pushLocalNotificationsWhenBackupFinish (backupSuccess: Bool?, msg: String?) {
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
        LXLocalNotificationService.scheduleLocalNotificationWithModel(model)
    }
}
