package com.garynunez.mobilelogicpro

import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice

/** How the engine talks to a USB interface: the clock, and the streams with the inputs and the outputs. It comes from the USB descriptors of an interface of the class USB Audio 2.0. */
class UsbAudio(val clock: Int, val control: Int, val input: Stream, val output: Stream) {
    class Stream(val number: Int, val alternate: Int) {
        var channels = 0
        var sampleBytes = 0
        var endpoint = 0
        var maxPacket = 0
        var interval = 0
        val usable get() = endpoint != 0 && channels > 0 && sampleBytes in 3..4 && interval == 1
    }

    companion object {
        /** true for a device with a sound stream. A MIDI drum pad has none. */
        fun isInterface(device: UsbDevice) = (0 until device.interfaceCount).any {
            val face = device.getInterface(it)
            face.interfaceClass == UsbConstants.USB_CLASS_AUDIO && face.interfaceSubclass == 2
        }

        /** null when the interface does not have what the engine needs: a clock, and one packet in each 125 microseconds for inputs and outputs. */
        fun parse(descriptors: ByteArray): UsbAudio? {
            fun byte(index: Int) = descriptors.getOrElse(index) { 0 }.toInt() and 0xFF
            var clock: Int? = null
            var control = 0
            var stream: Stream? = null
            val streams = mutableListOf<Stream>()
            var i = 0
            while (i + 2 < descriptors.size && byte(i) > 0) {
                when (byte(i + 1)) {
                    // An interface descriptor: its number, alternate setting, class and subclass.
                    0x04 -> {
                        stream = null
                        if (byte(i + 5) == 1 && byte(i + 6) == 1) control = byte(i + 2)
                        if (byte(i + 5) == 1 && byte(i + 6) == 2) stream = Stream(byte(i + 2), byte(i + 3)).also(streams::add)
                    }
                    // A descriptor of the audio class: the clock source, the number of channels, or the format of the samples.
                    0x24 -> when {
                        stream == null && byte(i + 2) == 0x0A -> if (clock == null) clock = byte(i + 3)
                        byte(i + 2) == 0x01 -> stream?.channels = byte(i + 10)
                        byte(i + 2) == 0x02 -> stream?.sampleBytes = byte(i + 4)
                    }
                    // An endpoint. Bits 4 and 5 are 1 for the feedback endpoint, which the engine does not need: the inputs and the outputs have the same clock.
                    0x05 -> if (byte(i + 3) and 3 == 1 && byte(i + 3) shr 4 and 3 != 1) stream?.apply {
                        endpoint = byte(i + 2)
                        val size = byte(i + 4) or (byte(i + 5) shl 8)
                        // Bits 11 and 12 are the extra packets in the same 125 microseconds.
                        maxPacket = (size and 0x7FF) * (1 + (size shr 11 and 3))
                        interval = byte(i + 6)
                    }
                }
                i += byte(i)
            }
            val usable = streams.filter { it.usable }
            val input = usable.filter { it.endpoint >= 0x80 }.maxWithOrNull(compareBy({ it.channels }, { it.sampleBytes }))
            // The mix goes to the first two outputs.
            val output = usable.filter { it.endpoint < 0x80 && it.channels >= 2 }.minWithOrNull(compareBy({ it.channels }, { -it.sampleBytes }))
            return if (clock == null || input == null || output == null) null else UsbAudio(clock, control, input, output)
        }
    }
}
