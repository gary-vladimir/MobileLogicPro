package com.garynunez.mobilelogicpro

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.os.ParcelUuid
import android.os.SystemClock
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import java.util.UUID

/** Connects to the loop pedal and reports each press and each hold of a pedal button on the main thread.
 *
 * The pedal is a Bluetooth Low Energy peripheral. Its characteristic holds one byte: bit 0 is 1 while button 1 is down, bit 1 is for button 2, bit 2 for button 3 and bit 3 for button 4. The pedal notifies each change of the byte. A second characteristic takes 12 bytes: the red, green and blue level of each of the four lights of the pedal.
 *
 * A button without a hold action is a press when it goes down. A button with a hold action is a press when it comes up within `PRESS_TIME`, and a hold when it stays down for `HOLD_TIME`. A release between the two does nothing, so a hold that is too short does not erase the loop. */
@SuppressLint("MissingPermission")
class Pedal(private val context: Context, private val onPress: (LoopButton) -> Unit, private val onHold: (LoopButton) -> Unit, private val hasHold: (LoopButton) -> Boolean) {
    var connected by mutableStateOf(false)
        private set
    private val adapter = context.getSystemService(BluetoothManager::class.java)?.adapter
    private val handler = Handler(Looper.getMainLooper())
    private var started = false
    private var scanning = false
    private var gatt: BluetoothGatt? = null
    /** The last byte from the pedal. A bit that changes from 0 to 1 is a press. */
    private var mask = 0
    /** A pedal without lights does not have this characteristic. */
    private var lights: BluetoothGattCharacteristic? = null
    /** The colours that the pedal shows now. */
    private var shown = byteArrayOf()
    /** Bluetooth takes one write at a time. */
    private var writing = false
    /** The moment each button with a hold action went down. A button leaves it when it comes up and when its hold starts. */
    private val down = mutableMapOf<LoopButton, Long>()
    /** Until this moment the lights show the result of a hold. */
    private var flashUntil = 0L
    private var flashOn = false

