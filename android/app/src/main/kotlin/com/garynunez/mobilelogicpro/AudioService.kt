package com.garynunez.mobilelogicpro

import android.app.Application
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.PowerManager

class App : Application() {
    lateinit var audio: Audio
        private set

    override fun onCreate() {
        super.onCreate()
        audio = Audio(this)
    }
}

/** Tells Android that audio runs. Without it Android stops the app when the screen is off or another app is in front. */
class AudioService : Service() {
    private lateinit var lock: PowerManager.WakeLock

    override fun onCreate() {
        super.onCreate()
        lock = getSystemService(PowerManager::class.java).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "mobilelogicpro:audio")
        lock.acquire()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, id: Int): Int {
        val channel = NotificationChannel("audio", "Audio", NotificationManager.IMPORTANCE_LOW)
        getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        val notification = Notification.Builder(this, channel.id).setSmallIcon(R.drawable.icon_wave).setContentTitle(tr("Audio is on", "El audio está encendido")).setContentIntent(open).build()
        startForeground(1, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE)
        return START_NOT_STICKY
    }

    /** The user closed the app in the list of apps. */
    override fun onTaskRemoved(intent: Intent?) = (application as App).audio.stop()

    override fun onDestroy() {
        lock.release()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?) = null

    companion object {
        fun start(context: Context) {
            // The app is on the screen at this moment, so the service can start in the normal way.
            context.startService(Intent(context, AudioService::class.java))
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, AudioService::class.java))
        }
    }
}
