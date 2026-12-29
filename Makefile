ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
THEOS_PACKAGE_SCHEME = rootless
INSTALL_TARGET_PROCESSES = Telegram

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = TGPrivatePDFFix
TGPrivatePDFFix_FILES = Tweak.xm
TGPrivatePDFFix_CFLAGS = -fobjc-arc
TGPrivatePDFFix_FRAMEWORKS = UIKit

include $(THEOS_MAKE_PATH)/tweak.mk
