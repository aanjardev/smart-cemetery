import 'dart:convert';

import 'package:flutter/services.dart';

import 'api.dart';
import 'navigation.dart';

class NavigationSnapshot {
  NavigationSnapshot.fromJson(
    Json json,
    String id, {
    this.offline = false,
    this.persisted = true,
  }) : graph = NavigationGraph.fromJson(json['graph'] as Json),
       detail = CemeteryDetail.fromJson(json['cemetery'] as Json),
       formatVersion = (json['formatVersion'] ?? 1) as int,
       plots = {
         for (final entry
             in ((json['plots'] ?? <String, dynamic>{}) as Json).entries)
           entry.key: (entry.value as List)
               .map((p) => Plot.fromJson(p as Json))
               .toList(),
       },
       savedAt = DateTime.parse(json['savedAt'] as String) {
    if (![1, 2].contains(formatVersion) ||
        plots.keys.any((key) => !detail.blocks.any((b) => b.id == key)) ||
        plots.values.expand((p) => p).map((p) => p.id).toSet().length !=
            plots.values.expand((p) => p).length ||
        graph.cemeteryId != id ||
        detail.cemetery.id != id ||
        graph.blockAccess.keys.any(
          (key) => !detail.blocks.any((b) => b.id == key),
        )) {
      throw const FormatException('Cache TPU tidak sesuai.');
    }
  }
  final NavigationGraph graph;
  final int formatVersion;
  final Map<String, List<Plot>> plots;
  final CemeteryDetail detail;
  final DateTime savedAt;
  final bool offline, persisted;
}

Future<NavigationSnapshot> loadNavigation(ApiClient api, String id) async {
  const channel = MethodChannel('smart_cemetery/navigation_cache');
  final key = '${api.baseUrl}|$id';
  Json json;
  try {
    json = {
      ...await api.navigationSnapshot(id),
      'savedAt': DateTime.now().toUtc().toIso8601String(),
    };
  } on ApiException catch (error) {
    if (!error.offline) rethrow;
    try {
      final cached = await channel.invokeMethod<String>('read', {'key': key});
      if (cached == null) throw const FormatException('Cache kosong.');
      return NavigationSnapshot.fromJson(
        jsonDecode(cached) as Json,
        id,
        offline: true,
      );
    } catch (_) {
      throw const ApiException(
        'Koneksi gagal dan belum ada cache navigasi yang valid. Hubungkan internet lalu coba lagi.',
      );
    }
  }
  NavigationSnapshot.fromJson(json, id);
  var persisted = true;
  try {
    await channel.invokeMethod<void>('write', {
      'key': key,
      'value': jsonEncode(json),
    });
  } catch (_) {
    persisted = false;
  }
  return NavigationSnapshot.fromJson(json, id, persisted: persisted);
}

Future<List<NavigationSnapshot>> savedNavigation(ApiClient api) async {
  try {
    final values = await const MethodChannel(
      'smart_cemetery/navigation_cache',
    ).invokeListMethod<String>('list', {'key': '${api.baseUrl}|'});
    final snapshots = <NavigationSnapshot>[];
    for (final value in values ?? <String>[]) {
      try {
        final json = jsonDecode(value) as Json;
        final id = (json['graph'] as Json)['cemeteryId'] as String;
        snapshots.add(NavigationSnapshot.fromJson(json, id, offline: true));
      } catch (_) {
        /* Ignore a damaged entry; other saved routes remain usable. */
      }
    }
    snapshots.sort(
      (a, b) => a.detail.cemetery.name.compareTo(b.detail.cemetery.name),
    );
    return snapshots;
  } catch (_) {
    throw const ApiException(
      'Tidak dapat membaca navigasi tersimpan. Coba lagi.',
    );
  }
}
