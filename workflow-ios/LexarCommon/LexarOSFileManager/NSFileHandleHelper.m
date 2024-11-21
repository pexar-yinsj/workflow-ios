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
            // Read data from the file handle
            NSData *data = [fileHandle readDataOfLength:length];
            // Create a copy to ensure timely release of the original data
            return [NSData dataWithData:data];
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
