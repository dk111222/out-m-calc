package com.ga.math;

import android.content.Context;
import android.content.res.AssetFileDescriptor;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.net.NetworkInfo;
import android.os.Build;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.Looper;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.myscript.certificate.MyCertificate;
import com.myscript.iink.Engine;
import com.myscript.iink.IRecognizerListener;
import com.myscript.iink.MimeType;
import com.myscript.iink.Recognizer;
import com.myscript.iink.RecognizerError;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.List;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * On-device math recognition. Ink stays in the Flutter canvas; this bridge
 * only turns a finished page of strokes into LaTeX.
 */
public final class HandwritingBridge {
    private static final String CHANNEL = "app.stepmath/handwriting";
    private static final float MM_PER_DP = 25.4f / 160f;
    private static final float PRESSURE = 0.8f;

    private static HandwritingBridge instance;

    private final Context context;
    private final HandlerThread thread;
    private final Handler handler;
    private final Handler main;
    private Engine engine;
    private Recognizer textRecognizer;
    private Recognizer mathRecognizer;
    private String failure;

    private HandwritingBridge(Context context) {
        this.context = context.getApplicationContext();
        thread = new HandlerThread("myscript-math");
        thread.start();
        handler = new Handler(thread.getLooper());
        main = new Handler(Looper.getMainLooper());
    }

    static void attach(@NonNull BinaryMessenger messenger, @NonNull Context context) {
        if (instance == null) {
            instance = new HandwritingBridge(context);
        }
        new MethodChannel(messenger, CHANNEL).setMethodCallHandler(instance::onCall);
    }

