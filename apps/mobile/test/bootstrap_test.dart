import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cemetery/core/api.dart';

void main() {
  test('API URL validates origin, normalizes base path and enforces HTTPS', () {
    expect(parseApiUrl('http://10.0.2.2:3000/api/v1').path, '/api/v1/');
    expect(
      parseApiUrl('https://example.com/api/v1/', release: true).scheme,
      'https',
    );
    for (final value in [
      'relative',
      'ftp://example.com',
      'https://u:p@example.com',
      'https://example.com?token=secret',
      'https://example.com#fragment',
    ]) {
      expect(() => parseApiUrl(value), throwsFormatException);
    }
    expect(
      () => parseApiUrl('http://example.com', release: true),
      throwsFormatException,
    );
  });

  test(
    'native HTTP handles API path, typed responses, failures and invalid data',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final api = ApiClient(
        Uri.parse('http://127.0.0.1:${server.port}/api/v1'),
      );
      var statusCode = 200;
      var body = '{"data":[],"meta":{"page":1,"limit":20,"total":0}}';
      server.listen((request) async {
        expect(request.uri.path, '/api/v1/cemeteries');
        expect(request.uri.queryParameters['page'], '1');
        request.response.statusCode = statusCode;
        request.response.write(body);
        await request.response.close();
      });
      try {
        expect((await api.cemeteries()).total, 0);
        statusCode = 503;
        await expectLater(api.cemeteries(), throwsA(isA<ApiException>()));
        statusCode = 404;
        await expectLater(api.cemeteries(), throwsA(isA<ApiException>()));
        statusCode = 500;
        await expectLater(api.cemeteries(), throwsA(isA<ApiException>()));
        statusCode = 200;
        body = 'invalid JSON';
        await expectLater(api.cemeteries(), throwsA(isA<ApiException>()));
        body = '{"data":[],"meta":{"page":0,"limit":20,"total":0}}';
        await expectLater(api.cemeteries(), throwsA(isA<ApiException>()));
      } finally {
        await server.close(force: true);
      }
      await expectLater(api.cemeteries(), throwsA(isA<ApiException>()));
    },
  );
}
