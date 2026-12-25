// The lead page's tabs — the same set as the web lead page: Contact & pipeline · Lead information · Chat · Referred by · Assigned staff ·
// Category & labels · Campaigns (+ Installments, which lives in lead_installments.dart).
import 'package:unichat_mobile_app/core/utils/dial.dart';
import 'package:unichat_mobile_app/core/widgets/brand_icons.dart';
import 'package:unichat_mobile_app/features/sales_tools/sales_tools.dart';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:unichat_mobile_app/features/chat_tools/chat_tools.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unichat_mobile_app/features/leads/lead_stage.dart';
import 'package:unichat_mobile_app/core/utils/message_label.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';
import 'package:unichat_mobile_app/features/wa_cloud/presentation/pages/wa_cloud_inbox_page.dart';
import 'package:unichat_mobile_app/core/api/contacts_api.dart';
import 'package:unichat_mobile_app/core/api/leads_api.dart';

/// The round, border-only pills the web uses for inner tabs: the open one is outlined and bold, never filled.
class OutlinePills extends StatelessWidget {
  const OutlinePills({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 40,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        for (var i = 0; i < labels.length; i++)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(labels[i], style: TextStyle(fontSize: 12.5, fontWeight: i == index ? FontWeight.w700 : FontWeight.w500)),
              selected: i == index,
              showCheckmark: false,
              backgroundColor: Colors.transparent,
              selectedColor: Colors.transparent,
              side: BorderSide(color: i == index ? primary : context.lineColor, width: i == index ? 1.6 : 1),
              onSelected: (_) => onChanged(i),
            ),
          ),
      ]),
    );
  }
}

/// "Contact & pipeline": three inner tabs so the first tab isn't one long page — contact + pipeline, the call form, the activity feed.
class LeadMainTab extends StatefulWidget {
  const LeadMainTab({super.key, required this.main, required this.call, required this.activity, this.activityCount = 0, this.onRefresh});
  final Widget main, call, activity;
  final int activityCount;
  final Future<void> Function()? onRefresh;
  @override
  State<LeadMainTab> createState() => _LeadMainTabState();
}

class _LeadMainTabState extends State<LeadMainTab> {
  int _i = 0;
  @override
  Widget build(BuildContext context) {
    final body = [widget.main, widget.call, widget.activity][_i];
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        OutlinePills(
          labels: ['👤 Contact & pipeline', '📞 Log a call', widget.activityCount > 0 ? '📝 Activities (${widget.activityCount})' : '📝 Activities'],
          index: _i,
          onChanged: (v) => setState(() => _i = v),
        ),
        const SizedBox(height: 14),
        body,
      ],
    );
    return widget.onRefresh == null ? list : RefreshIndicator(onRefresh: widget.onRefresh!, child: list);
  }
}

Widget _card(BuildContext context, {required String title, Widget? trailing, required List<Widget> children}) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: context.lineColor)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))), if (trailing != null) trailing]),
        const SizedBox(height: 10),
        ...children,
      ]),
    );

Widget _kv(BuildContext context, String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 116, child: Text(k, style: TextStyle(color: context.mutedColor, fontSize: 12.5))),
        Expanded(child: Text(v.isEmpty ? '—' : v, style: const TextStyle(fontSize: 13.5))),
      ]),
    );

/// Contact details + the four contact actions (call · IVR · WA Chat · WA shared inbox).
/// The customer's name / email / number the way the lead page shows it, for the edit sheet to start from.
String _digitsOf(String v) => v.replaceAll(RegExp(r'\D'), '');

/// Edit the customer (name, email, number) — the same fields as the web "Edit contact". The number starts as the one on file and is only
/// sent when it was changed, so saving a new name never touches it. A WhatsApp privacy id is not a number, so that one starts empty.
/// Returns true when it was saved. A number another contact already has comes back as the server's own message.
Future<bool> editLeadContact(BuildContext context, Rec lead) async {
  final c = lead['contact'] is Map ? (lead['contact'] as Map).cast<String, dynamic>() : <String, dynamic>{};
  final id = c['id'];
  if (id == null) return false;
  final data = <String, dynamic>{};
  return showFormSheet(
    context,
    title: 'Edit contact',
    submitLabel: 'Save',
    fields: (ctx) => contactEditFields(c, data),
    onSubmit: () => ContactsApi.update(id, data: data),
  );
}

/// The three contact fields, filled with what is on file; whatever is typed lands in [data] (the phone only when it differs from the saved one).
List<Widget> contactEditFields(Map<String, dynamic> c, Map<String, dynamic> data) {
  final real = c['phone_is_real'] != false;
  final saved = real ? str(c['phone']) : '';
  return [
    FText(label: 'Name', initial: str(c['name'], ''), onSaved: (v) => data['name'] = v.trim().isEmpty ? null : v.trim()),
    // '' not '—': an empty email must stay empty (the dash failed the server's email check)
    FText(label: 'Email', initial: str(c['email'], ''), keyboardType: TextInputType.emailAddress, onSaved: (v) => data['email'] = v.trim().isEmpty ? null : v.trim()),
    FText(
      label: 'Phone',
      initial: saved.isEmpty ? '' : '+${_digitsOf(saved)}',
      hint: real ? null : 'e.g. 919876543210 (country code first)',
      keyboardType: TextInputType.phone,
      onSaved: (v) {
        if (_digitsOf(v).isNotEmpty && _digitsOf(v) != _digitsOf(saved)) { data['phone'] = v; } else { data.remove('phone'); }
      },
    ),
  ];
}

class LeadContactCard extends StatefulWidget {
  const LeadContactCard({super.key, required this.leadId, required this.lead, this.onChanged});
  final int leadId;
  final Rec lead;
  final VoidCallback? onChanged;   // the contact was edited — reload the lead

  @override
  State<LeadContactCard> createState() => _LeadContactCardState();
}

class _LeadContactCardState extends State<LeadContactCard> {
  Map<String, dynamic> _on = const {};   // Leads Settings: which buttons show (a missing key = shown)

