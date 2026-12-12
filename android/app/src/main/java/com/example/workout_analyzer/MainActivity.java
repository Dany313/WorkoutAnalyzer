package com.example.workout_analyzer;

import android.content.ActivityNotFoundException;
import android.content.ClipData;
import android.content.Intent;
import android.net.Uri;

import androidx.annotation.NonNull;
import androidx.core.content.FileProvider;

import java.io.File;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    private static final String UPDATE_CHANNEL = "workout_analyzer/update";
    private static final String TIMER_CHANNEL = "workout_analyzer/timer";
    private static final String FILES_CHANNEL = "workout_analyzer/files";

    /** Usato dal timer: con l'app in primo piano la notifica non serve. */
    static volatile boolean isInForeground = false;

    @Override
    protected void onResume() {
        super.onResume();
        isInForeground = true;
    }

    @Override
    protected void onPause() {
        isInForeground = false;
        super.onPause();
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), TIMER_CHANNEL)
                .setMethodCallHandler(new RestTimerPlugin(this));
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), FILES_CHANNEL)
                .setMethodCallHandler((call, result) -> {
                    if (!"share".equals(call.method)) {
                        result.notImplemented();
                        return;
                    }
                    String path = call.argument("path");
                    String mimeType = call.argument("mimeType");
                    File file = path == null ? null : new File(path);
                    if (file == null || !file.exists()) {
                        result.error("missing_file", "File non trovato", null);
                        return;
                    }
                    try {
                        // Pannello di condivisione di Android (Telegram, Gmail, Drive...).
                        Uri uri = FileProvider.getUriForFile(this, getPackageName() + ".updates", file);
                        Intent send = new Intent(Intent.ACTION_SEND);
                        send.setType(mimeType == null ? "application/octet-stream" : mimeType);
                        send.putExtra(Intent.EXTRA_STREAM, uri);
                        send.putExtra(Intent.EXTRA_SUBJECT, file.getName());
                        send.setClipData(ClipData.newRawUri(file.getName(), uri));
                        send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                        startActivity(Intent.createChooser(send, "Invia a…"));
                        result.success(null);
                    } catch (IllegalArgumentException | ActivityNotFoundException e) {
                        result.error("share_failed", e.getMessage(), null);
                    }
                });
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), UPDATE_CHANNEL)
                .setMethodCallHandler((call, result) -> {
                    if (!"install".equals(call.method)) {
                        result.notImplemented();
                        return;
                    }
                    String path = call.argument("path");
                    File apk = path == null ? null : new File(path);
                    if (apk == null || !apk.exists()) {
                        result.error("missing_file", "APK non trovato", null);
                        return;
                    }
                    try {
                        // Apre l'installatore di Android; la prima volta chiede di
                        // consentire l'installazione di app da questa sorgente.
                        Uri uri = FileProvider.getUriForFile(this, getPackageName() + ".updates", apk);
                        Intent intent = new Intent(Intent.ACTION_VIEW);
                        intent.setDataAndType(uri, "application/vnd.android.package-archive");
                        intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK);
                        startActivity(intent);
                        result.success(null);
                    } catch (IllegalArgumentException | ActivityNotFoundException e) {
                        result.error("install_failed", e.getMessage(), null);
                    }
                });
    }
}
