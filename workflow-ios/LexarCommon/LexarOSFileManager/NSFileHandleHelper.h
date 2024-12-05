//
//  NSFileHandleHelper.h
//  workflow-ios
//
//  Created by Comic Zhang on 2024/11/14.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSFileHandleHelper : NSObject

+ (nullable NSData *)readDataFromFileHandle:(NSFileHandle *)fileHandle
                                     length:(NSUInteger)length
                                      error:(NSError **)error;

+(void)testNSFileHandleHelper;


@end

NS_ASSUME_NONNULL_END
