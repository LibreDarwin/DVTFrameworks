//
//  DVTTimeline.h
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

DVT_EXTERN void DVTTimelineBeginSubactivity(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);

DVT_EXTERN void DVTTimelineEndSubactivity(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);

DVT_EXTERN NSData *_Nullable DVTTimelineGetTraceData(void);

NS_ASSUME_NONNULL_END
