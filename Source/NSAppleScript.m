
/* Implementation of class NSAppleScript
   Copyright (C) 2019 Free Software Foundation, Inc.
   
   By: Gregory John Casamento <greg.casamento@gmail.com>
   Date: Thu Sep 26 09:49:55 EDT 2019

   This file is part of the GNUstep Library.
   
   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.
   
   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.
   
   You should have received a copy of the GNU Lesser General Public
   License along with this library; if not, write to the Free
   Software Foundation, Inc., 31 Milk Street #960789 Boston, MA 02196 USA.
*/

#import "common.h"
#import "Foundation/NSAppleScript.h"
#import "Foundation/NSDictionary.h"
#import "Foundation/NSString.h"
#import "Foundation/NSURL.h"
#import "Foundation/NSValue.h"

NSString *const NSAppleScriptErrorMessage = @"NSAppleScriptErrorMessage";
NSString *const NSAppleScriptErrorNumber = @"NSAppleScriptErrorNumber";
NSString *const NSAppleScriptErrorAppName = @"NSAppleScriptErrorAppName";
NSString *const NSAppleScriptErrorBriefMessage = @"NSAppleScriptErrorBriefMessage";
NSString *const NSAppleScriptErrorRange = @"NSAppleScriptErrorRange";

static NSDictionary *
unavailable(void)
{
  NSString	*message = @"AppleScript is not available on this system.";

  return [NSDictionary dictionaryWithObjectsAndKeys:
    message, NSAppleScriptErrorMessage,
    message, NSAppleScriptErrorBriefMessage,
    [NSNumber numberWithInt: -2700], NSAppleScriptErrorNumber,
    nil];
}

@implementation NSAppleScript

- (instancetype) initWithSource: (NSString *)source
{
  if ((self = [super init]) != nil)
    {
      ASSIGNCOPY(_source, source);
    }
  return self;
}

- (instancetype) initWithContentsOfURL: (NSURL *)url
                                 error: (NSDictionary **)errorInfo
{
  NSString	*source = [NSString stringWithContentsOfURL: url
                                                   encoding: NSUTF8StringEncoding
                                                      error: NULL];

  if (source == nil)
    {
      if (errorInfo != NULL)
        {
          *errorInfo = [NSDictionary dictionaryWithObjectsAndKeys:
            @"The script could not be read.", NSAppleScriptErrorMessage,
            [NSNumber numberWithInt: -43], NSAppleScriptErrorNumber,
            nil];
        }
      DESTROY(self);
      return nil;
    }
  return [self initWithSource: source];
}

- (void) dealloc
{
  RELEASE(_source);
  [super dealloc];
}

- (NSString *) source
{
  return _source;
}

- (BOOL) isCompiled
{
  return NO;
}

- (BOOL) compileAndReturnError: (NSDictionary **)errorInfo
{
  if (errorInfo != NULL)
    {
      *errorInfo = unavailable();
    }
  return NO;
}

- (id) executeAndReturnError: (NSDictionary **)errorInfo
{
  if (errorInfo != NULL)
    {
      *errorInfo = unavailable();
    }
  return nil;
}

@end

