// The date and layout maths of the calendar views, kept apart from the widgets so it can be tested.

/// One thing on the calendar: a booking (from /crm/calendar-events) or an open task / follow-up that is due then (read-only).
class CalItem {
  const CalItem({required this.id, required this.title, required this.start, required this.end, this.isTask = false, this.type = 'appointment', this.status = 'scheduled', this.location, this.contact, this.assignee, this.leadId, this.raw = const {}});
  final int id;
  final String title;
  final DateTime start, end;
  final bool isTask;
  final String type, status;
  final String? location, contact, assignee;
  final int? leadId;
  final Map<String, dynamic> raw;
}

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// The first day of the week that contains [d] ([weekStart] is a DateTime weekday: sunday = 7, monday = 1).
DateTime startOfWeek(DateTime d, {int weekStart = DateTime.sunday}) => dayOnly(d).subtract(Duration(days: (d.weekday - weekStart + 7) % 7));

/// The 42 days (six weeks) a month view shows: the month, padded with the neighbouring months' days.
List<DateTime> monthGrid(DateTime focus, {int weekStart = DateTime.sunday}) {
  final first = startOfWeek(DateTime(focus.year, focus.month, 1), weekStart: weekStart);
  return [for (var i = 0; i < 42; i++) DateTime(first.year, first.month, first.day + i)];
}

/// Does the item touch this calendar day? (A booking that runs past midnight shows on both days.)
bool touchesDay(CalItem i, DateTime day) {
  final s = dayOnly(day), e = s.add(const Duration(days: 1));
  return i.start.isBefore(e) && (i.end.isAfter(s) || i.start == s && i.end == s);
}

/// An item with the sub-column it sits in when it overlaps others (cols = how many sit side by side in its cluster).
class Placed {
  const Placed(this.item, this.col, this.cols);
  final CalItem item;
  final int col, cols;
}

/// Lays one day's items out side by side where they overlap in time, like Google Calendar: each cluster of overlapping items
/// shares the width equally.
List<Placed> placeOverlaps(List<CalItem> items) {
  final sorted = [...items]..sort((a, b) {
      final c = a.start.compareTo(b.start);
      return c != 0 ? c : b.end.compareTo(a.end);
    });
  final out = <Placed>[];
  var cluster = <(CalItem, int)>[];
  final colEnds = <DateTime>[];
  DateTime? clusterEnd;

  void flush() {
    final cols = colEnds.length;
    for (final (it, col) in cluster) {
      out.add(Placed(it, col, cols));
    }
    cluster = [];
    colEnds.clear();
    clusterEnd = null;
  }

  for (final it in sorted) {
    if (clusterEnd != null && !it.start.isBefore(clusterEnd!)) flush();
    var col = colEnds.indexWhere((end) => !it.start.isBefore(end));
    if (col == -1) {
      colEnds.add(it.end);
      col = colEnds.length - 1;
    } else {
      colEnds[col] = it.end;
    }
    cluster.add((it, col));
    if (clusterEnd == null || it.end.isAfter(clusterEnd!)) clusterEnd = it.end;
  }
  if (cluster.isNotEmpty) flush();
  return out;
}

/// The vertical span of an item inside one day's time grid, in hours from midnight (clipped to that day, at least [minHours] tall).
({double top, double height}) spanInDay(CalItem i, DateTime day, {double minHours = 0.45}) {
  final s = dayOnly(day);
  final e = s.add(const Duration(days: 1));
  final from = i.start.isBefore(s) ? s : i.start;
  final to = i.end.isAfter(e) ? e : i.end;
  final top = from.difference(s).inMinutes / 60;
  final h = to.difference(from).inMinutes / 60;
  return (top: top, height: h < minHours ? minHours : h);
}

/// The range to ask the server for, for each view (from, to — to is the end of the last day).
(DateTime, DateTime) rangeFor(String view, DateTime focus, {int weekStart = DateTime.sunday}) {
  switch (view) {
    case 'month':
      final g = monthGrid(focus, weekStart: weekStart);
      return (g.first, g.last.add(const Duration(hours: 23, minutes: 59, seconds: 59)));
    case 'week':
      final s = startOfWeek(focus, weekStart: weekStart);
      return (s, s.add(const Duration(days: 7)).subtract(const Duration(seconds: 1)));
    case 'day':
      final s = dayOnly(focus);
      return (s, s.add(const Duration(days: 1)).subtract(const Duration(seconds: 1)));
    default: // schedule: the next 60 days
      final s = dayOnly(focus);
      return (s, s.add(const Duration(days: 60)));
  }
}
