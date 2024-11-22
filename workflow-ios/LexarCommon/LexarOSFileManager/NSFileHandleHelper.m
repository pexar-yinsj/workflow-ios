//
//  NSFileHandleHelper.m
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/14.
//

#import "NSFileHandleHelper.h"

@implementation NSFileHandleHelper

+ (NSData *)readDataFromFileHandle:(NSFileHandle *)fileHandle
                            length:(NSUInteger)length
                             error:(NSError **)error {
    @autoreleasepool {
        @try {
            NSData *data = [fileHandle readDataOfLength:length];
            if (data == nil || data.length == 0) {
                if (error) {
                    *error = [NSError errorWithDomain:@"FileHandleErrorDomain"
                                                 code:2
                                             userInfo:@{NSLocalizedDescriptionKey : @"No data read from file."}];
                }
                return nil;
            }
            return [NSData dataWithData:data]; // 显式拷贝
        } @catch (NSException *exception) {
            if (error) {
                *error = [NSError errorWithDomain:@"FileHandleErrorDomain"
                                             code:1
                                         userInfo:@{
                    NSLocalizedDescriptionKey : exception.reason ?: @"Unknown error",
                    NSLocalizedFailureReasonErrorKey : exception.name ?: @"Unknown reason"
                }];
            }
            return nil;
        }
    }
}

+(void)testNSFileHandleHelper
{
    NSLog(@"testNSFileHandleHelper");
}

@end
