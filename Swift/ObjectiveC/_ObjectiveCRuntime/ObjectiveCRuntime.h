/* The few libobjc2 functions the ObjectiveC Swift module calls, declared
   here so that it needs no module of libobjc2's headers. */

#include <stdbool.h>

typedef struct objc_selector *_ObjectiveCSelector;

extern _ObjectiveCSelector sel_registerName(const char *name);
extern const char *sel_getName(_ObjectiveCSelector selector);
extern bool sel_isEqual(_ObjectiveCSelector first, _ObjectiveCSelector second);
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *pool);
