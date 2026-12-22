import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/nav/shell_nav.dart';
import 'core/update/update_checker.dart';
import 'features/assistant/presentation/assistant_page.dart';
import 'features/cars/presentation/cars_list_page.dart';
import 'features/community/presentation/explore_page.dart';
import 'features/market/presentation/home_page.dart';
import 'features/market/presentation/markets_page.dart';
import 'features/settings/presentation/me_page.dart';

/// پوسته‌ی اصلی: BottomNav ۵ تبی. هر تب فقط بار اول که باز شد ساخته می‌شود
/// (برای سبک ماندن روی گوشی ضعیف) و بعد در IndexedStack زنده می‌ماند.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final Set<int> _built = {0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UpdateChecker.check(context);
    });
  }

  static const List<NavigationDestination> _dests = [
    NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded),
        label: 'خانه'),
    NavigationDestination(
        icon: Icon(Icons.candlestick_chart_outlined),
        selectedIcon: Icon(Icons.candlestick_chart),
        label: 'بازارها'),
    NavigationDestination(
        icon: Icon(Icons.groups_outlined),
        selectedIcon: Icon(Icons.groups),
        label: 'جامعه'),
    NavigationDestination(
        icon: Icon(Icons.smart_toy_outlined),
        selectedIcon: Icon(Icons.smart_toy),
        label: 'دستیار'),
    NavigationDestination(
        icon: Icon(Icons.directions_car_outlined),
        selectedIcon: Icon(Icons.directions_car),
        label: 'خودرو'),
    NavigationDestination(
        icon: Icon(Icons.person_outline),
        selectedIcon: Icon(Icons.person),
        label: 'من'),
  ];

  Widget _page(int i) {
    switch (i) {
      case 0:
        return const HomePage();
      case 1:
        return const MarketsPage();
      case 2:
        return const ExplorePage();
      case 3:
        return const AssistantPage();
      case 4:
        return const CarsListPage();
      default:
        return const MePage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = ref.watch(shellIndexProvider);
    _built.add(i);
    return PopScope(
      canPop: i == 0,
      onPopInvoked: (didPop) {
        if (!didPop && i != 0) ref.read(shellIndexProvider.notifier).state = 0;
      },
      child: Scaffold(
        body: IndexedStack(
          index: i,
          children: [
            for (var k = 0; k < _dests.length; k++)
              _built.contains(k) ? _page(k) : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: i,
          destinations: _dests,
          height: 66,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (v) =>
              ref.read(shellIndexProvider.notifier).state = v,
        ),
      ),
    );
  }
}
