package com.example.workout_analyzer;

import android.Manifest;
import android.app.Activity;
import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.media.Ringtone;
import android.media.RingtoneManager;
import android.os.Build;
import android.os.VibrationEffect;
import android.os.Vibrator;

import androidx.core.content.ContextCompat;

import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/** Canale "workout_analyzer/timer": allarmi, permesso notifiche e avviso in app. */
class RestTimerPlugin implements MethodChannel.MethodCallHandler {
    private final Activity activity;

    RestTimerPlugin(Activity activity) {
        this.activity = activity;
    }

    @Override
    public void onMethodCall(MethodCall call, MethodChannel.Result result) {
        switch (call.method) {
            case "requestPermission":
                requestNotificationPermission();
                result.success(null);
                break;
            case "schedule":
                schedule(call.argument("id"), ((Number) call.argument("at")).longValue(), call.argument("name"));
                result.success(null);
                break;
            case "cancel":
                cancel(call.argument("id"));
                result.success(null);
                break;
            case "alert":
                alert();
                result.success(null);
                break;
            default:
                result.notImplemented();
        }
    }

    private void requestNotificationPermission() {
        if (Build.VERSION.SDK_INT < 33) return;
        if (ContextCompat.checkSelfPermission(activity, Manifest.permission.POST_NOTIFICATIONS)
                == PackageManager.PERMISSION_GRANTED) return;
        activity.requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 41);
    }

    private PendingIntent pendingIntent(int id, String name) {
        Intent intent = new Intent(activity, RestTimerReceiver.class)
                .putExtra(RestTimerReceiver.EXTRA_ID, id)
                .putExtra(RestTimerReceiver.EXTRA_NAME, name);
        return PendingIntent.getBroadcast(
                activity, id, intent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    private void schedule(int id, long atMillis, String name) {
        RestTimerReceiver.ensureChannel(activity);
        AlarmManager alarms = (AlarmManager) activity.getSystemService(Context.ALARM_SERVICE);
        PendingIntent pi = pendingIntent(id, name);
        boolean exact = Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms();
        if (exact) {
            alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pi);
        } else {
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pi);
        }
    }

    private void cancel(int id) {
        AlarmManager alarms = (AlarmManager) activity.getSystemService(Context.ALARM_SERVICE);
        alarms.cancel(pendingIntent(id, null));
    }

    /** Vibrazione e suono di notifica, per quando l'app è aperta. */
    private void alert() {
        Vibrator vibrator = (Vibrator) activity.getSystemService(Context.VIBRATOR_SERVICE);
        if (vibrator != null && vibrator.hasVibrator()) {
            long[] pattern = {0, 400, 200, 400};
            if (Build.VERSION.SDK_INT >= 26) {
                vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1));
            } else {
                vibrator.vibrate(pattern, -1);
            }
        }
        try {
            Ringtone tone = RingtoneManager.getRingtone(
                    activity, RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION));
            if (tone != null) tone.play();
        } catch (Exception ignored) {
            // Nessun suono disponibile.
        }
    }
}
