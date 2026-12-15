/* NSListFormatter.m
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

#import "common.h"
#import "Foundation/NSArray.h"
#import "Foundation/NSCoder.h"
#import "Foundation/NSData.h"
#import "Foundation/NSError.h"
#import "Foundation/NSListFormatter.h"
#import "Foundation/NSLocale.h"
#import "Foundation/NSString.h"

#if GS_USE_ICU == 1 && __has_include(<unicode/ulistformatter.h>)
# include <unicode/ulistformatter.h>
# define GS_USE_ICU_LIST_FORMATTER 1
#endif

static NSString *
joinStrings(NSArray *strings, NSLocale *locale)
{
  NSUInteger count = [strings count];
#ifdef GS_USE_ICU_LIST_FORMATTER
  UErrorCode status = U_ZERO_ERROR;
  UListFormatter *formatter;
  NSUInteger total = 0;
  NSMutableData *textData;
  NSMutableData *pointerData;
  NSMutableData *lengthData;
  UChar *text;
  const UChar **pointers;
  int32_t *lengths;
  int32_t length;
  NSMutableData *output;
#endif

  if (count < 2)
    {
      return count == 0 ? @"" : [strings objectAtIndex: 0];
    }

#ifdef GS_USE_ICU_LIST_FORMATTER
  if (count > INT32_MAX || count > NSUIntegerMax / sizeof(*pointers))
    {
      return nil;
    }
  for (NSString *string in strings)
    {
      NSUInteger size = [string length];

      if (size > INT32_MAX - total)
        {
          return nil;
        }
      total += size;
    }
  if (total >= NSUIntegerMax / sizeof(*text))
    {
      return nil;
    }

  textData = [NSMutableData dataWithLength: (total + 1) * sizeof(*text)];
  pointerData = [NSMutableData dataWithLength: count * sizeof(*pointers)];
  lengthData = [NSMutableData dataWithLength: count * sizeof(*lengths)];
  text = [textData mutableBytes];
  pointers = [pointerData mutableBytes];
  lengths = [lengthData mutableBytes];
  for (NSUInteger index = 0; index < count; index++)
    {
      NSString *string = [strings objectAtIndex: index];
      NSUInteger size = [string length];

      [string getCharacters: text range: NSMakeRange(0, size)];
      pointers[index] = text;
      lengths[index] = (int32_t)size;
      text += size;
    }

  formatter = ulistfmt_open([[locale localeIdentifier] UTF8String], &status);
  if (U_FAILURE(status))
    {
      return nil;
    }

  @try
    {
      length = ulistfmt_format(formatter, pointers, lengths, (int32_t)count,
                              NULL, 0, &status);
      if (status != U_BUFFER_OVERFLOW_ERROR && U_FAILURE(status))
        {
          return nil;
        }
      if (length == 0)
        {
          return @"";
        }

      status = U_ZERO_ERROR;
      output = [NSMutableData dataWithLength: (NSUInteger)length * sizeof(UChar)];
      length = ulistfmt_format(formatter, pointers, lengths, (int32_t)count,
                              [output mutableBytes], length, &status);
      if (U_FAILURE(status))
        {
          return nil;
        }
      return [NSString stringWithCharacters: [output bytes] length: length];
    }
  @finally
    {
      ulistfmt_close(formatter);
    }
#else
  (void)locale;
  return [strings componentsJoinedByString: @", "];
#endif
}

@implementation NSListFormatter

+ (NSString *) localizedStringByJoiningStrings: (NSArray *)strings
{
  return [AUTORELEASE([[self alloc] init]) stringFromItems: strings];
}

- (void) dealloc
{
  DESTROY(_locale);
  DESTROY(_itemFormatter);
  [super dealloc];
}

- (NSLocale *) locale
{
  return _locale != nil ? _locale : [NSLocale autoupdatingCurrentLocale];
}

- (void) setLocale: (NSLocale *)locale
{
  ASSIGNCOPY(_locale, locale);
}

- (NSFormatter *) itemFormatter
{
  return _itemFormatter;
}

- (void) setItemFormatter: (NSFormatter *)formatter
{
  ASSIGNCOPY(_itemFormatter, formatter);
}

- (NSString *) stringFromItems: (NSArray *)items
{
  NSLocale *locale = [self locale];
  NSMutableArray *strings;

  if (items == nil)
    {
      return nil;
    }

  strings = [NSMutableArray arrayWithCapacity: [items count]];
  for (id item in items)
    {
      NSString *string = [_itemFormatter stringForObjectValue: item];

      if (string == nil && [item respondsToSelector: @selector(descriptionWithLocale:)])
        {
          string = [item descriptionWithLocale: locale];
        }
      if (string == nil && [item respondsToSelector: @selector(localizedDescription)])
        {
          string = [item localizedDescription];
        }
      if (string == nil)
        {
          string = [item description];
        }
      if (string == nil)
        {
          return nil;
        }
      [strings addObject: string];
    }

  return joinStrings(strings, locale);
}

- (NSString *) stringForObjectValue: (id)object
{
  return [object isKindOfClass: [NSArray class]]
    ? [self stringFromItems: object] : nil;
}

- (BOOL) getObjectValue: (id *)object
              forString: (NSString *)string
       errorDescription: (NSString **)error
{
  if (object != NULL)
    {
      *object = nil;
    }
  if (error != NULL)
    {
      *error = @"A formatted list cannot be converted back to its items.";
    }
  return NO;
}

- (id) copyWithZone: (NSZone *)zone
{
  NSListFormatter *copy = [super copyWithZone: zone];

  [copy setLocale: _locale];
  [copy setItemFormatter: _itemFormatter];
  return copy;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [super encodeWithCoder: coder];
  if ([coder allowsKeyedCoding])
    {
      [coder encodeObject: _locale forKey: @"NS.locale"];
      [coder encodeObject: _itemFormatter forKey: @"NS.itemFormatter"];
    }
  else
    {
      [coder encodeObject: _locale];
      [coder encodeObject: _itemFormatter];
    }
}

- (instancetype) initWithCoder: (NSCoder *)coder
{
  self = [super initWithCoder: coder];
  if (self != nil)
    {
      if ([coder allowsKeyedCoding])
        {
          [self setLocale: [coder decodeObjectForKey: @"NS.locale"]];
          [self setItemFormatter: [coder decodeObjectForKey: @"NS.itemFormatter"]];
        }
      else
        {
          [self setLocale: [coder decodeObject]];
          [self setItemFormatter: [coder decodeObject]];
        }
    }
  return self;
}

@end
