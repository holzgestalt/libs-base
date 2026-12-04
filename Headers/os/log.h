/** os/log.h - Apple's os_log for other platforms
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

/* Code written for Apple's platforms includes <os/log.h> to log with
 * os_log().  This header provides the same names elsewhere, so that code
 * builds unchanged:
 *
 *   os_log(), os_log_info(), os_log_debug(), os_log_error(), os_log_fault(),
 *   os_log_with_type(), os_log_create(), os_log_type_enabled(),
 *   OS_LOG_DEFAULT and OS_LOG_DISABLED.
 *
 * As on Apple's platforms, the format is a C string, which can have %@ for
 * objects and annotations such as %{public}s.  A value marked private or
 * sensitive is logged as <private>; all others are logged.
 *
 * Messages go to syslog (and so to the journal), with the priorities notice,
 * info, debug, err and crit.  Where there is no syslog, or if the environment
 * variable OS_ACTIVITY_DT_MODE is set, as Xcode does, they go to stderr.
 */

#if defined(__APPLE__)
#include_next <os/log.h>
#else

#ifndef _os_log_h_GNUSTEP_BASE_INCLUDE
#define _os_log_h_GNUSTEP_BASE_INCLUDE

#include <stdbool.h>
#include <stdint.h>
#include <GNUstepBase/GSVersionMacros.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Not an object: logs are never freed and need no retain or release. */
typedef struct os_log_s *os_log_t;

typedef uint8_t os_log_type_t;
enum {
  OS_LOG_TYPE_DEFAULT = 0x00,
  OS_LOG_TYPE_INFO = 0x01,
  OS_LOG_TYPE_DEBUG = 0x02,
  OS_LOG_TYPE_ERROR = 0x10,
  OS_LOG_TYPE_FAULT = 0x11
};

GS_EXPORT struct os_log_s _os_log_default;
GS_EXPORT struct os_log_s _os_log_disabled;

#define OS_LOG_DEFAULT (&_os_log_default)
#define OS_LOG_DISABLED (&_os_log_disabled)

/* The same subsystem and category give the same log. */
GS_EXPORT os_log_t
os_log_create(const char *subsystem, const char *category);

GS_EXPORT bool
os_log_type_enabled(os_log_t log, os_log_type_t type);

#if defined(__clang__)
__attribute__((__format__(__os_log__, 3, 4)))
#endif
GS_EXPORT void
_os_log_impl(os_log_t log, os_log_type_t type, const char *format, ...);

#define os_log_with_type(log, type, ...) __extension__({ \
  os_log_t _os_log_log = (log); \
  os_log_type_t _os_log_type = (type); \
  if (os_log_type_enabled(_os_log_log, _os_log_type)) \
    { \
      _os_log_impl(_os_log_log, _os_log_type, __VA_ARGS__); \
    } \
})

#define os_log(log, ...) \
  os_log_with_type(log, OS_LOG_TYPE_DEFAULT, __VA_ARGS__)
#define os_log_info(log, ...) \
  os_log_with_type(log, OS_LOG_TYPE_INFO, __VA_ARGS__)
#define os_log_debug(log, ...) \
  os_log_with_type(log, OS_LOG_TYPE_DEBUG, __VA_ARGS__)
#define os_log_error(log, ...) \
  os_log_with_type(log, OS_LOG_TYPE_ERROR, __VA_ARGS__)
#define os_log_fault(log, ...) \
  os_log_with_type(log, OS_LOG_TYPE_FAULT, __VA_ARGS__)

#define os_log_info_enabled(log) os_log_type_enabled(log, OS_LOG_TYPE_INFO)
#define os_log_debug_enabled(log) os_log_type_enabled(log, OS_LOG_TYPE_DEBUG)

#ifdef __cplusplus
}
#endif

#endif	/* _os_log_h_GNUSTEP_BASE_INCLUDE */
#endif	/* __APPLE__ */
