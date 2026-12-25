// ignore_for_file: use_build_context_synchronously
import 'package:unichat_mobile_app/core/utils/dial.dart';
import 'package:unichat_mobile_app/core/widgets/brand_icons.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unichat_mobile_app/core/permissions/permission_guard.dart';
import 'package:unichat_mobile_app/features/leads/lead_stage.dart';
import 'package:unichat_mobile_app/features/leads/presentation/widgets/lead_detail_tabs.dart';
import 'package:unichat_mobile_app/features/leads/presentation/widgets/lead_form_fields.dart';
import 'package:unichat_mobile_app/features/leads/presentation/widgets/lead_installments.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unichat_mobile_app/core/api/leads_api.dart';
import 'package:unichat_mobile_app/core/api/contacts_api.dart';
import 'package:unichat_mobile_app/core/api/staff_api.dart';

// Riverpod 3 re-requests a failed call again and again. A 403 / 404 ("not your lead", "not found") will never succeed on retry, so stop at once.
Duration? _retryUnless4xx(int count, Object error) {
  if (error is DioException) {
    final c = error.response?.statusCode ?? 0;
    if (c >= 400 && c < 500) return null;
  }
  return count >= 3 ? null : Duration(seconds: 1 << count);
}

final _leadProvider = FutureProvider.family<Rec, int>(
  (ref, id) => LeadsApi.get(id),
  retry: _retryUnless4xx,
);
final _leadActivitiesProvider = FutureProvider.family<List<Rec>, int>(
  (ref, id) => LeadsApi.activities(id),
  retry: _retryUnless4xx,
);
final _leadEventsProvider = FutureProvider.family<List<Rec>, int>(
  (ref, id) async => _rows(await LeadsApi.events(id), 'events'),
  retry: _retryUnless4xx,
);

