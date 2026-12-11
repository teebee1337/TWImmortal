TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = TWImmortalSB
TWImmortalSB_FILES = SBHelper.m
TWImmortalSB_CFLAGS = -fobjc-arc -O2
TWImmortalSB_LDFLAGS = -Wl,-no_fixup_chains
TWImmortalSB_FRAMEWORKS = Foundation

include $(THEOS_MAKE_PATH)/tweak.mk
