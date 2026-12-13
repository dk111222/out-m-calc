package com.ga.math;

import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.util.Base64;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.credentials.CreateCredentialResponse;
import androidx.credentials.CreateRestoreCredentialRequest;
import androidx.credentials.Credential;
import androidx.credentials.CredentialManager;
import androidx.credentials.CredentialManagerCallback;
import androidx.credentials.ClearCredentialStateRequest;
import androidx.credentials.GetCredentialRequest;
import androidx.credentials.GetCredentialResponse;
import androidx.credentials.GetRestoreCredentialOption;
import androidx.credentials.RestoreCredential;
import androidx.credentials.exceptions.ClearCredentialException;
import androidx.credentials.exceptions.CreateCredentialException;
import androidx.credentials.exceptions.GetCredentialException;
import androidx.credentials.exceptions.restorecredential.E2eeUnavailableException;

import org.json.JSONObject;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.Executor;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicReference;

/**
 * Play Restore Credentials for the parent Google sign-in.
 *
 * Sumlet has no server. The WebAuthn challenge is made on the device. Play
 * services binds the key to this package and its signing certificate. The
 * user id is the Google subject, so a new device can open the same local
 * session. The assertion is not sent to a Sumlet server.
 */
public final class RestoreCredentials {
    private static final String RELYING_PARTY = "sumlet.tv95271.top";
    private static final String MARKER = "restore-credential-ready";
    private static final String PENDING_SUBJECT = "restore-subject.txt";

    private RestoreCredentials() {}

    public interface ReadCallback {
        void onSubject(@Nullable String subject);
    }

    public static void create(
            @NonNull Context context,
            @NonNull String subject,
            @Nullable String name,
            @Nullable String email,
            @NonNull Runnable done
    ) {
        if (!usableSubject(subject) || marker(context).exists()) {
            done.run();
            return;
        }
        final String json = creationJson(subject, name, email);
        if (json == null) {
            done.run();
            return;
        }
        deletePending(context);
        createKey(context.getApplicationContext(), json, true, () -> {
            writeMarker(context);
            done.run();
        }, () -> done.run());
    }

    public static void read(@NonNull Context context, @NonNull ReadCallback callback) {
        final String pending = readPending(context);
        if (pending != null) {
            deletePending(context);
            callback.onSubject(pending);
            return;
        }
        final String json = requestJson();
        if (json == null) {
            callback.onSubject(null);
            return;
        }
        final Context app = context.getApplicationContext();
        final CredentialManager manager = CredentialManager.create(app);
        final GetCredentialRequest request = new GetCredentialRequest.Builder()
                .addCredentialOption(new GetRestoreCredentialOption(json))
                .build();
        manager.getCredentialAsync(
                app,
                request,
                null,
                mainExecutor(),
                new CredentialManagerCallback<GetCredentialResponse, GetCredentialException>() {
                    @Override
                    public void onResult(GetCredentialResponse result) {
                        callback.onSubject(subjectFrom(result));
                    }

                    @Override
                    public void onError(@NonNull GetCredentialException e) {
                        callback.onSubject(null);
                    }
                }
        );
    }

    public static void clear(@NonNull Context context, @NonNull Runnable done) {
        deletePending(context);
        final File mark = marker(context);
        if (mark.exists() && !mark.delete()) {
            mark.deleteOnExit();
        }
        final Context app = context.getApplicationContext();
        final CredentialManager manager = CredentialManager.create(app);
        manager.clearCredentialStateAsync(
                new ClearCredentialStateRequest(),
                null,
                mainExecutor(),
                new CredentialManagerCallback<Void, ClearCredentialException>() {
                    @Override
                    public void onResult(Void result) {
                        clearRestoreKey(manager, app, done);
                    }

                    @Override
                    public void onError(@NonNull ClearCredentialException e) {
                        clearRestoreKey(manager, app, done);
                    }
                }
        );
    }

