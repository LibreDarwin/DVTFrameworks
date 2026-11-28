//
//  DVTLogAspect.h
//  DVTFoundation
//
//  Copyright (C) 2026, LibreDarwin
//  All rights reserved.
//
//  Redistribution and use in source and binary forms, with or without
//  modification, are permitted provided that the following conditions are met:
//
//  1. Redistributions of source code must retain the above copyright notice,
//     this list of conditions and the following disclaimer.
//
//  2. Redistributions in binary form must reproduce the above copyright notice,
//     this list of conditions and the following disclaimer in the documentation
//     and/or other materials provided with the distribution.
//
//  3. Neither the name of the copyright holder nor the names of its
//     contributors may be used to endorse or promote products derived from
//     this software without specific prior written permission.
//
//  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
//  AND ANY EXPRESS OR IMPLIED WARRANTIES ARE DISCLAIMED.
//

#import <Foundation/Foundation.h>
#import "DVTDefines.h"

NS_ASSUME_NONNULL_BEGIN

@interface DVTLogAspect : NSObject {
    NSUInteger _logLevel;
    NSUInteger _effectiveLogLevel;
    NSString *_name;
    NSDictionary *_logHandlersByToken;
    NSArray *_logHandlers;
    id _osLogHandleCritical;
    id _osLogHandleStandard;
    id _osLogHandleVerbose;
    BOOL _signalInstruments;
    BOOL _takeTimeProfile;
    NSArray *_activeLoggers;
}

@property (nonatomic, copy, readonly) NSString *name;
@property (nonatomic) NSUInteger logLevel;
@property (nonatomic, readonly) NSUInteger effectiveLogLevel;
@property (nonatomic) BOOL signalInstruments;
@property (nonatomic) BOOL takeTimeProfile;
@property (nonatomic, copy, nullable) NSArray *activeLoggers;

+ (NSUInteger)defaultLogLevel;
+ (NSArray<DVTLogAspect *> *)allAspects;
+ (instancetype)logAspectWithName:(NSString *)name;

- (instancetype)initWithName:(NSString *)name
                    logLevel:(NSUInteger)logLevel
           signalInstruments:(BOOL)signalInstruments
             takeTimeProfile:(BOOL)takeTimeProfile
               activeLoggers:(nullable NSArray *)activeLoggers NS_DESIGNATED_INITIALIZER;

- (void)_logAtLogLevel:(NSUInteger)level withFormat:(NSString *)format, ... NS_FORMAT_FUNCTION(2, 3);
- (void)_logAndIndentAtLogLevel:(NSUInteger)level withFormat:(NSString *)format, ... NS_FORMAT_FUNCTION(2, 3);
- (void)_logAndOutdentAtLogLevel:(NSUInteger)level withFormat:(NSString *)format, ... NS_FORMAT_FUNCTION(2, 3);
- (nullable id)registerLogHandler:(void (^)(NSUInteger level, NSString *message))handler;
- (void)unregisterLogHandler:(id)token;

@end

NS_ASSUME_NONNULL_END
