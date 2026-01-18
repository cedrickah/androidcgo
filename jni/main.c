#include <android_native_app_glue.h>
#include <android/log.h>
#include "build/libgo.h"

#define LOG_TAG "NativeC"
#define LOGI(...) ((void)__android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__))

void android_main(struct android_app* state) {
    LOGI("Entered C");
    
    // Go function with return value
    int result = GoAdd(10, 5);
    LOGI("Go returned: %d", result);

    // Prevent the app from closing immediately
    struct android_poll_source* source;
    int events;
    while (1) {
        while (ALooper_pollOnce(-1, NULL, &events, (void**)&source) >= 0) {
    if (source != NULL) {
        source->process(state, source);
    }
    if (state->destroyRequested != 0) {
        return;
    }
}
    }
}
