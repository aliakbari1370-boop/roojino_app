import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/login_page.dart';

/// اگر کاربر وارد نشده باشد صفحه‌ی ورود را باز می‌کند؛ true یعنی حالا وارد است.
Future<bool> ensureLoggedIn(BuildContext context, WidgetRef ref) async {
  if (ref.read(tokenProvider) != null) return true;
  await Navigator.of(context)
      .push<bool>(MaterialPageRoute<bool>(builder: (_) => const LoginPage()));
  return ref.read(tokenProvider) != null;
}

void showMsg(BuildContext context, String text) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
