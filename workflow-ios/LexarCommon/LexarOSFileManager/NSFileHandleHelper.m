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
    if (!fileHandle) {
        if (error) {
            *error = [NSError errorWithDomain:@"FileHandleErrorDomain"
                                         code:3
                                     userInfo:@{NSLocalizedDescriptionKey: @"Invalid file handle"}];
        }
        return nil;
    }
    
    @autoreleasepool {
        NSData *data = nil;
        @try {
            data = [fileHandle readDataOfLength:length];
            if (!data || data.length == 0) {
                if (error) {
                    *error = [NSError errorWithDomain:@"FileHandleErrorDomain"
                                                 code:2
                                             userInfo:@{NSLocalizedDescriptionKey: @"No data read"}];
                }
                return nil;
            }
            // 创建不可变副本
            return [[NSData alloc] initWithData:data];
        }
        @catch (NSException *exception) {
            if (error) {
                *error = [NSError errorWithDomain:@"FileHandleErrorDomain"
                                             code:1
                                         userInfo:@{
                    NSLocalizedDescriptionKey: exception.reason ?: @"Unknown error",
                    NSLocalizedFailureReasonErrorKey: exception.name ?: @"Unknown reason"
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
