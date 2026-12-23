TARGET := iphone:clang:latest:15.0
INSTALL_TARGET_PROCESSES = Twitch
ARCHS = arm64 arm64e
ifeq ($(ROOTFUL),1)
THEOS_PACKAGE_SCHEME =
else
THEOS_PACKAGE_SCHEME ?= rootless
endif

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = TWImmortal

TWImmortal_FILES = Tweak.x Settings.m DropsManager.m
TWImmortal_CFLAGS = -fobjc-arc
ifeq ($(THEOS_PACKAGE_SCHEME),)
TWImmortal_CFLAGS += -DTWIMMORTAL_ROOTFUL=1
endif
TWImmortal_FRAMEWORKS = UIKit Foundation AVFoundation AudioToolbox AVKit CoreMedia QuartzCore Network Security

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += TWImmortalSB
include $(THEOS_MAKE_PATH)/aggregate.mk
