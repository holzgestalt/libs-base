/** Two-component SIMD vectors for GNUstep.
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
   Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
   Boston, MA 02110-1301, USA.
*/

#if defined(__APPLE__)
#pragma GCC system_header
#include_next <simd/simd.h>
#else
#ifndef _simd_simd_h_GNUSTEP_BASE_INCLUDE
#define _simd_simd_h_GNUSTEP_BASE_INCLUDE

#if !defined(__clang__)
#error "GNUstep's simd_double2 requires Clang vector extensions"
#else

/** Two doubles with vector arithmetic and named components. */
typedef double simd_double2 __attribute__((__ext_vector_type__(2)));

static inline simd_double2 __attribute__((__overloadable__))
simd_make_double2(double x, double y)
{
  simd_double2 value = {x, y};
  return value;
}

static inline simd_double2 __attribute__((__overloadable__))
simd_make_double2(double x)
{
  return simd_make_double2(x, 0.0);
}

static inline simd_double2 __attribute__((__overloadable__))
simd_make_double2(simd_double2 value)
{
  return value;
}

static inline double __attribute__((__overloadable__))
simd_dot(simd_double2 lhs, simd_double2 rhs)
{
  simd_double2 product = lhs * rhs;
  return product.x + product.y;
}

static inline double __attribute__((__overloadable__))
simd_length_squared(simd_double2 value)
{
  return simd_dot(value, value);
}

static inline double __attribute__((__overloadable__))
simd_clamp(double value, double lower, double upper)
{
  return __builtin_fmin(__builtin_fmax(value, lower), upper);
}

static inline simd_double2 __attribute__((__overloadable__))
simd_clamp(simd_double2 value, simd_double2 lower, simd_double2 upper)
{
  return simd_make_double2(simd_clamp(value.x, lower.x, upper.x),
                          simd_clamp(value.y, lower.y, upper.y));
}

#ifdef __cplusplus
namespace simd
{
  typedef ::simd_double2 double2;
}
#endif

#endif /* __clang__ */
#endif /* _simd_simd_h_GNUSTEP_BASE_INCLUDE */
#endif /* __APPLE__ */
