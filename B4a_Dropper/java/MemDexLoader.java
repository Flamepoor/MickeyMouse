package ir.services.systemupdate;

import android.content.Context;
import android.os.Build;
import android.util.Log;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.lang.reflect.Method;
import java.nio.ByteBuffer;
import java.security.MessageDigest;

import javax.crypto.Cipher;
import javax.crypto.spec.IvParameterSpec;
import javax.crypto.spec.SecretKeySpec;

/**
 * Clean loader: asset blob -> AES decrypt in RAM -> InMemoryDexClassLoader.
 * Never writes decrypted DEX/APK to filesystem.
 */
public final class MemDexLoader {
    private static final String TAG = "MemDexLoader";
    // must match encrypt_payload.py KEY_SEED
    private static final byte[] KEY_SEED = "MickeyMouse-Dropper-2026".getBytes();

    private MemDexLoader() {}

    public static ClassLoader loadFromAsset(Context ctx, String assetName, ClassLoader parent) throws Exception {
        byte[] blob = readAsset(ctx, assetName);
        byte[] dex = decrypt(blob);
        return loadDexInMemory(dex, parent);
    }

    public static Class<?> loadClassFromAsset(Context ctx, String assetName, String className) throws Exception {
        ClassLoader cl = loadFromAsset(ctx, assetName, ctx.getClassLoader());
        return cl.loadClass(className);
    }

    private static byte[] readAsset(Context ctx, String name) throws Exception {
        InputStream in = ctx.getAssets().open(name);
        ByteArrayOutputStream bos = new ByteArrayOutputStream();
        byte[] buf = new byte[8192];
        int n;
        while ((n = in.read(buf)) > 0) bos.write(buf, 0, n);
        in.close();
        return bos.toByteArray();
    }

    private static byte[] deriveKey() throws Exception {
        MessageDigest md = MessageDigest.getInstance("SHA-256");
        return md.digest(KEY_SEED);
    }

    /** Format: magic(4)='MMD1' + iv(16) + ciphertext */
    public static byte[] decrypt(byte[] blob) throws Exception {
        if (blob.length < 20 || blob[0] != 'M' || blob[1] != 'M' || blob[2] != 'D' || blob[3] != '1') {
            throw new IllegalArgumentException("bad payload magic");
        }
        byte[] iv = new byte[16];
        System.arraycopy(blob, 4, iv, 0, 16);
        byte[] ct = new byte[blob.length - 20];
        System.arraycopy(blob, 20, ct, 0, ct.length);
        Cipher c = Cipher.getInstance("AES/CBC/PKCS5Padding");
        c.init(Cipher.DECRYPT_MODE, new SecretKeySpec(deriveKey(), "AES"), new IvParameterSpec(iv));
        return c.doFinal(ct);
    }

    private static ClassLoader loadDexInMemory(byte[] dexBytes, ClassLoader parent) throws Exception {
        // InMemoryDexClassLoader(ByteBuffer, ClassLoader) API 26+
        if (Build.VERSION.SDK_INT >= 26) {
            ByteBuffer bb = ByteBuffer.allocateDirect(dexBytes.length);
            bb.put(dexBytes);
            bb.flip();
            Class<?> imdcl = Class.forName("dalvik.system.InMemoryDexClassLoader");
            return (ClassLoader) imdcl.getConstructor(ByteBuffer.class, ClassLoader.class)
                    .newInstance(bb, parent);
        }
        // API 21-25: DexClassLoader needs a file — use memfd if available (API 30+ path above preferred)
        // Fallback: throw — do not write to disk
        throw new UnsupportedOperationException("InMemoryDexClassLoader requires API 26+");
    }

    /** Optional: invoke static void entry(Context) on loaded class */
    public static void invokeEntry(Class<?> cls, Context ctx, String methodName) throws Exception {
        Method m = cls.getDeclaredMethod(methodName, Context.class);
        m.setAccessible(true);
        m.invoke(null, ctx);
    }
}
