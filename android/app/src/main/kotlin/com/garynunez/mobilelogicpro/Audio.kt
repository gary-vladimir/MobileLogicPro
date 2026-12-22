package com.garynunez.mobilelogicpro

import android.media.AudioDeviceInfo
import android.media.AudioManager
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

/** Finds the USB audio interface, and starts and stops the engine. */
class Audio(private val manager: AudioManager) {
    var running by mutableStateOf(false)
        private set
    var message by mutableStateOf<String?>(null)
    /** The name of a USB audio device that is not a UMC202HD or UMC404HD. Audio starts with it only after the user confirms. */
    var unconfirmed by mutableStateOf<String?>(null)
    var device by mutableStateOf("")
        private set
    var volume by mutableFloatStateOf(0f)
        private set

    fun changeVolume(value: Float) {
        volume = value
        Native.setVolume(value)
    }

    fun start(confirmed: Boolean = false) {
        message = null
        unconfirmed = null
        val input = usb(AudioManager.GET_DEVICES_INPUTS)
        val output = usb(AudioManager.GET_DEVICES_OUTPUTS)
        if (input == null || output == null) {
            message = "Connect the USB audio interface. The app does not use the microphone or the speaker of the phone."
            return
        }
        device = output.productName.toString()
        if (!confirmed && !(isKnown(input) && isKnown(output))) {
            unconfirmed = "${input.productName} / ${output.productName}"
            return
        }
        val result = Native.start(input.id, output.id)
        if (result != 0) {
            message = "Audio did not start (error $result). Disconnect the interface, connect it again and press the power button."
            return
        }
        Native.setVolume(volume)
        running = true
    }

    fun stop() {
        Native.stop()
        running = false
    }

    /** Stops the audio when the interface is disconnected. */
    fun check() {
        if (running && Native.lost()) {
            stop()
            message = "The interface is disconnected. Audio stopped."
        }
    }

    private fun isKnown(device: AudioDeviceInfo) =
        listOf("UMC202HD", "UMC404HD").any { device.productName.contains(it) }

    // Android gives an interface with inputs and outputs the type USB_DEVICE or USB_HEADSET.
    private fun usb(direction: Int) = manager.getDevices(direction).firstOrNull {
        it.type == AudioDeviceInfo.TYPE_USB_DEVICE || it.type == AudioDeviceInfo.TYPE_USB_HEADSET
    }
}