  @override
  void initState() {
    super.initState();
    LeadsApi.contactActions().then((m) { if (mounted) setState(() => _on = m); }).catchError((_) {});
  }

  bool _show(String k) => _on[k] != false;

  @override
  Widget build(BuildContext context) {
    final leadId = widget.leadId, lead = widget.lead, onChanged = widget.onChanged;
    final c = lead['contact'] is Map ? (lead['contact'] as Map).cast<String, dynamic>() : <String, dynamic>{};
    final phone = str(c['phone']);
    final hidden = c['phone_is_real'] == false;   // a WhatsApp privacy id, not a dialable number

    Widget action(String label, IconData icon, VoidCallback? onTap, {Color? color, Widget? image}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: OutlinedButton.icon(
              onPressed: onTap,
              icon: image != null ? Opacity(opacity: onTap == null ? 0.4 : 1, child: SizedBox(width: 20, height: 20, child: image)) : Icon(icon, size: 17, color: onTap == null ? null : color),
              label: Text(label, style: const TextStyle(fontSize: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10), side: BorderSide(color: onTap == null ? context.lineColor : (color ?? context.lineColor))),
            ),
          ),
        );

    return _card(context, title: 'Contact details', trailing: c['id'] == null ? null : TextButton(onPressed: () async { if (await editLeadContact(context, lead)) onChanged?.call(); }, child: const Text('Edit')), children: [
      _kv(context, 'Name', str(c['name'])),
      _kv(context, 'Phone', phone),
      _kv(context, 'Email', str(c['email'])),
      if (phone.isNotEmpty) ...[
        const SizedBox(height: 6),
        if (hidden)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(10)),
            child: const Text("WhatsApp is hiding this customer's real number, so calling and the shared inbox can't work yet. Chat with them in WA Chat.", style: TextStyle(fontSize: 12, color: Color(0xFF92400E))),
          ),
        if (_show('phone_call') || _show('ivr_call')) Row(children: [
          if (_show('phone_call')) action('Phone call', Icons.call_rounded, hidden ? null : () => launchUrl(Uri.parse(dialUrl(phone)))   // only dials — logging the call is its own step (Log a call tab)
, color: const Color(0xFF16A34A), image: const CallBrandIcon(size: 20)),
          if (_show('ivr_call')) action('IVR call', Icons.dialpad_rounded, null),
        ]),
        if (_show('quick_message') || _show('check_in')) Row(children: [
          if (_show('quick_message')) action('Quick message', Icons.bolt_rounded, hidden ? null : () => showQuickMessages(context, leadId: leadId, phone: phone, name: str(c['name'], phone)), color: const Color(0xFF25D366)),
          if (_show('check_in')) action('Check in (visit)', Icons.place_rounded, () => checkInVisit(context, leadId), color: const Color(0xFFEA580C)),
        ]),
        if (_show('wa_chat') || _show('wa_inbox')) Row(children: [
          if (_show('wa_chat')) action('WA Chat', Icons.chat_rounded, () => showLeadWaChat(context, leadId, str(c['name'], phone)), color: const Color(0xFF25D366), image: const WhatsAppBrandIcon(size: 20)),
          if (_show('wa_inbox')) action('WA shared inbox', Icons.inbox_rounded, hidden ? null : () => openLeadInbox(context, c), color: const Color(0xFF2563EB)),
        ]),
      ],
    ]);
  }
}

/// The contact's WA Cloud chat (one per number) — opens the thread, which has the 24-hour free-text / template rules built in.
Future<void> openLeadInbox(BuildContext context, Map<String, dynamic> contact) async {
  try {
    final r = await ContactsApi.conversations(contact['id'] ?? 0, queryParameters: {'phone': '${contact['phone'] ?? ''}'});
    final convs = ((r.data as Map)['conversations'] as List? ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
    if (!context.mounted) return;
    if (convs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No WA Cloud chat with this customer yet. Start one from the WA Cloud inbox with a template.')));
      return;
    }
    Rec pick = convs.first;
    if (convs.length > 1) {
      final chosen = await showModalBottomSheet<Rec>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Padding(padding: EdgeInsets.all(16), child: Text('Choose a chat', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
            for (final c in convs) ListTile(title: Text('via ${c['number'] ?? c['phone']}'), subtitle: Text('${c['status']} · ${when(c['last_message_at'])}'), onTap: () => Navigator.pop(ctx, c)),
          ]),
        ),
      );
      if (chosen == null || !context.mounted) return;
      pick = chosen;
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => WaCloudThreadPage(conversation: pick)));
  } catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
  }
}

/// The lead's WhatsApp Chat (open-wa) thread with a reply box. It goes through our own server (`/leads/{id}/wa-chat`), which talks to the
/// chat gateway itself — the phone never calls the gateway's public address, so it keeps working when that address is unreachable.
Future<void> showLeadWaChat(BuildContext context, int leadId, String title) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (_) => _WaChatSheet(leadId: leadId, title: title),
  );
}

class _WaChatSheet extends StatefulWidget {
  const _WaChatSheet({super.key, required this.leadId, required this.title, this.embedded = false});
  final int leadId;
  final String title;
  final bool embedded;   // inside the lead's Chat tab: fills the tab, no sheet header / close button
  @override
  State<_WaChatSheet> createState() => _WaChatSheetState();
}

class _WaChatSheetState extends State<_WaChatSheet> {
  Map<String, dynamic>? _d;
  String? _error;
  bool _sending = false;
  final _text = TextEditingController();
  Map<String, String>? _replyTo;                 // {id, who, text} — the message being answered
  final Map<String, String> _reacts = {};        // WhatsApp message id → the emoji I reacted with (kept while the sheet is open)

  static const _mediaTypes = {'image', 'sticker', 'video', 'audio', 'voice', 'ptt', 'document'};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await LeadsApi.waChat(widget.leadId, queryParameters: {'limit': 100});
      if (mounted) setState(() { _d = (r.data as Map).cast<String, dynamic>(); _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    }
  }

  String get _chatId => '${_d?['chat_id'] ?? ''}';
  int get _sessionId => ((_d?['session'] as Map?)?['id'] as num?)?.toInt() ?? 0;

