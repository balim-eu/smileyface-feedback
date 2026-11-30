package dev.smileyface.feedback

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.platform.LocalContext
import androidx.lifecycle.compose.LifecycleResumeEffect
import kotlin.math.sqrt

/** Tells a shake from the other moves of the device: a force of 2.7 g, at most one a second. */
internal class ShakeFilter {
    private var last: Long? = null

    /** Whether the acceleration [x], [y], [z] in m/s² at [nanos] is a shake. */
    fun isShake(x: Float, y: Float, z: Float, nanos: Long): Boolean {
        val force = sqrt(x * x + y * y + z * z) / SensorManager.GRAVITY_EARTH
        if (force < 2.7f) return false
        last?.let { if (nanos - it < 1_000_000_000L) return false }
        last = nanos
        return true
    }
}

/** Calls [onShake] when the device is shaken while the app is resumed, from the accelerometer. */
@Composable
internal fun ShakeEffect(onShake: () -> Unit) {
    val context = LocalContext.current
    val shake by rememberUpdatedState(onShake)
    LifecycleResumeEffect(context) {
        val sensors = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val accelerometer = sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val filter = ShakeFilter()
        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent) {
                val (x, y, z) = event.values
                if (filter.isShake(x, y, z, event.timestamp)) shake()
            }

            override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) = Unit
        }
        if (accelerometer != null) {
            sensors.registerListener(listener, accelerometer, SensorManager.SENSOR_DELAY_UI)
        }
        onPauseOrDispose { sensors.unregisterListener(listener) }
    }
}
