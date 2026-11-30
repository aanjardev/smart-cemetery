import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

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
  return uri;
}

Future<bool> checkService(Uri apiUrl) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    return await (() async {
      final request = await client.getUrl(apiUrl.resolve('/ready'));
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      return response.statusCode == 200 &&
          (jsonDecode(body) as Map<String, dynamic>)['status'] == 'ready';
    })().timeout(const Duration(seconds: 8));
  } catch (_) {
    return false;
  } finally {
    client.close(force: true);
  }
}

void main() {
  const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000/api/v1',
  );
  runApp(MainApp(apiUrl: parseApiUrl(baseUrl)));
}

class MainApp extends StatefulWidget {
  const MainApp({super.key, required this.apiUrl});
  final Uri apiUrl;

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  bool _checking = false;
  String _status = 'Periksa koneksi sebelum mulai.';

  Future<void> _check() async {
    setState(() => _checking = true);
    final ready = await checkService(widget.apiUrl);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _status = ready
          ? 'Layanan tersedia.'
          : 'Layanan belum siap. Periksa koneksi dan coba lagi.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Cemetery',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF245B48)),
        useMaterial3: true,
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('Smart Cemetery')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Informasi TPU dan makam dalam satu tempat.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    liveRegion: true,
                    child: Text(_status, textAlign: TextAlign.center),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _checking ? null : _check,
                    child: Text(_checking ? 'Memeriksa…' : 'Periksa koneksi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
