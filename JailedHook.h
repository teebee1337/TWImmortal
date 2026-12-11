#ifndef TWIMMORTAL_JAILED_HOOK_H
#define TWIMMORTAL_JAILED_HOOK_H

#import <objc/runtime.h>

#ifdef __cplusplus
extern "C" {
#endif

#ifdef TWIMMORTAL_JAILED
void MSHookMessageEx(Class _class, SEL message, IMP hook, IMP *old);
#endif

#ifdef __cplusplus
}
#endif

#endif
