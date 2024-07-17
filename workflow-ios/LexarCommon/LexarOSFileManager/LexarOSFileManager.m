//
//  LexarLexarOSFileManager.m
//  workflow-ios
//
//  Created by jasper.zang on 2024/6/21.
//

#import "LexarOSFileManager.h"
#include "copyfile.h"

#define TIME_REMAINING_SMOOTHING_FACTOR 0.2f

static void *FileProgressObserverContext = &FileProgressObserverContext;

@interface LexarOSFileManager ()

@property (nonatomic, strong) NSMutableArray<id<LexarOSFileOperation>> *operations;
@property (nonatomic, strong) NSOperationQueue *operationQueue;
@property (nonatomic, strong) NSProgress *totalProgress;

@end

@interface LexarOSFileOperation : NSOperation <LexarOSFileOperation>

@property (nonatomic, copy) NSURL *sourceURL;
@property (nonatomic, copy) NSURL *dstURL;
@property (nonatomic, assign) LexarOSFileInteger sourceTotalBytes;
@property (nonatomic, assign) LexarOSFileInteger receivedCopiedBytes;
@property (nonatomic, assign) NSTimeInterval secondsRemaining;
@property (nonatomic, strong) NSError *error;
@property (nonatomic, copy, readonly) NSString *fileName;
@property (nonatomic, strong) NSFileManager *fileManager;
@property (nonatomic, strong) NSProgress *progress;

@property (nonatomic, getter = isFinished) BOOL finished;
@property (nonatomic, getter = isExecuting) BOOL executing;
@property (nonatomic, getter = isCancelled) BOOL cancelled;

@property (nonatomic, assign) LexarOSFileWriteStatus writeState;
@property (nonatomic, strong) NSNumber *progressValue;

@property (nonatomic, copy) LexarOSFileOperationCompletionHandler completionHandler;
@property (nonatomic, copy) LexarOSFileOperationProgress progressBlock;

@end

@implementation LexarOSFileManager

#pragma mark - initialized

+ (LexarOSFileManager *)defaultManager {
    static LexarOSFileManager *_instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        _instance = [LexarOSFileManager new];
    });
    return _instance;
}


- (instancetype)init {
    self = [super init];
    if (self) {
        _operationQueue = [NSOperationQueue new];
        _maxConcurrentOperationCount = 3;
        _operationQueue.maxConcurrentOperationCount = _maxConcurrentOperationCount;
        _operations = [NSMutableArray array];
        _totalProgress = [NSProgress progressWithTotalUnitCount:0];
        [_totalProgress addObserver:self
                         forKeyPath:NSStringFromSelector(@selector(fractionCompleted))
                            options:NSKeyValueObservingOptionInitial
                            context:FileProgressObserverContext];
        
    }
    return self;
}

- (void)setMaxConcurrentOperationCount:(NSInteger)maxConcurrentOperationCount {
    _maxConcurrentOperationCount = MIN(0, maxConcurrentOperationCount);
    self.operationQueue.maxConcurrentOperationCount = maxConcurrentOperationCount;
}


- (NSUInteger)pendingOperationCount {
    NSPredicate *predicate = [NSPredicate predicateWithFormat:@"isFinished == NO"];
    return [self.operations filteredArrayUsingPredicate:predicate].count;
}

- (NSNumber *)totalProgressValue {
    return @(self.totalProgress.fractionCompleted);
}

#pragma mark - observe Value change
- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey,id> *)change context:(void *)context {
    if (context == FileProgressObserverContext && object == self.totalProgress) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (self.totalProgressBlock) {
//                if (self.totalProgress.completedUnitCount > self.totalProgress.totalUnitCount) {
//                    self.totalProgress.completedUnitCount = self.totalProgress.totalUnitCount;
//                }
                self.totalProgressBlock(self.totalProgress);
            }
        });
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

- (void)dealloc {
    [self.totalProgress removeObserver:self
                            forKeyPath:NSStringFromSelector(@selector(fractionCompleted))
                               context:FileProgressObserverContext];
}

- (void)resetProgress {
    BOOL hasActiveFlag = [self operations].count;
    if (hasActiveFlag == NO) {
        @try {
            [self.totalProgress removeObserver:self forKeyPath:NSStringFromSelector(@selector(fractionCompleted)) context:FileProgressObserverContext];
        } @catch (NSException *exception) {
            NSLog(@"Error: Repeated removeObserver(keyPath = fractionCompleted)");
        } @finally {
            
        }
        
        self.totalProgress = [NSProgress progressWithTotalUnitCount:0];
        [self.totalProgress addObserver:self
                             forKeyPath:NSStringFromSelector(@selector(fractionCompleted))
                                options:NSKeyValueObservingOptionInitial
                                context:FileProgressObserverContext];
    }
}

