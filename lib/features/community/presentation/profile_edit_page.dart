import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/rcard.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../social/presentation/auth_gate.dart';
import '../data/community_models.dart';
import '../data/community_repository.dart';
import 'community_providers.dart';
import 'community_widgets.dart';

/// ویرایش پروفایل: نام کاربری، بیو و حذف عکس. انتخاب عکس جدید از سایت انجام می‌شود
/// (پکیج انتخاب‌گر عکس در برنامه نیست و اضافه نشده).
class ProfileEditPage extends ConsumerWidget {
  const ProfileEditPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(tokenProvider);
    if (token == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('ویرایش پروفایل')),
        body: EmptyState('برای ویرایش پروفایل وارد شوید.',
            icon: Icons.person_outline,
            actionLabel: 'ورود',
            onAction: () => ensureLoggedIn(context, ref)),
      );
    }
    final res = ref.watch(myProfileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('ویرایش پروفایل')),
      body: res.when(
        loading: () => const DotsLoader(),
        error: (e, _) => ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(myProfileProvider),
        ),
        data: (me) => _EditForm(me: me),
      ),
    );
  }
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({required this.me});
  final MyProfile me;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> {
  late final TextEditingController _user =
      TextEditingController(text: widget.me.username ?? '');
  late final TextEditingController _bio = TextEditingController(text: widget.me.bio ?? '');
  bool _removeAvatar = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _site() async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse('https://roojino.com/account/profile'),
          mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) showMsg(context, 'باز کردن مرورگر ممکن نشد.');
  }

  Future<void> _save() async {
    final un = _user.text.trim().toLowerCase();
    if (un.isNotEmpty && !RegExp(r'^[a-z][a-z0-9_.]{2,23}$').hasMatch(un)) {
      setState(() => _error =
          'نام کاربری: ۳ تا ۲۴ نویسه‌ی انگلیسی کوچک، عدد، _ و .؛ با حرف شروع شود.');
      return;
    }
    if (_bio.text.trim().length > 160) {
      setState(() => _error = 'بیو حداکثر ۱۶۰ نویسه.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(communityRepositoryProvider).updateProfile(
            username: un,
            bio: _bio.text.trim(),
            removeAvatar: _removeAvatar,
          );
      ref.invalidate(myProfileProvider);
      if (!mounted) return;
      showMsg(context, 'پروفایل ذخیره شد.');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = ApiException.from(e).message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final me = widget.me;
    final avatar = CommunityAuthor(
      id: me.id,
      name: me.name,
      handle: me.handle,
      avatarUrl: _removeAvatar ? null : me.avatarUrl,
    );
    return ListView(padding: const EdgeInsets.all(12), children: [
      RCard(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          AuthorAvatar(author: avatar, radius: 44),
          const SizedBox(height: 10),
          if (me.avatarUrl != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.gold,
              title: const Text('حذف عکس پروفایل'),
              value: _removeAvatar,
              onChanged: (v) => setState(() => _removeAvatar = v),
            ),
          TextButton.icon(
            onPressed: _site,
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('تغییر عکس از سایت'),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      RCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('نام کاربری', style: AppText.bold(AppText.body, color: p.text)),
          const SizedBox(height: 6),
          TextField(
            controller: _user,
            textDirection: TextDirection.ltr,
            maxLength: 24,
            decoration: const InputDecoration(hintText: 'مثلاً gold_trader'),
          ),
          const SizedBox(height: 6),
          Text('بیو', style: AppText.bold(AppText.body, color: p.text)),
          const SizedBox(height: 6),
          TextField(
            controller: _bio,
            maxLines: 3,
            maxLength: 160,
            decoration: const InputDecoration(hintText: 'چند کلمه درباره‌ی خودتان'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: AppText.style(AppText.small, color: AppColors.down)),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('ذخیره'),
            ),
          ),
        ]),
      ),
    ]);
  }
}
