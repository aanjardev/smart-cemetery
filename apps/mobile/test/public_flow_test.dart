import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cemetery/core/api.dart';
import 'package:smart_cemetery/features/public/public_screens.dart';
import 'package:smart_cemetery/main.dart';

const cemeteryId = '10000000-0000-4000-8000-000000000001';
const blockId = '12000000-0000-4000-8000-000000000001';
const graveId = '14000000-0000-4000-8000-000000000001';
final baseUrl = Uri.parse('http://localhost:3000/api/v1');
final cemetery = <String, dynamic>{
  'id': cemeteryId,
  'name': 'Demo Cemetery Campus',
  'address': 'Area simulasi',
  'latitude': -6.2,
  'longitude': 106.8,
};
final block = <String, dynamic>{'id': blockId, 'name': 'Blok A1', 'code': 'A1'};
final detail = <String, dynamic>{
  ...cemetery,
  'zones': [
    {
      'id': 'zone-1',
      'name': 'Zone A',
      'blocks': [block],
    },
  ],
};
Json grave([String name = 'Siti Demo']) => {
  'id': graveId,
  'deceasedName': name,
  'burialDate': '2025-01-02',
  'cemetery': {'id': cemeteryId, 'name': 'Demo Cemetery Campus'},
  'zone': {'id': 'zone-1', 'name': 'Zone A'},
  'block': block,
  'plot': {
    'id': 'plot-1',
    'plotNumber': 'A1-01',
    'latitude': -6.2,
    'longitude': 106.8,
  },
};
Json page(List<Json> data, {int page = 1, int limit = 20, int? total}) => {
  'data': data,
  'meta': {'page': page, 'limit': limit, 'total': total ?? data.length},
};