    private void onCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "open":
                post(result, () -> {
                    ensureOpen();
                    return null;
                });
                break;
            case "recognize":
                post(result, () -> recognize(call.argument("strokes")));
                break;
            default:
                result.notImplemented();
                break;
        }
    }

    private interface Job {
        @Nullable Object run() throws Exception;
    }

    private void post(@NonNull MethodChannel.Result result, @NonNull Job job) {
        handler.post(() -> {
            try {
                Object value = job.run();
                main.post(() -> result.success(value));
            } catch (Exception error) {
                String message = error.getMessage() == null ? error.toString() : error.getMessage();
                String code = error instanceof NeedsNetwork ? "HANDWRITING_OFFLINE" : "HANDWRITING";
                main.post(() -> result.error(code, message, null));
            }
        });
    }

    private void ensureOpen() throws Exception {
        if (engine != null && !engine.isClosed()) return;
        if (!hasNetwork()) throw new NeedsNetwork();
        File confDir = prepareConfiguration();
        // Creating the engine is the license activation. It contacts MyScript.
        Engine created = Engine.create(MyCertificate.getBytes());
        File temp = new File(context.getCacheDir(), "myscript");
        if (!temp.isDirectory() && !temp.mkdirs()) {
            throw new IOException("Could not prepare handwriting files.");
        }
        created.getConfiguration().setString(
                "content-package.temp-folder", temp.getAbsolutePath());
        // The engine seeks inside recognition resources. Reading them through
        // zip://<apk> fails on incremental installs, so they live as real files.
        created.getConfiguration().setBoolean("math.solver.enable", false);
        created.getConfiguration().setString("recognizer.lang", "en_US");
        created.getConfiguration().setString("recognizer.math.configuration.bundle", "math2");
        created.getConfiguration().setString("recognizer.math.configuration.name", "standard");
        created.getConfiguration().setStringArray(
                "recognizer.configuration-manager.search-path",
                new String[]{confDir.getAbsolutePath()});
        engine = created;
    }

    private Recognizer openRecognizer(String type) {
        failure = null;
        Recognizer created = engine.createRecognizer(MM_PER_DP, MM_PER_DP, type);
        created.addListener(new IRecognizerListener() {
            @Override
            public void resultChanged(@NonNull Recognizer source, @NonNull String result) {}

            @Override
            public void onError(
                    @NonNull Recognizer source,
                    @NonNull RecognizerError error,
                    @NonNull String message) {
                String detail = message == null ? "" : message;
                failure = detail.isEmpty() ? error.name() : error.name() + ": " + detail;
            }
        });
        return created;
    }

    private File prepareConfiguration() throws IOException {
        File root = new File(context.getFilesDir(), "myscript-math");
        copyAssetIfChanged("conf/math2.conf", new File(root, "conf/math2.conf"));
        copyAssetIfChanged("conf/en_US.conf", new File(root, "conf/en_US.conf"));
        copyAssetIfChanged(
                "resources/math/math-sr.res",
                new File(root, "resources/math/math-sr.res"));
        copyAssetIfChanged(
                "resources/en_US/en_US-ak-cur.res",
                new File(root, "resources/en_US/en_US-ak-cur.res"));
        copyAssetIfChanged(
                "resources/en_US/en_US-lk-text.res",
                new File(root, "resources/en_US/en_US-lk-text.res"));
        return new File(root, "conf");
    }

    private void copyAssetIfChanged(String asset, File dest) throws IOException {
        long size = assetSize(asset);
        if (dest.isFile() && size > 0 && dest.length() == size) return;
        File parent = dest.getParentFile();
        if (parent != null && !parent.isDirectory() && !parent.mkdirs()) {
            throw new IOException("Could not prepare handwriting files.");
        }
        File partial = new File(parent, dest.getName() + ".part");
        try (InputStream input = context.getAssets().open(asset);
             OutputStream output = new FileOutputStream(partial)) {
            byte[] buffer = new byte[65536];
            int read;
            while ((read = input.read(buffer)) >= 0) {
                if (read > 0) output.write(buffer, 0, read);
            }
        }
        if (dest.exists() && !dest.delete()) {
            throw new IOException("Could not replace handwriting files.");
        }
        if (!partial.renameTo(dest)) {
            throw new IOException("Could not store handwriting files.");
        }
    }

    private long assetSize(String asset) {
        try (AssetFileDescriptor descriptor = context.getAssets().openFd(asset)) {
            return descriptor.getLength();
        } catch (IOException ignored) {
            return -1;
        }
    }

    private String recognize(@Nullable Object raw) throws Exception {
        ensureOpen();
        if (mathSupported()) {
            try {
                if (mathRecognizer == null || mathRecognizer.isClosed()) {
                    mathRecognizer = openRecognizer("Math");
                }
                String latex = read(mathRecognizer, raw, MimeType.LATEX);
                if (!latex.trim().isEmpty()) return latex;
            } catch (RuntimeException ignored) {
                // A digit can still be read by the text recognizer.
            }
        }
        if (textRecognizer == null || textRecognizer.isClosed()) {
            textRecognizer = openRecognizer("Text");
        }
        return read(textRecognizer, raw, MimeType.TEXT);
    }

    @SuppressWarnings("deprecation")
    private boolean hasNetwork() {
        ConnectivityManager manager =
                (ConnectivityManager) context.getSystemService(Context.CONNECTIVITY_SERVICE);
        if (manager == null) return false;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Network network = manager.getActiveNetwork();
            if (network == null) return false;
            NetworkCapabilities caps = manager.getNetworkCapabilities(network);
            return caps != null && caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET);
        }
        NetworkInfo info = manager.getActiveNetworkInfo();
        return info != null && info.isConnected();
    }

    private static final class NeedsNetwork extends Exception {
        NeedsNetwork() {
            super("Handwriting activation needs a network connection.");
        }
    }

    private boolean mathSupported() {
        for (String type : engine.getSupportedRecognizerTypes()) {
            if ("Math".equals(type)) return true;
        }
        return false;
    }

    private String read(
            @NonNull Recognizer recognizer, @Nullable Object raw, @NonNull MimeType mime)
            throws Exception {
        reset(recognizer);
        feed(recognizer, raw);
        recognizer.waitForIdle();
        String value = recognizer.getResult(mime);
        if ((value == null || value.trim().isEmpty()) && failure != null) {
            throw new IllegalStateException(failure);
        }
        return value == null ? "" : value;
    }

    private void reset(@NonNull Recognizer recognizer) {
        try {
            if (!recognizer.isIdle()) recognizer.waitForIdle();
            recognizer.clear();
            failure = null;
        } catch (RuntimeException error) {
            recognizer.close();
            if (recognizer == textRecognizer) textRecognizer = null;
            if (recognizer == mathRecognizer) mathRecognizer = null;
            throw error;
        }
    }

    @SuppressWarnings("unchecked")
    private void feed(@NonNull Recognizer recognizer, @Nullable Object raw) {
        if (!(raw instanceof List)) return;
        long last = 0;
        for (Object strokeRaw : (List<Object>) raw) {
            if (!(strokeRaw instanceof List)) continue;
            List<Object> stroke = (List<Object>) strokeRaw;
            int count = stroke.size();
            if (count == 0) continue;
            for (int i = 0; i < count; i++) {
                Object pointRaw = stroke.get(i);
                if (!(pointRaw instanceof Map)) {
                    throw new IllegalArgumentException("Ink point is missing.");
                }
                Map<String, Object> point = (Map<String, Object>) pointRaw;
                float x = asFloat(point.get("x"));
                float y = asFloat(point.get("y"));
                long t = asLong(point.get("t"));
                if (t <= last) t = last + 1;
                last = t;
                if (i == 0) {
                    recognizer.pointerDown(x, y, t, PRESSURE);
                    if (count == 1) {
                        last = t + 1;
                        recognizer.pointerUp(x, y, last, PRESSURE);
                    }
                } else if (i == count - 1) {
                    recognizer.pointerUp(x, y, t, PRESSURE);
                } else {
                    recognizer.pointerMove(x, y, t, PRESSURE);
                }
            }
        }
    }

    private static float asFloat(@Nullable Object value) {
        if (value instanceof Number) return ((Number) value).floatValue();
        throw new IllegalArgumentException("Ink point is missing a coordinate.");
    }

    private static long asLong(@Nullable Object value) {
        if (value instanceof Number) return ((Number) value).longValue();
        throw new IllegalArgumentException("Ink point is missing a time.");
    }
}
