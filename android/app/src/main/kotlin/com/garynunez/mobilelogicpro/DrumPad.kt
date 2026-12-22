package com.garynunez.mobilelogicpro

import android.content.Context
import android.media.midi.MidiDevice
import android.media.midi.MidiDeviceInfo
import android.media.midi.MidiManager
import android.media.midi.MidiReceiver
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

/** Reads the hits of a USB MIDI drum pad and sends them to the drums of the engine. It listens to every USB and Bluetooth MIDI device and connects a device that is plugged in later. */
class DrumPad(context: Context) {
    /** Names of the MIDI devices that the app listens to. */
    var devices by mutableStateOf(emptyList<String>())
        private set
    private val manager = context.getSystemService(MidiManager::class.java)
    private val open = mutableMapOf<Int, Pair<String, MidiDevice>>()

    init {
        manager?.registerDeviceCallback(MidiManager.TRANSPORT_MIDI_BYTE_STREAM, context.mainExecutor, object : MidiManager.DeviceCallback() {
            override fun onDeviceAdded(device: MidiDeviceInfo) = connect(device)

            override fun onDeviceRemoved(device: MidiDeviceInfo) {
                open.remove(device.id)?.second?.close()
                devices = open.values.map { it.first }
            }
        })
        manager?.getDevicesForTransport(MidiManager.TRANSPORT_MIDI_BYTE_STREAM)?.forEach(::connect)
    }

    private fun connect(info: MidiDeviceInfo) {
        // An app can offer MIDI ports too. It is not an instrument.
        if (info.type == MidiDeviceInfo.TYPE_VIRTUAL || info.outputPortCount == 0) return
        manager?.openDevice(info, { device ->
            if (device == null || info.id in open) {
                device?.close()
                return@openDevice
            }
            val name = info.properties.getString(MidiDeviceInfo.PROPERTY_PRODUCT) ?: info.properties.getString(MidiDeviceInfo.PROPERTY_NAME) ?: "MIDI"
            repeat(info.outputPortCount) { device.openOutputPort(it)?.connect(Hits()) }
            open[info.id] = name to device
            devices = open.values.map { it.first }
        }, null)
    }

    /** Finds the notes in the bytes of one MIDI port. A message starts with a status byte of 128 or more. A device can leave out a status that is the same as the last one. */
    private class Hits : MidiReceiver() {
        private var status = 0
        private var note = -1

        override fun onSend(message: ByteArray, offset: Int, count: Int, timestamp: Long) {
            for (i in offset until offset + count) {
                val byte = message[i].toInt() and 0xFF
                when {
                    // Clock messages can come between the bytes of a note.
                    byte >= 0xF8 -> {}
                    byte >= 0x80 -> {
                        status = byte
                        note = -1
                    }
                    status and 0xF0 != 0x90 -> {}
                    note < 0 -> note = byte
                    else -> {
                        // The engine takes the hits of one thread at a time.
                        synchronized(lock) { Native.hit(note, byte) }
                        note = -1
                    }
                }
            }
        }
    }

    private companion object {
        val lock = Any()
    }
}
