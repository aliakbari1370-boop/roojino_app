import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/calendar_repository.dart';

final calendarProvider = FutureProvider<CalendarResult>(
    (ref) => ref.read(calendarRepositoryProvider).fetchCalendar());
