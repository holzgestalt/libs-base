#import <Foundation/Foundation.h>
#import "ObjectTesting.h"
#include <os/log.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#if !defined(__APPLE__) && !defined(_WIN32)

static int	saved;
static FILE	*file;

static void
begin(void)
{
  file = tmpfile();
  fflush(stderr);
  saved = dup(2);
  dup2(fileno(file), 2);
}

/* What was logged since begin(). */
static NSString *
logged(void)
{
  char		buffer[1024];
  size_t	length;

  fflush(stderr);
  dup2(saved, 2);
  close(saved);
  rewind(file);
  length = fread(buffer, 1, sizeof(buffer), file);
  fclose(file);
  return [[[NSString alloc] initWithBytes: buffer
				   length: length
				 encoding: NSUTF8StringEncoding] autorelease];
}

#define LOGS(expected, ...) do { \
  NSString *text; \
  begin(); \
  os_log_error(OS_LOG_DEFAULT, __VA_ARGS__); \
  text = logged(); \
  PASS_EQUAL(text, expected @"\n", "logs %s", [expected UTF8String]) \
} while (0)

int main(void)
{
  START_SET("os_log")
  os_log_t	log;
  NSString	*text;

  setenv("OS_ACTIVITY_DT_MODE", "YES", 1);

  LOGS(@"plain 100%", "plain 100%%");
  LOGS(@"object (1) end", "object %@ end", @"(1)");
  LOGS(@"(null) (null)", "%@ %s", (id)nil, (char*)NULL);
  LOGS(@"a 1 b", "%{public}s %d %{public}@", "a", 1, @"b");
  LOGS(@"<private> <private> 7", "%{private}@ %{sensitive, mask.hash}d %d",
    @"secret", 3, 7);
  LOGS(@"-5 18446744073709551615 ff 1.50 x", "%ld %llu %x %.2f %c",
    -5L, 18446744073709551615ULL, 255, 1.5, 'x');
  LOGS(@"[   42] [ab] [2.500]", "[%*d] [%.*s] [%.*f]", 5, 42, 2, "abcd",
    3, 2.5);
  LOGS(@"0102 9", "%.*P %d", 2, "\x01\x02", 9);
  LOGS(@"\u00e4\U0001F600", "%@", @"\u00e4\U0001F600");

  begin();
  errno = ENOENT;
  os_log(OS_LOG_DEFAULT, "%m");
  text = logged();
  PASS([text hasPrefix: @"No such file"], "%%m is the error")

  log = os_log_create("org.gnustep.test", "one");
  PASS(log == os_log_create("org.gnustep.test", "one"),
    "the same subsystem and category give the same log")
  PASS(log != os_log_create("org.gnustep.test", "two"),
    "another category gives another log")
  begin();
  os_log_info(log, "hello");
  text = logged();
  PASS_EQUAL(text, @"[org.gnustep.test:one] hello\n",
    "a log's messages name it")

  begin();
  os_log_fault(OS_LOG_DISABLED, "hello");
  text = logged();
  PASS_EQUAL(text, @"", "OS_LOG_DISABLED logs nothing")

  END_SET("os_log")
  return 0;
}

#else

int main(void)
{
  return 0;
}

#endif
