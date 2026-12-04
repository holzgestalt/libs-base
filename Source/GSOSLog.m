/** Implementation of os/log.h for platforms other than Apple's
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

   You should have received a copy of the GNU Lesser General Public
   License along with this library; if not, write to the Free
   Software Foundation, Inc., 31 Milk Street #960789 Boston, MA 02196 USA.
*/

#import "common.h"

#if !defined(__APPLE__)

#import "Foundation/NSAutoreleasePool.h"
#import "Foundation/NSData.h"
#include <os/log.h>
#include <errno.h>
#include <stdarg.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#if defined(HAVE_SYSLOG_H)
#include <syslog.h>
#endif

struct os_log_s {
  const char	*subsystem;
  const char	*category;
  os_log_t	next;
};

struct os_log_s _os_log_default = {NULL, NULL, NULL};
struct os_log_s _os_log_disabled = {NULL, NULL, NULL};

/* The logs made by os_log_create().  They are only ever added. */
static os_log_t	logs = NULL;

static os_log_t
findLog(os_log_t log, const char *subsystem, const char *category)
{
  while (log != NULL && (strcmp(log->subsystem, subsystem) != 0
    || strcmp(log->category, category) != 0))
    {
      log = log->next;
    }
  return log;
}

os_log_t
os_log_create(const char *subsystem, const char *category)
{
  os_log_t	first = __atomic_load_n(&logs, __ATOMIC_ACQUIRE);
  os_log_t	found;
  os_log_t	log;

  subsystem = subsystem ? subsystem : "";
  category = category ? category : "";
  if ((found = findLog(first, subsystem, category)) != NULL)
    {
      return found;
    }
  log = malloc(sizeof(*log));
  if (log == NULL)
    {
      return OS_LOG_DEFAULT;
    }
  log->subsystem = strdup(subsystem);
  log->category = strdup(category);
  do
    {
      /* Another thread may have added the same log meanwhile. */
      if ((found = findLog(first, subsystem, category)) != NULL)
	{
	  free((void*)log->subsystem);
	  free((void*)log->category);
	  free(log);
	  return found;
	}
      log->next = first;
    }
  while (!__atomic_compare_exchange_n(&logs, &first, log, false,
    __ATOMIC_ACQ_REL, __ATOMIC_ACQUIRE));
  return log;
}

#if defined(HAVE_SYSLOG_H)
static int
priorityOfType(os_log_type_t type)
{
  switch (type)
    {
      case OS_LOG_TYPE_INFO:	return LOG_INFO;
      case OS_LOG_TYPE_DEBUG:	return LOG_DEBUG;
      case OS_LOG_TYPE_ERROR:	return LOG_ERR;
      case OS_LOG_TYPE_FAULT:	return LOG_CRIT;
      default:			return LOG_NOTICE;
    }
}
#endif

static bool
logsToStderr(void)
{
#if defined(HAVE_SYSLOG_H)
  return getenv("OS_ACTIVITY_DT_MODE") != NULL;
#else
  return true;
#endif
}

bool
os_log_type_enabled(os_log_t log, os_log_type_t type)
{
  if (log == NULL || log == OS_LOG_DISABLED)
    {
      return false;
    }
#if defined(HAVE_SYSLOG_H)
  /* A mask of zero changes nothing. */
  return (setlogmask(0) & LOG_MASK(priorityOfType(type))) != 0
    || logsToStderr();
#else
  return true;
#endif
}

static void
append(NSMutableData *text, const char *format, ...)
{
  va_list	args;
  int		length;

  va_start(args, format);
  length = vsnprintf(NULL, 0, format, args);
  va_end(args);
  if (length > 0)
    {
      NSUInteger	start = [text length];

      /* vsnprintf() also writes a terminator. */
      [text setLength: start + length + 1];
      va_start(args, format);
      vsnprintf((char*)[text mutableBytes] + start, length + 1, format, args);
      va_end(args);
      [text setLength: start + length];
    }
}

/* Whether the annotation, the text between the braces of %{...}, has the
 * word.
 */
static bool
hasWord(const char *start, const char *end, const char *word)
{
  size_t	length = strlen(word);

  while (start < end)
    {
      size_t	span = strcspn(start, ", }");

      if (span == length && strncmp(start, word, length) == 0)
	{
	  return true;
	}
      start += span + 1;
    }
  return false;
}

/* Formats one argument.  It is read from args in any case, so that the
 * following ones are right, but left out of the text if it is private.
 */
#define VALUE(TYPE, PROMOTED) do { \
  TYPE	value = (TYPE)va_arg(args, PROMOTED); \
  if (!hidden) append(text, spec, value); \
} while (0)

#define INTEGER(SIGN) do { \
  if (strcmp(modifier, "l") == 0) VALUE(SIGN long, SIGN long); \
  else if (strcmp(modifier, "ll") == 0) VALUE(SIGN long long, SIGN long long); \
  else if (strcmp(modifier, "j") == 0) VALUE(intmax_t, intmax_t); \
  else if (strcmp(modifier, "z") == 0) VALUE(size_t, size_t); \
  else if (strcmp(modifier, "t") == 0) VALUE(ptrdiff_t, ptrdiff_t); \
  else VALUE(SIGN int, SIGN int); \
} while (0)

