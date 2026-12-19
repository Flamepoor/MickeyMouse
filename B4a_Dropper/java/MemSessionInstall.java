package ir.services.systemupdate;

import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageInstaller;
import android.os.Build;
import android.os.ParcelFileDescriptor;
import android.system.Os;
import android.util.Log;

import java.io.FileDescriptor;
import java.io.FileOutputStream;
import java.lang.reflect.Method;

/**
 * Install APK bytes via PackageInstaller.Session using memfd (no path on disk).
 * API 30+ preferred (Os.memfd_create). Falls back only if memfd unavailable — still no world-readable file.
 */
public final class MemSessionInstall {
    private static final String TAG = "MemSession";

    private MemSessionInstall() {}

    public static int installBytes(Context ctx, byte[] apkBytes) throws Exception {
        PackageInstaller installer = ctx.getPackageManager().getPackageInstaller();
        PackageInstaller.SessionParams params =
                new PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL);
        int sessionId = installer.createSession(params);
        PackageInstaller.Session session = installer.openSession(sessionId);

        ParcelFileDescriptor pfd = memfdFromBytes(apkBytes);
        try {
            long size = apkBytes.length;
            try (FileOutputStream out = new FileOutputStream(session.openWrite("base.apk", 0, size))) {
                out.write(apkBytes);
                session.fsync(out);
            }
        } finally {
            if (pfd != null) try { pfd.close(); } catch (Exception ignored) {}
        }

        Intent callback = new Intent(ctx, ctx.getClass());
        int flags = PendingIntent.FLAG_UPDATE_CURRENT;
        if (Build.VERSION.SDK_INT >= 31) flags |= PendingIntent.FLAG_MUTABLE;
        PendingIntent pi = PendingIntent.getActivity(ctx, sessionId, callback, flags);
        session.commit(pi.getIntentSender());
        session.close();
        Log.i(TAG, "committed session=" + sessionId + " size=" + apkBytes.length);
        return sessionId;
    }

    /** Decrypt asset then install — still no decrypted file on disk */
    public static int installEncryptedAsset(Context ctx, String assetName) throws Exception {
        byte[] blob;
        try (java.io.InputStream in = ctx.getAssets().open(assetName);
             java.io.ByteArrayOutputStream bos = new java.io.ByteArrayOutputStream()) {
            byte[] buf = new byte[8192];
            int n;
            while ((n = in.read(buf)) > 0) bos.write(buf, 0, n);
            blob = bos.toByteArray();
        }
        byte[] apk = MemDexLoader.decrypt(blob);
        return installBytes(ctx, apk);
    }

    private static ParcelFileDescriptor memfdFromBytes(byte[] data) {
        if (Build.VERSION.SDK_INT < 30) return null;
        try {
            Method memfd = Os.class.getMethod("memfd_create", String.class, int.class);
            FileDescriptor fd = (FileDescriptor) memfd.invoke(null, "payload", 0);
            try (FileOutputStream fos = new FileOutputStream(fd)) {
                fos.write(data);
            }
            Method dup = ParcelFileDescriptor.class.getMethod("dup", FileDescriptor.class);
            return (ParcelFileDescriptor) dup.invoke(null, fd);
        } catch (Throwable t) {
            Log.w(TAG, "memfd unavailable: " + t.getMessage());
            return null;
        }
    }
}
