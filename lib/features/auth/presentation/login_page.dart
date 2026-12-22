import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../data/auth_repository.dart';
import 'auth_providers.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _step2 = false;
  bool _busy = false;
  String? _error;
  String? _debug;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final p = AuthRepository.normalizePhone(_phone.text);
    if (!RegExp(r'^09\d{9}$').hasMatch(p)) {
      setState(() => _error = 'شماره موبایل باید مثل ۰۹۱۲۳۴۵۶۷۸۹ باشد.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final dbg = await ref.read(authRepositoryProvider).sendOtp(p);
      if (!mounted) return;
      setState(() {
        _step2 = true;
        _debug = dbg;
      });
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.from(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    final c = AuthRepository.normalizePhone(_code.text);
    if (!RegExp(r'^\d{5}$').hasMatch(c)) {
      setState(() => _error = 'کد باید ۵ رقم باشد.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await ref
          .read(authRepositoryProvider)
          .verifyOtp(_phone.text, c);
      ref.read(tokenProvider.notifier).state =
          ref.read(authRepositoryProvider).getToken();
      ref.read(userProvider.notifier).state = user;
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.from(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ورود به روژینو')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 20),
          const Icon(Icons.lock_outline, size: 56, color: AppColors.gold),
          const SizedBox(height: 16),
          Text(
            _step2 ? 'کد ارسال‌شده را وارد کنید' : 'شماره موبایل خود را وارد کنید',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 20),
          if (!_step2)
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                  labelText: 'موبایل', hintText: '09xxxxxxxxx',
                  border: OutlineInputBorder()),
            )
          else ...[
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              maxLength: 5,
              decoration: const InputDecoration(
                  labelText: 'کد ۵ رقمی', border: OutlineInputBorder()),
            ),
            if (_debug != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('کد تست: $_debug',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.gold)),
              ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.down)),
            ),
          FilledButton(
            onPressed: _busy ? null : (_step2 ? _verify : _send),
            child: _busy
                ? const SizedBox(
                    height: 18, width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_step2 ? 'ورود' : 'ارسال کد'),
          ),
          if (_step2)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _step2 = false;
                        _error = null;
                        _code.clear();
                      }),
              child: const Text('تغییر شماره'),
            ),
        ],
      ),
    );
  }
}