    /** Call it when the user has allowed Bluetooth. */
    fun start() {
        val allowed = listOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT).all { context.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }
        if (started || adapter == null || !allowed) return
        started = true
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                when (intent.getIntExtra(BluetoothAdapter.EXTRA_STATE, 0)) {
                    BluetoothAdapter.STATE_ON -> search()
                    BluetoothAdapter.STATE_TURNING_OFF, BluetoothAdapter.STATE_OFF -> {
                        scanning = false
                        disconnected()
                    }
                }
            }
        }
        context.registerReceiver(receiver, IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED), Context.RECEIVER_EXPORTED)
        search()
    }

    private fun search() {
        val scanner = adapter?.takeIf { it.isEnabled }?.bluetoothLeScanner ?: return
        if (scanning || gatt != null) return
        scanning = true
        scanner.startScan(listOf(ScanFilter.Builder().setServiceUuid(ParcelUuid(SERVICE)).build()), ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_BALANCED).build(), scan)
    }

    private val scan = object : ScanCallback() {
        override fun onScanResult(type: Int, result: ScanResult) {
            if (!scanning) return
            scanning = false
            adapter?.bluetoothLeScanner?.stopScan(this)
            connect(result.device, false)
        }

        override fun onScanFailed(error: Int) {
            scanning = false
            handler.postDelayed(::search, 10_000)
        }
    }

    /** `wait` true makes a request without a time limit. So after the pedal goes off, the app connects again when the pedal comes back. */
    @Suppress("DEPRECATION") // The new function needs a later version of Android.
    private fun connect(device: BluetoothDevice, wait: Boolean) {
        gatt = device.connectGatt(context, wait, callback, BluetoothDevice.TRANSPORT_LE, BluetoothDevice.PHY_LE_1M_MASK, handler)
    }

    private fun disconnected() {
        connected = false
        mask = 0
        down.clear()
        lights = null
        shown = byteArrayOf()
        writing = false
        gatt?.close()
        gatt = null
    }

    private val callback = object : BluetoothGattCallback() {
        override fun onConnectionStateChange(gatt: BluetoothGatt, status: Int, state: Int) {
            if (state == BluetoothProfile.STATE_CONNECTED) {
                // A press arrives after 11 to 15 ms in place of 50 ms.
                gatt.requestConnectionPriority(BluetoothGatt.CONNECTION_PRIORITY_HIGH)
                gatt.discoverServices()
            } else if (state == BluetoothProfile.STATE_DISCONNECTED) {
                disconnected()
                if (adapter?.isEnabled == true) connect(gatt.device, true)
            }
        }

        override fun onServicesDiscovered(gatt: BluetoothGatt, status: Int) {
            val service = gatt.getService(SERVICE) ?: return
            val buttons = service.getCharacteristic(BUTTONS) ?: return
            gatt.setCharacteristicNotification(buttons, true)
            buttons.getDescriptor(NOTIFICATIONS)?.let { gatt.writeDescriptor(it, BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE) }
        }

        override fun onDescriptorWrite(gatt: BluetoothGatt, descriptor: BluetoothGattDescriptor, status: Int) {
            connected = status == BluetoothGatt.GATT_SUCCESS
            lights = gatt.getService(SERVICE)?.getCharacteristic(LIGHTS)
        }

        override fun onCharacteristicWrite(gatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic, status: Int) {
            writing = false
        }

        override fun onCharacteristicChanged(gatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic, value: ByteArray) {
            if (characteristic.uuid == BUTTONS && value.isNotEmpty()) receive(value[0].toInt())
        }
    }

    private fun receive(value: Int) {
        val changed = value xor mask
        mask = value
        val now = SystemClock.uptimeMillis()
        for (button in LoopButton.entries) {
            val bit = 1 shl button.ordinal
            if (changed and bit == 0) continue
            if (value and bit != 0) {
                if (!hasHold(button)) {
                    onPress(button)
                    continue
                }
                down[button] = now
                handler.postDelayed({
                    if (down[button] == now) {
                        down.remove(button)
                        onHold(button)
                    }
                }, HOLD_TIME)
            } else {
                val held = now - (down.remove(button) ?: continue)
                if (held < PRESS_TIME) onPress(button)
                // The timer of a hold can come late, so a release after `HOLD_TIME` is a hold too.
                if (held >= HOLD_TIME) onHold(button)
            }
        }
    }

    /** For 1 second all four lights show the new state of the control that a hold switched: magenta for on, dark for off. */
    fun flash(on: Boolean) {
        flashOn = on
        flashUntil = SystemClock.uptimeMillis() + 1000
    }

    /** Shows the state of the loop on the four lights. null means that the audio is off. `part` is the quarter of the loop that plays, 0 to 3. `on` is false in the dark half of a blink. */
    fun show(state: LoopState?, part: Int, on: Boolean) {
        val gatt = gatt ?: return
        val lights = lights ?: return
        if (writing) return
        val colours = if (SystemClock.uptimeMillis() < flashUntil) all(if (flashOn) MAGENTA else DARK) else colours(state, part, on)
        if (colours.contentEquals(shown)) return
        if (gatt.writeCharacteristic(lights, colours, BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT) == BluetoothGatt.GATT_SUCCESS) {
            shown = colours
            writing = true
        }
    }

    /** With the audio off only light 1 is on, white. An empty loop is white, a loop that waits for the first note blinks red, a recording is red and a stopped loop is blue. A loop that plays is green and an overdub is yellow: the light of the quarter of the loop that plays is bright and the other three are dim. */
    private fun colours(state: LoopState?, part: Int, on: Boolean) = when (state) {
        null -> WHITE + DARK + DARK + DARK
        LoopState.EMPTY -> all(WHITE)
        LoopState.ARMED -> all(if (on) RED else DARK)
        LoopState.RECORDING -> all(RED)
        LoopState.STOPPED -> all(byteArrayOf(0, 0, 64))
        LoopState.PLAYING -> quarters(part, byteArrayOf(0, 64, 0), byteArrayOf(0, 6, 0))
        LoopState.OVERDUBBING -> quarters(part, byteArrayOf(56, 56, 0), byteArrayOf(6, 6, 0))
    }

    private fun all(colour: ByteArray) = colour + colour + colour + colour

    private fun quarters(part: Int, bright: ByteArray, dim: ByteArray) = (0..3).fold(byteArrayOf()) { colours, light -> colours + if (light == part) bright else dim }

    private companion object {
        /** Milliseconds. */
        const val PRESS_TIME = 500L
        const val HOLD_TIME = 2000L
        val SERVICE: UUID = UUID.fromString("F0A68958-AE3F-473D-B2F9-6DF09E5867B3")
        val BUTTONS: UUID = UUID.fromString("F208F8FD-B08B-4C5B-BFEA-BB5F9EA2490E")
        val LIGHTS: UUID = UUID.fromString("A5455726-2343-4D75-8F31-043EE400870C")
        /** The Bluetooth standard uses this descriptor to turn notifications on. */
        val NOTIFICATIONS: UUID = UUID.fromString("00002902-0000-1000-8000-00805F9B34FB")
        val WHITE = byteArrayOf(16, 16, 16)
        val DARK = byteArrayOf(0, 0, 0)
        val RED = byteArrayOf(64, 0, 0)
        val MAGENTA = byteArrayOf(64, 0, 64)
    }
}
