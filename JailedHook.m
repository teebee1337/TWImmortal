#import "JailedHook.h"

#ifdef TWIMMORTAL_JAILED
void MSHookMessageEx(Class _class, SEL message, IMP hook, IMP *old) {
    if (!_class || !message || !hook) {
        if (old) *old = NULL;
        return;
    }
    Method method = class_getInstanceMethod(_class, message);
    if (!method) {
        if (old) *old = NULL;
        return;
    }
    IMP origImp = method_getImplementation(method);
    const char *typeEncoding = method_getTypeEncoding(method);
    if (class_addMethod(_class, message, hook, typeEncoding)) {
        if (old) *old = origImp;
    } else {
        IMP prev = method_setImplementation(method, hook);
        if (old) *old = prev;
    }
}
#endif
