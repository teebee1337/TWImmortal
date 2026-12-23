TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
ifeq ($(ROOTFUL),1)
THEOS_PACKAGE_SCHEME =
else
THEOS_PACKAGE_SCHEME ?= rootless
endif

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = TWImmortalSB
TWImmortalSB_FILES = SBHelper.m
TWImmortalSB_CFLAGS = -fobjc-arc -O2
TWImmortalSB_LDFLAGS = -Wl,-no_fixup_chains
TWImmortalSB_FRAMEWORKS = Foundation

include $(THEOS_MAKE_PATH)/tweak.mk
