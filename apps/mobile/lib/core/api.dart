import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'navigation.dart';

typedef Json = Map<String, dynamic>;

Uri parseApiUrl(String value, {bool release = kReleaseMode}) {
  final uri = Uri.parse(value);
  if (!['http', 'https'].contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (release && uri.scheme != 'https')) {
    throw const FormatException(
      'API_BASE_URL tidak valid. Release wajib HTTPS.',
    );
  }
  return uri.replace(path: '${uri.path.replaceAll(RegExp(r'/+$'), '')}/');
}

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.offline = false,
    this.status,
    this.code,
    this.details = const {},
  });
  final String message;
  final bool offline;
  final int? status;
  final String? code;
  final Json details;
  @override
  String toString() => message;
}

Future<Json> requestJson(
  Uri uri, {
  String method = 'GET',
  Json? body,
  Map<String, String> headers = const {},
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    return await (() async {
      final request = await client.openUrl(method, uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      headers.forEach((key, value) => request.headers.set(key, value));
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close();
      final bytes = <int>[];
      await for (final chunk in response) {
        bytes.addAll(chunk);
        if (bytes.length > 2 * 1024 * 1024) {
          throw const FormatException('Respons terlalu besar.');
        }
      }
      Json json = {};
      if (bytes.isNotEmpty) {
        try {
          json = jsonDecode(utf8.decode(bytes)) as Json;
        } catch (_) {
          if (response.statusCode < 400) rethrow;
        }
      }
      if (response.statusCode >= 400) {
        final error = json['error'];
        throw ApiException(
          response.statusCode == 404
              ? 'Data tidak ditemukan.'
              : response.statusCode == 503
              ? 'Layanan belum siap. Silakan coba lagi.'
              : error is Map && error['message'] is String
              ? error['message'] as String
              : 'Permintaan gagal. Silakan coba lagi.',
          status: response.statusCode,
          code: error is Map ? error['code'] as String? : null,
          details: error is Map && error['details'] is Json
              ? error['details'] as Json
              : {},
          offline: response.statusCode >= 500,
        );
      }
      return json;
    })().timeout(const Duration(seconds: 8));
  } on SocketException {
    throw const ApiException('Tidak dapat terhubung ke server.', offline: true);
  } on TimeoutException {
    throw const ApiException('Koneksi melewati batas waktu.', offline: true);
  } finally {
    client.close(force: true);
  }
}

String _text(Json json, String key) {
  final value = json[key];
  if (value is! String || value.isEmpty) {
    throw const FormatException('Field teks tidak valid.');
  }
  return value;
}

double _coordinate(Json json, String key, double bound) {
  final value = json[key];
  if (value is! num || !value.isFinite || value.abs() > bound) {
    throw const FormatException('Koordinat tidak valid.');
  }
  return value.toDouble();
}

List<T> _list<T>(dynamic value, T Function(Json) parse) =>
    (value as List).map((item) => parse(item as Json)).toList();

class Cemetery {
  Cemetery.fromJson(Json json)
    : id = _text(json, 'id'),
      name = _text(json, 'name'),
      address = _text(json, 'address'),
      latitude = _coordinate(json, 'latitude', 90),
      longitude = _coordinate(json, 'longitude', 180);
  final String id, name, address;
  final double latitude, longitude;
}

class Block {
  Block.fromJson(Json json)
    : id = _text(json, 'id'),
      code = _text(json, 'code'),
      name = _text(json, 'name');
  final String id, code, name;
}

class Zone {
  Zone.fromJson(Json json)
    : name = _text(json, 'name'),
      blocks = _list(json['blocks'], Block.fromJson);
  final String name;
  final List<Block> blocks;
}

class CemeteryDetail {
  CemeteryDetail.fromJson(Json json)
    : cemetery = Cemetery.fromJson(json),
      zones = _list(json['zones'], Zone.fromJson);
  final Cemetery cemetery;
  final List<Zone> zones;
  List<Block> get blocks => zones.expand((zone) => zone.blocks).toList();
}

const plotStatuses = [
  'AVAILABLE',
  'RESERVED',
  'OCCUPIED',
  'RESTRICTED',
  'INACTIVE',
];

class Availability {
  Availability.fromJson(Json json)
    : blockId = _text(json, 'blockId'),
      counts = {
        for (final status in plotStatuses)
          status: json[status.toLowerCase()] as int,
      } {
    if (counts.values.any((count) => count < 0)) {
      throw const FormatException('Jumlah petak tidak valid.');
    }
  }
  final String blockId;
  final Map<String, int> counts;
}

class Plot {
  Plot.fromJson(Json json)
    : id = _text(json, 'id'),
      plotNumber = _text(json, 'plotNumber'),
      status = _text(json, 'status'),
      version = json['version'] as int,
      latitude = _coordinate(json, 'latitude', 90),
      longitude = _coordinate(json, 'longitude', 180) {
    if (!plotStatuses.contains(status) || version < 1) {
      throw const FormatException('Status petak tidak valid.');
    }
  }
  final String id, plotNumber, status;
  final int version;
  final double latitude, longitude;
}

class Grave {
  Grave.fromJson(Json json)
    : id = _text(json, 'id'),
      deceasedName = _text(json, 'deceasedName'),
      burialDate = _text(json, 'burialDate'),
      cemeteryId = _text(json['cemetery'] as Json, 'id'),
      cemeteryName = _text(json['cemetery'] as Json, 'name'),
      zoneName = _text(json['zone'] as Json, 'name'),
      blockName = _text(json['block'] as Json, 'name'),
      blockId = _text(json['block'] as Json, 'id'),
      plotId = _text(json['plot'] as Json, 'id'),
      plotNumber = _text(json['plot'] as Json, 'plotNumber'),
      latitude = _coordinate(json['plot'] as Json, 'latitude', 90),
      longitude = _coordinate(json['plot'] as Json, 'longitude', 180) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(burialDate)) {
      throw const FormatException('Tanggal tidak valid.');
    }
  }
  final String id,
      deceasedName,
      burialDate,
      cemeteryId,
      cemeteryName,
      zoneName,
      blockName,
      blockId,
      plotId,
      plotNumber;
  final double latitude, longitude;
  String get formattedDate => burialDate.split('-').reversed.join('/');
}

