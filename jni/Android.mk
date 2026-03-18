LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)
LOCAL_MODULE := go
# $(TARGET_ARCH_ABI) will be 'x86_64' or 'arm64-v8a' depending on the current pass
LOCAL_SRC_FILES := build/$(TARGET_ARCH_ABI)/libgo.so
LOCAL_EXPORT_C_INCLUDES := $(LOCAL_PATH)
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE    := main
LOCAL_SRC_FILES := main.c
# Added OpenGL and EGL libs for your next steps
LOCAL_LDLIBS    := -llog -landroid
LOCAL_SHARED_LIBRARIES := go
LOCAL_STATIC_LIBRARIES := android_native_app_glue

include $(BUILD_SHARED_LIBRARY)

$(call import-module,android/native_app_glue)
