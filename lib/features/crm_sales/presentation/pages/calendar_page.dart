// ignore_for_file: use_build_context_synchronously
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:unichat_mobile_app/core/api/contacts_api.dart';
import 'package:unichat_mobile_app/core/api/crm_api.dart';
import 'package:unichat_mobile_app/core/api/staff_api.dart';
import 'package:unichat_mobile_app/core/storage/local_storage.dart';
import 'package:unichat_mobile_app/features/crm_sales/presentation/pages/calendar_layout.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';

// ══════════════════════════ Calendar (Google Calendar style) ══════════════════════════
// Four ways to look at the same bookings: Schedule (a list by day), Day, Week (time grids) and Month. The header shows the month and opens a
// date picker; Today jumps back; swiping left / right moves a day, week or month. Bookings come from /crm/calendar-events with the visible
// range; open tasks and follow-ups due in that range show beside them (read-only: they are edited under Tasks) and company holidays are marked.

const _kViewKey = 'calendar_view';
const _views = [('schedule', 'Schedule', Icons.view_agenda_outlined), ('day', 'Day', Icons.calendar_view_day_outlined), ('week', 'Week', Icons.calendar_view_week_outlined), ('month', 'Month', Icons.calendar_view_month_outlined)];

Color _typeColor(CalItem i) {
  if (i.status == 'cancelled' || i.status == 'no_show') return const Color(0xFF94A3B8);
  if (i.isTask) return const Color(0xFF64748B);
  return switch (i.type) {
    'followup' => const Color(0xFFF59E0B),
    'callback' => const Color(0xFF10B981),
    'meeting' => const Color(0xFF8B5CF6),
    _ => const Color(0xFF3B82F6),
  };
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});
  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  String _view = 'schedule';
  DateTime _focus = dayOnly(DateTime.now());
  List<CalItem> _items = [];
  Map<String, String> _holidays = {};
  bool _loading = true, _canManageAll = false;
  int _me = 0;
  String? _error;
  int _seq = 0;
  final _fmtDay = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    final saved = LocalStorage.getString(_kViewKey);
    if (_views.any((v) => v.$1 == saved)) _view = saved!;
    _load();
  }

  // ── data ──
  DateTime? _parse(Object? v) => DateTime.tryParse('${v ?? ''}')?.toLocal();

  Future<void> _load({bool silent = false}) async {
    final mine = ++_seq;
    final (from, to) = rangeFor(_view, _focus);
    if (!silent && _items.isEmpty) setState(() => _loading = true);
    try {
      final res = await CrmApi.calendarEvents(query: {'from': _fmtDay.format(from), 'to': DateFormat('yyyy-MM-dd HH:mm:ss').format(to)});
      if (!mounted || mine != _seq) return;
      final items = <CalItem>[];
      for (final e in (res['events'] is List ? res['events'] as List : const []).whereType<Map>()) {
        final m = e.cast<String, dynamic>();
        final s = _parse(m['starts_at']);
        if (s == null) continue;
        final contact = m['contact'] is Map ? str((m['contact'] as Map)['name']) : '';
        items.add(CalItem(
          id: (m['id'] as num).toInt(), title: str(m['title'], '(no title)'), start: s, end: _parse(m['ends_at']) ?? s.add(const Duration(hours: 1)),
          type: str(m['type'], 'appointment'), status: str(m['status'], 'scheduled'), location: str(m['location']).isEmpty ? null : str(m['location']),
          contact: contact.isEmpty ? null : contact, assignee: m['assignee'] is Map ? str((m['assignee'] as Map)['name']) : null,
          leadId: (m['lead_id'] as num?)?.toInt(), raw: m,
        ));
      }
      for (final t in (res['tasks'] is List ? res['tasks'] as List : const []).whereType<Map>()) {
        final m = t.cast<String, dynamic>();
        final s = _parse(m['due_at']);
        if (s == null) continue;
        items.add(CalItem(id: (m['id'] as num).toInt(), title: str(m['title'], 'Task'), start: s, end: s.add(const Duration(minutes: 30)), isTask: true, type: str(m['type'], 'task'),
            assignee: m['assignee'] is Map ? str((m['assignee'] as Map)['name']) : null, leadId: (m['lead_id'] as num?)?.toInt(), raw: m));
      }
      final hol = <String, String>{
        for (final h in (res['holidays'] is List ? res['holidays'] as List : const []).whereType<Map>()) str(h['date']).substring(0, 10): str(h['name'], 'Holiday'),
      };
      setState(() {
        _items = items..sort((a, b) => a.start.compareTo(b.start));
        _holidays = hol;
        _canManageAll = res['can_manage_all'] == true;
        _me = (res['me'] as num?)?.toInt() ?? 0;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted && mine == _seq) setState(() { _error = apiErrorMessage(e); _loading = false; });
    }
  }

  List<CalItem> _on(DateTime day) => _items.where((i) => touchesDay(i, day)).toList();

  // ── navigation ──
  void _setView(String v) {
    if (v == _view) return;
    LocalStorage.setString(_kViewKey, v);
    setState(() => _view = v);
    _load();
  }

  void _goTo(DateTime d) {
    setState(() => _focus = dayOnly(d));
    _load();
  }

  void _move(int dir) {
    switch (_view) {
      case 'month':
        final last = DateTime(_focus.year, _focus.month + dir + 1, 0).day;
        _goTo(DateTime(_focus.year, _focus.month + dir, _focus.day > last ? last : _focus.day));
      case 'week':
        _goTo(_focus.add(Duration(days: 7 * dir)));
      case 'day':
        _goTo(_focus.add(Duration(days: dir)));
      default:
        _goTo(_focus.add(Duration(days: 30 * dir)));
    }
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(context: context, initialDate: _focus, firstDate: DateTime(DateTime.now().year - 3), lastDate: DateTime(DateTime.now().year + 3));
    if (d != null) _goTo(d);
  }

  String get _title => _view == 'day' ? DateFormat('EEE, d MMM').format(_focus) : DateFormat('MMMM yyyy').format(_focus);

  // ── build ──
  @override
  Widget build(BuildContext context) {
    final isToday = _focus == dayOnly(DateTime.now());
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: _pickDate,
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(mainAxisSize: MainAxisSize.min, children: [Flexible(child: Text(_title, overflow: TextOverflow.ellipsis)), const Icon(Icons.arrow_drop_down_rounded)])),
        ),
        actions: [
          if (!isToday) TextButton(onPressed: () => _goTo(DateTime.now()), child: const Text('Today')),
          PopupMenuButton<String>(
            tooltip: 'View',
            icon: Icon(_views.firstWhere((v) => v.$1 == _view).$3),
            initialValue: _view,
            onSelected: _setView,
            itemBuilder: (_) => [for (final v in _views) PopupMenuItem(value: v.$1, child: Row(children: [Icon(v.$3, size: 20, color: v.$1 == _view ? Theme.of(context).colorScheme.primary : null), const SizedBox(width: 12), Text(v.$2, style: TextStyle(fontWeight: v.$1 == _view ? FontWeight.w700 : null))]))],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(heroTag: null, tooltip: 'Book an event', onPressed: () => _book(), child: const Icon(Icons.add_rounded)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _items.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: _load, child: const Text('Retry'))]))
              : GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v < -350) _move(1);
                    if (v > 350) _move(-1);
                  },
                  child: switch (_view) {
                    'month' => _month(),
                    'week' => _timeGrid(List.generate(7, (i) => startOfWeek(_focus).add(Duration(days: i)))),
                    'day' => _timeGrid([_focus]),
                    _ => _schedule(),
                  },
                ),
    );
  }

  // ── pieces shared by the views ──
  String _range(CalItem i) {
    final t = DateFormat('h:mm a');
    return i.isTask ? 'Due ${t.format(i.start)}' : '${t.format(i.start)} – ${t.format(i.end)}';
  }

  Widget _tile(CalItem i) {
    final c = _typeColor(i);
    final off = i.status == 'cancelled' || i.status == 'no_show';
    return InkWell(
      onTap: () => _open(i),
      child: Container(
        margin: const EdgeInsets.fromLTRB(0, 3, 12, 3),
        decoration: BoxDecoration(color: i.isTask ? c.withValues(alpha: 0.08) : c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10), border: Border(left: BorderSide(color: c, width: 4))),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(i.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, decoration: off ? TextDecoration.lineThrough : null)),
              const SizedBox(height: 2),
              Text([_range(i), if (i.isTask) i.type else if (i.type.isNotEmpty) i.type, if (i.contact != null) i.contact!, if (i.location != null) i.location!].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: context.mutedColor)),
            ]),
          ),
          if (i.isTask) Icon(Icons.task_alt_rounded, size: 18, color: c) else if (i.status != 'scheduled') StatusPill(i.status),
        ]),
      ),
    );
  }

  Widget _dayHeader(DateTime d, {bool big = true}) {
    final today = d == dayOnly(DateTime.now());
    final c = Theme.of(context).colorScheme;
    return Column(children: [
      Text(DateFormat('EEE').format(d).toUpperCase(), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: today ? c.primary : context.mutedColor)),
      const SizedBox(height: 2),
      Container(
        width: big ? 34 : 28,
        height: big ? 34 : 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: today ? c.primary : null),
        child: Text('${d.day}', style: TextStyle(fontSize: big ? 17 : 14, fontWeight: FontWeight.w700, color: today ? c.onPrimary : (_holidays.containsKey(_fmtDay.format(d)) ? const Color(0xFFDC2626) : null))),
      ),
    ]);
  }

  // ── Schedule ──
  Widget _schedule() {
    final days = <DateTime>[];
    final (from, to) = rangeFor('schedule', _focus);
    for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1))) {
      if (_on(d).isNotEmpty || _holidays.containsKey(_fmtDay.format(d)) || d == dayOnly(DateTime.now())) days.add(d);
    }
    final empty = days.every((d) => _on(d).isEmpty && !_holidays.containsKey(_fmtDay.format(d)));
    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: ListView(padding: const EdgeInsets.fromLTRB(12, 6, 0, 96), children: [
        if (empty) Padding(padding: const EdgeInsets.symmetric(vertical: 70), child: Column(children: [Icon(Icons.event_available_outlined, size: 56, color: context.mutedColor), const SizedBox(height: 12), Text('Nothing scheduled in the next 60 days', style: TextStyle(color: context.mutedColor))])),
        for (final d in days)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 52, child: Padding(padding: const EdgeInsets.only(top: 4), child: _dayHeader(d, big: false))),
              Expanded(
                child: Column(children: [
                  if (_holidays[_fmtDay.format(d)] != null) Container(width: double.infinity, margin: const EdgeInsets.fromLTRB(0, 3, 12, 3), padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFDC2626).withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10)), child: Text('🎉 ${_holidays[_fmtDay.format(d)]}', style: const TextStyle(fontWeight: FontWeight.w600))),
                  for (final i in _on(d)) _tile(i),
                  if (_on(d).isEmpty && !_holidays.containsKey(_fmtDay.format(d))) Padding(padding: const EdgeInsets.fromLTRB(0, 10, 0, 6), child: Align(alignment: Alignment.centerLeft, child: Text('Nothing planned', style: TextStyle(color: context.mutedColor, fontSize: 12.5)))),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }

  // ── Month ──
  Widget _month() {
    final grid = monthGrid(_focus);
    final today = dayOnly(DateTime.now());
    final c = Theme.of(context).colorScheme;
    final selected = _on(_focus);
    return Column(children: [
      Row(children: [for (final d in grid.take(7)) Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Center(child: Text(DateFormat('EEE').format(d).toUpperCase(), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: context.mutedColor)))))]),
      Expanded(
        flex: 6,
        child: Column(children: [
          for (var w = 0; w < 6; w++)
            Expanded(
              child: Row(children: [
                for (var k = 0; k < 7; k++)
                  Expanded(
                    child: Builder(builder: (_) {
                      final d = grid[w * 7 + k];
                      final inMonth = d.month == _focus.month;
                      final isSel = d == _focus;
                      final isToday = d == today;
                      final events = _on(d);
                      final holiday = _holidays.containsKey(_fmtDay.format(d));
                      return InkWell(
                        onTap: () { if (d.month != _focus.month || d.year != _focus.year) { _goTo(d); } else { setState(() => _focus = d); } },
                        child: Container(
                          decoration: BoxDecoration(border: Border(top: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.4))), color: holiday ? const Color(0xFFDC2626).withValues(alpha: 0.06) : null),
                          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                          child: Column(children: [
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: isToday ? c.primary : (isSel ? c.primary.withValues(alpha: 0.18) : null)),
                              child: Text('${d.day}', style: TextStyle(fontSize: 12, fontWeight: isToday || isSel ? FontWeight.w800 : FontWeight.w500, color: isToday ? c.onPrimary : (!inMonth ? context.mutedColor.withValues(alpha: 0.5) : (holiday ? const Color(0xFFDC2626) : null)))),
                            ),
                            const SizedBox(height: 2),
                            for (final i in events.take(2))
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 1.5),
                                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                                decoration: BoxDecoration(color: _typeColor(i).withValues(alpha: inMonth ? 0.9 : 0.4), borderRadius: BorderRadius.circular(3)),
                                child: Text(i.title, maxLines: 1, overflow: TextOverflow.clip, style: const TextStyle(fontSize: 8.5, color: Colors.white, fontWeight: FontWeight.w600)),
                              ),
                            if (events.length > 2) Text('+${events.length - 2}', style: TextStyle(fontSize: 9, color: context.mutedColor, fontWeight: FontWeight.w700)),
                          ]),
                        ),
                      );
                    }),
                  ),
              ]),
            ),
        ]),
      ),
      const Divider(height: 1),
      Expanded(
        flex: 5,
        child: RefreshIndicator(
          onRefresh: () => _load(silent: true),
          child: ListView(padding: const EdgeInsets.fromLTRB(12, 8, 0, 96), children: [
            Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(DateFormat('EEEE, d MMMM').format(_focus), style: const TextStyle(fontWeight: FontWeight.w800))),
            if (_holidays[_fmtDay.format(_focus)] != null) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('🎉 ${_holidays[_fmtDay.format(_focus)]}', style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w600))),
            if (selected.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Text('Nothing planned. Tap + to book.', style: TextStyle(color: context.mutedColor))),
            for (final i in selected) _tile(i),
          ]),
        ),
      ),
    ]);
  }

  // ── Day and Week ──
  Widget _timeGrid(List<DateTime> days) {
    return _TimeGrid(
      key: ValueKey('${_view}_${days.first}'),
      days: days,
      itemsOf: _on,
      holidays: _holidays,
      colorOf: _typeColor,
      onItem: _open,
      onSlot: (start) => _book(start: start),
      onDay: (d) { setState(() => _view = 'day'); LocalStorage.setString(_kViewKey, 'day'); _goTo(d); },
      showDayHeader: days.length > 1,
      dayHeader: (d) => _dayHeader(d),
    );
  }

  // ── details and booking ──
  bool _isMine(CalItem i) => (i.raw['assigned_to'] as num?)?.toInt() == _me || (i.raw['created_by'] as num?)?.toInt() == _me;

  void _open(CalItem i) {
    final canAct = !i.isTask && i.status == 'scheduled' && (_canManageAll || _isMine(i));
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Container(width: 6, height: 40, decoration: BoxDecoration(color: _typeColor(i), borderRadius: BorderRadius.circular(3))), const SizedBox(width: 12), Expanded(child: Text(i.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)))]),
            const SizedBox(height: 12),
            _row(Icons.schedule_rounded, '${DateFormat('EEE, d MMM').format(i.start)} · ${_range(i)}'),
            _row(i.isTask ? Icons.task_alt_rounded : Icons.event_rounded, i.isTask ? 'Task / follow-up (edit it under Tasks)' : '${i.type[0].toUpperCase()}${i.type.substring(1)} · ${i.status.replaceAll('_', ' ')}'),
            if (i.location != null) _row(Icons.place_outlined, i.location!),
            if (i.contact != null) _row(Icons.person_outline_rounded, i.contact!),
            if (i.assignee != null && i.assignee!.isNotEmpty) _row(Icons.badge_outlined, i.assignee!),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (i.leadId != null) OutlinedButton.icon(onPressed: () { Navigator.pop(ctx); context.push('/lead-detail/${i.leadId}'); }, icon: const Icon(Icons.open_in_new_rounded, size: 18), label: const Text('Open lead')),
              if (canAct) FilledButton.icon(onPressed: () async { Navigator.pop(ctx); if (await runAction(context, () => CrmApi.completeCalendarEvent(i.id), success: 'Marked completed')) _load(silent: true); }, icon: const Icon(Icons.check_circle_outline_rounded, size: 18), label: const Text('Complete')),
              if (canAct) OutlinedButton.icon(onPressed: () async { Navigator.pop(ctx); if (await runAction(context, () => CrmApi.noShowCalendarEvent(i.id), success: 'Marked no-show')) _load(silent: true); }, icon: const Icon(Icons.person_off_outlined, size: 18), label: const Text('No-show')),
              if (canAct) OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  if (!await confirm(context, title: 'Cancel this event?', destructive: true, confirmLabel: 'Cancel event')) return;
                  if (await runAction(context, () => CrmApi.cancelCalendarEvent(i.id), success: 'Cancelled')) _load(silent: true);
                },
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text('Cancel'),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [Icon(icon, size: 19, color: context.mutedColor), const SizedBox(width: 12), Expanded(child: Text(text))]));

  Future<void> _book({DateTime? start}) async {
    List<Rec> contacts;
    List<Rec> staff;
    try {
      contacts = await ContactsApi.list(query: {'per_page': 100});
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
      return;
    }
    try {
      staff = await StaffApi.list(); // needs staff.view — without it the event is simply the person's own
    } catch (_) {
      staff = const [];
    }
    if (!mounted) return;
    final now = DateTime.now();
    final from = start ?? (_focus == dayOnly(now) ? DateTime(now.year, now.month, now.day, now.hour + 1) : DateTime(_focus.year, _focus.month, _focus.day, 10)); // the tapped slot, else the next hour today / 10:00 on the day shown
    final f = DateFormat('yyyy-MM-dd HH:mm');
    final data = <String, dynamic>{'type': 'appointment'};
    final ok = await showFormSheet(
      context,
      title: 'Book event',
      fields: (ctx) => [
        FText(label: 'Title', required: true, onSaved: (v) => data['title'] = v),
        FSelect<String>(label: 'Type', options: const ['appointment', 'followup', 'callback', 'meeting'], initial: 'appointment', onSaved: (v) => data['type'] = v ?? 'appointment'),
        FText(label: 'Starts (YYYY-MM-DD HH:mm)', required: true, initial: f.format(from), onSaved: (v) => data['starts_at'] = v),
        FText(label: 'Ends (YYYY-MM-DD HH:mm)', required: true, initial: f.format(from.add(const Duration(hours: 1))), onSaved: (v) => data['ends_at'] = v),
        FText(label: 'Location', onSaved: (v) => v.isEmpty ? null : data['location'] = v),
        if (contacts.isNotEmpty) FSelect<Rec>(label: 'Contact (optional)', options: contacts, labelOf: (c) => '${c['name'] ?? c['phone']}', onSaved: (c) => data['contact_id'] = c?['id']),
        if (staff.isNotEmpty) FSelect<Rec>(label: 'Assign to (optional)', options: staff, labelOf: (s) => str(s['name']), onSaved: (s) => data['assigned_to'] = s?['id']),
      ],
      onSubmit: () => CrmApi.addCalendarEvent(data: data),
    );
    if (ok) _load(silent: true);
  }
}

