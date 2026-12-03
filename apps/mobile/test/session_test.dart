import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cemetery/core/api.dart';
import 'package:smart_cemetery/core/session.dart';
import 'package:smart_cemetery/features/auth/session_screen.dart';

class RealHttp extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test(
    'native Auth transport persists rotated session, coalesces refresh and keeps offline owner',
    () async {
      await HttpOverrides.runWithHttpOverrides(() async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final origin = 'http://127.0.0.1:${server.port}';
        final gateway = AuthGateway(
          ApiClient(Uri.parse('$origin/api/v1')),
          origin,
          'public-local-test-key',
        );
        var refreshes = 0, logouts = 0, signups = 0;
        var invalidRefresh = false;
        server.listen((request) async {
          final body = await utf8.decoder.bind(request).join();
          Json result;
          if (request.uri.path == '/api/v1/me') {
            expect(
              request.headers.value('authorization'),
              startsWith('Bearer token-'),
            );
            result = {
              'data': {
                'id': 'owner-1',
                'email': 'user@example.test',
                'role': 'user',
                'assignments': [],
              },
              'meta': {},
            };
          } else {
            expect(request.headers.value('apikey'), 'public-local-test-key');
            if (request.uri.path.endsWith('signup')) {
              expect((jsonDecode(body) as Json).keys.toSet(), {
                'email',
                'password',
              });
              signups++;
              result = {
                'user': {'id': 'auth-1'},
              };
            } else if (request.uri.path.endsWith('logout')) {
              logouts++;
              result = {};
            } else {
              if (request.uri.queryParameters['grant_type'] ==
                  'refresh_token') {
                refreshes++;
                expect(
                  (jsonDecode(body) as Json)['refresh_token'],
                  startsWith('refresh-'),
                );
              }
              request.response.statusCode = invalidRefresh ? 401 : 200;
              result = invalidRefresh
                  ? {'error': 'invalid_grant'}
                  : {
                      'access_token': 'token-$refreshes',
                      'refresh_token': 'refresh-$refreshes',
                      'expires_in': 3600,
                    };
            }
          }
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode(result));
          await request.response.close();
        });
        final first = ProviderContainer(
          overrides: [authGatewayProvider.overrideWithValue(gateway)],
        );
        ProviderContainer? restored;
        try {
          expect(await first.read(sessionProvider.future), isNull);
          final controller = first.read(sessionProvider.notifier);
          await gateway.register('user@example.test', 'Password-1234');
          expect(signups, 1);
          await controller.login('user@example.test', 'Password-1234');
          expect(first.read(sessionProvider).value!.ownerId, 'owner-1');
          restored = ProviderContainer(
            overrides: [authGatewayProvider.overrideWithValue(gateway)],
          );
          expect(
            (await restored.read(sessionProvider.future))!.ownerId,
            'owner-1',
          );
          final active = restored.read(sessionProvider.notifier);
          expect(
            await Future.wait([
              active.accessToken(forceRefresh: true),
              active.accessToken(forceRefresh: true),
            ]),
            ['token-1', 'token-1'],
          );
          expect(refreshes, 1);
          expect((await gateway.restore())!.refreshToken, 'refresh-1');
          invalidRefresh = true;
          await expectLater(
            active.accessToken(forceRefresh: true),
            throwsA(isA<ApiException>()),
          );
          expect(restored.read(sessionProvider).value!.ownerId, 'owner-1');
          invalidRefresh = false;
          final other = AuthGateway(
            gateway.api,
            '$origin/other/',
            gateway.anonKey,
          );
          expect(await other.restore(), isNull);
          await active.logout();
          expect(await gateway.restore(), isNull);
          expect(restored.read(sessionProvider).value, isNull);
          expect(logouts, 1);
        } finally {
          first.dispose();
          restored?.dispose();
          await server.close(force: true);
        }
      }, RealHttp());
    },
  );

  test('late login cannot restore session after logout', () async {
    final gateway = DelayedGateway();
    final container = ProviderContainer(
      overrides: [authGatewayProvider.overrideWithValue(gateway)],
    );
    try {
      await container.read(sessionProvider.future);
      final controller = container.read(sessionProvider.notifier);
      final login = controller.login('user@example.test', 'Password-1234');
      await Future<void>.delayed(Duration.zero);
      await controller.logout();
      gateway.pending.complete({
        'access_token': 'token-old',
        'refresh_token': 'refresh-old',
        'expires_in': 3600,
      });
      await login;
      expect(await gateway.restore(), isNull);
      expect(container.read(sessionProvider).value, isNull);
    } finally {
      container.dispose();
    }
  });

  test('late refresh cannot resurrect account after logout', () async {
    final gateway = DelayedRefreshGateway();
    final container = ProviderContainer(
      overrides: [authGatewayProvider.overrideWithValue(gateway)],
    );
    try {
      await container.read(sessionProvider.future);
      final controller = container.read(sessionProvider.notifier);
      await controller.login('user@example.test', 'Password-1234');
      final refresh = controller.accessToken(forceRefresh: true);
      final rejected = expectLater(refresh, throwsA(isA<ApiException>()));
      await Future<void>.delayed(Duration.zero);
      await controller.logout();
      gateway.pending.complete({
        'access_token': 'token-late',
        'refresh_token': 'refresh-late',
        'expires_in': 3600,
      });
      await rejected;
      expect(await gateway.restore(), isNull);
      expect(container.read(sessionProvider).value, isNull);
    } finally {
      container.dispose();
    }
  });

  testWidgets('account screen validates, registers, logs in and logs out', (
    tester,
  ) async {
    final gateway = DemoGateway();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authGatewayProvider.overrideWithValue(gateway)],
        child: const MaterialApp(home: SessionScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Email tidak valid'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Email'),
      'user@example.test',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'Password-1234',
    );
    await tester.tap(find.text('Daftar akun'));
    await tester.pumpAndSettle();
    expect(find.textContaining('verifikasi email'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'Password-1234',
    );
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Role: user'), findsOneWidget);
    expect(find.text('user@example.test'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsOneWidget);
    expect(await gateway.restore(), isNull);
  });
}

class DemoGateway extends AuthGateway {
  DemoGateway()
    : super(
        ApiClient(Uri.parse('http://localhost/api/v1')),
        'http://localhost:54321',
        'test-public-key',
      );
  @override
  Future<void> register(String email, String password) async {
    validateCredentials(email, password);
  }

  @override
  Future<Json> login(String email, String password) async {
    validateCredentials(email, password);
    return {
      'access_token': 'token-1',
      'refresh_token': 'refresh-1',
      'expires_in': 3600,
    };
  }

  @override
  Future<Json> profile(String token) async => {
    'id': 'owner-1',
    'email': 'user@example.test',
    'role': 'user',
    'assignments': [],
  };
  @override
  Future<void> logout(String token) async {}
}

class DelayedGateway extends DemoGateway {
  final pending = Completer<Json>();
  @override
  Future<Json> login(String email, String password) => pending.future;
}

class DelayedRefreshGateway extends DemoGateway {
  final pending = Completer<Json>();
  @override
  Future<Json> refresh(String refreshToken) => pending.future;
}
