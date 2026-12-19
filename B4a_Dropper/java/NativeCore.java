package ir.services.systemupdate;

import android.content.Context;
import android.util.Log;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.nio.ByteBuffer;

/**
 * JNI bridge to libcore4f2601.so
 * decrypt in native → optional InMemoryDex / Session in Java still never touches disk.
 */
public final class NativeCore {
    private static final String TAG = "NativeCore";
    private static boolean loaded;

    static {
        try {
            System.loadLibrary("core4f2601");
            loaded = true;
        } catch (UnsatisfiedLinkError e) {
            Log.e(TAG, "loadLibrary failed: " + e.getMessage());
            loaded = false;
        }
    }

    private NativeCore() {}

    public static boolean isLoaded() { return loaded; }

    /** native AES decrypt — format MMD1||IV||CT */
    public static native byte[] nativeDecrypt(byte[] blob);

    public static native String nativeVersion();

    public static byte[] decryptAsset(Context ctx, String assetName) throws Exception {
        if (!loaded) throw new IllegalStateException("libcore not loaded");
        byte[] blob = readAsset(ctx, assetName);
        byte[] pt = nativeDecrypt(blob);
        if (pt == null) throw new IllegalStateException("nativeDecrypt returned null");
        return pt;
    }

    public static ClassLoader loadDexFromAsset(Context ctx, String assetName) throws Exception {
        byte[] dex = decryptAsset(ctx, assetName);
        if (android.os.Build.VERSION.SDK_INT < 26)
            throw new UnsupportedOperationException("API 26+ required");
        ByteBuffer bb = ByteBuffer.allocateDirect(dex.length);
        bb.put(dex);
        bb.flip();
        // wipe Java copy
        java.util.Arrays.fill(dex, (byte) 0);
        Class<?> clz = Class.forName("dalvik.system.InMemoryDexClassLoader");
        return (ClassLoader) clz.getConstructor(ByteBuffer.class, ClassLoader.class)
                .newInstance(bb, ctx.getClassLoader());
    }

    public static int installEncryptedAsset(Context ctx, String assetName) throws Exception {
        byte[] apk = decryptAsset(ctx, assetName);
        try {
            return MemSessionInstall.installBytes(ctx, apk);
        } finally {
            java.util.Arrays.fill(apk, (byte) 0);
        }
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
}
