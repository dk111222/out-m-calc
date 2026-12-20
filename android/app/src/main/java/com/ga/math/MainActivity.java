package com.ga.math;

import android.Manifest;
import android.content.ContentValues;
import android.content.Context;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.provider.MediaStore;

import androidx.annotation.NonNull;

import java.io.OutputStream;
import java.util.HashMap;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    private static final int ALBUM_PERMISSION = 7142;
    private byte[] pendingAlbumBytes;
    private String pendingAlbumName;
    private MethodChannel.Result pendingAlbumResult;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        // This phone leaves the Android 12 splash window on top (it stays the
        // obscuring window) when the icon exit animation does not finish.
        // That window takes every touch, so the phone looks frozen. Take the
        // exit over before the window is drawn and remove it with no animation.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            getSplashScreen().setOnExitAnimationListener(view -> view.remove());
        }
        super.onCreate(savedInstanceState);
        // Keep the launch color behind Flutter so the handoff is not a white flash.
        getWindow().setBackgroundDrawableResource(R.drawable.launch_background);
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "app.stepmath/storage")
                .setMethodCallHandler(this::onStorageCall);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "app.stepmath/google")
                .setMethodCallHandler(this::onGoogleCall);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "app.stepmath/restore")
                .setMethodCallHandler(this::onRestoreCall);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "app.stepmath/gemini")
                .setMethodCallHandler(this::onGeminiCall);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "app.stepmath/album")
                .setMethodCallHandler(this::onAlbumCall);
        HandwritingBridge.attach(flutterEngine.getDartExecutor().getBinaryMessenger(), this);
    }

    private void onStorageCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        final String path;
        switch (call.method) {
            case "documents":
                path = getDir("flutter", Context.MODE_PRIVATE).getAbsolutePath();
                break;
            case "files":
                path = getFilesDir().getAbsolutePath();
                break;
            case "cache":
                path = getCacheDir().getAbsolutePath();
                break;
            case "external":
                path = directoryPath(getExternalFilesDir(null));
                break;
            case "externalCache":
                path = directoryPath(getExternalCacheDir());
                break;
            default:
                path = null;
                break;
        }
        if (path == null && !"external".equals(call.method) && !"externalCache".equals(call.method)) {
            result.notImplemented();
        } else {
            result.success(path);
        }
    }

    private static String directoryPath(java.io.File directory) {
        return directory == null ? null : directory.getAbsolutePath();
    }

    private void onRestoreCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "create":
                final String subject = call.argument("subject");
                RestoreCredentials.create(
                        this,
                        subject == null ? "" : subject,
                        call.argument("name"),
                        call.argument("email"),
                        () -> result.success(null)
                );
                return;
            case "read":
                RestoreCredentials.read(this, found -> {
                    if (found == null) {
                        result.success(null);
                        return;
                    }
                    final HashMap<String, String> value = new HashMap<>();
                    value.put("subject", found);
                    result.success(value);
                });
                return;
            case "clear":
                RestoreCredentials.clear(this, () -> result.success(null));
                return;
            default:
                result.notImplemented();
        }
    }

    private void onAlbumCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if (!"saveJpeg".equals(call.method)) {
            result.notImplemented();
            return;
        }
        final byte[] bytes = call.argument("bytes");
        final String name = call.argument("name");
        if (bytes == null || bytes.length == 0) {
            result.error("album", "The graded photo is empty.", null);
            return;
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q
                && checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE)
                != PackageManager.PERMISSION_GRANTED) {
            pendingAlbumBytes = bytes;
            pendingAlbumName = name == null ? "sumlet-grade.jpg" : name;
            pendingAlbumResult = result;
            requestPermissions(
                    new String[]{Manifest.permission.WRITE_EXTERNAL_STORAGE},
                    ALBUM_PERMISSION
            );
            return;
        }
        writeAlbum(bytes, name == null ? "sumlet-grade.jpg" : name, result);
    }

    @Override
    public void onRequestPermissionsResult(
            int requestCode,
            @NonNull String[] permissions,
            @NonNull int[] grantResults
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode != ALBUM_PERMISSION || pendingAlbumResult == null) return;
        final MethodChannel.Result result = pendingAlbumResult;
        final byte[] bytes = pendingAlbumBytes;
        final String name = pendingAlbumName;
        pendingAlbumResult = null;
        pendingAlbumBytes = null;
        pendingAlbumName = null;
        if (grantResults.length == 0 || grantResults[0] != PackageManager.PERMISSION_GRANTED) {
            result.error("album", "Photo access was not allowed.", null);
            return;
        }
        writeAlbum(bytes, name, result);
    }

    private void writeAlbum(byte[] bytes, String name, MethodChannel.Result result) {
        final ContentValues values = new ContentValues();
        values.put(MediaStore.Images.Media.DISPLAY_NAME, name);
        values.put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg");
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            values.put(
                    MediaStore.Images.Media.RELATIVE_PATH,
                    Environment.DIRECTORY_PICTURES + "/Sumlet"
            );
            values.put(MediaStore.Images.Media.IS_PENDING, 1);
        }
        final Uri uri = getContentResolver().insert(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                values
        );
        if (uri == null) {
            result.error("album", "The album could not be opened.", null);
            return;
        }
        try (OutputStream out = getContentResolver().openOutputStream(uri)) {
            if (out == null) {
                result.error("album", "The album could not be opened.", null);
                return;
            }
            out.write(bytes);
        } catch (Exception error) {
            getContentResolver().delete(uri, null, null);
            result.error("album", "The photo could not be saved.", null);
            return;
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            final ContentValues done = new ContentValues();
            done.put(MediaStore.Images.Media.IS_PENDING, 0);
            getContentResolver().update(uri, done, null, null);
        }
        result.success(null);
    }

    private void onGeminiCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if (!"apiKey".equals(call.method)) {
            result.notImplemented();
            return;
        }
        result.success(BuildConfig.GEMINI_API_KEY);
    }

    private void onGoogleCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if (!"servicesStatus".equals(call.method)) {
            result.notImplemented();
            return;
        }
        result.success(playServicesStatus());
    }

    /// ConnectionResult from Play services. Null when the check itself cannot run.
    private Integer playServicesStatus() {
        try {
            Class<?> type = Class.forName("com.google.android.gms.common.GoogleApiAvailability");
            Object instance = type.getMethod("getInstance").invoke(null);
            Object code = type
                    .getMethod("isGooglePlayServicesAvailable", Context.class)
                    .invoke(instance, this);
            return code instanceof Integer ? (Integer) code : null;
        } catch (Throwable ignored) {
            return null;
        }
    }
}