  Future<void> _send() async {
    final t = _text.text.trim();
    final d = _d;
    if (t.isEmpty || d == null || _sending) return;
    setState(() => _sending = true);
    final ok = await runAction(context, () => LeadsApi.sendWaChat(widget.leadId, data: {'text': t, 'chat_id': d['chat_id'], 'session_id': (d['session'] as Map?)?['id'], if (_replyTo != null) 'reply_to': _replyTo!['id']}));
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) { _text.clear(); setState(() => _replyTo = null); _load(); }
  }

  /// A photo / video / document (the typed text goes with it as its caption), or a recorded voice note.
  Future<void> _sendFile(String path, String name, {bool voice = false}) async {
    if (_sending || _d == null) return;
    final caption = voice ? null : _text.text.trim();
    setState(() => _sending = true);
    final ok = await runAction(
      context,
      () => LeadsApi.sendWaChatMedia(widget.leadId, path: path, filename: name, chatId: _chatId, sessionId: _sessionId, voice: voice, replyTo: _replyTo?['id'], caption: caption),
      success: voice ? 'Voice note sent' : 'File sent',
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) { if (!voice) _text.clear(); setState(() => _replyTo = null); _load(); }
  }

  Future<void> _attach() async {
    final kind = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_camera_rounded), title: const Text('Camera'), onTap: () => Navigator.pop(ctx, 'camera')),
          ListTile(leading: const Icon(Icons.image_rounded), title: const Text('Photo / video from gallery'), onTap: () => Navigator.pop(ctx, 'gallery')),
          ListTile(leading: const Icon(Icons.insert_drive_file_rounded), title: const Text('Document'), onTap: () => Navigator.pop(ctx, 'file')),
        ]),
      ),
    );
    if (kind == null) return;
    String? path, name;
    int? size;
    if (kind == 'file') {
      final r = await FilePicker.platform.pickFiles();
      path = r?.files.single.path; name = r?.files.single.name; size = r?.files.single.size;
    } else {
      final x = kind == 'camera' ? await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 85) : await ImagePicker().pickMedia();
      path = x?.path; name = x?.name; size = path == null ? null : await File(path).length();
    }
    if (path == null || !mounted) return;
    if ((size ?? 0) > 16 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('That file is larger than 16 MB, which WhatsApp does not accept.')));
      return;
    }
    await _sendFile(path, name ?? 'file');
  }

  Future<void> _pickEmoji() async {
    final e = await showEmojiPicker(context);
    if (e != null) _text.text = _text.text + e;
  }

  /// Long-press: reply to the message, or react to it with an emoji.
  Future<void> _onLongPress(Map m) async {
    final id = '${m['wa_message_id'] ?? ''}';
    if (id.isEmpty || _d == null) return;
    final choice = await showMessageActions(context, current: _reacts[id]);
    if (choice == null || !mounted) return;
    if (choice.reply) {
      setState(() => _replyTo = {'id': id, 'who': m['direction'] == 'outbound' ? 'yourself' : widget.title, 'text': _body(m)});
      return;
    }
    final emoji = choice.emoji ?? '';
    final ok = await runAction(context, () => LeadsApi.reactWaChat(widget.leadId, data: {'chat_id': _chatId, 'session_id': _sessionId, 'message_id': id, 'emoji': emoji}));
    if (ok && mounted) setState(() { if (emoji.isEmpty) { _reacts.remove(id); } else { _reacts[id] = emoji; } });
  }

  /// The real file of a message the list left out (too large, or older than the gateway keeps inline): fetched on request, saved to a temp file.
  Future<String> _fetchMedia(Map m) async {
    try {
      final r = await LeadsApi.waChatMedia(widget.leadId, queryParameters: {'chat_id': _chatId, 'session_id': _sessionId, 'message_id': '${m['wa_message_id']}'});
      final media = (m['content'] is Map ? (m['content'] as Map)['media'] : null) as Map?;
      final mime = (r.headers.value('content-type') ?? '${media?['mimetype'] ?? ''}');
      final name = '${media?['filename'] ?? ''}';
      final ext = name.contains('.') ? name.split('.').last : extForMime(mime);
      return saveTempFile(r.data as List<int>, ext);
    } on DioException catch (e) {
      var msg = 'Could not load this file.';
      final data = e.response?.data;
      if (data is List<int>) { try { msg = '${jsonDecode(utf8.decode(data))['message'] ?? msg}'; } catch (_) {} }
      throw Exception(msg);
    }
  }

  /// The words, or what kind of message it was — never "[unknown]".
  String _body(Map m) {
    final c = m['content'];
    final t = c is Map ? (c['body'] ?? c['text'] ?? c['caption']) : c;
    if (t != null && '$t'.isNotEmpty) return '$t';
    final label = messageTypeLabel('${m['type'] ?? 'text'}');
    return label.isEmpty ? '' : label;
  }

  Widget _bubble(Map m) {
    final out = m['direction'] == 'outbound';
    final type = '${m['type'] ?? 'text'}'.toLowerCase();
    final c = m['content'];
    final media = c is Map && c['media'] is Map ? c['media'] as Map : (_mediaTypes.contains(type) ? const {} : null);
    final text = c is Map ? '${c['body'] ?? c['text'] ?? c['caption'] ?? ''}' : '${c ?? ''}';
    final id = '${m['wa_message_id'] ?? ''}';
    final mine = _reacts[id];
    final color = Theme.of(context).colorScheme.onSurface;
    final canAct = id.isNotEmpty && !const {'revoked', 'masked', 'reaction', 'system'}.contains(type);
    return Align(
      alignment: out ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: canAct ? () => _onLongPress(m) : null,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
            margin: EdgeInsets.only(top: 3, bottom: mine == null ? 3 : 14),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: out ? const Color(0xFFD9FDD3) : Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: context.lineColor)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (media != null) LazyChatMedia(type: type, media: media, textColor: color, loader: id.isEmpty ? null : () => _fetchMedia(m)),
              if (media != null && text.isNotEmpty) const SizedBox(height: 6),
              if (media == null || text.isNotEmpty) Text(media == null ? _body(m) : text),
              Text(when(m['created_at']), style: TextStyle(fontSize: 10, color: context.mutedColor)),
            ]),
          ),
          if (mine != null) Positioned(bottom: 0, right: out ? 8 : null, left: out ? null : 8, child: ReactionBadge(mine)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final msgs = ((d?['messages'] as List?) ?? const []).whereType<Map>().toList();
    final available = d?['available'] == true;
    final hasText = _text.text.trim().isNotEmpty;
    final emb = widget.embedded;
    return Padding(
      padding: EdgeInsets.only(bottom: emb ? 0 : MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: emb ? double.infinity : MediaQuery.of(context).size.height * 0.85,
        child: Column(children: [
          if (!emb) ...[
            ListTile(
              title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(str((d?['session'] as Map?)?['name'], 'WhatsApp Chat')),
              trailing: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
            ),
            const Divider(height: 1),
          ],
          Expanded(
            child: _error != null
                ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center), const SizedBox(height: 10), OutlinedButton.icon(onPressed: () { setState(() => _error = null); _load(); }, icon: const Icon(Icons.refresh_rounded, size: 18), label: const Text('Try again'))])))
                : d == null
                    ? const Center(child: CircularProgressIndicator())
                    : !available
                        ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('No WhatsApp Chat conversation for this customer yet.', style: TextStyle(color: context.mutedColor))))
                        : ListView(padding: const EdgeInsets.all(12), children: [for (final m in msgs) _bubble(m)]),
          ),
          if (available)
            SafeArea(
              top: false,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (_replyTo != null) ChatReplyBar(who: _replyTo!['who'] ?? '', text: _replyTo!['text'] ?? '', onCancel: () => setState(() => _replyTo = null)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 8, 8),
                  child: Row(children: [
                    IconButton(tooltip: 'Emoji', onPressed: _sending ? null : _pickEmoji, icon: const Icon(Icons.emoji_emotions_outlined)),
                    IconButton(tooltip: 'Attach a photo, video or file', onPressed: _sending ? null : _attach, icon: const Icon(Icons.attach_file_rounded)),
                    Expanded(child: TextField(controller: _text, minLines: 1, maxLines: 4, onChanged: (_) => setState(() {}), decoration: const InputDecoration(isDense: true, hintText: 'Type a message…'))),
                    if (hasText)
                      IconButton(onPressed: _sending ? null : _send, icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded))
                    else
                      VoiceRecordButton(busy: _sending, onRecorded: (p) => _sendFile(p, 'voice-note.m4a', voice: true)),
                  ]),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}

