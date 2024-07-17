//
//  LexarLexarOSFileManager.h
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/21.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, LexarOSFileWriteStatus) {
    LexarOSFileWriteCanceled,      // 取消写入
    LexarOSFileWriteExecuting,     // 正在执行该写入
    LexarOSFileWriteFinished,      // 写入完成
    LexarOSFileWriteFailure        // 写入失败
};

@protocol LexarOSFileOperation;

typedef unsigned long long LexarOSFileInteger;
typedef void(^LexarOSFileOperationCompletionHandler)(id<LexarOSFileOperation> fileOperation, NSError *error);
typedef void(^LexarOSFileOperationProgress)(NSProgress *progress);
typedef void(^LexarOSFileCurrentOperationsFinished)(void);

@protocol LexarOSFileOperation <NSObject>

@property (nonatomic, copy) NSURL *sourceURL;
@property (nonatomic, copy) NSURL *dstURL;
@property (nonatomic, assign) LexarOSFileInteger sourceTotalBytes;
@property (nonatomic, assign) LexarOSFileInteger receivedCopiedBytes;
@property (nonatomic, assign) NSTimeInterval secondsRemaining;
@property (nonatomic, strong) NSError *error;
@property (nonatomic, copy, readonly) NSString *fileName;
@property (nonatomic, readonly, assign) BOOL isCancelled;
@property (nonatomic, strong) NSProgress *progress;
@property (nonatomic, assign) LexarOSFileWriteStatus writeState;

- (instancetype)initWithSourceURL:(NSURL *)sourceURL
                           desURL:(NSURL *)desURL
                         progress:(LexarOSFileOperationProgress)progress
                completionHandler:(LexarOSFileOperationCompletionHandler)completionHandler;

- (void)cancel;

@end

@interface LexarOSFileManager : NSObject

@property (nonatomic, assign) NSInteger maxConcurrentOperationCount;
@property (nonatomic, assign) NSUInteger pendingOperationCount;
@property (nonatomic, copy) LexarOSFileOperationProgress totalProgressBlock;
@property (nonatomic, assign) NSNumber *totalProgressValue;
@property (nonatomic, strong, readonly) NSArray<id<LexarOSFileOperation>> *operations;
/// 等到当前所有任务完成后，执行此回调
@property (nonatomic, copy) LexarOSFileCurrentOperationsFinished currentOperationsFinishedBlock;

+ (LexarOSFileManager *)defaultManager;

- (id<LexarOSFileOperation>)copyItemAtURL:(NSURL *)srcURL toURL:(NSURL *)dstURL progress:(LexarOSFileOperationProgress)progress completionHandler:(LexarOSFileOperationCompletionHandler)handler;

- (id<LexarOSFileOperation>)moveItemAtURL:(NSURL *)srcURL toURL:(NSURL *)dstURL progress:(LexarOSFileOperationProgress)progress completionHandler:(LexarOSFileOperationCompletionHandler)handler;

/// 取消所有任务
- (void)cancelAllOperation;

@end

NS_ASSUME_NONNULL_END
