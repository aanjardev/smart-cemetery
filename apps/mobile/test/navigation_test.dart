import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cemetery/core/api.dart';
import 'package:smart_cemetery/core/navigation.dart';
import 'package:smart_cemetery/core/navigation_cache.dart';
import 'package:smart_cemetery/core/location.dart';
import 'package:smart_cemetery/features/public/public_screens.dart';

import 'public_flow_test.dart' as fixtures;

Json graph() => {
  'cemeteryId': fixtures.cemeteryId,
  'nodes': [
    for (final (id, kind) in [
      ('A', 'ENTRANCE'),
      ('B', 'INTERSECTION'),
      ('C', 'BLOCK_ACCESS'),
      ('D', 'INTERSECTION'),
    ])
      {
        'id': id,
        'label': 'Node $id',
        'kind': kind,
        'latitude': 0,
        'longitude': id.codeUnitAt(0) / 1000,
      },
  ],
  'edges': [
    for (final (a, b, d) in [('A', 'B', 5), ('A', 'C', 10), ('B', 'C', 2)])
      {'fromNodeId': a, 'toNodeId': b, 'distanceMeters': d},
  ],
  'blockAccess': [
    {'blockId': fixtures.blockId, 'nodeId': 'C'},
  ],
};

void main() {
  test(
    'GPS requires fresh, accurate location within 100 m; legacy cache remains readable',
    () {
      final now = DateTime.utc(2026, 12, 1);
      DeviceLocation location({
        double longitude = 0.065,
        double accuracy = 50,
        int age = 60,
      }) => DeviceLocation.fromJson({
        'latitude': 0,
        'longitude': longitude,
        'accuracy': accuracy,
        'time': now.subtract(Duration(seconds: age)).millisecondsSinceEpoch,
      });
      final g = NavigationGraph.fromJson(graph());
      expect(location().eligibleStart(g, now: now)?.id, 'A');
      expect(location(accuracy: 50.1).eligibleStart(g, now: now), isNull);
      expect(location(age: 61).eligibleStart(g, now: now), isNull);
      expect(location(age: -1).eligibleStart(g, now: now), isNull);
      expect(location(longitude: 106.8).eligibleStart(g, now: now), isNull);
      expect(location(longitude: 0.06409).eligibleStart(g, now: now), isNull);
      expect(() => location(accuracy: -1), throwsFormatException);
      final legacy = NavigationSnapshot.fromJson({
        'graph': graph(),
        'cemetery': fixtures.detail,
        'savedAt': now.toIso8601String(),
      }, fixtures.cemeteryId);
      expect(legacy.formatVersion, 1);
      expect(legacy.plots, isEmpty);
      for (final code in [
        'PERMISSION_DENIED',
        'PERMISSION_PERMANENT',
        'LOCATION_DISABLED',
        'LOCATION_TIMEOUT',
        'CANCELLED',
      ]) {
        expect(locationError(PlatformException(code: code)), isNotEmpty);
      }
    },
  );
  test(
    'Dijkstra chooses shorter indirect path, handles reverse, isolated and same nodes',
    () {
      final g = NavigationGraph.fromJson(graph());
      final path = g.shortestPath('A', 'C')!;
      expect(path.nodes.map((n) => n.id), ['A', 'B', 'C']);
      expect(path.meters, 7);
      expect(g.shortestPath('C', 'A')!.meters, 7);
      expect(g.shortestPath('A', 'D'), isNull);
      expect(g.shortestPath('unknown', 'C'), isNull);
      expect(g.shortestPath('A', 'A')!.meters, 0);
      expect(g.nearest(0, 0.065)!.id, 'A');
      expect(haversine(0, 0, 0, 0), 0);
      expect(haversine(0, 0, 0, 1), closeTo(111194.9, 1));
      expect(() => haversine(91, 0, 0, 0), throwsFormatException);
      expect(
        () => NavigationGraph.fromJson({
          ...graph(),
          'edges': [
            {'fromNodeId': 'A', 'toNodeId': 'missing', 'distanceMeters': 1},
          ],
        }),
        throwsFormatException,
      );
      expect(
        () => NavigationGraph.fromJson({
          ...graph(),
          'edges': [
            {'fromNodeId': 'A', 'toNodeId': 'B', 'distanceMeters': -1},
          ],
        }),
        throwsFormatException,
      );
    },
  );

  testWidgets(
    'navigation loads, retries, shows ordered route and unreachable state',
    (tester) async {
      const cache = MethodChannel('smart_cemetery/navigation_cache');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        cache,
        (_) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          cache,
          null,
        ),
      );
      var fail = true;
      final api = ApiClient(
        fixtures.baseUrl,
        load: (uri) async {
          if (uri.path.endsWith('/navigation-graph')) {
            if (fail) throw const ApiException('Koneksi gagal');
            return {'data': graph(), 'meta': {}};
          }
          return fixtures.fixtures(uri);
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: NavigationScreen(
            api: api,
            cemeteryId: fixtures.cemeteryId,
            blockId: fixtures.blockId,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Koneksi gagal'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('GPS belum digunakan'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Jarak jalur: 7.0 m'), 200);
      expect(find.text('Jarak jalur: 7.0 m'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('start:A')),
        -200,
      );
      await Scrollable.ensureVisible(
        tester.element(find.byKey(const ValueKey('start:A'))),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('start:A')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Node D').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Tidak ada jalur menuju blok ini.'),
        200,
      );
      expect(find.text('Tidak ada jalur menuju blok ini.'), findsOneWidget);
    },
  );

  testWidgets(
    'GPS failure, far fix, eligible start, and close cancel native reading',
    (tester) async {
      final pending = <Completer<Json>>[];
      var cancelled = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        locationChannel,
        (call) async {
          if (call.method == 'cancel') {
            cancelled++;
            return null;
          }
          final result = Completer<Json>();
          pending.add(result);
          return result.future;
        },
      );
      const cache = MethodChannel('smart_cemetery/navigation_cache');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        cache,
        (_) async => null,
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          locationChannel,
          null,
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          cache,
          null,
        );
      });
      final api = ApiClient(
        fixtures.baseUrl,
        load: (uri) async => uri.path.endsWith('navigation-graph')
            ? {'data': graph()}
            : fixtures.fixtures(uri),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: NavigationScreen(
            api: api,
            cemeteryId: fixtures.cemeteryId,
            plotId: 'plot-1',
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.text('Gunakan lokasi saya');
      await tester.scrollUntilVisible(button, 100);
      await Scrollable.ensureVisible(tester.element(button), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump();
      pending.last.completeError(PlatformException(code: 'PERMISSION_DENIED'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Izin lokasi ditolak.'), findsOneWidget);
      await tester.tap(button);
      await tester.pump();
      pending.last.complete({
        'latitude': -6.2,
        'longitude': 106.8,
        'accuracy': 5,
        'time': DateTime.now().millisecondsSinceEpoch,
      });
      await tester.pumpAndSettle();
      expect(find.textContaining('Lokasi terlalu jauh'), findsOneWidget);
      await tester.tap(button);
      await tester.pump();
      pending.last.complete({
        'latitude': 0,
        'longitude': 0.067,
        'accuracy': 5,
        'time': DateTime.now().millisecondsSinceEpoch,
      });
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Titik awal terdekat: Node C.'),
        findsOneWidget,
      );
      await tester.tap(button);
      await tester.pump();
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pumpAndSettle();
      expect(cancelled, greaterThan(0));
      pending.last.complete({
        'latitude': 0,
        'longitude': 0.065,
        'accuracy': 5,
        'time': DateTime.now().millisecondsSinceEpoch,
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'persistent snapshots survive client recreation, isolate API origins and reject corrupt cache',
    (tester) async {
      const channel = MethodChannel('smart_cemetery/navigation_cache');
      final storage = <String, String>{};
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        final key = call.arguments['key'] as String;
        if (call.method == 'write') {
          storage[key] = call.arguments['value'] as String;
          return null;
        }
        if (call.method == 'list') {
          return storage.entries
              .where((e) => e.key.startsWith(key))
              .map((e) => e.value)
              .toList();
        }
        return storage[key];
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final online = ApiClient(
        fixtures.baseUrl,
        load: (uri) async => uri.path.endsWith('navigation-graph')
            ? {'data': graph()}
            : fixtures.fixtures(uri),
      );
      final first = await loadNavigation(online, fixtures.cemeteryId);
      expect(first.offline, false);
      expect(first.persisted, true);
      expect(first.formatVersion, 2);
      expect(first.plots[fixtures.blockId]!.single.id, 'plot-1');
      final offline = ApiClient(
        fixtures.baseUrl,
        load: (_) async => throw const ApiException('Offline', offline: true),
      );
      final restored = await loadNavigation(offline, fixtures.cemeteryId);
      expect(restored.offline, true);
      expect(restored.savedAt, first.savedAt);
      expect(restored.plots[fixtures.blockId]!.single.plotNumber, 'A1-01');
      expect(restored.graph.shortestPath('A', 'C')!.meters, 7);
      expect(
        (await savedNavigation(offline)).single.detail.cemetery.name,
        'Demo Cemetery Campus',
      );
      final other = ApiClient(
        Uri.parse('http://other.local/api/v1'),
        load: (_) async => throw const ApiException('Offline', offline: true),
      );
      await expectLater(
        loadNavigation(other, fixtures.cemeteryId),
        throwsA(isA<ApiException>()),
      );
      expect(await savedNavigation(other), isEmpty);
      final missing = ApiClient(
        fixtures.baseUrl,
        load: (_) async => throw const ApiException('Data tidak ditemukan.'),
      );
      await expectLater(
        loadNavigation(missing, fixtures.cemeteryId),
        throwsA(
          predicate(
            (e) => e is ApiException && e.message == 'Data tidak ditemukan.',
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(home: SavedNavigationScreen(api: offline)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Demo Cemetery Campus'));
      await tester.pumpAndSettle();
      expect(find.textContaining('OFFLINE • cache lokal'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Skema jalur sintetis.*')),
        findsOneWidget,
      );
      storage.updateAll((key, value) => 'broken JSON');
      await expectLater(
        loadNavigation(offline, fixtures.cemeteryId),
        throwsA(isA<ApiException>()),
      );
      expect(await savedNavigation(offline), isEmpty);
    },
  );

  testWidgets(
    'external map requires demo confirmation, passes coordinates and reports failure',
    (tester) async {
      const channel = MethodChannel('smart_cemetery/maps');
      final calls = <MethodCall>[];
      var fail = false;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call);
        if (fail) throw PlatformException(code: 'MAPS_UNAVAILABLE');
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CemeteryMapsButton(
              cemetery: Cemetery.fromJson(fixtures.cemetery),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka di Google Maps (demo)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      await tester.tap(find.text('Buka di Google Maps (demo)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka simulasi'));
      await tester.pumpAndSettle();
      expect(calls.single.method, 'open');
      expect(calls.single.arguments, {'latitude': -6.2, 'longitude': 106.8});
      fail = true;
      await tester.tap(find.text('Buka di Google Maps (demo)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka simulasi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tidak dapat membuka peta.'), findsOneWidget);
    },
  );
}