/// Pipeline: the stages as steps; tap one to move the lead there.
class LeadPipelineCard extends StatelessWidget {
  const LeadPipelineCard({super.key, required this.stage, required this.onStage});
  final String stage;
  final ValueChanged<String> onStage;
  static const _forward = ['new', 'contacted', 'follow_up', 'enrolled'];

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final idx = _forward.indexOf(stage);
    return _card(context, title: 'Pipeline', children: [
      if (stage == 'lost')
        Row(children: [
          const Chip(label: Text('Lost'), backgroundColor: Color(0xFFFEE2E2)),
          const SizedBox(width: 10),
          TextButton(onPressed: () => onStage('new'), child: const Text('Reopen as New')),
        ])
      else ...[
        Row(children: [
          for (var i = 0; i < _forward.length; i++) ...[
            Expanded(
              child: InkWell(
                onTap: () => onStage(_forward[i]),
                child: Column(children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: i == idx ? primary : (i < idx ? primary.withValues(alpha: 0.15) : context.altSurface),
                    child: Text(i < idx ? '✓' : '${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: i == idx ? Colors.white : context.mutedColor)),
                  ),
                  const SizedBox(height: 4),
                  Text(stageLabel(_forward[i]), style: TextStyle(fontSize: 11, fontWeight: i == idx ? FontWeight.w700 : FontWeight.w400, color: i == idx ? null : context.mutedColor)),
                ]),
              ),
            ),
          ],
        ]),
        Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => onStage('lost'), child: const Text('Mark as Lost', style: TextStyle(color: Color(0xFFDC2626))))),
      ],
    ]);
  }
}

/// Lead information: the facts about the lead, read-only (Edit opens the form).
class LeadInfoTab extends StatelessWidget {
  const LeadInfoTab({super.key, required this.lead, required this.onEdit, this.onContactChanged});
  final Rec lead;
  final VoidCallback onEdit;
  final VoidCallback? onContactChanged;
  @override
  Widget build(BuildContext context) {
    final cats = (lead['categories'] as List?)?.map((e) => '$e').toList() ?? [if (str(lead['category']).isNotEmpty) str(lead['category'])];
    final staff = lead['assigned_to'] is Map ? str((lead['assigned_to'] as Map)['name']) : str((lead['staff'] as Map?)?['name']);
    final listing = lead['listing'] is Map ? str((lead['listing'] as Map)['title']) : '';
    final contact = lead['contact'] is Map ? (lead['contact'] as Map).cast<String, dynamic>() : <String, dynamic>{};
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (contact['id'] != null)
        _card(context, title: 'Contact information', trailing: TextButton(onPressed: () async { if (await editLeadContact(context, lead)) onContactChanged?.call(); }, child: const Text('Edit')), children: [
          _kv(context, 'Name', str(contact['name'])),
          _kv(context, 'Phone', str(contact['phone'])),
          _kv(context, 'Email', str(contact['email'])),
        ]),
      _card(context, title: 'Lead information', trailing: TextButton(onPressed: onEdit, child: const Text('Edit')), children: [
        _kv(context, 'Source', str(lead['source_label'] ?? lead['source'])),
        _kv(context, 'Origin', str(lead['origin_label'])),
        _kv(context, 'Priority', str(lead['priority'], 'medium')),
        _kv(context, 'Categories', cats.join(', ')),
        _kv(context, 'Assigned to', staff.isEmpty ? 'Unassigned' : staff),
        _kv(context, 'Created', when(lead['created_at'])),
        _kv(context, 'Product / service', listing),
        _kv(context, 'Deal value', lead['sale_value'] == null ? '' : '₹${lead['sale_value']}'),
        if (str(lead['notes']).isNotEmpty) _kv(context, 'Notes', str(lead['notes'])),
      ]),
    ]);
  }
}