#pragma mark - Operations
- (void)addOperationsObject:(LexarOSFileOperation *)operation {
    [_operations addObject:operation];
    [_operationQueue addOperation:operation];
}

- (void)addOperations:(NSArray *)operations {
    [_operations addObjectsFromArray:operations];
    [_operationQueue addOperations:operations waitUntilFinished:NO];
}

- (void)removeOperationsObject:(LexarOSFileOperation *)operation {
    [_operations removeObject:operation];
}

- (void)removeObjectFromOperationsAtIndex:(NSUInteger)index {
    [_operations removeObjectAtIndex:index];
}

- (LexarOSFileOperation *)operationWithSourceURL:(NSURL *)srcURL dstRL:(NSURL *)dstURL {
    NSUInteger foundIdx = [_operations indexOfObjectPassingTest:^BOOL(id<LexarOSFileOperation>  _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
        BOOL res = [obj.sourceURL.path isEqualToString:srcURL.path] && [obj.dstURL.path isEqualToString:dstURL.path];
        if (res) {
            *stop = YES;
        }
        return res;
    }];
    
    if (foundIdx != NSNotFound) {
        return [_operations objectAtIndex:foundIdx];
    }
    return nil;
}

- (void)setCurrentOperationsFinishedBlock:(LexarOSFileCurrentOperationsFinished)currentOperationsFinishedBlock {
    _currentOperationsFinishedBlock = currentOperationsFinishedBlock;
    if (!currentOperationsFinishedBlock) {
        return;
    }
    LexarOSFileCurrentOperationsFinished copiedCompletion = [currentOperationsFinishedBlock copy];
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        [self.operationQueue waitUntilAllOperationsAreFinished];
        dispatch_async(dispatch_get_main_queue(), ^{
            copiedCompletion();
        });
    });
}

#pragma mark - Public methods
- (id<LexarOSFileOperation>)copyItemAtURL:(NSURL *)srcURL
                               toURL:(NSURL *)dstURL
                            progress:(LexarOSFileOperationProgress)progress
                   completionHandler:(LexarOSFileOperationCompletionHandler)handler {
    if (!_operationQueue) {
        _operationQueue = [NSOperationQueue new];
    }
    [self resetProgress];
    self.totalProgress.totalUnitCount++;
    [self.totalProgress becomeCurrentWithPendingUnitCount:1];
    LexarOSFileOperation *fileOperation = [[LexarOSFileOperation alloc] initWithSourceURL:srcURL
                                                                         desURL:dstURL
                                                                       progress:progress
                                                              completionHandler:handler];
    [self.totalProgress resignCurrent];
    
    if (fileOperation.isFinished) {
        return nil;
    }
    
    [self addOperationsObject:fileOperation];
    __weak LexarOSFileOperation *weakOperation = fileOperation;
    fileOperation.completionBlock = ^{
        [self performSelectorOnMainThread:@selector(removeOperationsObject:)
                               withObject:weakOperation
                            waitUntilDone:NO];
    };
    return fileOperation;
    
}

- (id<LexarOSFileOperation>)moveItemAtURL:(NSURL *)srcURL
                                    toURL:(NSURL *)dstURL
                                 progress:(LexarOSFileOperationProgress)progress
                        completionHandler:(LexarOSFileOperationCompletionHandler)handler {
    if (!_operationQueue) {
        _operationQueue = [NSOperationQueue new];
    }
    [self resetProgress];
    
    self.totalProgress.totalUnitCount++;
    [self.totalProgress becomeCurrentWithPendingUnitCount:1];
    LexarOSFileOperation *fileOperation = [[LexarOSFileOperation alloc] initWithSourceURL:srcURL
                                                                                   desURL:dstURL
                                                                                 progress:progress
                                                                        completionHandler:handler];
    [self.totalProgress resignCurrent];
    
    if (fileOperation.isFinished) {
        return nil;
    }
    
    [self addOperationsObject:fileOperation];
    
    __weak LexarOSFileOperation *weakOperation = fileOperation;
    fileOperation.completionBlock = ^{
        if (weakOperation.isFinished && !weakOperation.error) {
            NSError *removeError = nil;
            [[NSFileManager new] removeItemAtURL:weakOperation.sourceURL error:&removeError];
            if (removeError) {
                NSLog(@"Error: remove file error:%@", removeError.localizedDescription);
            }
        }
        [self performSelectorOnMainThread:@selector(removeOperationsObject:)
                               withObject:weakOperation
                            waitUntilDone:NO];
    };
    return fileOperation;
}

