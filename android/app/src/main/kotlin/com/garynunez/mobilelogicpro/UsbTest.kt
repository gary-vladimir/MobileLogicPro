package com.garynunez.mobilelogicpro

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.hardware.usb.UsbManager
import android.os.Process
import android.util.Log
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlin.concurrent.thread

/** Runs the direct USB test with several queue lengths and shows one line for each. */
class UsbTest(private val context: Context) {
    var running by mutableStateOf(false)
        private set
    var result by mutableStateOf("")
        private set

    fun start(clicks: Boolean) {
        running = true
        result = ""
        thread {
            Process.setThreadPriority(Process.THREAD_PRIORITY_URGENT_AUDIO)
            measure(clicks)
            running = false
        }
    }

    private fun measure(clicks: Boolean) {
        val manager = context.getSystemService(UsbManager::class.java)
        // The UMC202HD of Behringer.
        val device = manager.deviceList.values.firstOrNull { it.vendorId == 0x1397 && it.productId == 0x0507 }
            ?: return show("Connect the UMC202HD.")
        if (!manager.hasPermission(device)) {
            show("Allow the app to use the UMC202HD.")
            val intent = Intent("com.garynunez.mobilelogicpro.USB").setPackage(context.packageName)
            manager.requestPermission(device, PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_MUTABLE))
            repeat(600) { if (!manager.hasPermission(device)) Thread.sleep(100) }
            if (!manager.hasPermission(device)) return show("No permission for the UMC202HD.")
        }
        val connection = manager.openDevice(device) ?: return show("The UMC202HD does not open.")
        try {
            val clock = clockId(connection.rawDescriptors) ?: return show("The UMC202HD has no clock.")
            for (depth in listOf(8, 6, 4, 3, 2)) show(Native.usbTest(connection.fileDescriptor, clock, depth, 6, clicks))
            show("Test finished.")
        } finally {
            connection.close()
        }
    }

    private fun show(line: String) {
        Log.i("UsbTest", line)
        result += line + "\n"
    }

    /** The number of the clock source in the USB descriptors: type 0x24, subtype 0x0A. */
    private fun clockId(descriptors: ByteArray): Int? {
        Log.i("UsbTest", "descriptors " + descriptors.joinToString("") { "%02x".format(it) })
        var i = 0
        while (i + 3 < descriptors.size && descriptors[i] > 0) {
            if (descriptors[i + 1].toInt() == 0x24 && descriptors[i + 2].toInt() == 0x0A) return descriptors[i + 3].toInt() and 0xFF
            i += descriptors[i]
        }
        return null
    }
}