static void
appendMessage(NSMutableData *text, const char *format, va_list args, int error)
{
  while (*format != '\0')
    {
      const char	*start;
      const char	*next = strchr(format, '%');
      char		spec[80] = "%";
      char		modifier[3] = "";
      size_t		used = 1;
      int		precision = -1;
      bool		hidden = false;

      if (next == NULL)
	{
	  [text appendBytes: format length: strlen(format)];
	  return;
	}
      [text appendBytes: format length: next - format];
      start = next;
      format = next + 1;

      if (*format == '{')
	{
	  const char	*end = strchr(format, '}');

	  if (end == NULL)
	    {
	      [text appendBytes: start length: strlen(start)];
	      return;
	    }
	  hidden = hasWord(format + 1, end, "private")
	    || hasWord(format + 1, end, "sensitive");
	  format = end + 1;
	}

      /* Flags, width and precision; a * takes its number from the arguments. */
      while (*format != '\0' && strchr("-+ #0'.*123456789", *format) != NULL
	&& used < sizeof(spec) - 16)
	{
	  if (*format == '*')
	    {
	      int	number = va_arg(args, int);

	      if (spec[used - 1] == '.')
		{
		  precision = number;
		}
	      if (spec[used - 1] == '.' && number < 0)
		{
		  used--;	/* As if there was no precision. */
		}
	      else
		{
		  used += snprintf(spec + used, sizeof(spec) - used, "%d",
		    number);
		}
	      format++;
	    }
	  else
	    {
	      if (*format == '.')
		{
		  precision = atoi(format + 1);
		}
	      spec[used++] = *format++;
	    }
	}

      if (*format == 'q')
	{
	  strcpy(modifier, "ll");
	  format++;
	}
      else if (*format != '\0' && strchr("hljztL", *format) != NULL)
	{
	  modifier[0] = *format++;
	  if ((modifier[0] == 'h' || modifier[0] == 'l')
	    && *format == modifier[0])
	    {
	      modifier[1] = *format++;
	    }
	}
      snprintf(spec + used, sizeof(spec) - used, "%s%c", modifier, *format);

      switch (*format)
	{
	  case '%':
	    [text appendBytes: "%" length: 1];
	    hidden = false;
	    break;

	  case 'm':
	    append(text, "%s", strerror(error));
	    hidden = false;
	    break;

	  case 'd':
	  case 'i':
	    INTEGER(signed);
	    break;

	  case 'u':
	  case 'o':
	  case 'x':
	  case 'X':
	    INTEGER(unsigned);
	    break;

	  case 'c':
	    VALUE(int, int);
	    break;

	  case 'a': case 'A': case 'e': case 'E':
	  case 'f': case 'F': case 'g': case 'G':
	    if (modifier[0] == 'L')
	      {
		VALUE(long double, long double);
	      }
	    else
	      {
		VALUE(double, double);
	      }
	    break;

	  case 'p':
	    VALUE(void*, void*);
	    break;

	  case 's':
	    {
	      const char	*string = va_arg(args, const char*);

	      if (!hidden)
		{
		  append(text, spec, string ? string : "(null)");
		}
	    }
	    break;

	  case '@':
	    {
	      id	object = va_arg(args, id);

	      if (!hidden)
		{
		  const char	*string = [[object description] UTF8String];

		  append(text, "%s", string ? string : "(null)");
		}
	    }
	    break;

	  case 'P':	/* Data, whose length is the precision. */
	    {
	      const unsigned char	*bytes = va_arg(args, const void*);
	      int			i;

	      for (i = 0; !hidden && bytes != NULL && i < precision; i++)
		{
		  append(text, "%02x", bytes[i]);
		}
	    }
	    break;

	  default:
	    /* Without knowing the argument's size, the following ones can't be
	     * read either.
	     */
	    [text appendBytes: start length: strlen(start)];
	    return;
	}
      if (hidden)
	{
	  append(text, "<private>");
	}
      format++;
    }
}

void
_os_log_impl(os_log_t log, os_log_type_t type, const char *format, ...)
{
  int			error = errno;
  NSAutoreleasePool	*pool;
  NSMutableData		*text;
  va_list		args;

  if (format == NULL || !os_log_type_enabled(log, type))
    {
      return;
    }
  pool = [NSAutoreleasePool new];
  text = [NSMutableData dataWithCapacity: 256];
  if (log->subsystem != NULL)
    {
      append(text, "[%s:%s] ", log->subsystem, log->category);
    }
  va_start(args, format);
  appendMessage(text, format, args, error);
  va_end(args);
  [text appendBytes: "" length: 1];

#if defined(HAVE_SYSLOG_H)
  syslog(priorityOfType(type), "%s", (const char*)[text bytes]);
#endif
  if (logsToStderr())
    {
      fprintf(stderr, "%s\n", (const char*)[text bytes]);
    }
  [pool release];
  errno = error;
}

#endif	/* __APPLE__ */
