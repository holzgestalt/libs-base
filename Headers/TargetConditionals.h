/** TargetConditionals.h - TARGET_OS_* and TARGET_CPU_* for GNUstep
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

/* Code written for Apple's platforms includes <TargetConditionals.h> and
 * tests TARGET_OS_IOS, TARGET_OS_OSX and the like with #if.  Elsewhere the
 * header doesn't exist.  This one gives every Apple platform macro the
 * value 0, so that such code takes its non-Apple (or macOS-free) path, and
 * adds TARGET_OS_LINUX, TARGET_OS_WIN32, TARGET_OS_BSD and TARGET_OS_ANDROID
 * as swift-corelibs-foundation does.  A macro defined before this header is
 * included keeps its value.
 */

#if defined(__APPLE__)
#include_next <TargetConditionals.h>
#else

#ifndef _TargetConditionals_h_GNUSTEP_BASE_INCLUDE
#define _TargetConditionals_h_GNUSTEP_BASE_INCLUDE

/* Apple's platforms: none of them. */
#ifndef TARGET_OS_MAC
#define TARGET_OS_MAC 0
#endif
#ifndef TARGET_OS_OSX
#define TARGET_OS_OSX 0
#endif
#ifndef TARGET_OS_IPHONE
#define TARGET_OS_IPHONE 0
#endif
#ifndef TARGET_OS_IOS
#define TARGET_OS_IOS 0
#endif
#ifndef TARGET_OS_MACCATALYST
#define TARGET_OS_MACCATALYST 0
#endif
#ifndef TARGET_OS_TV
#define TARGET_OS_TV 0
#endif
#ifndef TARGET_OS_WATCH
#define TARGET_OS_WATCH 0
#endif
#ifndef TARGET_OS_VISION
#define TARGET_OS_VISION 0
#endif
#ifndef TARGET_OS_BRIDGE
#define TARGET_OS_BRIDGE 0
#endif
#ifndef TARGET_OS_DRIVERKIT
#define TARGET_OS_DRIVERKIT 0
#endif
#ifndef TARGET_OS_EMBEDDED
#define TARGET_OS_EMBEDDED 0
#endif
#ifndef TARGET_OS_SIMULATOR
#define TARGET_OS_SIMULATOR 0
#endif
#ifndef TARGET_IPHONE_SIMULATOR
#define TARGET_IPHONE_SIMULATOR 0
#endif
#ifndef TARGET_OS_NANO
#define TARGET_OS_NANO 0
#endif
#ifndef TARGET_OS_UIKITFORMAC
#define TARGET_OS_UIKITFORMAC 0
#endif

/* The platform this is built for. */
#ifndef TARGET_OS_LINUX
#  if defined(__linux__) && !defined(__ANDROID__)
#    define TARGET_OS_LINUX 1
#  else
#    define TARGET_OS_LINUX 0
#  endif
#endif
#ifndef TARGET_OS_ANDROID
#  if defined(__ANDROID__)
#    define TARGET_OS_ANDROID 1
#  else
#    define TARGET_OS_ANDROID 0
#  endif
#endif
#ifndef TARGET_OS_WIN32
#  if defined(_WIN32)
#    define TARGET_OS_WIN32 1
#  else
#    define TARGET_OS_WIN32 0
#  endif
#endif
#ifndef TARGET_OS_WINDOWS
#define TARGET_OS_WINDOWS TARGET_OS_WIN32
#endif
#ifndef TARGET_OS_BSD
#  if defined(__FreeBSD__) || defined(__NetBSD__) || defined(__OpenBSD__) \
  || defined(__DragonFly__)
#    define TARGET_OS_BSD 1
#  else
#    define TARGET_OS_BSD 0
#  endif
#endif
#ifndef TARGET_OS_UNIX
#  if TARGET_OS_WIN32
#    define TARGET_OS_UNIX 0
#  else
#    define TARGET_OS_UNIX 1
#  endif
#endif

/* The processor. */
#ifndef TARGET_CPU_X86_64
#  if defined(__x86_64__) || defined(_M_X64)
#    define TARGET_CPU_X86_64 1
#  else
#    define TARGET_CPU_X86_64 0
#  endif
#endif
#ifndef TARGET_CPU_X86
#  if defined(__i386__) || defined(_M_IX86)
#    define TARGET_CPU_X86 1
#  else
#    define TARGET_CPU_X86 0
#  endif
#endif
#ifndef TARGET_CPU_ARM64
#  if defined(__aarch64__) || defined(_M_ARM64)
#    define TARGET_CPU_ARM64 1
#  else
#    define TARGET_CPU_ARM64 0
#  endif
#endif
#ifndef TARGET_CPU_ARM
#  if defined(__arm__) || defined(_M_ARM)
#    define TARGET_CPU_ARM 1
#  else
#    define TARGET_CPU_ARM 0
#  endif
#endif
#ifndef TARGET_CPU_PPC
#define TARGET_CPU_PPC 0
#endif
#ifndef TARGET_CPU_PPC64
#define TARGET_CPU_PPC64 0
#endif

/* The runtime. */
#ifndef TARGET_RT_64_BIT
#  if defined(__LP64__) || defined(_WIN64)
#    define TARGET_RT_64_BIT 1
#  else
#    define TARGET_RT_64_BIT 0
#  endif
#endif
#ifndef TARGET_RT_LITTLE_ENDIAN
#  if defined(__BYTE_ORDER__) && __BYTE_ORDER__ == __ORDER_BIG_ENDIAN__
#    define TARGET_RT_LITTLE_ENDIAN 0
#  else
#    define TARGET_RT_LITTLE_ENDIAN 1
#  endif
#endif
#ifndef TARGET_RT_BIG_ENDIAN
#  if TARGET_RT_LITTLE_ENDIAN
#    define TARGET_RT_BIG_ENDIAN 0
#  else
#    define TARGET_RT_BIG_ENDIAN 1
#  endif
#endif
#ifndef TARGET_RT_MAC_MACHO
#define TARGET_RT_MAC_MACHO 0
#endif
#ifndef TARGET_RT_MAC_CFM
#define TARGET_RT_MAC_CFM 0
#endif

#endif /* _TargetConditionals_h_GNUSTEP_BASE_INCLUDE */

#endif /* defined(__APPLE__) */
