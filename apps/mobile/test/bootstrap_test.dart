import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cemetery/main.dart';

void main() {
  test('API URL validates origin and enforces HTTPS for release', () {
    expect(parseApiUrl('http://10.0.2.2:3000/api/v1').host, '10.0.2.2');
    expect(
      parseApiUrl('https://example.com/api/v1', release: true).scheme,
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
    'service check distinguishes readiness, failure, and invalid response',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final apiUrl = Uri.parse('http://127.0.0.1:${server.port}/api/v1');
      var statusCode = 200;
      var body = '{"status":"ready"}';
      server.listen((request) async {
        expect(request.uri.path, '/ready');
        request.response.statusCode = statusCode;
        request.response.write(body);
        await request.response.close();
      });
      try {
        expect(await checkService(apiUrl), isTrue);
        statusCode = 503;
        expect(await checkService(apiUrl), isFalse);
        statusCode = 200;
        body = 'invalid JSON';
        expect(await checkService(apiUrl), isFalse);
      } finally {
        await server.close(force: true);
      }
      expect(await checkService(apiUrl), isFalse);
    },
  );
}