/// Chat: opens by itself on the channel the lead came from — WA Cloud leads load their shared-inbox thread, everything else the WA Chat
/// thread — with the reply box right there. The switch above lets staff look at the other channel too.
class LeadChatTab extends StatefulWidget {
  const LeadChatTab({super.key, required this.leadId, required this.lead});
  final int leadId;
  final Rec lead;
  @override
  State<LeadChatTab> createState() => _LeadChatTabState();
}

class _LeadChatTabState extends State<LeadChatTab> with AutomaticKeepAliveClientMixin {
  late String _channel = str(widget.lead['source']).contains('cloud') ? 'cloud' : 'chat';
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final c = widget.lead['contact'] is Map ? (widget.lead['contact'] as Map).cast<String, dynamic>() : <String, dynamic>{};
    final hidden = c['phone_is_real'] == false;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: SizedBox(
          width: double.infinity,
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [ButtonSegment(value: 'chat', label: Text('WA Chat')), ButtonSegment(value: 'cloud', label: Text('WA Cloud'))],
            selected: {_channel},
            onSelectionChanged: (v) => setState(() => _channel = v.first),
          ),
        ),
      ),
      Expanded(
        child: _channel == 'chat'
            ? _WaChatSheet(key: ValueKey('chat-${widget.leadId}'), leadId: widget.leadId, title: str(c['name'], str(c['phone'])), embedded: true)
            : hidden
                ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text("Needs the customer's real number — WhatsApp is hiding it. Use WA Chat.", textAlign: TextAlign.center, style: TextStyle(color: context.mutedColor))))
                : _CloudInline(key: ValueKey('cloud-${widget.leadId}'), contact: c),
      ),
    ]);
  }
}

/// The customer's WA Cloud thread inside the Chat tab (free text in the 24-hour window, template after that — the thread page handles it).
class _CloudInline extends StatefulWidget {
  const _CloudInline({super.key, required this.contact});
  final Map<String, dynamic> contact;
  @override
  State<_CloudInline> createState() => _CloudInlineState();
}

class _CloudInlineState extends State<_CloudInline> {
  Rec? _conv;
  String? _error;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await ContactsApi.conversations(widget.contact['id'] ?? 0, queryParameters: {'phone': '${widget.contact['phone'] ?? ''}'});
      final convs = ((r.data as Map)['conversations'] as List? ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
      if (mounted) setState(() { _conv = convs.isEmpty ? null : convs.first; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = apiErrorMessage(e); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)));
    if (_conv == null) {
      return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('No WA Cloud chat with this customer yet. Start one from the WA Cloud inbox with a template.', textAlign: TextAlign.center, style: TextStyle(color: context.mutedColor))));
    }
    return WaCloudThreadPage(conversation: _conv!);
  }
}

/// Who referred this lead — shown, added, changed or removed. Adding offers an existing contact (search) or a brand-new one (name + number).
class LeadReferredTab extends StatelessWidget {
  const LeadReferredTab({super.key, required this.leadId, required this.lead, required this.onChanged});
  final int leadId;
  final Rec lead;
  final VoidCallback onChanged;

  Future<void> _remove(BuildContext context) async {
    final ok = await runAction(context, () => LeadsApi.setReferrer(leadId, data: {'contact_id': null}), success: 'Referrer removed.');
    if (ok) onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final r = lead['referred_by'] is Map ? (lead['referred_by'] as Map).cast<String, dynamic>() : null;
    return ListView(padding: const EdgeInsets.all(16), children: [
      _card(
        context,
        title: '🤝 Referred by',
        trailing: TextButton(
          onPressed: () async {
            final saved = await _showReferrerSheet(context, leadId);
            if (saved) onChanged();
          },
          child: Text(r == null ? '+ Add referrer' : 'Change'),
        ),
        children: [
          if (r == null)
            Text('Nobody recorded. Add the customer or partner who sent this lead.', style: TextStyle(color: context.mutedColor))
          else ...[
            _kv(context, 'Name', str(r['name'])),
            _kv(context, 'Phone', str(r['phone'])),
            Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => _remove(context), child: const Text('Remove referrer', style: TextStyle(color: Color(0xFFDC2626))))),
          ],
        ],
      ),
    ]);
  }
}

/// "Who referred this lead?" — Existing contact (search a name or number) or New contact (name + number; an existing number is reused). Returns true once saved.
Future<bool> _showReferrerSheet(BuildContext context, int leadId) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (_) => _ReferrerSheet(leadId: leadId),
  );
  return saved == true;
}

class _ReferrerSheet extends StatefulWidget {
  const _ReferrerSheet({required this.leadId});
  final int leadId;
  @override
  State<_ReferrerSheet> createState() => _ReferrerSheetState();
}

class _ReferrerSheetState extends State<_ReferrerSheet> {
  bool _isNew = false;
  final _search = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  List<Map<String, dynamic>> _found = [];
  bool _searching = false, _saving = false;
  String? _error;
  int _seq = 0;

