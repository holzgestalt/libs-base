/* Tests for -getBytes:maxLength:usedLength:encoding:options:range:remainingRange:
 * The expected values are those of macOS.
 */
#import "Testing.h"
#import <Foundation/Foundation.h>
#include <string.h>

int main(int argc, char **argv)
{
  ENTER_POOL
  NSString	*s;
  char		buf[64];
  NSUInteger	used;
  NSRange	left;
  BOOL		ok;

  /* Everything fits. */
  s = @"hello";
  memset(buf, 'X', sizeof(buf));
  ok = [s getBytes: buf maxLength: sizeof(buf) usedLength: &used
	  encoding: NSUTF8StringEncoding options: 0
	     range: NSMakeRange(0, 5) remainingRange: &left];
  PASS(ok && 5 == used && memcmp(buf, "helloX", 6) == 0
    && NSEqualRanges(left, NSMakeRange(5, 0)),
    "converts the whole string with no terminating nul");

  /* Part of the range. */
  ok = [s getBytes: buf maxLength: sizeof(buf) usedLength: &used
	  encoding: NSASCIIStringEncoding options: 0
	     range: NSMakeRange(1, 3) remainingRange: &left];
  PASS(ok && 3 == used && memcmp(buf, "ell", 3) == 0
    && NSEqualRanges(left, NSMakeRange(4, 0)),
    "converts a part of the string");

  /* The buffer is too small. */
  ok = [s getBytes: buf maxLength: 3 usedLength: &used
	  encoding: NSUTF8StringEncoding options: 0
	     range: NSMakeRange(0, 5) remainingRange: &left];
  PASS(ok && 3 == used && memcmp(buf, "hel", 3) == 0
    && NSEqualRanges(left, NSMakeRange(3, 2)),
    "stops when the buffer is full");

  /* A multibyte character that doesn't fit is left out whole. */
  s = @"héllo";
  ok = [s getBytes: buf maxLength: 2 usedLength: &used
	  encoding: NSUTF8StringEncoding options: 0
	     range: NSMakeRange(0, 5) remainingRange: &left];
  PASS(ok && 1 == used && 'h' == buf[0]
    && NSEqualRanges(left, NSMakeRange(1, 4)),
    "doesn't split a UTF-8 sequence");

  /* A surrogate pair stays together in UTF-8. */
  s = @"a\U0001F600b";
  ok = [s getBytes: buf maxLength: 4 usedLength: &used
	  encoding: NSUTF8StringEncoding options: 0
	     range: NSMakeRange(0, 4) remainingRange: &left];
  PASS(ok && 1 == used && NSEqualRanges(left, NSMakeRange(1, 3)),
    "doesn't split a surrogate pair in UTF-8");
  ok = [s getBytes: buf maxLength: 5 usedLength: &used
	  encoding: NSUTF8StringEncoding options: 0
	     range: NSMakeRange(0, 4) remainingRange: &left];
  PASS(ok && 5 == used && memcmp(buf, "a\xF0\x9F\x98\x80", 5) == 0
    && NSEqualRanges(left, NSMakeRange(3, 1)),
    "converts a surrogate pair in UTF-8");

  /* Conversion stops at a character the encoding doesn't have. */
  s = @"ab€c";
  ok = [s getBytes: buf maxLength: sizeof(buf) usedLength: &used
	  encoding: NSASCIIStringEncoding options: 0
	     range: NSMakeRange(0, 4) remainingRange: &left];
  PASS(ok && 2 == used && memcmp(buf, "ab", 2) == 0
    && NSEqualRanges(left, NSMakeRange(2, 2)),
    "stops at a character that can't be converted");
  ok = [s getBytes: buf maxLength: sizeof(buf) usedLength: &used
	  encoding: NSASCIIStringEncoding options: 0
	     range: NSMakeRange(2, 2) remainingRange: &left];
  PASS(NO == ok && 0 == used && NSEqualRanges(left, NSMakeRange(2, 2)),
    "returns NO when nothing can be converted");
  ok = [s getBytes: buf maxLength: sizeof(buf) usedLength: &used
	  encoding: NSASCIIStringEncoding
	   options: NSStringEncodingConversionAllowLossy
	     range: NSMakeRange(0, 4) remainingRange: &left];
  PASS(ok && 4 == used && memcmp(buf, "ab", 2) == 0 && 'c' == buf[3]
    && NSEqualRanges(left, NSMakeRange(4, 0)),
    "replaces the character when lossy");

  /* With a NULL buffer the bytes are only counted. */
  s = @"héllo wörld";
  ok = [s getBytes: NULL maxLength: 0 usedLength: &used
	  encoding: NSUTF8StringEncoding options: 0
	     range: NSMakeRange(0, [s length]) remainingRange: &left];
  PASS(ok && 13 == used && NSEqualRanges(left, NSMakeRange(11, 0)),
    "counts the bytes with a NULL buffer");

  /* UTF-16 without a byte order uses the host's, with a BOM only for
   * the external representation.
   */
  s = @"ab";
  ok = [s getBytes: buf maxLength: sizeof(buf) usedLength: &used
	  encoding: NSUTF16StringEncoding options: 0
	     range: NSMakeRange(0, 2) remainingRange: &left];
  PASS(ok && 4 == used && 'a' == ((unichar*)(void*)buf)[0]
    && 'b' == ((unichar*)(void*)buf)[1],
    "UTF-16 has the host's byte order and no BOM");
  ok = [s getBytes: buf maxLength: sizeof(buf) usedLength: &used
	  encoding: NSUTF16StringEncoding
	   options: NSStringEncodingConversionExternalRepresentation
	     range: NSMakeRange(0, 2) remainingRange: &left];
  PASS(ok && 6 == used && 0xFEFF == ((unichar*)(void*)buf)[0]
    && 'a' == ((unichar*)(void*)buf)[1],
    "UTF-16 external representation starts with a BOM");
  ok = [s getBytes: buf maxLength: sizeof(buf) usedLength: &used
	  encoding: NSUTF16BigEndianStringEncoding
	   options: NSStringEncodingConversionExternalRepresentation
	     range: NSMakeRange(0, 2) remainingRange: &left];
  PASS(ok && 4 == used && memcmp(buf, "\0a\0b", 4) == 0,
    "UTF-16BE has no BOM");
  ok = [s getBytes: buf maxLength: sizeof(buf) usedLength: &used
	  encoding: NSUTF32LittleEndianStringEncoding options: 0
	     range: NSMakeRange(0, 2) remainingRange: &left];
  PASS(ok && 8 == used && memcmp(buf, "a\0\0\0b\0\0\0", 8) == 0,
    "converts to UTF-32LE");

  /* Empty strings and ranges. */
  ok = [@"" getBytes: buf maxLength: sizeof(buf) usedLength: &used
	    encoding: NSUTF8StringEncoding options: 0
	       range: NSMakeRange(0, 0) remainingRange: &left];
  PASS(ok && 0 == used && NSEqualRanges(left, NSMakeRange(0, 0)),
    "an empty string returns YES");
  ok = [@"abc" getBytes: buf maxLength: sizeof(buf) usedLength: &used
	       encoding: NSUTF8StringEncoding options: 0
		  range: NSMakeRange(1, 0) remainingRange: &left];
  PASS(NO == ok && 0 == used && NSEqualRanges(left, NSMakeRange(1, 0)),
    "an empty range in a string returns NO");

  /* NULL usedLength and remainingRange are allowed. */
  ok = [@"abc" getBytes: buf maxLength: sizeof(buf) usedLength: NULL
	       encoding: NSUTF8StringEncoding options: 0
		  range: NSMakeRange(0, 3) remainingRange: NULL];
  PASS(ok && memcmp(buf, "abc", 3) == 0, "works without the out arguments");

  /* A mutable string, and one longer than the buffer in several calls. */
  {
    NSMutableString	*m = [NSMutableString string];
    NSMutableData	*all = [NSMutableData data];
    NSRange		r;
    int			i;

    for (i = 0; i < 100; i++)
      {
	[m appendString: @"xä\U0001F600"];
      }
    r = NSMakeRange(0, [m length]);
    while (r.length > 0)
      {
	if (NO == [m getBytes: buf maxLength: 7 usedLength: &used
		     encoding: NSUTF8StringEncoding options: 0
			range: r remainingRange: &r])
	  {
	    break;
	  }
	[all appendBytes: buf length: used];
      }
    PASS_EQUAL(all, [m dataUsingEncoding: NSUTF8StringEncoding],
      "converts a long string in pieces");
  }

  LEAVE_POOL
  return 0;
}
