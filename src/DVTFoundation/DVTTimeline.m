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
#import "DVTEnvironmentSnapshot.h"
#import <pthread.h>
#import <stdarg.h>

static NSString *const DVTTimelineTraceEnvironmentKey = @"XCEmitTimeTrace";
static NSString *const DVTTimelineIndentKey = @"DVTTimelineIndentation";
static pthread_mutex_t DVTTimelineLock = PTHREAD_MUTEX_INITIALIZER;
static NSMutableData *DVTTimelineTraceLogData;
static CFAbsoluteTime DVTTimelineBaseTime;

static NSString *DVTTimelineFormatted(NSString *format, va_list arguments)
{
    return [[NSString alloc] initWithFormat:format arguments:arguments];
}

static BOOL DVTTimelineTracingEnabled(void)
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if ([defaults integerForKey:@"CommandLineBuildTimingLogLevel"] > 1)
        return YES;
    if ([defaults integerForKey:@"IDEBuildOnlyMetricLogLevel"] >= 2)
        return YES;
    return DVTEnvironmentSnapshotBool(DVTTimelineTraceEnvironmentKey);
}

static void DVTTimelineEmit(NSString *format, va_list arguments,
                            NSInteger indentationDelta)
{
    if (!DVTTimelineTracingEnabled())
        return;

    NSString *message = DVTTimelineFormatted(format, arguments);
    pthread_mutex_lock(&DVTTimelineLock);

    if (DVTTimelineTraceLogData == nil) {
        DVTTimelineTraceLogData = [[NSMutableData alloc] initWithCapacity:4096];
        DVTTimelineBaseTime = CFAbsoluteTimeGetCurrent();
    }

    NSMutableDictionary *threadState = [NSThread currentThread].threadDictionary;
    NSInteger indentation = [threadState[DVTTimelineIndentKey] integerValue];
    indentation += indentationDelta;
    if (indentation < 0)
        indentation = 0;
    threadState[DVTTimelineIndentKey] = @(indentation);

    NSString *line = [NSString stringWithFormat:@"%016lx %16.3f %*.*s %@\n",
        (unsigned long)pthread_self(),
        CFAbsoluteTimeGetCurrent() - DVTTimelineBaseTime,
        (int)indentation, (int)indentation, "", message];
    [DVTTimelineTraceLogData appendBytes:[line UTF8String]
                                  length:[line lengthOfBytesUsingEncoding:NSUTF8StringEncoding]];

    pthread_mutex_unlock(&DVTTimelineLock);
}

void DVTTimelineBeginSubactivity(NSString *format, ...)
{
    va_list arguments;
    va_start(arguments, format);
    DVTTimelineEmit(format, arguments, 1);
    va_end(arguments);
}

void DVTTimelineEndSubactivity(NSString *format, ...)
{
    va_list arguments;
    va_start(arguments, format);
    DVTTimelineEmit(format, arguments, -1);
    va_end(arguments);
}

NSData *DVTTimelineGetTraceData(void)
{
    pthread_mutex_lock(&DVTTimelineLock);
    NSData *result = DVTTimelineTraceLogData == nil ? nil : [DVTTimelineTraceLogData copy];
    pthread_mutex_unlock(&DVTTimelineLock);
    return result;
}
