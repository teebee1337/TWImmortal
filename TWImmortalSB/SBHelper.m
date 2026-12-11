#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <stdlib.h>
#include <string.h>

@interface TISBLockHelper : NSObject
+ (instancetype)sharedInstance;
+ (instancetype)sharedApplication;
- (BOOL)screenIsOn;
- (BOOL)isUILocked;
- (void)_simulateLockButtonPress;
- (void)lockUIFromSource:(int)source withOptions:(id)options;
@end

static void ti_sbLockCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{
        @try {
            Class blCls = objc_getClass("SBBacklightController");
            if (blCls && [blCls respondsToSelector:@selector(sharedInstance)]) {
                id bl = [(id)blCls sharedInstance];
                if (bl && [bl respondsToSelector:@selector(screenIsOn)] && ![bl screenIsOn]) {
                    return;
                }
            }
            Class lsCls = objc_getClass("SBLockScreenManager");
            id ls = (lsCls && [lsCls respondsToSelector:@selector(sharedInstance)]) ? [(id)lsCls sharedInstance] : nil;
            if (ls && [ls respondsToSelector:@selector(isUILocked)] && [ls isUILocked]) {
                return;
            }
            Class sbCls = objc_getClass("SpringBoard");
            id app = (sbCls && [sbCls respondsToSelector:@selector(sharedApplication)]) ? [(id)sbCls sharedApplication] : nil;
            if (app && [app respondsToSelector:@selector(_simulateLockButtonPress)]) {
                [app _simulateLockButtonPress];
            } else if (ls && [ls respondsToSelector:@selector(lockUIFromSource:withOptions:)]) {
                [ls lockUIFromSource:1 withOptions:nil];
            }
        } @catch (id ex) {}
    });
}

__attribute__((constructor))
static void ti_sbInit(void) {
    @autoreleasepool {
        const char *prog = getprogname();
        if (!prog || strcmp(prog, "SpringBoard") != 0) {
            return;
        }
        CFStringRef notifName = CFStringCreateWithCString(kCFAllocatorDefault, "com.turkbro.twimmortal.lockScreenOnce", kCFStringEncodingUTF8);
        if (notifName) {
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                            NULL,
                                            ti_sbLockCallback,
                                            notifName,
                                            NULL,
                                            CFNotificationSuspensionBehaviorDeliverImmediately);
            CFRelease(notifName);
        }
    }
}
