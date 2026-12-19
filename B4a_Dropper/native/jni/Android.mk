LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)
LOCAL_MODULE    := core4f2601
LOCAL_SRC_FILES := core_decrypt.c aes.c
LOCAL_LDLIBS    := -llog
LOCAL_CFLAGS    := -O2 -fvisibility=hidden -DANDROID
include $(BUILD_SHARED_LIBRARY)