Future<Json> fixtures(Uri uri) async {
  switch (uri.path) {
    case '/api/v1/cemeteries':
      return page([
        cemetery,
      ], limit: int.parse(uri.queryParameters['limit'] ?? '20'));
    case '/api/v1/cemeteries/$cemeteryId':
      return {'data': detail, 'meta': {}};
    case '/api/v1/cemeteries/$cemeteryId/availability':
      return {
        'data': {
          'cemeteryId': cemeteryId,
          'blocks': [
            {
              'blockId': blockId,
              'available': 2,
              'reserved': 1,
              'occupied': 3,
              'restricted': 1,
              'inactive': 1,
            },
          ],
        },
        'meta': {},
      };
    case '/api/v1/blocks/$blockId/plots':
      return page([
        {
          'id': 'plot-1',
          'plotNumber': 'A1-01',
          'status': 'AVAILABLE',
          'version': 1,
          'latitude': -6.2,
          'longitude': 106.8,
        },
      ]);
    case '/api/v1/search/graves':
      return page(uri.queryParameters['q'] == 'missing' ? [] : [grave()]);
    case '/api/v1/graves/$graveId':
      return {'data': grave(), 'meta': {}};
    default:
      throw StateError('Unexpected URL: $uri');
  }
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('browse cemetery, five status counts and individual plots', (
    tester,
  ) async {
    await tester.pumpWidget(
      MainApp(
        apiUrl: baseUrl,
        api: ApiClient(baseUrl, load: fixtures),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Daftar TPU'), findsOneWidget);
    await tapVisible(tester, find.text('Demo Cemetery Campus'));
    for (final label in [
      'Tersedia: 2',
      'Direservasi: 1',
      'Terisi: 3',
      'Dibatasi: 1',
      'Tidak aktif: 1',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tapVisible(tester, find.text('Lihat petak A1'));
    expect(find.text('A1-01'), findsOneWidget);
    expect(find.text('Tersedia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search Siti, read grave detail, then show empty results', (
    tester,
  ) async {
    final requests = <Uri>[];
    final api = ApiClient(
      baseUrl,
      load: (uri) {
        requests.add(uri);
        return fixtures(uri);
      },
    );
    await tester.pumpWidget(MainApp(apiUrl: baseUrl, api: api));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Cari makam'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama almarhum'),
      'Siti',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Cari'));
    expect(requests.last.queryParameters['q'], 'Siti');
    await tapVisible(tester, find.text('Siti Demo'));
    expect(find.text('Tanggal pemakaman: 02/01/2025'), findsOneWidget);
    expect(find.text('Petak: A1-01'), findsOneWidget);
    expect(
      find.text('Lokasi perkiraan • koordinat demo sintetis'),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama almarhum'),
      'missing',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Cari'));
    expect(find.text('Tidak ada makam ditemukan.'), findsOneWidget);
  });

  testWidgets('loading, failure and retry recover the public list', (
    tester,
  ) async {
    final pending = Completer<Json>();
    var requests = 0;
    final api = ApiClient(
      baseUrl,
      load: (uri) {
        if (requests++ == 0) return pending.future;
        return fixtures(uri);
      },
    );
    await tester.pumpWidget(MainApp(apiUrl: baseUrl, api: api));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.completeError(const ApiException('Koneksi terputus.'));
    await tester.pumpAndSettle();
    expect(find.text('Koneksi terputus.'), findsOneWidget);
    await tapVisible(tester, find.text('Coba lagi'));
    expect(find.text('Demo Cemetery Campus'), findsOneWidget);
  });

  testWidgets('older search response cannot replace newer result', (
    tester,
  ) async {
    final old = Completer<Json>();
    final recent = Completer<Json>();
    final api = ApiClient(
      baseUrl,
      load: (uri) {
        if (uri.queryParameters['q'] == 'old') return old.future;
        if (uri.queryParameters['q'] == 'new') return recent.future;
        return fixtures(uri);
      },
    );
    await tester.pumpWidget(MaterialApp(home: SearchScreen(api: api)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama almarhum'),
      'old',
    );
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Cari'));
    await tester.tap(find.widgetWithText(FilledButton, 'Cari'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama almarhum'),
      'new',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Cari'));
    await tester.pump();
    recent.complete(page([grave('Baru Demo')]));
    await tester.pumpAndSettle();
    expect(find.text('Baru Demo'), findsOneWidget);
    old.complete(page([grave('Lama Demo')]));
    await tester.pumpAndSettle();
    expect(find.text('Baru Demo'), findsOneWidget);
    expect(find.text('Lama Demo'), findsNothing);
  });

  testWidgets(
    'pagination keeps submitted filters while form edits remain unsent',
    (tester) async {
      final requests = <Uri>[];
      final api = ApiClient(
        baseUrl,
        load: (uri) async {
          requests.add(uri);
          if (uri.path == '/api/v1/search/graves') {
            return page(
              [grave()],
              page: int.parse(uri.queryParameters['page']!),
              total: 21,
            );
          }
          return fixtures(uri);
        },
      );
      await tester.pumpWidget(MaterialApp(home: SearchScreen(api: api)));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Nama almarhum'),
        'Siti',
      );
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Cari'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Nama almarhum'),
        'not submitted',
      );
      await tapVisible(tester, find.byTooltip('Halaman berikutnya'));
      expect(requests.last.queryParameters['q'], 'Siti');
      expect(requests.last.queryParameters['page'], '2');
    },
  );

  testWidgets('cemetery filter resets block and ignores late block responses', (
    tester,
  ) async {
    final old = Completer<Json>();
    final other = {...cemetery, 'id': 'second', 'name': 'Second Cemetery'};
    final api = ApiClient(
      baseUrl,
      load: (uri) {
        if (uri.path == '/api/v1/cemeteries') {
          return Future.value(page([cemetery, other], limit: 100));
        }
        if (uri.path == '/api/v1/cemeteries/$cemeteryId') return old.future;
        if (uri.path == '/api/v1/cemeteries/second') {
          return Future.value({
            'data': {
              ...other,
              'zones': [
                {
                  'id': 'z2',
                  'name': 'Zone B',
                  'blocks': [
                    {'id': 'b2', 'name': 'Blok B2', 'code': 'B2'},
                  ],
                },
              ],
            },
            'meta': {},
          });
        }
        return fixtures(uri);
      },
    );
    await tester.pumpWidget(MaterialApp(home: SearchScreen(api: api)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo Cemetery Campus').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Second Cemetery').last);
    await tester.pumpAndSettle();
    old.complete({'data': detail, 'meta': {}});
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    expect(find.text('Blok B2'), findsOneWidget);
    expect(find.text('Blok A1'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
