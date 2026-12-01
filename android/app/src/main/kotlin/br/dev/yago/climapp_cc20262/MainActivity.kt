package br.dev.yago.climapp_cc20262

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.telephony.TelephonyManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "br.dev.yago.climapp/device"
        private const val NOTIFICATION_CHANNEL_ID = "climapp_weather_alerts"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannel()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDeviceCountry" -> {
                        val country = getDeviceCountry()
                        if (country != null) {
                            result.success(country)
                        } else {
                            result.error(
                                "COUNTRY_UNAVAILABLE",
                                "Não foi possível identificar o país do dispositivo.",
                                null
                            )
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NOTIFICATION_CHANNEL_ID,
                "Alertas Climáticos",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notificações de previsão do tempo e alertas meteorológicos."
            }
            val notificationManager =
                getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            notificationManager?.createNotificationChannel(channel)
        }
    }

    private fun getDeviceCountry(): String? {
        val telephonyManager =
            getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager

        val simCountry = telephonyManager?.simCountryIso
        if (!simCountry.isNullOrBlank()) {
            return simCountry.uppercase(Locale.ROOT)
        }

        val networkCountry = telephonyManager?.networkCountryIso
        if (!networkCountry.isNullOrBlank()) {
            return networkCountry.uppercase(Locale.ROOT)
        }

        val localeCountry = Locale.getDefault().country
        return if (localeCountry.isNotBlank()) {
            localeCountry.uppercase(Locale.ROOT)
        } else {
            null
        }
    }
}
