#ifndef MY_CERTIFICATE_H
#define MY_CERTIFICATE_H

#include <stddef.h>

typedef struct _voCertificate {
  const char* bytes;
  size_t length;
} voCertificate;

extern const voCertificate myCertificate;

#endif
