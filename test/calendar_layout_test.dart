import 'package:flutter_test/flutter_test.dart';
import 'package:unichat_mobile_app/features/crm_sales/presentation/pages/calendar_layout.dart';

CalItem _ev(int id, String s, String e) => CalItem(id: id, title: 'e$id', start: DateTime.parse(s), end: DateTime.parse(e));

void main() {
  test('weeks start on Sunday or Monday as asked', () {
    final wed = DateTime(2026, 12, 16); // a Wednesday
    expect(startOfWeek(wed), DateTime(2026, 12, 13)); // Sunday
    expect(startOfWeek(wed, weekStart: DateTime.monday), DateTime(2026, 12, 14));
    expect(startOfWeek(DateTime(2026, 12, 13)), DateTime(2026, 12, 13), reason: 'a Sunday is its own week start');
  });

  test('the month grid is six weeks, starts on the week of the 1st and covers the whole month', () {
    final g = monthGrid(DateTime(2026, 12, 18));
    expect(g.length, 42);
    expect(g.first, DateTime(2026, 11, 29)); // 1 Dec 2026 is a Tuesday, so the grid opens on Sunday 29 Nov
    expect(g.contains(DateTime(2026, 12, 31)), isTrue);
    expect(g.map((d) => d.weekday).take(7).toList(), [7, 1, 2, 3, 4, 5, 6]);
  });

  test('a booking that runs past midnight shows on both days, one that ends at midnight only on its own', () {
    final overnight = _ev(1, '2026-12-18 22:00', '2026-12-19 02:00');
    expect(touchesDay(overnight, DateTime(2026, 12, 18)), isTrue);
    expect(touchesDay(overnight, DateTime(2026, 12, 19)), isTrue);
    expect(touchesDay(overnight, DateTime(2026, 12, 20)), isFalse);
    final endsAtMidnight = _ev(2, '2026-12-18 20:00', '2026-12-19 00:00');
    expect(touchesDay(endsAtMidnight, DateTime(2026, 12, 19)), isFalse);
  });

  test('overlapping bookings sit side by side, separate ones keep the full width', () {
    final p = placeOverlaps([
      _ev(1, '2026-12-18 09:00', '2026-12-18 10:00'),
      _ev(2, '2026-12-18 09:30', '2026-12-18 10:30'), // overlaps 1
      _ev(3, '2026-12-18 09:45', '2026-12-18 11:00'), // overlaps 1 and 2
      _ev(4, '2026-12-18 13:00', '2026-12-18 14:00'), // alone
    ]);
    final by = {for (final x in p) x.item.id: x};
    expect(by[1]!.cols, 3);
    expect({by[1]!.col, by[2]!.col, by[3]!.col}, {0, 1, 2});
    expect(by[4]!.cols, 1);
    expect(by[4]!.col, 0);
  });

  test('a booking that starts when another ends is not an overlap', () {
    final p = placeOverlaps([_ev(1, '2026-12-18 09:00', '2026-12-18 10:00'), _ev(2, '2026-12-18 10:00', '2026-12-18 11:00')]);
    expect(p.every((x) => x.cols == 1 && x.col == 0), isTrue);
  });

  test('an item is placed in the time grid by its hours, clipped to the day and never too thin to tap', () {
    final day = DateTime(2026, 12, 18);
    final s = spanInDay(_ev(1, '2026-12-18 09:30', '2026-12-18 11:00'), day);
    expect(s.top, 9.5);
    expect(s.height, 1.5);
    final night = spanInDay(_ev(2, '2026-12-18 22:00', '2026-12-19 03:00'), day);
    expect(night.top, 22);
    expect(night.height, 2, reason: 'cut at midnight');
    final blip = spanInDay(_ev(3, '2026-12-18 12:00', '2026-12-18 12:05'), day);
    expect(blip.height, 0.45);
  });

  test('each view asks the server for exactly what it shows', () {
    final f = DateTime(2026, 12, 18);
    final m = rangeFor('month', f);
    expect(m.$1, DateTime(2026, 11, 29));
    expect(m.$2.isAfter(DateTime(2027, 1, 9)), isTrue);
    final w = rangeFor('week', f);
    expect(w.$1, DateTime(2026, 12, 13));
    expect(w.$2.day, 19);
    final d = rangeFor('day', f);
    expect(d.$1, DateTime(2026, 12, 18));
    expect(d.$2.day, 18);
    final sc = rangeFor('schedule', f);
    expect(sc.$2.difference(sc.$1).inDays, 60);
  });
}
