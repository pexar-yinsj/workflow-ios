//
//  Use this file to import your target's public headers that you would like to expose to Swift.
//

#ifndef workflow_ios_Bridging_Header_h
#define workflow_ios_Bridging_Header_h

#import <MMKV/MMKV.h>
//#import <FastImageCache.h>

//导入UMCommon的OC的头文件
// UMCommon
#if __has_include(<UMCommon/UMCommon.h>)
#import <UMCommon/UMCommon.h>
#import <UMCommon/UMConfigure.h>
#import <UMCommon/MobClick.h>
#endif

//导入UMAPM的OC的头文件
// UMAPM
#if __has_include(<UMAPM/UMLaunch.h>)
#import <UMAPM/UMLaunch.h>
#import <UMAPM/UMCrashConfigure.h>
#import <UMAPM/UMAPMConfig.h>
#endif

//导入UMCommonLog的OC的头文件(如需加入日志库 把此注释打开)

// UMCommonLog
#if __has_include(<UMCommonLog/UMCommonLogManager.h>)
#import <UMCommonLog/UMCommonLogManager.h>
#endif

#import "LexarOSFileManager.h"
#import "NSFileHandleHelper.h"

#endif /* workflow_ios_Bridging_Header_h */