/// The hour-by-hour grid behind the Day and Week views: events and due tasks as blocks at their times (overlaps side by side), a red "now"
/// line, holidays in the day header. Tap a block to open it, tap an empty slot to book at that time, tap a day name to open that day.
class _TimeGrid extends StatefulWidget {
  const _TimeGrid({super.key, required this.days, required this.itemsOf, required this.holidays, required this.colorOf, required this.onItem, required this.onSlot, required this.onDay, required this.showDayHeader, required this.dayHeader});
  final List<DateTime> days;
  final List<CalItem> Function(DateTime) itemsOf;
  final Map<String, String> holidays;
  final Color Function(CalItem) colorOf;
  final void Function(CalItem) onItem;
  final void Function(DateTime) onSlot;
  final void Function(DateTime) onDay;
  final bool showDayHeader;
  final Widget Function(DateTime) dayHeader;

  @override
  State<_TimeGrid> createState() => _TimeGridState();
}

class _TimeGridState extends State<_TimeGrid> {
  static const _hourH = 60.0, _gutter = 46.0;
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final showsToday = widget.days.any((d) => d == dayOnly(now));
    _scroll = ScrollController(initialScrollOffset: ((showsToday ? now.hour - 1 : 7).clamp(0, 18)) * _hourH);   // open at about the current hour (today) or 7 am
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = Theme.of(context).dividerColor.withValues(alpha: 0.5);
    final fmt = DateFormat('yyyy-MM-dd');
    final now = DateTime.now();
    return LayoutBuilder(builder: (context, box) {
      final colW = (box.maxWidth - _gutter) / widget.days.length;
      return Column(children: [
        if (widget.showDayHeader)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            child: Row(children: [
              const SizedBox(width: _gutter),
              for (final d in widget.days)
                SizedBox(
                  width: colW,
                  child: InkWell(onTap: () => widget.onDay(d), child: Column(children: [widget.dayHeader(d), if (widget.holidays[fmt.format(d)] != null) Text(widget.holidays[fmt.format(d)]!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8.5, color: Color(0xFFDC2626), fontWeight: FontWeight.w600))])),
                ),
            ]),
          )
        else if (widget.holidays[fmt.format(widget.days.first)] != null)
          Container(width: double.infinity, color: const Color(0xFFDC2626).withValues(alpha: 0.08), padding: const EdgeInsets.all(8), child: Text('🎉 ${widget.holidays[fmt.format(widget.days.first)]}', style: const TextStyle(fontWeight: FontWeight.w600))),
        Divider(height: 1, color: line),
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            child: SizedBox(
              height: 24 * _hourH + 20,
              child: Stack(children: [
                for (var h = 0; h <= 24; h++) ...[
                  Positioned(top: h * _hourH + 10, left: _gutter, right: 0, child: Divider(height: 1, color: line)),
                  if (h < 24 && h > 0) Positioned(top: h * _hourH + 10 - 7, left: 4, width: _gutter - 8, child: Text(DateFormat('h a').format(DateTime(2000, 1, 1, h)), textAlign: TextAlign.right, style: TextStyle(fontSize: 10, color: context.mutedColor))),
                ],
                for (var i = 0; i < widget.days.length; i++) Positioned(top: 10, bottom: 10, left: _gutter + i * colW, child: VerticalDivider(width: 1, color: line)),
                // empty slot → book there (30-minute steps)
                Positioned.fill(
                  left: _gutter,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTapUp: (t) {
                      final col = (t.localPosition.dx / colW).floor().clamp(0, widget.days.length - 1);
                      final hours = ((t.localPosition.dy - 10) / _hourH).clamp(0, 23.99);
                      final d = widget.days[col];
                      widget.onSlot(DateTime(d.year, d.month, d.day, hours.floor(), hours - hours.floor() >= 0.5 ? 30 : 0));
                    },
                  ),
                ),
                for (var i = 0; i < widget.days.length; i++)
                  for (final p in placeOverlaps(widget.itemsOf(widget.days[i])))
                    Builder(builder: (_) {
                      final s = spanInDay(p.item, widget.days[i]);
                      final w = colW / p.cols;
                      final c = widget.colorOf(p.item);
                      final off = p.item.status == 'cancelled' || p.item.status == 'no_show';
                      return Positioned(
                        left: _gutter + i * colW + p.col * w + 1,
                        width: w - 2,
                        top: s.top * _hourH + 10,
                        height: s.height * _hourH - 1,
                        child: GestureDetector(
                          onTap: () => widget.onItem(p.item),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(color: p.item.isTask ? c.withValues(alpha: 0.15) : c.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(6), border: p.item.isTask ? Border.all(color: c) : null),
                            child: Text(p.item.title, maxLines: ((s.height * _hourH - 6) / 13).floor().clamp(1, 6), overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: p.item.isTask ? c : Colors.white, decoration: off ? TextDecoration.lineThrough : null)),
                          ),
                        ),
                      );
                    }),
                // now
                for (var i = 0; i < widget.days.length; i++)
                  if (widget.days[i] == dayOnly(now))
                    Positioned(
                      top: (now.hour + now.minute / 60) * _hourH + 10 - 4,
                      left: _gutter + i * colW - 4,
                      width: colW + 4,
                      child: Row(children: [Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFEA4335), shape: BoxShape.circle)), Expanded(child: Container(height: 1.5, color: const Color(0xFFEA4335)))]),
                    ),
              ]),
            ),
          ),
        ),
      ]);
    });
  }
}
