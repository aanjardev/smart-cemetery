import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/api.dart';
import 'core/session.dart';
import 'features/public/public_screens.dart';
export 'core/api.dart' show parseApiUrl;

void main() {
  const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000/api/v1',
  );
  runApp(MainApp(apiUrl: parseApiUrl(baseUrl)));
}

class MainApp extends StatelessWidget {
  const MainApp({super.key, required this.apiUrl, this.api});
  final Uri apiUrl;
  final ApiClient? api;

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [domainApiProvider.overrideWithValue(api ?? ApiClient(apiUrl))],
    child: MaterialApp(
      title: 'Smart Cemetery',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF245B48)),
        useMaterial3: true,
      ),
      home: HomeScreen(api: api ?? ApiClient(apiUrl)),
    ),
  );
}
