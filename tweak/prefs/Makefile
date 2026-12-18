TARGET := iphone:clang:14.5:15.0
ARCHS = arm64 arm64e

# Do not declare a compile-time Objective-C class in the Settings bundle. On
# iOS 15 with an arm64e slice, the open-source linker can leave the
# isa/superclass pointers of a static class unsigned, so libobjc's readClass()
# fails the ptrauth check and Preferences crashes while loading the bundle
# (same cause as the Safari startup crash, issue #1/#3). The controllers and
# views are created at runtime with objc_allocateClassPair() instead.
ifneq ($(shell grep -lE '^[[:space:]]*@implementation' SMRootListController.m SMStyle.m),)
$(error SafariModernizer: prefs sources must not declare an Objective-C class with @implementation; use runtime-created classes instead.)
endif

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = SafariModernizerPrefs
SafariModernizerPrefs_FILES = SMRootListController.m SMStyle.m
SafariModernizerPrefs_CFLAGS = -fobjc-arc -I..
SafariModernizerPrefs_FRAMEWORKS = UIKit
SafariModernizerPrefs_PRIVATE_FRAMEWORKS = Preferences
SafariModernizerPrefs_INSTALL_PATH = /Library/PreferenceBundles

include $(THEOS_MAKE_PATH)/bundle.mk
