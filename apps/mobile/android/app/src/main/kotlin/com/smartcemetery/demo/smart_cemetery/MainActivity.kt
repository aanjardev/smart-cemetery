package com.smartcemetery.demo.smart_cemetery

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri

class MainActivity : FlutterActivity() {
    private lateinit var locationReader: LocationReader
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 711) locationReader.permissionResult()
    }
    override fun onStop() {
        if (::locationReader.isInitialized) locationReader.finish()
        super.onStop()
    }
    override fun onDestroy() {
        if (::locationReader.isInitialized) locationReader.finish()
        super.onDestroy()
    }
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        locationReader = LocationReader(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smart_cemetery/location")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "read" -> locationReader.read(result)
                    "cancel" -> { locationReader.finish(); result.success(null) }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smart_cemetery/navigation_cache")
            .setMethodCallHandler { call, result ->
                val key = call.argument<String>("key")
                if (key == null || key.length > 2048) {
                    result.error("INVALID_CACHE", "Cache tidak valid.", null)
                    return@setMethodCallHandler
                }
                val prefs = getSharedPreferences("navigation_cache", MODE_PRIVATE)
                when (call.method) {
                    "list" -> result.success(prefs.all.filterKeys { it.startsWith(key) }.values.filterIsInstance<String>())
                    "read" -> result.success(prefs.getString(key, null))
                    "write" -> {
                        val value = call.argument<String>("value")
                        if (value == null || value.length > 2_000_000) {
                            result.error("INVALID_CACHE", "Cache terlalu besar.", null)
                        } else if (prefs.edit().putString(key, value).commit()) {
                            result.success(null)
                        } else {
                            result.error("CACHE_WRITE_FAILED", "Cache tidak tersimpan.", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smart_cemetery/maps")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val latitude = call.argument<Number>("latitude")?.toDouble()
                val longitude = call.argument<Number>("longitude")?.toDouble()
                if (latitude == null || longitude == null || !latitude.isFinite() ||
                    !longitude.isFinite() || latitude !in -90.0..90.0 || longitude !in -180.0..180.0) {
                    result.error("INVALID_COORDINATES", "Koordinat tidak valid.", null)
                    return@setMethodCallHandler
                }
                try {
                    try {
                        startActivity(Intent(Intent.ACTION_VIEW,
                            Uri.parse("google.navigation:q=$latitude,$longitude"))
                            .setPackage("com.google.android.apps.maps"))
                    } catch (_: ActivityNotFoundException) {
                        startActivity(Intent(Intent.ACTION_VIEW,
                            Uri.parse("https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude")))
                    }
                    result.success(null)
                } catch (_: ActivityNotFoundException) {
                    result.error("MAPS_UNAVAILABLE", "Aplikasi peta atau browser tidak tersedia.", null)
                } catch (_: SecurityException) {
                    result.error("MAPS_UNAVAILABLE", "Tidak dapat membuka aplikasi peta.", null)
                }
            }
    }
}
