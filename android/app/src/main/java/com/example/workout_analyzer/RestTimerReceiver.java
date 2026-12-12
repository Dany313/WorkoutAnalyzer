package com.example.workout_analyzer;

import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;

import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;

/** Mostra la notifica "Recupero finito" quando scatta l'allarme del timer. */
public class RestTimerReceiver extends BroadcastReceiver {
    static final String CHANNEL_ID = "rest_timer";
    static final String EXTRA_ID = "id";
    static final String EXTRA_NAME = "name";

    @Override
    public void onReceive(Context context, Intent intent) {
        // Con l'app in primo piano avvisa già l'app (vibrazione e suono).
        if (MainActivity.isInForeground) return;

        int id = intent.getIntExtra(EXTRA_ID, 0);
        String name = intent.getStringExtra(EXTRA_NAME);
        ensureChannel(context);

        Intent open = new Intent(context, MainActivity.class)
                .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        PendingIntent content = PendingIntent.getActivity(
                context, id, open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        NotificationCompat.Builder builder = new NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("Recupero finito")
                .setContentText(name == null ? "Pronto per la prossima serie" : name + ": pronto per la prossima serie")
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setDefaults(NotificationCompat.DEFAULT_ALL)
                .setAutoCancel(true)
                .setContentIntent(content);
        try {
            NotificationManagerCompat.from(context).notify(id, builder.build());
        } catch (SecurityException e) {
            // Permesso notifiche negato: niente notifica.
        }
    }

    static void ensureChannel(Context context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return;
        NotificationManager manager = context.getSystemService(NotificationManager.class);
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return;
        NotificationChannel channel = new NotificationChannel(
                CHANNEL_ID, "Timer di recupero", NotificationManager.IMPORTANCE_HIGH);
        channel.setDescription("Avvisa quando il recupero tra le serie è finito");
        channel.enableVibration(true);
        manager.createNotificationChannel(channel);
    }
}
