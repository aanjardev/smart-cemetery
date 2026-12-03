package com.smartcemetery.demo.smart_cemetery

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.plugin.common.MethodChannel

class LocationReader(private val activity: Activity) : LocationListener {
    private val manager = activity.getSystemService(Context.LOCATION_SERVICE) as LocationManager
    private val handler = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null
    private val timeout = Runnable { finish("LOCATION_TIMEOUT", "Lokasi melewati 15 detik.") }

    fun read(result: MethodChannel.Result) {
        finish("CANCELLED", "Permintaan diganti.")
        pending = result
        val granted = activity.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
        if (granted) start() else {
            activity.requestPermissions(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION), 711)
        }
    }

    fun permissionResult() {
        if (pending == null) return
        if (activity.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED) start()
        else finish(if (activity.shouldShowRequestPermissionRationale(Manifest.permission.ACCESS_COARSE_LOCATION)) "PERMISSION_DENIED" else "PERMISSION_PERMANENT", "Izin lokasi ditolak.")
    }

    private fun start() {
        val providers = listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)
            .filter { manager.isProviderEnabled(it) }
        if (providers.isEmpty()) { finish("LOCATION_DISABLED", "Lokasi perangkat mati."); return }
        handler.postDelayed(timeout, 15_000)
        try {
            providers.forEach { manager.requestLocationUpdates(it, 0L, 0f, this, Looper.getMainLooper()) }
        } catch (_: SecurityException) { finish("PERMISSION_DENIED", "Izin lokasi tidak tersedia.") }
          catch (_: IllegalArgumentException) { finish("LOCATION_DISABLED", "Provider lokasi tidak tersedia.") }
    }

    override fun onLocationChanged(location: Location) {
        if (!location.hasAccuracy()) return
        val result = pending ?: return
        val measuredAt = System.currentTimeMillis() - (SystemClock.elapsedRealtimeNanos() - location.elapsedRealtimeNanos) / 1_000_000
        clear()
        result.success(mapOf("latitude" to location.latitude, "longitude" to location.longitude,
            "accuracy" to location.accuracy.toDouble(), "time" to measuredAt))
    }
    override fun onProviderDisabled(provider: String) {
        if (!manager.isProviderEnabled(LocationManager.GPS_PROVIDER) && !manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER))
            finish("LOCATION_DISABLED", "Lokasi perangkat mati.")
    }
    override fun onProviderEnabled(provider: String) {}
    @Deprecated("Legacy Android callback")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}

    private fun clear() {
        handler.removeCallbacks(timeout)
        manager.removeUpdates(this)
        pending = null
    }
    fun finish(code: String = "CANCELLED", message: String = "Pembacaan lokasi dihentikan.") {
        val result = pending
        clear()
        result?.error(code, message, null)
    }
}