- (void)cancelAllOperation {
    [_operationQueue cancelAllOperations];
    [_operations removeAllObjects];
    _operationQueue = nil;
}

@end

@implementation LexarOSFileOperation
{
    copyfile_state_t _copyfileState;
    NSTimeInterval _startTimeStamp;
    NSTimeInterval _previousProgressTimeStamp;
    NSString *_previousOperationFilePath;
    LexarOSFileInteger _previousReceivedCopiedBytes;
    dispatch_queue_t _dispatchQueue;
}

@synthesize executing = _executing;
@synthesize finished = _finished;
@synthesize cancelled = _cancelled;

- (instancetype)initWithSourceURL:(NSURL *)sourceURL
                           desURL:(NSURL *)desURL
                         progress:(LexarOSFileOperationProgress)progress
                completionHandler:(LexarOSFileOperationCompletionHandler)completionHandler {
    if (self = [super init]) {
        _sourceURL = sourceURL;
        _dstURL = desURL;
        _sourceTotalBytes = 0;
        _receivedCopiedBytes = 0;
        _secondsRemaining = 0;
        _fileManager = [NSFileManager new];
        _completionHandler = completionHandler;
        _progressBlock = progress;
        
        NSString *queueName = @"LexarOSFileOperationQueue";
        _dispatchQueue = dispatch_queue_create([queueName UTF8String], DISPATCH_QUEUE_SERIAL);
        dispatch_set_target_queue(_dispatchQueue, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_BACKGROUND, 0));
        
        NSProgress *naviteProgress = [[NSProgress alloc] initWithParent:[NSProgress currentProgress]
                                                               userInfo:nil];
        naviteProgress.kind = NSProgressKindFile;
        [naviteProgress setUserInfoObject:NSProgressFileOperationKindKey
                                   forKey:NSProgressFileOperationKindCopying];
        [naviteProgress setUserInfoObject:self.sourceURL forKey:NSStringFromSelector(@selector(sourceURL))];
        naviteProgress.cancellable = NO;
        naviteProgress.pausable = NO;
        naviteProgress.totalUnitCount = 0.0; // NSURLSessionTransferSizeUnknown -1;
        naviteProgress.completedUnitCount = 0;
        self.progress = naviteProgress;
        
        NSError *error = nil;
        self.sourceTotalBytes = [self caclulateFileToatalSizeByFilePath:_sourceURL.path error:&error];
        self.error = error;
        if (error) {
            [self finish];
        }
    }
    return self;
}

+ (NSSet<NSString *> *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:NSStringFromSelector(@selector(progressValue))]) {
        keyPaths = [keyPaths setByAddingObjectsFromArray:@[NSStringFromSelector(@selector(sourceTotalBytes)),
                                                           NSStringFromSelector(@selector(receivedCopiedBytes))]];
    }
    else if ([key isEqualToString:NSStringFromSelector(@selector(fileName))]) {
        keyPaths = [keyPaths setByAddingObject:NSStringFromSelector(@selector(sourceURL))];
    }
    return keyPaths;
    
}

- (BOOL)isConcurrent {
    return YES;
}


- (NSString *)fileName {
    return self.sourceURL.lastPathComponent;
}

- (void)start {
    [self willChangeValueForKey:@"isExecuting"];
    self.executing = YES;
    self.writeState = LexarOSFileWriteExecuting;
    [self didChangeValueForKey:@"isExecuting"];
    
    BOOL isExist = [_fileManager fileExistsAtPath:[self.dstURL.path stringByAppendingPathComponent:self.sourceURL.lastPathComponent]];
    if (isExist) {
        self.error = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileWriteFileExistsError userInfo:@{@"NSErrorUserInfoKey": @"File exist"}];
        [self finish];
        return;
    }
    
    dispatch_async(_dispatchQueue, ^{ @autoreleasepool {
        [self operationDidStart];
    }});
}

