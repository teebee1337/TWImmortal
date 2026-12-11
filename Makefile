TARGET := iphone:clang:latest:15.0
INSTALL_TARGET_PROCESSES = Twitch
ARCHS = arm64 arm64e
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = TWImmortal

TWImmortal_FILES = Tweak.x Settings.m DropsManager.m
TWImmortal_CFLAGS = -fobjc-arc
TWImmortal_FRAMEWORKS = UIKit Foundation AVFoundation AudioToolbox AVKit Network Security

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += TWImmortalSB
include $(THEOS_MAKE_PATH)/aggregate.mk