// these two endpoints answer {notes:[…]} / {events:[…]}, which the generic list helper does not unwrap
List<Rec> _rows(Rec body, String key) =>
    ((body[key] as List?) ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();

class LeadDetailPage extends ConsumerWidget {
  const LeadDetailPage({super.key, required this.id});
  final int id;

  void _refresh(WidgetRef ref) {
    ref.invalidate(_leadProvider(id));
    ref.invalidate(_leadActivitiesProvider(id));
    ref.invalidate(_leadEventsProvider(id));
  }

  // ── design tokens (Sales app · Lead detail mockup) ──
  static const _ink = Color(0xFF16151F);
  static const _muted = Color(0xFF5B5A6B);
  static const _header = Color(0xFF231F5C);
  static const _headerBtn = Color(0xFF34307A);
  static const _teal = Color(0xFF2F7D73);
  static const _stages = ['new', 'contacted', 'follow_up', 'enrolled', 'lost'];

  String _money(Object? v) {
    final n = num.tryParse('${v ?? ''}');
    if (n == null || n == 0) return '';
    final t = n.round().toString();
    final head = t.length > 3 ? t.substring(0, t.length - 3) : '';
    final tail = t.length > 3 ? t.substring(t.length - 3) : t;
    return '₹${head.isEmpty ? '' : '${head.replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+$)'), (m) => '${m[1]},')},'}$tail';
  }

  Widget _circleBtn(IconData icon, VoidCallback? onTap) => Material(
        color: _headerBtn,
        shape: const CircleBorder(),
        child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: SizedBox(width: 44, height: 44, child: Icon(icon, color: Colors.white, size: 20))),
      );

  Widget _chip(Widget child, Color bg) => Container(height: 32, padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)), alignment: Alignment.center, child: child);

  Widget _action(IconData icon, String label, Color bg, Color fg, VoidCallback onTap, {Widget? image}) => Expanded(
        child: InkWell(
          onTap: onTap,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            image != null ? SizedBox(width: 44, height: 44, child: Padding(padding: const EdgeInsets.all(1), child: image)) : Container(width: 44, height: 44, decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: Icon(icon, size: 18, color: fg)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 11, color: _ink)),
          ]),
        ),
      );

  /// Calls and notes logged on the lead + its event feed, newest first, as one timeline.
  List<({DateTime at, String title, String desc, String meta, Color color})> _timeline(List<Rec> acts, List<Rec> events) {
    final out = <({DateTime at, String title, String desc, String meta, Color color})>[];
    for (final a in acts) {
      final at = DateTime.tryParse('${a['happened_at'] ?? a['created_at'] ?? ''}')?.toLocal() ?? DateTime.fromMillisecondsSinceEpoch(0);
      final kind = str(a['kind']);
      out.add((
        at: at,
        title: [if (kind.isNotEmpty) kind[0].toUpperCase() + kind.substring(1), if (str(a['outcome']).isNotEmpty) str(a['outcome']).replaceAll('_', ' ')].join(' · '),
        desc: str(a['notes']),
        meta: '${when(a['happened_at'] ?? a['created_at'])}${str(a['by']).isEmpty ? '' : ' · ${a['by']}'}',
        color: kind == 'call' ? _teal : kind == 'message' ? const Color(0xFF25A35A) : const Color(0xFF3F37A8),
      ));
    }
    for (final e in events) {
      final at = DateTime.tryParse('${e['created_at'] ?? ''}')?.toLocal() ?? DateTime.fromMillisecondsSinceEpoch(0);
      final p = e['payload'] is Map ? (e['payload'] as Map) : const {};
      final name = str(e['event']).replaceAll('_', ' ');
      final bits = [
        if (p['from'] != null && p['to'] != null) '${p['from']} → ${p['to']}',
        if (p['content'] != null) '${p['content']}',
        if (p['reason'] != null && '${p['reason']}'.isNotEmpty) 'Reason: ${p['reason']}',
      ];
      out.add((
        at: at,
        title: name.isEmpty ? 'Update' : name[0].toUpperCase() + name.substring(1),
        desc: bits.join('; '),
        meta: '${when(e['created_at'])}${e['user'] is Map ? ' · ${(e['user'] as Map)['name']}' : ' · system'}',
        color: str(e['event']).contains('assign') ? const Color(0xFFB54708) : const Color(0xFF3F37A8),
      ));
    }
    out.sort((x, y) => y.at.compareTo(x.at));
    return out;
  }

  Widget _timelineView(BuildContext context, WidgetRef ref) {
    final acts = ref.watch(_leadActivitiesProvider(id));
    final evs = ref.watch(_leadEventsProvider(id));
    final err = acts.error ?? evs.error;
    final loading = acts.isLoading && evs.isLoading;
    final rows = _timeline(acts.value ?? const [], evs.value ?? const []);
    return RefreshIndicator(
      onRefresh: () async {
        _refresh(ref);
        await ref.read(_leadActivitiesProvider(id).future).catchError((_) => <Rec>[]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        children: [
          if (loading)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
          else if (rows.isEmpty)
            Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(err != null ? apiErrorMessage(err) : 'Nothing has happened on this lead yet.', style: const TextStyle(color: _muted))))
          else
            for (var i = 0; i < rows.length; i++)
              IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SizedBox(
                    width: 14,
                    child: Column(children: [
                      Container(width: 10, height: 10, margin: const EdgeInsets.only(top: 4), decoration: BoxDecoration(color: rows[i].color, shape: BoxShape.circle)),
                      if (i != rows.length - 1) Expanded(child: Container(width: 2, color: const Color(0xFFDCDDE6))),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(rows[i].title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _ink)),
                        if (rows[i].desc.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(rows[i].desc, style: const TextStyle(fontSize: 12, color: _muted))),
                        Padding(padding: const EdgeInsets.only(top: 2), child: Text(rows[i].meta, style: const TextStyle(fontSize: 11, color: Color(0xFF6E6D7C)))),
                      ]),
                    ),
                  ),
                ]),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_leadProvider(id));
    final raw = async.value;
    final lead = raw == null ? null : (raw['lead'] as Map<String, dynamic>? ?? raw);
    final contact = lead?['contact'] is Map ? (lead!['contact'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    final phone = str(contact['phone']);
    final stage = lead == null ? 'new' : str(lead['stage'] ?? lead['status'], 'new');
    final priority = lead == null ? '' : str(lead['priority']);
    final hot = priority == 'high' || priority == 'urgent';
    final deal = lead == null ? '' : _money(lead['sale_value']);
    final source = lead == null ? '' : (str(lead['origin_label']).isNotEmpty ? str(lead['origin_label']) : str(lead['source']).replaceAll('_', ' '));
    final assignee = lead?['assigned_to'] is Map ? str((lead!['assigned_to'] as Map)['name']) : str(lead?['assigned_name']);
    final nextAt = DateTime.tryParse('${lead?['next_follow_up_at'] ?? lead?['next_followup_at'] ?? ''}')?.toLocal();
    final subtitle = [if (phone.isNotEmpty) phone, if (source.isNotEmpty) source, if (assignee.isNotEmpty) 'assigned to $assignee'].join(' · ');

    return DefaultTabController(
      length: 4,
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: const Color(0xFFF4F5F8),
          body: Column(children: [
            // ── dark header: back / menu, name, subtitle, stage · deal · priority chips ──
            Container(
              color: _header,
              padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 8, 16, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  _circleBtn(Icons.chevron_left_rounded, () => Navigator.of(context).maybePop()),
                  PopupMenuButton<String>(
                    enabled: lead != null,
                    position: PopupMenuPosition.under,
                    onSelected: (v) async {
                      switch (v) {
                        case 'star':
                          final on = raw?['starred'] == true;
                          final ok = await runAction(context, () => LeadsApi.setStar(id, data: {'starred': !on}), success: on ? 'Star removed' : 'Starred');
                          if (ok) ref.invalidate(_leadProvider(id));
                        case 'log':
                          _logActivity(context, ref);
                        case 'edit':
                          _editCategory(context, ref, lead!);
                        case 'assign':
                          _assign(context, ref);
                        case 'delete':
                          if (!await confirm(context, title: 'Delete lead?', destructive: true, confirmLabel: 'Delete')) return;
                          final ok = await runAction(context, () => LeadsApi.remove(id), success: 'Deleted');
                          if (ok && context.mounted) Navigator.of(context).pop();
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'star', child: Text(raw?['starred'] == true ? 'Remove star' : 'Star this lead')),
                      const PopupMenuItem(value: 'log', child: Text('Log activity')),
                      const PopupMenuItem(value: 'edit', child: Text('Edit lead')),
                      if (PermissionGuard.can('staff.view')) const PopupMenuItem(value: 'assign', child: Text('Assign / transfer')),
                      if (PermissionGuard.can('leads.manage')) const PopupMenuItem(value: 'delete', child: Text('Delete lead')),
                    ],
                    child: Container(width: 44, height: 44, decoration: const BoxDecoration(color: _headerBtn, shape: BoxShape.circle), child: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 20)),
                  ),
                ]),
                const SizedBox(height: 12),
                Text(lead == null ? 'Lead' : str(contact['name'], phone.isEmpty ? 'Lead' : phone), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                if (subtitle.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFC9C6F0), fontSize: 13))),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  PopupMenuButton<String>(
                    enabled: lead != null,
                    position: PopupMenuPosition.under,
                    onSelected: (v) => _changeStage(context, ref, lead!, v),
                    itemBuilder: (_) => [for (final st in _stages) PopupMenuItem(value: st, child: Text(stageLabel(st)))],
                    child: _chip(Text('${stageLabel(stage)} ▾', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _header)), Colors.white),
                  ),
                  if (lead != null)
                    _chip(Text(str((lead['listing'] as Map?)?['title']).isEmpty ? '+ Add product' : '🎓 ${str((lead['listing'] as Map?)?['title'])}', style: const TextStyle(fontSize: 12, color: Colors.white)), _headerBtn),
                  if (deal.isNotEmpty) _chip(Text('$deal deal', style: const TextStyle(fontSize: 12, color: Colors.white)), _headerBtn),
                  if (priority.isNotEmpty)
                    _chip(Text(hot ? 'Hot' : priority[0].toUpperCase() + priority.substring(1), style: TextStyle(fontSize: 12, color: hot ? const Color(0xFFFFD7D2) : Colors.white)), hot ? const Color(0xFF5C2A2A) : _headerBtn),
                ]),
              ]),
            ),
            // ── five quick actions ──
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: Row(children: [
                _action(Icons.call_outlined, 'Call', const Color(0xFFE8F3F1), _teal, () => phone.isEmpty ? ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No phone number on this lead.'))) : launchUrl(Uri.parse(dialUrl(phone))), image: const CallBrandIcon()),
                _action(Icons.chat_bubble_outline_rounded, 'WhatsApp', const Color(0xFF25A35A), Colors.white, () => DefaultTabController.of(context).animateTo(2), image: const WhatsAppBrandIcon()),
                _action(Icons.edit_outlined, 'Note', const Color(0xFFECEBFB), const Color(0xFF3F37A8), () => _addNote(context, ref)),
                _action(Icons.schedule_rounded, 'Follow-up', const Color(0xFFFFF4E5), const Color(0xFF93370D), () => _logActivity(context, ref)),
                _action(Icons.swap_horiz_rounded, 'Transfer', const Color(0xFFF1F2F6), _ink, () => PermissionGuard.can('staff.view') ? _assign(context, ref) : ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You can\'t transfer leads.')))),
              ]),
            ),
            const Divider(height: 1, color: Color(0xFFE4E5EC)),
            Expanded(
              child: async.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text(apiErrorMessage(e))),
                data: (_) => Column(children: [
                  if (nextAt != null)
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFFFFF4E5), borderRadius: BorderRadius.circular(12)),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                              nextAt.isBefore(DateTime.now()) ? 'Next follow-up · overdue ${DateTime.now().difference(nextAt).inDays} days' : 'Next follow-up · ${when(nextAt.toIso8601String())}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF93370D)),
                            ),
                            Text(str(lead?['next_follow_up_note'], 'Follow-up'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink)),
                          ]),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF93370D), minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          onPressed: () => _logActivity(context, ref),
                          child: const Text('Reschedule', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                      ]),
                    ),
                  // segmented tabs
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: const Color(0xFFE9EAF0), borderRadius: BorderRadius.circular(10)),
                    child: TabBar(
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                      labelColor: _ink,
                      unselectedLabelColor: _muted,
                      labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      unselectedLabelStyle: const TextStyle(fontSize: 13),
                      splashBorderRadius: BorderRadius.circular(8),
                      tabs: const [Tab(height: 34, text: 'Timeline'), Tab(height: 34, text: 'Details'), Tab(height: 34, text: 'Chat'), Tab(height: 34, text: 'Installments')],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(children: [
                      _timelineView(context, ref),
                      _DetailsTab(
                        pages: {
                          'Contact': () => RefreshIndicator(
                                onRefresh: () async {
                                  _refresh(ref);
                                  await ref.read(_leadProvider(id).future);
                                },
                                child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(16), children: [
                                  LeadContactCard(leadId: id, lead: lead!, onChanged: () => _refresh(ref)),
                                  LeadPipelineCard(stage: stage, onStage: (v) => _changeStage(context, ref, lead, v)),
                                ]),
                              ),
                          'Info': () => LeadInfoTab(lead: lead!, onEdit: () => _editCategory(context, ref, lead), onContactChanged: () => _refresh(ref)),
                          'Staff': () => LeadStaffTab(
                                lead: lead!,
                                onAssign: () => _assign(context, ref),
                                onClaim: () async {
                                  final ok = await runAction(context, () => LeadsApi.claim(id), success: 'Assigned to you');
                                  if (ok) _refresh(ref);
                                },
                              ),
                          'Referred by': () => LeadReferredTab(leadId: id, lead: lead!, onChanged: () => _refresh(ref)),
                          'Category': () => LeadCategoryTab(key: ValueKey('cat-${lead!['updated_at'] ?? ''}'), leadId: id, lead: lead, onChanged: () => ref.invalidate(_leadProvider(id))),
                          'Campaigns': () => LeadCampaignsTab(leadId: id),
                        },
                      ),
                      LeadChatTab(leadId: id, lead: lead!),
                      LeadInstallmentsTab(leadId: id, saleValue: lead['sale_value']),
                    ]),
                  ),
                ]),
              ),
            ),
            // ── bottom bar ──
            Container(
              decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFE4E5EC)))),
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: _ink, side: const BorderSide(color: Color(0xFFD8D9E3)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: lead == null || stage == 'enrolled' ? null : () => _changeStage(context, ref, lead, 'enrolled'),
                    child: Text(stage == 'enrolled' ? 'Won' : 'Mark won', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: _teal, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: lead == null ? null : () => _logActivity(context, ref),
                    child: const Text('Log call outcome', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  /// Move the lead to another stage. Closing as Lost, reopening a closed lead, or changing a closed lead's outcome needs a reason;
  /// converting asks for an optional note and then offers to set up the installment plan.
  Future<void> _changeStage(BuildContext context, WidgetRef ref, Rec lead, String v) async {
    final stage = str(lead['stage'] ?? lead['status'], 'new');
    if (v == stage) return;
    final closed = stage == 'enrolled' || stage == 'lost';
    final needs = v == 'lost' || closed;
    final data = <String, dynamic>{'stage': v};
    if (needs || v == 'enrolled') {
      final reason = await _askReason(context, needs);
      if (reason == null) return;
      if (reason.isNotEmpty) data['reason'] = reason;
    }
    final ok = await runAction(context, () => LeadsApi.update(id, data: data), success: 'Stage updated');
    if (ok) _refresh(ref);
    if (ok && v == 'enrolled' && context.mounted) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Paying in installments?'),
          content: const Text('Set up when each installment is due and how much, so it can be followed up and counted correctly.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Set up installments')),
          ],
        ),
      );
      if (go == true && context.mounted) {
        final fresh = await LeadsApi.get(id).catchError((_) => <String, dynamic>{});
        final l = fresh['lead'] as Map<String, dynamic>? ?? fresh;
        await showInstallmentPlanSetup(context, id, l['sale_value'] ?? lead['sale_value']);
        _refresh(ref);
      }
    }
  }

  /// A reason for the stage change; null = cancelled, '' = skipped (only when [required] is false).
  Future<String?> _askReason(BuildContext context, bool required) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(required ? 'Reason' : 'Add a note (optional)'),
          content: TextField(controller: c, autofocus: true, maxLines: 3, maxLength: 500, onChanged: (_) => set(() {}), decoration: const InputDecoration(hintText: 'Why is this changing?')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(
              onPressed: required && c.text.trim().isEmpty ? null : () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
  }

  /// Log a call / message / meeting, with its outcome and an optional next follow-up.
  Future<void> _logActivity(BuildContext context, WidgetRef ref) async {
    final data = <String, dynamic>{};
    DateTime? next;
    final ok = await showFormSheet(
      context,
      title: 'Log activity',
      submitLabel: 'Save',
      fields: (ctx) => [
        FSelect<String>(label: 'Type', options: const ['call', 'message', 'meeting', 'visit', 'other'], initial: 'call', labelOf: (v) => v[0].toUpperCase() + v.substring(1), onSaved: (v) => data['kind'] = v ?? 'call'),
        FSelect<String>(label: 'Call direction', options: const ['outgoing', 'incoming', 'missed'], initial: 'outgoing', labelOf: (v) => {'outgoing': 'Outgoing — I called', 'incoming': 'Incoming — they called', 'missed': 'Missed call'}[v] ?? v, onSaved: (v) => data['direction'] = v ?? 'outgoing'),
        FSelect<String>(label: 'Outcome', options: const ['connected', 'not_reachable', 'callback', 'interested', 'not_interested', 'wrong_number'], labelOf: (v) => v.replaceAll('_', ' '), onSaved: (v) { if (v != null) data['outcome'] = v; }),
        FText(label: 'Notes', maxLines: 3, onSaved: (v) { if (v.isNotEmpty) data['notes'] = v; }),
        StatefulBuilder(
          builder: (c, set) => OutlinedButton.icon(
            icon: const Icon(Icons.event_rounded),
            label: Text(next == null ? 'Next follow-up (optional)' : 'Follow up ${next.toString().substring(0, 16)}'),
            onPressed: () async {
              final d = await showDatePicker(context: c, initialDate: DateTime.now().add(const Duration(days: 1)), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 730)));
              if (d == null || !c.mounted) return;
              final t = await showTimePicker(context: c, initialTime: const TimeOfDay(hour: 10, minute: 0));
              if (t == null) return;
              set(() => next = DateTime(d.year, d.month, d.day, t.hour, t.minute));
            },
          ),
        ),
      ],
      onSubmit: () => LeadsApi.addActivity(id, data: {...data, if (next != null) 'next_follow_up_at': next!.toIso8601String()}),
    );
    if (ok) _refresh(ref);
  }

  Future<void> _addNote(BuildContext context, WidgetRef ref) async {
    final data = <String, dynamic>{};
    final ok = await showFormSheet(
      context,
      title: 'Add note',
      submitLabel: 'Save',
      fields:
          (ctx) => [
            FText(
              label: 'Note',
              required: true,
              maxLines: 4,
              onSaved: (v) => data['content'] = v,
            ),
          ],
      onSubmit: () => LeadsApi.addNote(id, data: data),
    );
    if (ok) _refresh(ref);
  }

  Future<void> _assign(BuildContext context, WidgetRef ref) async {
    // The full staff roster (names, emails) was fetched here regardless of whether the current
    // user holds staff.view — any role that could open a lead and tap Assign saw every other
    // staff member's name via this picker.
    if (!PermissionGuard.can('staff.view')) return;
    final staff = await StaffApi.list().catchError((_) => <Rec>[]);
    if (!context.mounted || staff.isEmpty) return;
    final data = <String, dynamic>{};
    final ok = await showFormSheet(
      context,
      title: 'Assign lead',
      submitLabel: 'Assign',
      fields:
          (ctx) => [
            FSelect<Rec>(
              label: 'Staff member',
              options: staff,
              labelOf: (s) => str(s['name']),
              onSaved: (s) => data['user_id'] = s?['id'],
            ),
          ],
      onSubmit: () => LeadsApi.assign(id, data: data),
    );
    if (ok) _refresh(ref);
  }

  /// Edit lead — the same fields as the web form: priority, categories (several, first is primary), product / service, expected deal value, notes.
  Future<void> _editCategory(BuildContext context, WidgetRef ref, Rec lead) async {
    final data = <String, dynamic>{};
    final contactData = <String, dynamic>{};   // name / email / number — saved first, like the web "Edit lead" drawer
    final contact = lead['contact'] is Map ? (lead['contact'] as Map).cast<String, dynamic>() : <String, dynamic>{};
    final form = LeadFormState();
    form.categories.addAll((lead['categories'] as List?)?.map((e) => '$e') ?? [if (str(lead['category']).isNotEmpty) str(lead['category'])]);
    form.itemId = (lead['listing_id'] as num?)?.toInt();
    final before = [...form.categories];
    final ok = await showFormSheet(
      context,
      title: 'Edit lead',
      submitLabel: 'Save changes',
      fields: (ctx) => [
        if (contact['id'] != null) ...[
          const Padding(padding: EdgeInsets.only(bottom: 4), child: Text('CONTACT INFORMATION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: Colors.grey))),
          ...contactEditFields(contact, contactData),
          const Divider(height: 24),
        ],
        FRadio<String>(label: 'Priority', options: const ['low', 'medium', 'high'], initial: str(lead['priority'], 'medium'), onSaved: (v) => data['priority'] = v ?? 'medium'),
        LeadCategoriesField(state: form),
        LeadItemField(state: form),
        FText(
          label: 'Expected deal value (₹)',
          initial: lead['sale_value'] == null ? '' : '${lead['sale_value']}',
          keyboardType: TextInputType.number,
          onSaved: (v) { if (v.trim().isNotEmpty) data['sale_value'] = num.tryParse(v.trim()); },
        ),
        FText(label: 'Notes', maxLines: 4, initial: str(lead['notes']), onSaved: (v) { if (v.isNotEmpty) data['notes'] = v; }),
      ],
      onSubmit: () async {
        if (form.itemId != null) data['listing_id'] = form.itemId;
        // the contact first: a number another contact already holds stops here with the server's message, before anything else is saved
        final changed = contact['id'] != null && (contactData['name'] != (str(contact['name'], '').isEmpty ? null : str(contact['name'], '')) || contactData['email'] != (str(contact['email'], '').isEmpty ? null : str(contact['email'], '')) || contactData.containsKey('phone'));
        if (changed) await ContactsApi.update(contact['id'], data: contactData);
        await LeadsApi.update(id, data: data);
        if (form.categories.join('|') != before.join('|')) await LeadsApi.setCategories(id, data: {'categories': form.categories});
      },
    );
    Future.delayed(const Duration(milliseconds: 500), form.dispose);   // after the sheet has finished closing
    if (ok) _refresh(ref);
  }
}

/// The Details tab: a row of pills (Contact · Info · Staff · Referred by · Category · Campaigns) over the page it picks.
class _DetailsTab extends StatefulWidget {
  const _DetailsTab({required this.pages});
  final Map<String, Widget Function()> pages;
  @override
  State<_DetailsTab> createState() => _DetailsTabState();
}

class _DetailsTabState extends State<_DetailsTab> with AutomaticKeepAliveClientMixin {
  int _i = 0;
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final keys = widget.pages.keys.toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: OutlinePills(labels: keys, index: _i, onChanged: (v) => setState(() => _i = v))),
      Expanded(child: widget.pages[keys[_i]]!()),
    ]);
  }
}