    /**
     * Called while Android is restoring the app onto a new device. Writes the
     * Google subject for the next launch. Gives up after a few seconds so
     * device setup is not held.
     */
    public static void restoreDuringSetup(@NonNull Context context) {
        final ExecutorService pool = Executors.newSingleThreadExecutor();
        final CountDownLatch latch = new CountDownLatch(1);
        final AtomicReference<String> subject = new AtomicReference<>();
        final String json = requestJson();
        if (json == null) {
            pool.shutdown();
            return;
        }
        try {
            final Context app = context.getApplicationContext();
            final CredentialManager manager = CredentialManager.create(app);
            final GetCredentialRequest request = new GetCredentialRequest.Builder()
                    .addCredentialOption(new GetRestoreCredentialOption(json))
                    .build();
            manager.getCredentialAsync(
                    app,
                    request,
                    null,
                    pool,
                    new CredentialManagerCallback<GetCredentialResponse, GetCredentialException>() {
                        @Override
                        public void onResult(GetCredentialResponse result) {
                            subject.set(subjectFrom(result));
                            latch.countDown();
                        }

                        @Override
                        public void onError(@NonNull GetCredentialException e) {
                            latch.countDown();
                        }
                    }
            );
            latch.await(8, TimeUnit.SECONDS);
        } catch (InterruptedException ignored) {
            Thread.currentThread().interrupt();
        } catch (RuntimeException ignored) {
            // Play services can be absent during setup. The first launch tries again.
        } finally {
            pool.shutdown();
        }
        final String found = subject.get();
        if (found != null) writePending(context, found);
    }

    private static void clearRestoreKey(
            @NonNull CredentialManager manager,
            @NonNull Context app,
            @NonNull Runnable done
    ) {
        manager.clearCredentialStateAsync(
                new ClearCredentialStateRequest(
                        ClearCredentialStateRequest.TYPE_CLEAR_RESTORE_CREDENTIAL
                ),
                null,
                mainExecutor(),
                new CredentialManagerCallback<Void, ClearCredentialException>() {
                    @Override
                    public void onResult(Void result) {
                        done.run();
                    }

                    @Override
                    public void onError(@NonNull ClearCredentialException e) {
                        done.run();
                    }
                }
        );
    }

    private static void createKey(
            @NonNull Context app,
            @NonNull String json,
            boolean cloud,
            @NonNull Runnable ok,
            @NonNull Runnable failed
    ) {
        try {
            final CredentialManager manager = CredentialManager.create(app);
            manager.createCredentialAsync(
                    app,
                    new CreateRestoreCredentialRequest(json, cloud),
                    null,
                    mainExecutor(),
                    new CredentialManagerCallback<CreateCredentialResponse, CreateCredentialException>() {
                        @Override
                        public void onResult(CreateCredentialResponse result) {
                            ok.run();
                        }

                        @Override
                        public void onError(@NonNull CreateCredentialException e) {
                            if (cloud && e instanceof E2eeUnavailableException) {
                                createKey(app, json, false, ok, failed);
                                return;
                            }
                            failed.run();
                        }
                    }
            );
        } catch (Exception ignored) {
            failed.run();
        }
    }

    @Nullable
    private static String subjectFrom(@NonNull GetCredentialResponse response) {
        final Credential credential = response.getCredential();
        if (!(credential instanceof RestoreCredential)) return null;
        try {
            final JSONObject root = new JSONObject(
                    ((RestoreCredential) credential).getAuthenticationResponseJson()
            );
            String handle = null;
            if (root.has("response")) {
                final JSONObject body = root.getJSONObject("response");
                if (body.has("userHandle")) handle = body.optString("userHandle", null);
            }
            if ((handle == null || handle.isEmpty()) && root.has("userHandle")) {
                handle = root.optString("userHandle", null);
            }
            if (handle == null || handle.isEmpty()) return null;
            final byte[] decoded = decodeUrl(handle);
            if (decoded.length < 1 || decoded.length > 64) return null;
            final String subject = new String(decoded, StandardCharsets.UTF_8);
            return usableSubject(subject) ? subject : null;
        } catch (Exception ignored) {
            return null;
        }
    }