class PageResult<T> {
  PageResult.fromJson(Json json, T Function(Json) parse)
    : items = _list(json['data'], parse),
      total = (json['meta'] as Json)['total'] as int,
      page = (json['meta'] as Json)['page'] as int,
      limit = (json['meta'] as Json)['limit'] as int {
    if (total < 0 ||
        page < 1 ||
        limit < 1 ||
        limit > 100 ||
        items.length > limit) {
      throw const FormatException('Pagination tidak valid.');
    }
  }
  final List<T> items;
  final int total, page, limit;
}

class ApiClient {
  ApiClient(Uri baseUrl, {this._load})
    : baseUrl = parseApiUrl(baseUrl.toString());
  final Uri baseUrl;
  final Future<Json> Function(Uri)? _load;

  Future<T> _get<T>(
    String path,
    Map<String, String> query,
    T Function(Json) parse,
  ) async {
    final uri = baseUrl
        .resolve(path)
        .replace(queryParameters: query.isEmpty ? null : query);
    try {
      return parse(await (_load == null ? _request(uri) : _load(uri)));
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'Tidak dapat memuat data. Periksa koneksi dan coba lagi.',
      );
    }
  }

  Future<Json> _request(Uri uri) async {
    return requestJson(uri);
  }

  Future<Json> authorized(
    String path,
    String token, {
    String method = 'GET',
    Json? body,
  }) => requestJson(
    baseUrl.resolve(path),
    method: method,
    body: body,
    headers: {'Authorization': 'Bearer $token'},
  );

  Future<PageResult<Cemetery>> cemeteries({int page = 1, int limit = 20}) =>
      _get('cemeteries', {
        'page': '$page',
        'limit': '$limit',
      }, (json) => PageResult.fromJson(json, Cemetery.fromJson));

  Future<List<Cemetery>> allCemeteries() async {
    final items = <Cemetery>[];
    var page = 1;
    while (true) {
      final result = await cemeteries(page: page++, limit: 100);
      items.addAll(result.items);
      if (result.items.isEmpty || items.length >= result.total) return items;
    }
  }

  Future<CemeteryDetail> cemetery(String id) => _get(
    'cemeteries/$id',
    {},
    (json) => CemeteryDetail.fromJson(json['data'] as Json),
  );
  Future<List<Availability>> availability(String id) => _get(
    'cemeteries/$id/availability',
    {},
    (json) => _list((json['data'] as Json)['blocks'], Availability.fromJson),
  );
  Future<PageResult<Plot>> plots(String id, {int page = 1}) => _get(
    'blocks/$id/plots',
    {'page': '$page', 'limit': '20'},
    (json) => PageResult.fromJson(json, Plot.fromJson),
  );
  Future<PageResult<Grave>> search({
    String q = '',
    String? cemeteryId,
    String? blockId,
    String plotNumber = '',
    int page = 1,
  }) => _get('search/graves', {
    'q': q.trim(),
    'plotNumber': plotNumber.trim(),
    'page': '$page',
    'limit': '20',
    'cemeteryId': ?cemeteryId,
    'blockId': ?blockId,
  }, (json) => PageResult.fromJson(json, Grave.fromJson));
  Future<Grave> grave(String id) =>
      _get('graves/$id', {}, (json) => Grave.fromJson(json['data'] as Json));
  Future<NavigationGraph> navigationGraph(String id) =>
      _get('cemeteries/$id/navigation-graph', {}, (json) {
        final graph = NavigationGraph.fromJson(json['data'] as Json);
        if (graph.cemeteryId != id) {
          throw const FormatException('TPU tidak sesuai.');
        }
        return graph;
      });
  Future<Json> navigationSnapshot(String id) async {
    final values = await Future.wait<Json>([
      _get(
        'cemeteries/$id/navigation-graph',
        {},
        (json) => json['data'] as Json,
      ),
      _get('cemeteries/$id', {}, (json) => json['data'] as Json),
    ]);
    final detail = CemeteryDetail.fromJson(values[1]);
    final plots = <String, List<Json>>{};
    for (final block in detail.blocks) {
      final items = <Json>[];
      var page = 1;
      while (true) {
        final result = await _get('blocks/${block.id}/plots', {
          'page': '${page++}',
          'limit': '100',
        }, (json) => json);
        final batch = (result['data'] as List).cast<Json>();
        items.addAll(batch);
        if (batch.isEmpty ||
            items.length >= (result['meta'] as Json)['total']) {
          break;
        }
      }
      plots[block.id] = items;
    }
    return {
      'formatVersion': 2,
      'graph': values[0],
      'cemetery': values[1],
      'plots': plots,
    };
  }
}
