//
//  LXReportManager.swift
//  Lexar
//
//  Created by Comic Zhang on 2024/11/11.
//

import Foundation

struct ReportConfig {
    // 正式环境
    static let umengAppKey = "65939ee295b14f599d0dbd7b"
    static let appChannel = "App Store"
    
    // 开发环境 TODO:Comic
    static let umengAppKey_Dev = "65939ee295b14f599d0dbd7b" // 开发环境的 Umeng App Key
    static let appChannel_Dev = "Development"
}

// 导入 SDK
#if DOMESTIC
import UMCommon
#elseif INTERNATIONAL
import FirebaseCore
import FirebaseAnalytics
import FirebaseCrashlytics
#elseif DEV_ENV
import UMCommon
// Additional local configuration imports can be added here
#endif

class LXReportManager {
    // 单例模式
    static let shared = LXReportManager()
    private var isInitialized = false  // Flag to track initialization status

    private init() {
        // 私有初始化，确保单例
    }
    
    // 初始化 SDK
    func initialize() {
        guard !isInitialized else { return }  // Check if already initialized
             isInitialized = true
        print("[LXReportManager] 开启数据上报")
        
        #if DOMESTIC
                UMCommonLogManager.setUp()
        
                let apmConfig = UMAPMConfig.default()
                apmConfig.crashAndBlockMonitorEnable = true
                apmConfig.launchMonitorEnable = true
                apmConfig.memMonitorEnable = true
                apmConfig.oomMonitorEnable = true
                apmConfig.networkEnable = true
                UMCrashConfigure.setAPMConfig(apmConfig)
        
                UMConfigure.initWithAppkey(ReportConfig.umengAppKey, channel: ReportConfig.appChannel)
                #if DEBUG
                // 设置调试日志输出
                UMConfigure.setLogEnabled(false)  // 设置为 true 可输出日志，便于调试
        #endif
        #elseif INTERNATIONAL
                FirebaseApp.configure()
        
                // ⚠️ 关键：启用 Crashlytics 收集（你缺少这行！）
                #if DEBUG
                Crashlytics.crashlytics().setCrashlyticsCollectionEnabled(true)
                #endif
        
                // 可选：添加自定义Key用于调试（不需要userID）
                #if DEBUG
                        Crashlytics.crashlytics().setCustomValue("debug", forKey: "build_type")
                #else
                        Crashlytics.crashlytics().setCustomValue("release", forKey: "build_type")
                #endif
                
        #elseif DEV_ENV
                UMConfigure.initWithAppkey(ReportConfig.umengAppKey_Dev, channel: ReportConfig.appChannel_Dev)
                UMConfigure.setLogEnabled(true)
        #if DEBUG
                // 设置调试日志输出
                UMConfigure.setLogEnabled(true)  // 设置为 true 可输出日志，便于调试
        #endif
        #endif
    }
    
    // 基础事件上报
    func logEvent(name: String, parameters: [String: Any]?) {
        #if DOMESTIC || DEV_ENV
        MobClick.event(name, attributes: parameters ?? [:])  // 解包参数 // 使用 MobClick 进行事件上报
        #else
        Analytics.logEvent(name, parameters: parameters)
        #endif
    }
    
    // 崩溃上报
    func logError(error: Error, description: String? = nil) {
        #if DOMESTIC || DEV_ENV
        // 友盟暂不提供详细崩溃记录接口，可以按需求扩展
        let errorInfo: [String: Any] = [
             "errorDescription": error.localizedDescription,
             "additionalInfo": description ?? ""
         ]
         MobClick.event("error_event", attributes: errorInfo)  // 使用自定义事件记录错误
        #elseif INTERNATIONAL
//        Crashlytics.crashlytics().record(error: error)
//        if let description = description {
//            Crashlytics.crashlytics().log(description)
//        }
        #endif
    }
    
    // 自定义事件统计
    func trackCustomEvent(eventName: String, parameters: [String: Any]? = nil) {
        #if DOMESTIC || DEV_ENV
        MobClick.event(eventName, attributes: parameters ?? [:])
        #elseif INTERNATIONAL
        Analytics.logEvent(eventName, parameters: parameters)
        #endif
    }
}

