/**BSD line reading for GNUstep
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

#ifndef __GSStdio_h_GNUSTEP_BASE_INCLUDE
#define __GSStdio_h_GNUSTEP_BASE_INCLUDE

#include <stdio.h>

/* glibc provides getline but has no BSD fgetln declaration. */
#if defined(__linux__) && defined(__GLIBC__) && !defined(fgetln)
#include <errno.h>
#include <pthread.h>
#include <stdlib.h>
#include <sys/types.h>

/* Use libc's getline even when the caller's feature macros hide it. */
#ifdef __cplusplus
extern "C" {
#endif
extern ssize_t gs_libc_getline(char **line, size_t *capacity, FILE *stream)
  __asm__("getline");
#ifdef __cplusplus
}
#endif

typedef struct gs_line_buffer
{
  FILE *stream;
  char *line;
  size_t capacity;
  struct gs_line_buffer *next;
} gs_line_buffer;

static pthread_once_t gs_line_once = PTHREAD_ONCE_INIT;
static pthread_key_t gs_line_key;
static int gs_line_key_error;

static inline void
gs_destroy_line_buffers(void *pointer)
{
  gs_line_buffer **first = (gs_line_buffer **)pointer;
  gs_line_buffer *buffer = *first;
  while (buffer != NULL)
    {
      gs_line_buffer *next = buffer->next;
      free(buffer->line);
      free(buffer);
      buffer = next;
    }
  free(first);
}

static inline void
gs_create_line_key(void)
{
  gs_line_key_error = pthread_key_create(&gs_line_key, gs_destroy_line_buffers);
}

/* Keep a buffer per stream so reading one stream doesn't overwrite another.
 * Release it at EOF or on error, and release remaining buffers at thread exit.
 */
static inline char *
gs_fgetln(FILE *stream, size_t *length)
{
  *length = 0;
  int failure = pthread_once(&gs_line_once, gs_create_line_key);
  if (failure != 0 || gs_line_key_error != 0)
    {
      errno = failure != 0 ? failure : gs_line_key_error;
      return NULL;
    }

  gs_line_buffer **link = (gs_line_buffer **)pthread_getspecific(gs_line_key);
  if (link == NULL)
    {
      link = (gs_line_buffer **)calloc(1, sizeof(*link));
      if (link == NULL)
        return NULL;
      failure = pthread_setspecific(gs_line_key, link);
      if (failure != 0)
        {
          free(link);
          errno = failure;
          return NULL;
        }
    }
  while (*link != NULL && (*link)->stream != stream)
    link = &(*link)->next;
  if (*link == NULL)
    {
      *link = (gs_line_buffer *)calloc(1, sizeof(**link));
      if (*link == NULL)
        return NULL;
      (*link)->stream = stream;
    }

  gs_line_buffer *buffer = *link;
  ssize_t size = gs_libc_getline(&buffer->line, &buffer->capacity, stream);
  if (size < 0)
    {
      failure = errno;
      *link = buffer->next;
      free(buffer->line);
      free(buffer);
      errno = failure;
      return NULL;
    }
  *length = (size_t)size;
  return buffer->line;
}

#define fgetln gs_fgetln
#endif

#endif /* __GSStdio_h_GNUSTEP_BASE_INCLUDE */
