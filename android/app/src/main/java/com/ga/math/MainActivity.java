package com.ga.math;

import android.content.Context;
import android.os.Build;
import android.os.Bundle;

import androidx.annotation.NonNull;

import java.util.HashMap;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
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