- (void)operationDidStart {
    _previousProgressTimeStamp = _startTimeStamp = [[NSDate date] timeIntervalSince1970];
    
    _copyfileState = copyfile_state_alloc();
    
    copyfile_state_set(_copyfileState, COPYFILE_STATE_STATUS_CB, &OSCopyFileCallBack);
    copyfile_state_set(_copyfileState, COPYFILE_STATE_STATUS_CTX, (__bridge void *)self);
    const char *scourcePath = self.sourceURL.path.UTF8String;
    const char *dstPath = self.dstURL.path.UTF8String;
    // 执行copy文件，此方法会阻塞当前线程，直到文件拷贝完成为止
    int resCode = copyfile(scourcePath, dstPath, _copyfileState, [self flags]);
    
    // copy完成后，再更新下进度，防止进度不对
    if (self.progress.completedUnitCount != self.progress.totalUnitCount && self.progress.totalUnitCount > 0) {
        self.progress.completedUnitCount = self.progress.totalUnitCount;
        [self updateProgress];
    }
    // 当copy的文件size为0时，更新进度触发完成任务(注意totalUnitCount赋值为0.1无效)，
    // 防止completedUnitCount和totalUnitCount都为0时，完成任务后，无法通知到父单元的问题
    if (self.progress.totalUnitCount <= 0) {
        self.progress.completedUnitCount = (self.progress.totalUnitCount = 1);
        [self updateProgress];
    }
    
    if (resCode != 0 && ![self isCancelled]) {
        NSString *errorMessage = [NSString stringWithCString:strerror(errno) encoding:NSUTF8StringEncoding];
        self.error = [NSError errorWithDomain:NSCocoaErrorDomain code:resCode userInfo:@{NSFilePathErrorKey: errorMessage}];
        NSLog(@"%@", errorMessage);
    }
    copyfile_state_free(_copyfileState);
    [self finish];
}

- (void)cancel {
    @synchronized (self) {
        // 当非取消状态时，取消请求任务，并标记为取消
        if (self.isCancelled || self.isFinished) {
            [self finish];
        } else {
            [self willChangeValueForKey:@"isExecuting"];
            [self willChangeValueForKey:@"isCancelled"];
            self.executing = NO;
            [self willChangeValueForKey:@"isExecuting"];
            self.cancelled = YES;
            BOOL isExist = [_fileManager fileExistsAtPath:self.dstURL.path];
            if (isExist) {
                NSError *removeError = nil;
                [_fileManager removeItemAtURL:self.dstURL error:&removeError];
                if (removeError) {
                    NSLog(@"Error: cancel copy or move error:%@", removeError.localizedDescription);
                }
                self.error = removeError;
            }
            
            [self finish];
            [self didChangeValueForKey:@"isCancelled"];
        }
    }
}

- (LexarOSFileInteger)caclulateFileToatalSizeByFilePath:(NSString *)filePath error:(NSError **)error {
    NSError *attributesError = nil;
    NSDictionary *attributeDict = [_fileManager attributesOfItemAtPath:filePath error:&attributesError];
    if (attributesError) {
        if (error) {
            *error = attributesError;
        }
        NSLog(@"Error: %@", attributesError);
        return -1;
    }
    
    BOOL isExist = NO, isDirectory = NO;
    LexarOSFileInteger totalSize = 0;
    isExist = [_fileManager fileExistsAtPath:filePath isDirectory:&isDirectory];
    if (isDirectory) {
        NSArray *fileArray = [[NSFileManager defaultManager] subpathsOfDirectoryAtPath:filePath error:nil];
        NSEnumerator *fileEnumerator = [fileArray objectEnumerator];
        NSString *fileName = nil;
        LexarOSFileInteger aFileSize = 0;
        while ((fileName = fileEnumerator.nextObject)) {
            NSDictionary *fileDictionary = [[NSFileManager defaultManager] attributesOfItemAtPath:[filePath stringByAppendingPathComponent:fileName] error:nil];
            aFileSize += fileDictionary.fileSize;
        }
        totalSize = aFileSize;
    } else {
        totalSize = [attributeDict fileSize];
    }
    
    return totalSize;
}

- (void)finish {
    @synchronized (self) {
        if (self.isExecuting && !self.isFinished) {
            [self willChangeValueForKey:@"isExecuting"];
            [self willChangeValueForKey:@"isFinished"];
            self.executing = NO;
            self.finished = YES;
            if (self.error) {
                self.writeState = LexarOSFileWriteFailure;
            } else {
                self.writeState = LexarOSFileWriteFinished;
            }
            [self didChangeValueForKey:@"isFinished"];
            [self didChangeValueForKey:@"isExecuting"];
        }
        else if (self.isCancelled) {
            self.error = [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorCancelled userInfo:nil];
            self.writeState = LexarOSFileWriteCanceled;
        }
        
        self.progress.completedUnitCount = self.progress.totalUnitCount;
        self.completionHandler(self, self.error);
    }
}

