import 'package:flutter/services.dart';

import 'api.dart';
import 'navigation.dart';

class DeviceLocation {
  DeviceLocation.fromJson(Json json)
    : latitude = (json['latitude'] as num).toDouble(),
      longitude = (json['longitude'] as num).toDouble(),
      accuracy = (json['accuracy'] as num).toDouble(),
      measuredAt = DateTime.fromMillisecondsSinceEpoch(
        json['time'] as int,
        isUtc: true,
      ) {
    haversine(latitude, longitude, latitude, longitude);
    if (!accuracy.isFinite || accuracy < 0) {
      throw const FormatException('Akurasi tidak valid.');
    }
  }
  final double latitude, longitude, accuracy;
  final DateTime measuredAt;

  NavigationNode? eligibleStart(NavigationGraph graph, {DateTime? now}) {
    final age = (now ?? DateTime.now()).toUtc().difference(measuredAt);
    if (age.isNegative || age > const Duration(seconds: 60) || accuracy > 50) {
      return null;
    }
    final node = graph.nearest(latitude, longitude);
    return node != null &&
            haversine(latitude, longitude, node.latitude, node.longitude) <= 100
        ? node
        : null;
  }
}

const locationChannel = MethodChannel('smart_cemetery/location');

Future<DeviceLocation> readLocation() async {
  final value = await locationChannel.invokeMapMethod<String, dynamic>('read');
  return DeviceLocation.fromJson(value!);
}

Future<void> cancelLocation() async {
  try {
    await locationChannel.invokeMethod<void>('cancel');
  } catch (_) {
    /* No listener remains after native activity stops. */
  }
}

String locationError(Object error) => switch (error) {
  PlatformException(code: 'PERMISSION_DENIED') =>
    'Izin lokasi ditolak. Pilih titik awal manual atau coba lagi.',
  PlatformException(code: 'PERMISSION_PERMANENT') =>
    'Izin lokasi ditolak permanen. Aktifkan lewat Setelan aplikasi; titik awal manual tetap tersedia.',
  PlatformException(code: 'LOCATION_DISABLED') =>
    'Lokasi perangkat mati. Aktifkan lokasi atau pilih titik awal manual.',
  PlatformException(code: 'LOCATION_TIMEOUT') =>
    'Lokasi belum ditemukan dalam 15 detik. Coba lagi atau pilih titik awal manual.',
  PlatformException(code: 'CANCELLED') =>
    'Pembacaan lokasi dihentikan. Pilih titik awal manual atau coba lagi.',
  _ => 'Lokasi tidak dapat dibaca. Pilih titik awal manual atau coba lagi.',
};