    @Nullable
    private static String creationJson(
            @NonNull String subject,
            @Nullable String name,
            @Nullable String email
    ) {
        try {
            final JSONObject user = new JSONObject();
            user.put("id", base64Url(subject.getBytes(StandardCharsets.UTF_8)));
            user.put("name", email != null && !email.isEmpty() ? email : subject);
            user.put("displayName", name != null && !name.isEmpty() ? name : "Sumlet");
            final JSONObject root = new JSONObject();
            root.put("challenge", challenge());
            final JSONObject party = new JSONObject();
            party.put("name", "Sumlet");
            party.put("id", RELYING_PARTY);
            root.put("rp", party);
            root.put("user", user);
            root.put("pubKeyCredParams", new org.json.JSONArray()
                    .put(new JSONObject().put("type", "public-key").put("alg", -7)));
            root.put("attestation", "none");
            final JSONObject selection = new JSONObject();
            selection.put("requireResidentKey", true);
            selection.put("residentKey", "required");
            selection.put("userVerification", "required");
            root.put("authenticatorSelection", selection);
            return root.toString();
        } catch (Exception ignored) {
            return null;
        }
    }

    @Nullable
    private static String requestJson() {
        try {
            final JSONObject root = new JSONObject();
            root.put("challenge", challenge());
            root.put("allowCredentials", new org.json.JSONArray());
            root.put("rpId", RELYING_PARTY);
            root.put("userVerification", "discouraged");
            return root.toString();
        } catch (Exception ignored) {
            return null;
        }
    }

    @NonNull
    private static String challenge() {
        final byte[] bytes = new byte[32];
        new SecureRandom().nextBytes(bytes);
        return base64Url(bytes);
    }

    @NonNull
    private static String base64Url(@NonNull byte[] bytes) {
        return Base64.encodeToString(bytes, Base64.URL_SAFE | Base64.NO_PADDING | Base64.NO_WRAP);
    }

    @NonNull
    private static byte[] decodeUrl(@NonNull String value) {
        final StringBuilder padded = new StringBuilder(value);
        while (padded.length() % 4 != 0) padded.append('=');
        return Base64.decode(padded.toString(), Base64.URL_SAFE | Base64.NO_WRAP);
    }

    private static boolean usableSubject(@Nullable String subject) {
        if (subject == null || subject.isEmpty() || subject.indexOf('\n') >= 0) return false;
        final int length = subject.getBytes(StandardCharsets.UTF_8).length;
        return length >= 1 && length <= 64;
    }

    @NonNull
    private static File marker(@NonNull Context context) {
        return new File(context.getNoBackupFilesDir(), MARKER);
    }

    private static void writeMarker(@NonNull Context context) {
        try {
            final File file = marker(context);
            if (!file.exists() && !file.createNewFile()) {
                // The next launch tries again.
            }
        } catch (Exception ignored) {
            // The next launch tries again.
        }
    }

    @NonNull
    private static File pendingFile(@NonNull Context context) {
        return new File(context.getFilesDir(), PENDING_SUBJECT);
    }

    private static void writePending(@NonNull Context context, @NonNull String subject) {
        try {
            final byte[] bytes = subject.getBytes(StandardCharsets.UTF_8);
            try (java.io.FileOutputStream out = new java.io.FileOutputStream(pendingFile(context))) {
                out.write(bytes);
            }
        } catch (Exception ignored) {
            // The first launch asks Credential Manager again.
        }
    }

    @Nullable
    private static String readPending(@NonNull Context context) {
        final File file = pendingFile(context);
        if (!file.isFile() || file.length() < 1 || file.length() > 64) return null;
        try (java.io.FileInputStream in = new java.io.FileInputStream(file)) {
            final byte[] bytes = new byte[(int) file.length()];
            int offset = 0;
            while (offset < bytes.length) {
                final int read = in.read(bytes, offset, bytes.length - offset);
                if (read < 0) break;
                offset += read;
            }
            if (offset != bytes.length) return null;
            final String subject = new String(bytes, StandardCharsets.UTF_8);
            return usableSubject(subject) ? subject : null;
        } catch (Exception ignored) {
            return null;
        }
    }

    private static void deletePending(@NonNull Context context) {
        final File file = pendingFile(context);
        if (file.exists() && !file.delete()) file.deleteOnExit();
    }

    @NonNull
    private static Executor mainExecutor() {
        final Handler handler = new Handler(Looper.getMainLooper());
        return handler::post;
    }
}
