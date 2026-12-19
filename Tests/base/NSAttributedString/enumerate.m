/* -enumerateAttribute:inRange:options:usingBlock: and
 * -enumerateAttributesInRange:options:usingBlock:.  The expected results are
 * those of Foundation on macOS.
 */
#import <Foundation/Foundation.h>
#import "Testing.h"

#if __has_feature(blocks)

static NSString *
attributeRanges(NSMutableAttributedString *s, NSRange range,
  NSAttributedStringEnumerationOptions opts)
{
  NSMutableString	*found = [NSMutableString string];

  [s enumerateAttribute: @"k" inRange: range options: opts
    usingBlock: ^(id value, NSRange r, BOOL *stop) {
      [found appendFormat: @"%@:%d+%d ", value ? value : @"-",
	(int)r.location, (int)r.length];
    }];
  return found;
}

static NSString *
allRanges(NSMutableAttributedString *s, NSRange range,
  NSAttributedStringEnumerationOptions opts)
{
  NSMutableString	*found = [NSMutableString string];

  [s enumerateAttributesInRange: range options: opts
    usingBlock: ^(NSDictionary *attrs, NSRange r, BOOL *stop) {
      [found appendFormat: @"%d:%d+%d ", (int)[attrs count],
	(int)r.location, (int)r.length];
    }];
  return found;
}
#endif

int
main(int argc, char **argv)
{
  START_SET("NSAttributedString enumeration")
#if __has_feature(blocks)
  NSMutableAttributedString	*s;
  NSMutableAttributedString	*m;
  __block int			calls = 0;

  s = AUTORELEASE([[NSMutableAttributedString alloc]
    initWithString: @"abcdefgh"]);
  [s addAttribute: @"k" value: @"1" range: NSMakeRange(2, 4)];
  [s addAttribute: @"j" value: @"1" range: NSMakeRange(3, 1)];

  PASS_EQUAL(attributeRanges(s, NSMakeRange(1, 6), 0),
    @"-:1+1 1:2+4 -:6+1 ", "an attribute is enumerated in its longest ranges")
  PASS_EQUAL(attributeRanges(s, NSMakeRange(1, 6),
    NSAttributedStringEnumerationReverse),
    @"-:6+1 1:2+4 -:1+1 ", "an attribute is enumerated in reverse")
  PASS_EQUAL(attributeRanges(s, NSMakeRange(1, 6),
    NSAttributedStringEnumerationLongestEffectiveRangeNotRequired),
    @"-:1+1 1:2+1 1:3+1 1:4+2 -:6+1 ",
    "shorter ranges are used when allowed")
  PASS_EQUAL(allRanges(s, NSMakeRange(1, 6), 0),
    @"0:1+1 1:2+1 2:3+1 1:4+2 0:6+1 ", "all attributes are enumerated")
  PASS_EQUAL(allRanges(s, NSMakeRange(1, 6),
    NSAttributedStringEnumerationReverse),
    @"0:6+1 1:4+2 2:3+1 1:2+1 0:1+1 ", "all attributes in reverse")
  PASS_EQUAL(attributeRanges(s, NSMakeRange(3, 0), 0), @"",
    "nothing is enumerated in an empty range")
  PASS_EXCEPTION(attributeRanges(s, NSMakeRange(4, 5), 0), NSRangeException,
    "a range beyond the end raises")

  [s enumerateAttribute: @"k" inRange: NSMakeRange(0, 8) options: 0
    usingBlock: ^(id value, NSRange r, BOOL *stop) {
      calls++;
      *stop = YES;
    }];
  PASS(1 == calls, "stop ends the enumeration")

  m = AUTORELEASE([[NSMutableAttributedString alloc]
    initWithString: @"aXbXc"]);
  [m addAttribute: @"k" value: @"1" range: NSMakeRange(1, 1)];
  [m addAttribute: @"k" value: @"1" range: NSMakeRange(3, 1)];
  [m enumerateAttribute: @"k" inRange: NSMakeRange(0, 5) options: 0
    usingBlock: ^(id value, NSRange r, BOOL *stop) {
      if (value != nil)
	{
	  [m replaceCharactersInRange: r withString: @"LONG"];
	}
    }];
  PASS_EQUAL([m string], @"aLONGbLONGc",
    "the block may change the length of the string")
#else
  SKIP("No support for blocks in this compiler")
#endif
  END_SET("NSAttributedString enumeration")
  return 0;
}
