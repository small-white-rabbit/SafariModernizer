# SM_IOS=14 builds the iOS 14 variant (iOS 14.0 and newer)
ifeq ($(SM_IOS),14)
TARGET := iphone:clang:14.5:14.0
else
TARGET := iphone:clang:14.5:15.0
endif
ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = MobileSafari SafariViewService

# Do not declare a compile-time Objective-C class in Tweak.x. On iOS 15 with
# an arm64e slice, the open-source ld64 leaves the isa/superclass pointers in
# __objc_data unsigned, so libobjc's readClass() fails the ptrauth check and
# the host app dies before main() (issue #1). SMCSSHandler and SMHoldHandler
# are created at runtime with objc_allocateClassPair() instead. See the
# comment in Tweak.x.
ifneq ($(shell grep -c '^[[:space:]]*@implementation' Tweak.x),0)
$(error SafariModernizer: Tweak.x must not declare an Objective-C class with @implementation; use a runtime-created class instead.)
endif

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = SafariModernizer
SafariModernizer_FILES = Tweak.x
SafariModernizer_CFLAGS = -fobjc-arc
SafariModernizer_FRAMEWORKS = Foundation UIKit WebKit

SUBPROJECTS += prefs

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
