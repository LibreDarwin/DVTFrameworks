//
//  DVTLogAspect.m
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

#import "DVTLogAspect.h"
#import <stdarg.h>
#import <stdio.h>

static NSMutableDictionary<NSString *, DVTLogAspect *> *DVTLogAspectRegistry;
static NSUInteger DVTLogAspectIndent;

@implementation DVTLogAspect

+ (void)initialize
{
    if (self == [DVTLogAspect class]) {
        DVTLogAspectRegistry = [NSMutableDictionary dictionary];
        DVTLogAspectIndent = 0;
    }
}

+ (NSUInteger)defaultLogLevel
{
    return 1;
}

+ (NSArray<DVTLogAspect *> *)allAspects
{
    @synchronized (DVTLogAspectRegistry) {
        return [DVTLogAspectRegistry allValues];
    }
}

+ (instancetype)logAspectWithName:(NSString *)name
{
    @synchronized (DVTLogAspectRegistry) {
        DVTLogAspect *aspect = DVTLogAspectRegistry[name];
        if (aspect == nil) {
            aspect = [[self alloc] initWithName:name
                                       logLevel:[self defaultLogLevel]
                              signalInstruments:NO
                                takeTimeProfile:NO
                                  activeLoggers:nil];
            DVTLogAspectRegistry[name] = aspect;
        }
        return aspect;
    }
}

- (instancetype)init
{
    return [self initWithName:@"DVT"
                    logLevel:[DVTLogAspect defaultLogLevel]
           signalInstruments:NO
             takeTimeProfile:NO
               activeLoggers:nil];
}

- (instancetype)initWithName:(NSString *)name
                    logLevel:(NSUInteger)logLevel
           signalInstruments:(BOOL)signalInstruments
             takeTimeProfile:(BOOL)takeTimeProfile
               activeLoggers:(NSArray *)activeLoggers
{
    self = [super init];
    if (self != nil) {
        _name = [name copy];
        _logLevel = logLevel;
        _effectiveLogLevel = logLevel;
        _signalInstruments = signalInstruments;
        _takeTimeProfile = takeTimeProfile;
        _activeLoggers = [activeLoggers copy];
        _logHandlers = [NSArray array];
        _logHandlersByToken = [NSDictionary dictionary];
    }
    return self;
}

- (void)setLogLevel:(NSUInteger)logLevel
{
    _logLevel = logLevel;
    _effectiveLogLevel = logLevel;
}

- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@:%@:level=%lu:effective-level=%lu>",
            NSStringFromClass([self class]), self.name,
            (unsigned long)self.logLevel, (unsigned long)self.effectiveLogLevel];
}

- (void)_primitiveLog:(NSUInteger)level message:(NSString *)message
{
    if (level > self.effectiveLogLevel) {
        return;
    }

    NSArray *handlers;
    @synchronized (self) {
        handlers = _logHandlers;
    }
    for (void (^handler)(NSUInteger, NSString *) in handlers) {
        handler(level, message);
    }

    if (handlers.count == 0) {
        fprintf(stderr, "%s: %s\n", self.name.UTF8String, message.UTF8String);
    }
}

- (void)_logAtLogLevel:(NSUInteger)level withFormat:(NSString *)format, ...
{
    va_list arguments;
    va_start(arguments, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:arguments];
    va_end(arguments);
    [self _primitiveLog:level message:message];
}

- (void)_logAndIndentAtLogLevel:(NSUInteger)level withFormat:(NSString *)format, ...
{
    va_list arguments;
    va_start(arguments, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:arguments];
    va_end(arguments);
    @synchronized ([DVTLogAspect class]) {
        DVTLogAspectIndent++;
    }
    [self _primitiveLog:level message:message];
}

- (void)_logAndOutdentAtLogLevel:(NSUInteger)level withFormat:(NSString *)format, ...
{
    va_list arguments;
    va_start(arguments, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:arguments];
    va_end(arguments);
    [self _primitiveLog:level message:message];
    @synchronized ([DVTLogAspect class]) {
        if (DVTLogAspectIndent > 0) {
            DVTLogAspectIndent--;
        }
    }
}

- (id)registerLogHandler:(void (^)(NSUInteger level, NSString *message))handler
{
    NSUUID *token = [NSUUID UUID];
    @synchronized (self) {
        NSMutableDictionary *byToken = [_logHandlersByToken mutableCopy];
        byToken[token] = handler;
        _logHandlersByToken = [byToken copy];
        _logHandlers = [byToken allValues];
    }
    return token;
}

- (void)unregisterLogHandler:(id)token
{
    @synchronized (self) {
        void (^handler)(NSUInteger, NSString *) = _logHandlersByToken[token];
        if (handler == nil) {
            return;
        }
        NSMutableDictionary *byToken = [_logHandlersByToken mutableCopy];
        [byToken removeObjectForKey:token];
        _logHandlersByToken = [byToken copy];
        _logHandlers = [byToken allValues];
    }
}

@end
