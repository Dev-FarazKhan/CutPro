#include "speech_core.h"

#include <jni.h>
#include <new>
#include <stdexcept>

namespace {
std::string from_java(JNIEnv *env, jstring value) {
    const char *text = env->GetStringUTFChars(value, nullptr);
    if (!text) throw std::runtime_error("Could not read caption inputs.");
    std::string result(text);
    env->ReleaseStringUTFChars(value, text);
    return result;
}

std::atomic_bool *state(jlong handle) {
    return reinterpret_cast<std::atomic_bool *>(handle);
}

void progress(JavaVM *vm, jobject callback, jmethodID method, int percent) {
    JNIEnv *env = nullptr;
    const bool attached = vm->GetEnv(reinterpret_cast<void **>(&env), JNI_VERSION_1_6) == JNI_EDETACHED;
    if (attached && vm->AttachCurrentThread(&env, nullptr) != JNI_OK) return;
    if (env) {
        env->CallVoidMethod(callback, method, percent);
        if (env->ExceptionCheck()) env->ExceptionClear();
    }
    if (attached) vm->DetachCurrentThread();
}
}

extern "C" JNIEXPORT jlong JNICALL
Java_com_example_cutpro_OfflineSpeechNative_create(JNIEnv *, jobject) {
    return reinterpret_cast<jlong>(new(std::nothrow) std::atomic_bool(false));
}

extern "C" JNIEXPORT void JNICALL
Java_com_example_cutpro_OfflineSpeechNative_cancel(JNIEnv *, jobject, jlong handle) {
    if (auto *value = state(handle)) value->store(true);
}

extern "C" JNIEXPORT void JNICALL
Java_com_example_cutpro_OfflineSpeechNative_destroy(JNIEnv *, jobject, jlong handle) {
    delete state(handle);
}

extern "C" JNIEXPORT jbyteArray JNICALL
Java_com_example_cutpro_OfflineSpeechNative_transcribe(JNIEnv *env, jobject, jlong handle,
        jstring model, jstring pcm, jstring language, jint threads, jobject signal, jintArray ranges, jint beam,
        jboolean align_to_audio) {
    jobject callback = nullptr;
    try {
        JavaVM *vm = nullptr;
        env->GetJavaVM(&vm);
        auto method = env->GetMethodID(env->GetObjectClass(signal), "onNativeProgress", "(I)V");
        callback = env->NewGlobalRef(signal);
        if (!method || !callback || !state(handle)) throw std::runtime_error("Could not start the caption engine.");
        std::vector<std::pair<int, int>> windows;
        if (ranges) {
            const auto length = env->GetArrayLength(ranges);
            if (length <= 0 || length > 1440 || length % 2 != 0) {
                throw std::runtime_error("Invalid speech window boundaries.");
            }
            std::vector<jint> bounds(static_cast<size_t>(length));
            env->GetIntArrayRegion(ranges, 0, length, bounds.data());
            if (env->ExceptionCheck()) throw std::runtime_error("Could not read speech window boundaries.");
            for (int i = 0; i < length; i += 2) {
                if (bounds[i] < 0 || bounds[i + 1] <= bounds[i] ||
                    bounds[i + 1] - bounds[i] > 300000) throw std::runtime_error("Invalid speech window duration.");
                windows.emplace_back(bounds[i], bounds[i + 1]);
            }
        }
        const auto json = cutpro::transcribe(from_java(env, model), from_java(env, pcm),
            from_java(env, language), threads, *state(handle),
            [=](int percent) { progress(vm, callback, method, percent); }, windows, beam,
            align_to_audio == JNI_TRUE);
        auto payload = env->NewByteArray(static_cast<jsize>(json.size()));
        if (payload) env->SetByteArrayRegion(payload, 0, static_cast<jsize>(json.size()),
                                             reinterpret_cast<const jbyte *>(json.data()));
        env->DeleteGlobalRef(callback);
        return payload;
    } catch (const std::exception &error) {
        if (callback) env->DeleteGlobalRef(callback);
        if (!env->ExceptionCheck()) {
            env->ThrowNew(env->FindClass("java/lang/IllegalStateException"), error.what());
        }
        return nullptr;
    }
}
