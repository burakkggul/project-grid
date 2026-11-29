package com.gulbyte.katla

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "katla/haptics")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> {
                        val timings = call.argument<List<Int>>("timings").orEmpty()
                        val amplitudes = call.argument<List<Int>>("amplitudes").orEmpty()
                        play(timings, amplitudes)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Süre ve gücü açıkça verilen titreşim deseni (GDD 04 §3).
     *
     * Flutter'ın HapticFeedback'i sistemin hazır dokunma efektlerini
     * (performHapticFeedback) kullanıyor. HyperOS'ta (POCO X6 Pro) bunlar
     * kayıtta "çalındı" görünse de hissedilmiyordu. Burada motor doğrudan
     * sürülür. [timings]: kapalı, açık, kapalı, açık… (ms); [amplitudes]:
     * her adımın gücü (0–255).
     */
    private fun play(timings: List<Int>, amplitudes: List<Int>) {
        if (timings.isEmpty() || timings.size != amplitudes.size) return
        // Kullanıcı sistem ayarlarından dokunma titreşimini kapattıysa uy.
        val enabled = Settings.System.getInt(
            contentResolver, Settings.System.HAPTIC_FEEDBACK_ENABLED, 1,
        ) != 0
        if (!enabled) return

        val vibrator = vibrator() ?: return
        if (!vibrator.hasVibrator()) return
        val t = timings.map { it.toLong() }.toLongArray()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val a = if (vibrator.hasAmplitudeControl()) {
                amplitudes.map { it.coerceIn(0, 255) }.toIntArray()
            } else {
                // Güç ayarı yoksa açık adımlar tam güç, kapalılar 0.
                amplitudes.map { if (it > 0) 255 else 0 }.toIntArray()
            }
            vibrator.vibrate(VibrationEffect.createWaveform(t, a, -1))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(t, -1)
        }
    }

    private fun vibrator(): Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)
                ?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
}