  @override
  void dispose() {
    _search.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _lookup(String q) async {
    final t = q.trim();
    final mine = ++_seq;
    if (t.length < 2) { setState(() { _found = []; _searching = false; }); return; }
    setState(() => _searching = true);
    try {
      final rows = await ContactsApi.list(query: {'search': t, 'per_page': 8});
      if (mounted && mine == _seq) setState(() { _found = rows; _searching = false; });
    } catch (_) {
      if (mounted && mine == _seq) setState(() => _searching = false);
    }
  }

  Future<void> _save(Map<String, dynamic> body) async {
    setState(() { _saving = true; _error = null; });
    try {
      await LeadsApi.setReferrer(widget.leadId, data: body);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() { _saving = false; _error = apiErrorMessage(e); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Who referred this lead?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            OutlinePills(labels: const ['Existing contact', 'New contact'], index: _isNew ? 1 : 0, onChanged: (i) => setState(() { _isNew = i == 1; _error = null; })),
            const SizedBox(height: 14),
            if (!_isNew) ...[
              TextField(
                controller: _search,
                autofocus: true,
                onChanged: _lookup,
                decoration: const InputDecoration(hintText: 'Search name or number…', prefixIcon: Icon(Icons.search_rounded), border: OutlineInputBorder(), isDense: true),
              ),
              if (_searching) const Padding(padding: EdgeInsets.all(12), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))),
              for (final c in _found)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(radius: 16, child: Icon(Icons.person_outline_rounded, size: 18)),
                  title: Text(str(c['name'], 'Unnamed contact')),
                  subtitle: Text(str(c['phone'])),
                  onTap: _saving ? null : () => _save({'contact_id': c['id']}),
                ),
              if (!_searching && _search.text.trim().length >= 2 && _found.isEmpty)
                Padding(padding: const EdgeInsets.only(top: 10), child: Text('No contact found — use "New contact" to add them.', style: TextStyle(color: context.mutedColor, fontSize: 12.5))),
            ] else ...[
              TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 10),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Phone * (with country code)', hintText: '919876543210', border: OutlineInputBorder(), isDense: true),
              ),
              const SizedBox(height: 6),
              Text('If a contact with this number exists, it is reused — no duplicate is made.', style: TextStyle(color: context.mutedColor, fontSize: 11.5)),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving || digits.length < 7 ? null : () => _save({'name': _name.text.trim(), 'phone': _phone.text.trim()}),
                  child: Text(_saving ? 'Saving…' : 'Save referrer'),
                ),
              ),
            ],
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12.5))),
          ]),
        ),
      ),
    );
  }
}

class LeadStaffTab extends StatelessWidget {
  const LeadStaffTab({super.key, required this.lead, required this.onAssign, required this.onClaim});
  final Rec lead;
  final VoidCallback onAssign, onClaim;
  @override
  Widget build(BuildContext context) {
    final a = lead['assigned_to'] is Map ? (lead['assigned_to'] as Map).cast<String, dynamic>() : null;
    return ListView(padding: const EdgeInsets.all(16), children: [
      _card(context, title: '🧑‍💼 Assigned staff', children: [
        if (a != null) ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(child: Text(str(a['name']).isEmpty ? '?' : str(a['name'])[0].toUpperCase())), title: Text(str(a['name']), style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: lead['assigned_at'] != null ? Text('since ${when(lead['assigned_at'])}') : null)
        else Text('Not assigned to anyone yet', style: TextStyle(color: context.mutedColor)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: onAssign, icon: const Icon(Icons.person_add_alt_rounded, size: 18), label: Text(a == null ? 'Assign staff' : 'Switch staff'))),
          if (a == null) ...[const SizedBox(width: 8), Expanded(child: FilledButton(onPressed: onClaim, child: const Text('Assign to me')))],
        ]),
      ]),
    ]);
  }
}

/// Categories (pick several; the first is the primary) and the contact's labels.
class LeadCategoryTab extends StatefulWidget {
  const LeadCategoryTab({super.key, required this.leadId, required this.lead, required this.onChanged});
  final int leadId;
  final Rec lead;
  final VoidCallback onChanged;
  @override
  State<LeadCategoryTab> createState() => _LeadCategoryTabState();
}

class _LeadCategoryTabState extends State<LeadCategoryTab> {
  List<String> _all = [];
  late List<String> _mine = (widget.lead['categories'] as List?)?.map((e) => '$e').toList() ?? [if (str(widget.lead['category']).isNotEmpty) str(widget.lead['category'])];
  bool _busy = false;
  List<Map<String, dynamic>> _allLabels = [];
  late List<int> _selLabels = [for (final l in (((widget.lead['contact'] as Map?)?['labels'] as List?) ?? const []).whereType<Map>()) (l['id'] as num).toInt()];

  @override
  void initState() {
    super.initState();
    LeadCategoriesApi.list(query: {'names_only': true}).then((r) {
      if (mounted) setState(() => _all = [for (final n in (r['categories'] as List? ?? const [])) '$n']);
    }).catchError((_) {});
    ContactsApi.labels().then((r) { if (mounted) setState(() => _allLabels = r); }).catchError((_) {});
  }

  int? get _contactId => ((widget.lead['contact'] as Map?)?['id'] as num?)?.toInt();

