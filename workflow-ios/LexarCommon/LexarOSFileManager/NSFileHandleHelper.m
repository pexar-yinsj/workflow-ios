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
    @try {
        return [fileHandle readDataOfLength:length];
    }
    @catch (NSException *exception) {
        // Handle the exception and create an NSError to pass back to Swift
        if (error) {
            *error = [NSError errorWithDomain:@"FileHandleErrorDomain"
                                         code:1
                                     userInfo:@{ NSLocalizedDescriptionKey: exception.reason ?: @"Unknown error" }];
        }
        return nil;
    }
}

+(void)testNSFileHandleHelper
{
    NSLog(@"testNSFileHandleHelper");
}

@end
