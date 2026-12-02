/** os/lock.h - os_unfair_lock for platforms other than Apple's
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

/* Code written for Apple's platforms includes <os/lock.h> to use
 * os_unfair_lock.  This header provides the same names elsewhere, so that
 * code builds unchanged:
 *
 *   OS_UNFAIR_LOCK_INIT, os_unfair_lock_lock(), os_unfair_lock_unlock(),
 *   os_unfair_lock_trylock(), os_unfair_lock_assert_owner() and
 *   os_unfair_lock_assert_not_owner().
 *
 * As on Apple's platforms, the lock isn't recursive and must be unlocked by
 * the thread that locked it.  On Linux it is a 32-bit futex, as small as
 * Apple's, and a lock filled with zeros (an instance variable, say) is
 * unlocked.  Elsewhere it is a pthread mutex: initialize it with
 * OS_UNFAIR_LOCK_INIT.  The assertions check nothing.
 */

#if defined(__APPLE__)
#include_next <os/lock.h>
#else

#ifndef _os_lock_h_GNUSTEP_BASE_INCLUDE
#define _os_lock_h_GNUSTEP_BASE_INCLUDE

#include <stdbool.h>
#include <stdint.h>

#if defined(__linux__)
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
#else
#include <pthread.h>
#endif

#ifdef __cplusplus
extern "C" {
#endif

#if defined(__linux__)

typedef struct os_unfair_lock_s {
  uint32_t _os_unfair_lock_opaque;	/* 0 free, 1 locked, 2 contended */
} os_unfair_lock, *os_unfair_lock_t;

#define OS_UNFAIR_LOCK_INIT ((os_unfair_lock){0})

static inline bool
os_unfair_lock_trylock(os_unfair_lock_t lock)
{
  uint32_t	expected = 0;

  return __atomic_compare_exchange_n(&lock->_os_unfair_lock_opaque,
    &expected, 1, false, __ATOMIC_ACQUIRE, __ATOMIC_RELAXED);
}

static inline void
os_unfair_lock_lock(os_unfair_lock_t lock)
{
  uint32_t	state = 0;

  if (__atomic_compare_exchange_n(&lock->_os_unfair_lock_opaque,
    &state, 1, false, __ATOMIC_ACQUIRE, __ATOMIC_RELAXED))
    {
      return;
    }
  /* Mark the lock contended, so that the unlock wakes a waiter, and sleep
   * until it is free.
   */
  if (state != 2)
    {
      state = __atomic_exchange_n(&lock->_os_unfair_lock_opaque, 2,
	__ATOMIC_ACQUIRE);
    }
  while (state != 0)
    {
      syscall(SYS_futex, &lock->_os_unfair_lock_opaque,
	FUTEX_WAIT_PRIVATE, 2, NULL, NULL, 0);
      state = __atomic_exchange_n(&lock->_os_unfair_lock_opaque, 2,
	__ATOMIC_ACQUIRE);
    }
}

static inline void
os_unfair_lock_unlock(os_unfair_lock_t lock)
{
  if (__atomic_exchange_n(&lock->_os_unfair_lock_opaque, 0,
    __ATOMIC_RELEASE) == 2)
    {
      syscall(SYS_futex, &lock->_os_unfair_lock_opaque,
	FUTEX_WAKE_PRIVATE, 1, NULL, NULL, 0);
    }
}

#else	/* not Linux */

typedef struct os_unfair_lock_s {
  pthread_mutex_t	_os_unfair_lock_opaque;
} os_unfair_lock, *os_unfair_lock_t;

#define OS_UNFAIR_LOCK_INIT ((os_unfair_lock){PTHREAD_MUTEX_INITIALIZER})

static inline bool
os_unfair_lock_trylock(os_unfair_lock_t lock)
{
  return pthread_mutex_trylock(&lock->_os_unfair_lock_opaque) == 0;
}

static inline void
os_unfair_lock_lock(os_unfair_lock_t lock)
{
  pthread_mutex_lock(&lock->_os_unfair_lock_opaque);
}

static inline void
os_unfair_lock_unlock(os_unfair_lock_t lock)
{
  pthread_mutex_unlock(&lock->_os_unfair_lock_opaque);
}

#endif

static inline void
os_unfair_lock_assert_owner(const os_unfair_lock *lock)
{
  (void)lock;
}

static inline void
os_unfair_lock_assert_not_owner(const os_unfair_lock *lock)
{
  (void)lock;
}

#ifdef __cplusplus
}
#endif

#endif	/* _os_lock_h_GNUSTEP_BASE_INCLUDE */
#endif	/* __APPLE__ */