  Future<void> _syncLabels(List<int> next) async {
    final cid = _contactId;
    if (cid == null) return;
    final prev = _selLabels;
    setState(() { _selLabels = next; _busy = true; });
    try {
      await ContactsApi.setLabels(cid, data: {'label_ids': next});
      widget.onChanged();
    } catch (e) {
      if (mounted) {
        setState(() => _selLabels = prev);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// New label (name + colour), created and added to this contact in one go.
  Future<void> _newLabel() async {
    final made = await showDialog<Map<String, String>>(context: context, builder: (_) => const _NewLabelDialog());
    if (made == null || !mounted) return;
    try {
      final r = await ContactsApi.addLabel(data: made);
      var created = (r['label'] ?? r['data'] ?? r);
      int? newId = created is Map ? (created['id'] as num?)?.toInt() : null;
      final fresh = await ContactsApi.labels();
      newId ??= (fresh.firstWhere((l) => l['name'] == made['name'], orElse: () => <String, dynamic>{})['id'] as num?)?.toInt();
      if (!mounted) return;
      setState(() => _allLabels = fresh);
      if (newId != null) await _syncLabels([..._selLabels, newId]);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  Future<void> _toggle(String n) async {
    final next = _mine.contains(n) ? _mine.where((x) => x != n).toList() : [..._mine, n];
    setState(() { _mine = next; _busy = true; });
    try {
      await LeadsApi.setCategories(widget.leadId, data: {'categories': next});
      widget.onChanged();
    } catch (e) {
      if (mounted) {
        setState(() => _mine = _mine.contains(n) ? _mine.where((x) => x != n).toList() : [..._mine, n]);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return ListView(padding: const EdgeInsets.all(16), children: [
      _card(context, title: '🏷️ Lead category', children: [
        Text('Choose as many as fit. Tap one again to take it off. The first is the primary category.', style: TextStyle(color: context.mutedColor, fontSize: 12)),
        const SizedBox(height: 10),
        if (_all.isEmpty) Text('No categories yet.', style: TextStyle(color: context.mutedColor)),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final n in _all)
            ChoiceChip(
              avatar: Icon(_mine.contains(n) ? Icons.check_circle : Icons.circle_outlined, size: 16, color: _mine.contains(n) ? primary : null),
              label: Text(n, style: TextStyle(fontSize: 12.5, fontWeight: _mine.contains(n) ? FontWeight.w700 : FontWeight.w500)),
              selected: _mine.contains(n),
              showCheckmark: false,
              backgroundColor: Colors.transparent,
              selectedColor: Colors.transparent,
              side: BorderSide(color: _mine.contains(n) ? primary : context.lineColor, width: _mine.contains(n) ? 1.6 : 1),
              onSelected: _busy ? null : (_) => _toggle(n),
            ),
        ]),
      ]),
      _card(context, title: 'Contact labels', trailing: TextButton(onPressed: _contactId == null ? null : _newLabel, child: const Text('+ New label')), children: [
        Text('Selected (${_selLabels.length})', style: TextStyle(fontSize: 11.5, color: context.mutedColor, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        if (_selLabels.isEmpty) Text('None selected.', style: TextStyle(color: context.mutedColor, fontSize: 12.5)),
        Wrap(spacing: 6, runSpacing: 4, children: [
          for (final l in _allLabels.where((l) => _selLabels.contains((l['id'] as num).toInt())))
            InputChip(
              label: Text(str(l['name']), style: const TextStyle(fontSize: 12, color: Colors.white)),
              backgroundColor: _labelColor(l),
              deleteIconColor: Colors.white,
              onDeleted: _busy ? null : () => _syncLabels(_selLabels.where((x) => x != (l['id'] as num).toInt()).toList()),
              visualDensity: VisualDensity.compact,
            ),
        ]),
        const SizedBox(height: 12),
        Text('Available', style: TextStyle(fontSize: 11.5, color: context.mutedColor, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 4, children: [
          for (final l in _allLabels.where((l) => !_selLabels.contains((l['id'] as num).toInt())))
            ActionChip(
              label: Text('+ ${str(l['name'])}', style: TextStyle(fontSize: 12, color: _labelColor(l))),
              backgroundColor: Colors.transparent,
              side: BorderSide(color: _labelColor(l)),
              onPressed: _busy ? null : () => _syncLabels([..._selLabels, (l['id'] as num).toInt()]),
              visualDensity: VisualDensity.compact,
            ),
          if (_allLabels.isEmpty) Text('No labels yet.', style: TextStyle(color: context.mutedColor, fontSize: 12.5)),
        ]),
      ]),
      if (_contactId != null) _WaLabelsCard(contactId: _contactId!),
    ]);
  }

  Color _labelColor(Map l) {
    final h = '${l['color'] ?? ''}'.replaceAll('#', '');
    final v = h.length == 6 ? int.tryParse('FF$h', radix: 16) : null;
    return v == null ? const Color(0xFF6B7280) : Color(v);
  }
}

/// New label: a name and a colour, with a live preview.
class _NewLabelDialog extends StatefulWidget {
  const _NewLabelDialog();
  @override
  State<_NewLabelDialog> createState() => _NewLabelDialogState();
}

class _NewLabelDialogState extends State<_NewLabelDialog> {
  static const _palette = ['#2563eb', '#16a34a', '#f59e0b', '#dc2626', '#9333ea', '#0891b2', '#db2777', '#64748b'];
  final _name = TextEditingController();
  String _color = _palette[1];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Color _c(String h) => Color(int.parse('FF${h.substring(1)}', radix: 16));

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New label'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('It will be added to this contact', style: TextStyle(color: context.mutedColor, fontSize: 12)),
        const SizedBox(height: 10),
        TextField(controller: _name, autofocus: true, maxLength: 40, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder(), isDense: true)),
        const SizedBox(height: 4),
        const Text('Colour', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 8),
        Wrap(spacing: 10, runSpacing: 8, children: [
          for (final h in _palette)
            GestureDetector(
              onTap: () => setState(() => _color = h),
              child: CircleAvatar(radius: 14, backgroundColor: _c(h), child: _color == h ? const Icon(Icons.check, size: 16, color: Colors.white) : null),
            ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          const Text('Preview: ', style: TextStyle(fontSize: 12.5)),
          Chip(label: Text(_name.text.trim().isEmpty ? 'Label' : _name.text.trim(), style: const TextStyle(fontSize: 12, color: Colors.white)), backgroundColor: _c(_color), visualDensity: VisualDensity.compact),
        ]),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _name.text.trim().isEmpty ? null : () => Navigator.pop(context, {'name': _name.text.trim(), 'color': _color}), child: const Text('Add label')),
      ],
    );
  }
}

/// Campaigns: how many WA Cloud campaigns were sent to this number and how many got a reply.
class LeadCampaignsTab extends StatefulWidget {
  const LeadCampaignsTab({super.key, required this.leadId});
  final int leadId;
  @override
  State<LeadCampaignsTab> createState() => _LeadCampaignsTabState();
}

class _LeadCampaignsTabState extends State<LeadCampaignsTab> {
  Map<String, dynamic>? _d;
  String? _error;

  @override
  void initState() {
    super.initState();
    LeadsApi.campaigns(widget.leadId).then((r) {
      if (mounted) setState(() => _d = (r.data as Map).cast<String, dynamic>());
    }).catchError((e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return Center(child: Text(_error!));
    final d = _d;
    if (d == null) return const Center(child: CircularProgressIndicator());
    final s = (d['summary'] as Map?)?.cast<String, dynamic>() ?? {};
    final items = ((d['items'] as List?) ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
    final stats = [
      ('Campaigns sent', '${s['campaigns_sent'] ?? 0}'), ('Messages sent', '${s['messages_sent'] ?? 0}'), ('Delivered', '${s['delivered'] ?? 0}'),
      ('Read', '${s['read'] ?? 0}'), ('Responded', '${s['responded'] ?? 0}'), ('Response rate', '${s['response_rate'] ?? 0}%'),
    ];
    return ListView(padding: const EdgeInsets.all(16), children: [
      GridView.count(
        crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1.5,
        children: [
          for (final (l, v) in stats)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(border: Border.all(color: context.lineColor), borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(l, style: TextStyle(fontSize: 11, color: context.mutedColor)), Text(v, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))]),
            ),
        ],
      ),
      const SizedBox(height: 14),
      _card(context, title: 'Campaign history', children: [
        if (items.isEmpty) Text('No campaign has been sent to this contact yet.', style: TextStyle(color: context.mutedColor)),
        for (final i in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(str(i['name']), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                Text('${i['sent_at'] != null ? when(i['sent_at']) : 'not sent'} · ${str(i['status'])}${i['read_at'] != null ? ' · read' : ''}', style: TextStyle(fontSize: 11.5, color: context.mutedColor)),
              ])),
              if (i['responded'] == true) Text('✓ ${i['replies']} repl${i['replies'] == 1 ? 'y' : 'ies'}', style: const TextStyle(color: Color(0xFF16A34A), fontSize: 12, fontWeight: FontWeight.w600)),
            ]),
          ),
        if (d['note'] != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${d['note']}', style: TextStyle(fontSize: 11, color: context.mutedColor))),
      ]),
    ]);
  }
}


