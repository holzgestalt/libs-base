/* -initRequiringSecureCoding: and -encodedData, as on macOS: the archiver
 * keeps the data itself, -encodedData finishes the archive and returns the
 * same data every time, finishing again does nothing, and encoding after
 * that raises NSInvalidArchiveOperationException.
 * The expected values are those of macOS.
 */
#import "Testing.h"
#import <Foundation/Foundation.h>

int main(int argc, char **argv)
{
  ENTER_POOL
  NSKeyedArchiver	*a;
  NSData		*d;
  id			o;

  a = AUTORELEASE([[NSKeyedArchiver alloc] initRequiringSecureCoding: YES]);
  PASS(a != nil && [a requiresSecureCoding],
    "initRequiringSecureCoding: YES requires secure coding");
  PASS([a outputFormat] == NSPropertyListBinaryFormat_v1_0,
    "the output format is binary");

  [a encodeObject: @"hi" forKey: @"root"];
  d = [a encodedData];
  PASS([d length] > 0, "encodedData returns the archive");
  PASS([a encodedData] == d, "encodedData returns the same data again");

  o = [NSKeyedUnarchiver unarchiveObjectWithData: d];
  PASS_EQUAL(o, @"hi", "the archive can be read back");

  PASS_EXCEPTION([a encodeObject: @"x" forKey: @"y"],
    NSInvalidArchiveOperationException,
    "encoding after encodedData raises");
  PASS_RUNS([a finishEncoding], "finishing again does nothing");
  PASS_EQUAL([a encodedData], d, "the archive is unchanged");

  a = AUTORELEASE([[NSKeyedArchiver alloc] initRequiringSecureCoding: NO]);
  PASS(a != nil && NO == [a requiresSecureCoding],
    "initRequiringSecureCoding: NO doesn't require secure coding");
  PASS([[a encodedData] length] > 0, "an empty archive has data");

  LEAVE_POOL
  return 0;
}
