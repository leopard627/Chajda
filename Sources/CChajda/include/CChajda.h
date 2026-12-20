#pragma once
typedef struct CJEngine CJEngine;
CJEngine *cj_new(const char *options);
char *cj_scan(const CJEngine *, const char *changes);
char *cj_search(const CJEngine *, const char *query);
void cj_cancel(const CJEngine *);
void cj_drop(CJEngine *);
void cj_free(char *result);
#include <stddef.h>
char *cj_snapshot(const CJEngine *);
char *cj_restore(const CJEngine *, const unsigned char *bytes, size_t len);