/// The contact's WhatsApp labels — the coloured tags of the WhatsApp Business number — one block per WA Chat number it has a chat on. Ticking one
/// changes it on WhatsApp itself (through the chat gateway), so the phone and Teamzo agree. Teamzo's contact labels and the lead categories
/// above are separate things.
class _WaLabelsCard extends StatefulWidget {
  const _WaLabelsCard({required this.contactId});
  final int contactId;
  @override
  State<_WaLabelsCard> createState() => _WaLabelsCardState();
}

class _WaLabelsCardState extends State<_WaLabelsCard> {
  List<Map<String, dynamic>>? _blocks;
  String _msg = '';
  int? _busy;   // the session being saved

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await ContactsApi.waLabels(widget.contactId);
      if (!mounted) return;
      setState(() {
        _blocks = ((r['sessions'] as List?) ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
        _msg = r['available'] == false ? str(r['message']) : '';
      });
    } catch (e) {
      if (mounted) setState(() { _blocks = []; _msg = apiErrorMessage(e); });
    }
  }

  Future<void> _save(Map<String, dynamic> b, List<String> ids, {List<String> newNames = const []}) async {
    final sid = ((b['session'] as Map)['id'] as num).toInt();
    setState(() => _busy = sid);
    try {
      final r = await ContactsApi.setWaLabels(widget.contactId, sessionId: sid, labelIds: ids, newNames: newNames);
      if (!mounted) return;
      setState(() {
        b['applied'] = [for (final x in (r['applied'] as List? ?? ids)) '$x'];
        if (r['labels'] is List) b['labels'] = (r['labels'] as List).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _newLabel(Map<String, dynamic> b) async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New WhatsApp label'),
        content: TextField(controller: c, autofocus: true, maxLength: 100, decoration: const InputDecoration(hintText: 'Label name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Add')),
        ],
      ),
    );
    c.dispose();
    if (name != null && name.isNotEmpty) await _save(b, [for (final x in (b['applied'] as List)) '$x'], newNames: [name]);
  }

  Color _col(Map l) {
    final h = '${l['color'] ?? ''}'.replaceAll('#', '');
    final v = h.length == 6 ? int.tryParse('FF$h', radix: 16) : null;
    return v == null ? Colors.grey.shade600 : Color(v);
  }

  @override
  Widget build(BuildContext context) {
    final blocks = _blocks;
    return _card(context, title: 'WhatsApp labels', trailing: const WhatsAppBrandIcon(size: 22), children: [
      Text("Tags on this customer's chat inside WhatsApp, per number. Tap to add or remove — it changes on WhatsApp too.", style: TextStyle(fontSize: 11.5, color: context.mutedColor)),
      const SizedBox(height: 10),
      if (blocks == null)
        const Center(child: Padding(padding: EdgeInsets.all(8), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))))
      else if (_msg.isNotEmpty)
        Text(_msg, style: TextStyle(color: context.mutedColor, fontSize: 12.5))
      else if (blocks.isEmpty)
        Text('This customer has no chat on any of your WhatsApp Chat numbers yet.', style: TextStyle(color: context.mutedColor, fontSize: 12.5))
      else
        for (final b in blocks)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: context.lineColor)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(str((b['session'] as Map)['name']), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
              const SizedBox(height: 6),
              if (b['error'] != null)
                Text('${b['error']}', style: const TextStyle(color: Colors.red, fontSize: 12))
              else
                Wrap(spacing: 6, runSpacing: 4, children: [
                  for (final l in ((b['labels'] as List?) ?? const []).whereType<Map>())
                    () {
                      final id = '${l['id']}';
                      final applied = [for (final x in (b['applied'] as List? ?? const [])) '$x'];
                      final on = applied.contains(id);
                      final col = _col(l);
                      final busy = _busy == ((b['session'] as Map)['id'] as num).toInt();
                      return FilterChip(
                        label: Text('${on ? '✓ ' : ''}${str(l['name'])}', style: TextStyle(fontSize: 12, color: on ? Colors.white : col, fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
                        selected: on,
                        showCheckmark: false,
                        selectedColor: col,
                        backgroundColor: Colors.transparent,
                        side: BorderSide(color: col),
                        visualDensity: VisualDensity.compact,
                        onSelected: busy ? null : (_) => _save(b, on ? applied.where((x) => x != id).toList() : [...applied, id]),
                      );
                    }(),
                  ActionChip(label: const Text('+ New label', style: TextStyle(fontSize: 12)), visualDensity: VisualDensity.compact, onPressed: _busy != null ? null : () => _newLabel(b)),
                ]),
            ]),
          ),
    ]);
  }
}
