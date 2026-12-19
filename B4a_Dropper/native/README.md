# native libcore — loader .so

Decrypt payload in native code, return bytes to Java via JNI. No decrypted file on disk.

## Build (NDK)

```bash
cd B4a_Dropper/native
# NDK r25+ recommended
ndk-build
# or CMake:
mkdir -p build && cd build
cmake .. -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-26 \
  -DCMAKE_TOOLCHAIN_FILE=$NDK/build/cmake/android.toolchain.cmake
cmake --build .
```

Outputs:
- `libs/arm64-v8a/libcore4f2601.so`
- `libs/armeabi-v7a/libcore4f2601.so`

Copy into dropper APK under `lib/<abi>/`.

## Java side

```java
static { System.loadLibrary("core4f2601"); }
native byte[] nativeDecrypt(byte[] blob);
```

KEY_SEED must match `encrypt_payload.py` / `core_decrypt.c`.
