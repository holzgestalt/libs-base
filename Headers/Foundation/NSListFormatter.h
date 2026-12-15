/* NSListFormatter.h
   Copyright (C) 2026 Free Software Foundation, Inc.

   This file is part of the GNUstep Base Library.

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.

   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.
*/

#ifndef _NSListFormatter_h_GNUSTEP_BASE_INCLUDE
#define _NSListFormatter_h_GNUSTEP_BASE_INCLUDE

#import <Foundation/NSFormatter.h>

#if OS_API_VERSION(MAC_OS_X_VERSION_10_15, GS_API_LATEST)

@class NSArray, NSLocale;

/** Formats a list using the separator and conjunction of a locale. */
GS_EXPORT_CLASS
@interface NSListFormatter : NSFormatter
{
@private
  NSLocale *_locale;
  NSFormatter *_itemFormatter;
}

#if GS_HAS_DECLARED_PROPERTIES
@property (copy) NSLocale *locale;
@property (copy) NSFormatter *itemFormatter;
#else
- (NSLocale *) locale;
- (void) setLocale: (NSLocale *)locale;
- (NSFormatter *) itemFormatter;
- (void) setItemFormatter: (NSFormatter *)formatter;
#endif

+ (NSString *) localizedStringByJoiningStrings: (NSArray *)strings;
- (NSString *) stringFromItems: (NSArray *)items;

@end

#endif
#endif
