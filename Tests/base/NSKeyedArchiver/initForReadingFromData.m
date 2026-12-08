/* -[NSKeyedUnarchiver initForReadingFromData:error:], as on macOS: it
 * requires secure coding, and for data that isn't a keyed archive it
 * returns nil with an NSCoderReadCorruptError.
 * The expected values are those of macOS.
 */
#import "Testing.h"
#import <Foundation/Foundation.h>

int main(int argc, char **argv)
{
  ENTER_POOL
  NSDictionary		*dict = [NSDictionary dictionaryWithObject: @"b"
							    forKey: @"a"];
  NSData		*data;
  NSData		*plist;
  NSKeyedUnarchiver	*u;
  NSError		*error;
  id			o;

  data = [NSKeyedArchiver archivedDataWithRootObject: dict
			       requiringSecureCoding: YES
					       error: NULL];
  error = nil;
  u = AUTORELEASE([[NSKeyedUnarchiver alloc] initForReadingFromData: data
							      error: &error]);
  PASS(u != nil && nil == error, "an archive can be read");
  PASS([u requiresSecureCoding], "it requires secure coding");
  o = [u decodeObjectOfClass: [NSDictionary class] forKey: @"root"];
  PASS_EQUAL(o, dict, "the root object is decoded");
  [u finishDecoding];

  error = nil;
  u = [[NSKeyedUnarchiver alloc] initForReadingFromData:
    [@"junk" dataUsingEncoding: NSUTF8StringEncoding] error: &error];
  PASS(nil == u, "data that isn't a property list gives nil");
  PASS([[error domain] isEqualToString: NSCocoaErrorDomain]
    && [error code] == NSCoderReadCorruptError,
    "with an NSCoderReadCorruptError");

  plist = [NSPropertyListSerialization
    dataWithPropertyList: [NSDictionary dictionaryWithObject: @"y"
						      forKey: @"x"]
		  format: NSPropertyListBinaryFormat_v1_0
		 options: 0
		   error: NULL];
  error = nil;
  u = [[NSKeyedUnarchiver alloc] initForReadingFromData: plist error: &error];
  PASS(nil == u && [error code] == NSCoderReadCorruptError,
    "a property list that isn't an archive gives nil and an error");

  error = nil;
  u = [[NSKeyedUnarchiver alloc] initForReadingFromData: [NSData data]
						  error: &error];
  PASS(nil == u && [error code] == NSCoderReadCorruptError,
    "empty data gives nil and an error");

  u = [[NSKeyedUnarchiver alloc] initForReadingFromData:
    [@"junk" dataUsingEncoding: NSUTF8StringEncoding] error: NULL];
  PASS(nil == u, "a NULL error is allowed");

  LEAVE_POOL
  return 0;
}
