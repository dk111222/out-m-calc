package com.ga.math;

import android.content.Context;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.Looper;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.myscript.certificate.MyCertificate;
import com.myscript.iink.Engine;
import com.myscript.iink.MimeType;
import com.myscript.iink.Recognizer;

import java.io.IOException;
import java.io.InputStream;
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
    private Recognizer recognizer;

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
                main.post(() -> result.error("HANDWRITING", message, null));
            }
        });
    }

    private void ensureOpen() throws Exception {
        if (recognizer != null && !recognizer.isClosed()) return;
        requireAssets();
        if (engine == null || engine.isClosed()) {
            engine = Engine.create(MyCertificate.getBytes());
        }
        String conf = "zip://" + context.getPackageCodePath() + "!/assets/conf";
        engine.getConfiguration().setStringArray(
                "recognizer.configuration-manager.search-path",
                new String[]{conf});
        recognizer = engine.createRecognizer(MM_PER_DP, MM_PER_DP, "Math");
    }

    private void requireAssets() throws IOException {
        try (InputStream input = context.getAssets().open("conf/math2.conf")) {
            if (input.read() < 0) {
                throw new IOException("Math recognition assets are empty.");
            }
        }
    }

    @SuppressWarnings("unchecked")
    private String recognize(@Nullable Object raw) throws Exception {
        ensureOpen();
        resetInk();
        if (!(raw instanceof List)) return "";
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
        recognizer.waitForIdle();
        String latex = recognizer.getResult(MimeType.LATEX);
        return latex == null ? "" : latex;
    }

    private void resetInk() {
        try {
            if (!recognizer.isIdle()) recognizer.waitForIdle();
            recognizer.clear();
        } catch (RuntimeException error) {
            recognizer.close();
            recognizer = engine.createRecognizer(MM_PER_DP, MM_PER_DP, "Math");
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