- (copyfile_flags_t)flags {
    copyfile_flags_t flags = COPYFILE_ALL | COPYFILE_NOFOLLOW | COPYFILE_EXCL;
    
    BOOL isExist = NO, isDirectory = NO;
    isExist = [_fileManager fileExistsAtPath:self.sourceURL.path isDirectory:&isDirectory];
    if (isExist && isDirectory) {
        flags |= COPYFILE_RECURSIVE;
    }
    return flags;
}

static inline int OSCopyFileCallBack(int what, int stage, copyfile_state_t state, const char *path, const char *destination, void *context) { @autoreleasepool {
    LexarOSFileOperation *self = (__bridge LexarOSFileOperation *)context;
    if (self.isCancelled) {
        NSLog(@"fil operation was cancelled");
        return COPYFILE_QUIT;
    }
    
    switch (what) {
        case COPYFILE_COPY_DATA:
            switch (stage) {
                case COPYFILE_PROGRESS: { // copy进度回调
                    // receivedCopiedBytes 回调每次一个文件已经copy到的大小
                    off_t receivedCopiedBytes = 0;
                    const int code = copyfile_state_get(state, COPYFILE_STATE_COPIED, &receivedCopiedBytes);
                    if (code == 0) {
                        [self updateStateWithCopiedBytes:receivedCopiedBytes sourcePath:@(path)];
                        [self updateProgress];
                    }
                    break;
                }
                case COPYFILE_ERR: {
                    return COPYFILE_QUIT;
                    break;
                }
                default:
                    break;
            }
            break;
        default:
            break;
    }
    return COPYFILE_CONTINUE;
    
}}

- (void)updateStateWithCopiedBytes:(LexarOSFileInteger)receivedCopiedBytes
                        sourcePath:(NSString *)sourcePath {
    @autoreleasepool {
        if (![_previousOperationFilePath isEqualToString:sourcePath]) {
            _previousReceivedCopiedBytes = 0;
            _previousOperationFilePath = [sourcePath copy];
        }
        
        // copiedBytesOffset 计算每次copy了多少
        LexarOSFileInteger copiedBytesOffset = receivedCopiedBytes - _previousReceivedCopiedBytes;
        self.receivedCopiedBytes = _receivedCopiedBytes + copiedBytesOffset;
        
        _previousReceivedCopiedBytes = receivedCopiedBytes;
        
        NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
        
        NSTimeInterval previousTransferRate = copiedBytesOffset / (now - _previousProgressTimeStamp);
        NSTimeInterval overallTransferRate = receivedCopiedBytes / (now - _startTimeStamp);
        NSTimeInterval averageTransferRate = TIME_REMAINING_SMOOTHING_FACTOR * previousTransferRate + ((1 - TIME_REMAINING_SMOOTHING_FACTOR) * overallTransferRate);
        self.secondsRemaining = (_sourceTotalBytes - receivedCopiedBytes) / averageTransferRate;
        [self.progress setUserInfoObject:@(self.secondsRemaining) forKey:@"secondsRemaining"];
        [self.progress setUserInfoObject:@(averageTransferRate) forKey:@"averageTransferRate"];
        [self.progress setUserInfoObject:@(overallTransferRate) forKey:@"overallTransferRate"];
        [self.progress setUserInfoObject:@(previousTransferRate) forKey:@"previousTransferRate"];
    }
}

- (void)updateProgress {
    _progressValue = @(self.progress.fractionCompleted);
    if (_progressBlock) {
        _progressBlock(self.progress);
    }
}

- (void)setSourceTotalBytes:(LexarOSFileInteger )sourceTotalBytes {
    _sourceTotalBytes = sourceTotalBytes;
    if (self.progress && sourceTotalBytes > 0) {
        self.progress.totalUnitCount = sourceTotalBytes;
    }
}

- (void)setReceivedCopiedBytes:(LexarOSFileInteger)receivedCopiedBytes {
    _receivedCopiedBytes = receivedCopiedBytes;
    if (receivedCopiedBytes) {
        if (self.progress && self.sourceTotalBytes > 0) {
            self.progress.completedUnitCount = receivedCopiedBytes;
        }
    }
}

- (void)setWriteState:(LexarOSFileWriteStatus)writeState {
    [self willChangeValueForKey:@"writeState"];
    _writeState = writeState;
    [self didChangeValueForKey:@"writeState"];
}

- (NSString *)description {
    return [NSString stringWithFormat:@"LexarOSFileOperation:\nsourceURL:%@\ndstURL:%@", self.sourceURL, self.dstURL];
}

- (void)dealloc {
}

@end


