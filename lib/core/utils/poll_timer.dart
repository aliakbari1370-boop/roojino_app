import 'dart:async';

import 'package:flutter/widgets.dart';

/// تایمر دوره‌ای که وقتی اپ در پس‌زمینه است متوقف می‌شود و با برگشتن دوباره
/// (با یک بار تازه‌سازی) راه می‌افتد؛ تا سرور بی‌دلیل تحت فشار نباشد.
class PollTimer with WidgetsBindingObserver {
  PollTimer({required this.interval, required this.onTick}) {
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  final Duration interval;
  final void Function() onTick;
  Timer? _timer;

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => onTick());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _timer?.cancel();
      _timer = null;
    } else if (state == AppLifecycleState.resumed && _timer == null) {
      onTick();
      _start();
    }
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
  }
}
