import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/session.dart';

class SessionScreen extends ConsumerStatefulWidget {
  const SessionScreen({super.key});
  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  final _email = TextEditingController(), _password = TextEditingController();
  bool _busy = false;
  String? _message;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, [String? success]) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
      if (mounted) {
        setState(() {
          _message = success;
          _password.clear();
        });
      }
    } catch (error) {
      if (mounted) setState(() => _message = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final controller = ref.read(sessionProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_message != null)
            Semantics(liveRegion: true, child: Text(_message!)),
          ...session.when(
            loading: () => [const Center(child: CircularProgressIndicator())],
            error: (error, _) => [
              Text(error.toString()),
              TextButton(
                onPressed: _busy ? null : () => _run(controller.logout),
                child: const Text('Keluar'),
              ),
            ],
            data: (value) => value == null
                ? [
                    const Text('Akses publik tetap tersedia tanpa login.'),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(labelText: 'Email'),
                      enabled: !_busy,
                      maxLength: 254,
                    ),
                    TextField(
                      controller: _password,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: const [AutofillHints.password],
                      decoration: const InputDecoration(labelText: 'Password'),
                      enabled: !_busy,
                      maxLength: 256,
                    ),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                              () =>
                                  controller.login(_email.text, _password.text),
                            ),
                      child: const Text('Login'),
                    ),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                              () => ref
                                  .read(authGatewayProvider)
                                  .register(_email.text.trim(), _password.text),
                              'Registrasi terkirim. Buka mail viewer lokal pada komputer, verifikasi email, lalu login.',
                            ),
                      child: const Text('Daftar akun'),
                    ),
                  ]
                : [
                    Text(value.profile['email'] as String),
                    Text('Role: ${value.profile['role']}'),
                    if (value.needsRefresh)
                      const Text(
                        'Session perlu diperbarui sebelum mengirim data. Login/refresh memerlukan koneksi lokal.',
                      ),
                    for (final assignment
                        in (value.profile['assignments'] as List? ?? []))
                      Text('Penugasan: ${assignment['name']}'),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _run(() async {
                              await controller.accessToken(forceRefresh: true);
                              await controller.reloadProfile();
                            }, 'Session diperbarui.'),
                      child: const Text('Perbarui session'),
                    ),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                              controller.logout,
                              'Session perangkat dihapus.',
                            ),
                      child: const Text('Keluar'),
                    ),
                  ],
          ),
          if (_busy)
            const LinearProgressIndicator(semanticsLabel: 'Memproses akun'),
        ],
      ),
    );
  }
}
