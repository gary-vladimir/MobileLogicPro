package com.garynunez.mobilelogicpro

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.hardware.usb.UsbManager
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlin.concurrent.thread

/** Finds the USB audio interface, and starts and stops the engine. */
class Audio(private val context: Context) {
    var running by mutableStateOf(false)
        private set
    var message by mutableStateOf<String?>(null)
    var volume by mutableFloatStateOf(0f)
        private set
    /** Input 1 and input 2. */
    val strips = context.getSharedPreferences("settings", Context.MODE_PRIVATE).let { storage -> List(2) { Strip(it, storage) } }
    private var audioThread: Thread? = null

    fun changeVolume(value: Float) {
        volume = value
        Native.setVolume(value)
    }

    fun start() {
        stop()
        message = null
        val manager = context.getSystemService(UsbManager::class.java)
        // The UMC202HD of Behringer.
        val device = manager.deviceList.values.firstOrNull { it.vendorId == 0x1397 && it.productId == 0x0507 }
        if (device == null) {
            message = "Connect the UMC202HD. The app does not use the microphone or the speaker of the phone."
            return
        }
        if (!manager.hasPermission(device)) {
            val intent = Intent("com.garynunez.mobilelogicpro.USB").setPackage(context.packageName)
            manager.requestPermission(device, PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_MUTABLE))
            message = "Allow the app to use the UMC202HD. Then press Start audio again."
            return
        }
        val connection = manager.openDevice(device)
        val clock = connection?.let { clockId(it.rawDescriptors) }
        if (clock == null) {
            connection?.close()
            message = "The UMC202HD does not open. Disconnect it, connect it again and press its power button."
            return
        }
        Native.prepare()
        Native.setVolume(volume)
        strips.forEach { it.apply() }
        running = true
        audioThread = thread {
            val result = Native.run(connection.fileDescriptor, clock)
            connection.close()
            if (result != 0) {
                message = "The UMC202HD stopped (error $result). Connect it again, then press Start audio."
                running = false
            }
        }
    }

    /** Waits for the thread of the engine, which gives the interface back to Android. */
    fun stop() {
        Native.stop()
        audioThread?.join()
        audioThread = null
        running = false
    }

    /** The number of the clock source in the USB descriptors: type 0x24, subtype 0x0A. */
    private fun clockId(descriptors: ByteArray): Int? {
        var i = 0
        while (i + 3 < descriptors.size && descriptors[i] > 0) {
            if (descriptors[i + 1].toInt() == 0x24 && descriptors[i + 2].toInt() == 0x0A) return descriptors[i + 3].toInt() and 0xFF
            i += descriptors[i]
        }
        return null
    }
}
