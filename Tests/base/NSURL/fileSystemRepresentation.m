/* -fileSystemRepresentation and -getFileSystemRepresentation:maxLength:
 * give the URL's path as a C string, as on macOS: unescaped, resolved
 * against the base URL, empty for an empty path, NULL or NO without one,
 * and NO when the buffer is too small.
 * The expected values are those of macOS.
 */
#import "Testing.h"
#import <Foundation/Foundation.h>
#include <string.h>

int main(int argc, char **argv)
{
  ENTER_POOL
  NSURL		*u;
  const char	*p;
  char		buf[256];
  char		small[8];

  u = [NSURL fileURLWithPath: @"/tmp/a b/c.txt"];
  p = u.fileSystemRepresentation;
  PASS(p != NULL && strcmp(p, "/tmp/a b/c.txt") == 0,
    "a file URL gives its path");

  u = [NSURL URLWithString: @"file:///tmp/x%20y/"];
  p = [u fileSystemRepresentation];
  PASS(p != NULL && strcmp(p, "/tmp/x y") == 0,
    "escapes are removed, as is the trailing slash");

  u = [NSURL URLWithString: @"rel/p"
	     relativeToURL: [NSURL fileURLWithPath: @"/tmp/base/"]];
  p = [u fileSystemRepresentation];
  PASS(p != NULL && strcmp(p, "/tmp/base/rel/p") == 0,
    "a relative URL is resolved against its base");

  u = [NSURL fileURLWithPath: @"/tmp/a b/c.txt"];
  PASS([u getFileSystemRepresentation: buf maxLength: sizeof(buf)]
    && strcmp(buf, "/tmp/a b/c.txt") == 0,
    "getFileSystemRepresentation:maxLength: copies the path");
  PASS(NO == [u getFileSystemRepresentation: small maxLength: sizeof(small)],
    "getFileSystemRepresentation:maxLength: fails when it doesn't fit");

  u = [NSURL URLWithString: @"http://example.com"];
  p = [u fileSystemRepresentation];
  PASS(p != NULL && *p == '\0', "an empty path gives an empty string");
  PASS([u getFileSystemRepresentation: buf maxLength: sizeof(buf)]
    && buf[0] == '\0', "an empty path is copied");

  u = [NSURL URLWithString: @"mailto:a@b.c"];
  PASS([u fileSystemRepresentation] == NULL,
    "a URL without a path gives NULL");
  PASS(NO == [u getFileSystemRepresentation: buf maxLength: sizeof(buf)],
    "a URL without a path can't be copied");

  LEAVE_POOL
  return 0;
}
