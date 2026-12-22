import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/assistant_models.dart';
import '../data/assistant_repository.dart';

class ChatMsg {
  const ChatMsg({
    required this.role,
    required this.text,
    this.cards = const [],
    this.failed = false,
    this.retryQ,
  });
  final String role; // user | bot
  final String text;
  final List<AsstCard> cards;
  final bool failed;
  final String? retryQ;
}

const List<String> kDefaultChips = [
  'قیمت دلار چند است؟',
  'حباب سکه',
  'بیشترین رشد امروز',
  'اخبار طلا',
  'تقویم اقتصادی این هفته',
];

final ctxProvider = StateProvider<String?>((ref) => null);
final asstLoadingProvider = StateProvider<bool>((ref) => false);
final asstChipsProvider =
    StateProvider<List<String>>((ref) => kDefaultChips);

class MessagesNotifier extends StateNotifier<List<ChatMsg>> {
  MessagesNotifier(this._ref)
      : super(const [
          ChatMsg(
              role: 'bot',
              text:
                  'سلام! من دستیار مالی روژینو هستم و فقط از داده‌های همین سایت پاسخ می‌دهم. بپرسید: «قیمت دلار؟»، «حباب سکه»، «اخبار طلا».'),
        ]);
  final Ref _ref;

  void clear() {
    _ref.read(ctxProvider.notifier).state = null;
    _ref.read(asstChipsProvider.notifier).state = kDefaultChips;
    state = const [
      ChatMsg(role: 'bot', text: 'گفتگو پاک شد. چه کمکی از من برمی‌آید؟'),
    ];
  }

  Future<void> send(String q) async {
    final text = q.trim();
    if (text.isEmpty || _ref.read(asstLoadingProvider)) return;
    state = [...state, ChatMsg(role: 'user', text: text)];
    _ref.read(asstLoadingProvider.notifier).state = true;
    final res = await _ref
        .read(assistantRepositoryProvider)
        .ask(text, _ref.read(ctxProvider));
    state = [
      ...state,
      ChatMsg(
          role: 'bot',
          text: res.answer.isEmpty ? 'پاسخی دریافت نشد.' : res.answer,
          cards: res.cards,
          failed: res.failed,
          retryQ: res.failed ? text : null),
    ];
    if (!res.offline) {
      _ref.read(ctxProvider.notifier).state = res.ctx;
    }
    _ref.read(asstChipsProvider.notifier).state =
        res.chips.isEmpty ? kDefaultChips : res.chips;
    _ref.read(asstLoadingProvider.notifier).state = false;
  }
}

final messagesProvider =
    StateNotifierProvider<MessagesNotifier, List<ChatMsg>>(
        (ref) => MessagesNotifier(ref));
