//
//  DVTTimeline.m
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

#import "DVTTimeline.h"
#import <pthread.h>
#import <stdarg.h>

static NSString *const DVTTimelineTraceEnvironmentKey = @"DVT_TIMELINE_TRACE";
static pthread_mutex_t DVTTimelineLock = PTHREAD_MUTEX_INITIALIZER;

static NSString *DVTTimelineFormatted(NSString *format, va_list arguments)
{
    return [[NSString alloc] initWithFormat:format arguments:arguments];
}

void DVTTimelineBeginSubactivity(NSString *format, ...)
{
    va_list arguments;
    va_start(arguments, format);
    NSString *name = DVTTimelineFormatted(format, arguments);
    va_end(arguments);

    pthread_mutex_lock(&DVTTimelineLock);
    NSMutableArray *stack = [NSThread currentThread].threadDictionary[@"DVTTimelineStack"];
    if (stack == nil) {
        stack = [NSMutableArray array];
        [NSThread currentThread].threadDictionary[@"DVTTimelineStack"] = stack;
    }
    [stack addObject:@{ @"name": name,
                        @"start": [NSDate date],
                        @"depth": @(stack.count) }];
    pthread_mutex_unlock(&DVTTimelineLock);
}

void DVTTimelineEndSubactivity(NSString *format, ...)
{
    va_list arguments;
    va_start(arguments, format);
    NSString *name = DVTTimelineFormatted(format, arguments);
    va_end(arguments);

    pthread_mutex_lock(&DVTTimelineLock);
    NSMutableArray *stack = [NSThread currentThread].threadDictionary[@"DVTTimelineStack"];
    if (stack.count == 0) {
        pthread_mutex_unlock(&DVTTimelineLock);
        return;
    }

    NSDictionary *entry = [stack lastObject];
    [stack removeLastObject];

    NSString *environment = [[NSProcessInfo processInfo] environment][DVTTimelineTraceEnvironmentKey];
    if (environment != nil && environment.length > 0) {
        NSMutableArray *trace = [NSThread currentThread].threadDictionary[@"DVTTimelineTrace"];
        if (trace == nil) {
            trace = [NSMutableArray array];
            [NSThread currentThread].threadDictionary[@"DVTTimelineTrace"] = trace;
        }

        NSTimeInterval elapsed = [[NSDate date] timeIntervalSinceDate:entry[@"start"]];
        [trace addObject:[NSString stringWithFormat:@"%@%@ %.6f",
                          [@"" stringByPaddingToLength:[entry[@"depth"] unsignedIntegerValue] * 2
                                             withString:@" " startingAtIndex:0],
                          name, elapsed]];
    }
    pthread_mutex_unlock(&DVTTimelineLock);
}

NSData *DVTTimelineGetTraceData(void)
{
    pthread_mutex_lock(&DVTTimelineLock);
    NSArray *trace = [NSThread currentThread].threadDictionary[@"DVTTimelineTrace"];
    NSString *joined = trace.count == 0 ? nil : [trace componentsJoinedByString:@"\n"];
    NSData *result = joined == nil ? nil : [joined dataUsingEncoding:NSUTF8StringEncoding];
    pthread_mutex_unlock(&DVTTimelineLock);
    return result;
}
