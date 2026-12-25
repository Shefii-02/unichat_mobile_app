// Small building blocks for a WhatsApp reply box, shared by the lead's WA Chat sheet and the WA Cloud thread — the same set the web chat drawer has:
// an emoji picker, a voice-note recorder, the "replying to …" bar, the long-press actions on a message (reply · react), and a media view that
// fetches a file only when asked (old / large voice notes, videos and documents the thread list left out).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:unichat_mobile_app/features/wa_cloud/presentation/widgets/inbox_media.dart';

const kQuickReactions = ['👍', '❤️', '😂', '😮', '😢', '🙏'];

const _emojis = [
  '😀', '😃', '😄', '😁', '😆', '😅', '😂', '🤣', '😊', '🙂', '😉', '😍', '🥰', '😘', '😎', '🤩',
  '🥳', '😇', '🤗', '🤔', '😐', '😴', '😢', '😭', '😡', '😱', '🙄', '😬', '🤝', '👍', '👎', '👏',
  '🙌', '🙏', '💪', '👋', '✌️', '👌', '🤞', '❤️', '🧡', '💛', '💚', '💙', '💜', '🖤', '💔', '🔥',
  '⭐', '✨', '🎉', '🎁', '💯', '✅', '❌', '⚠️', '📌', '📞', '📅', '⏰', '💰', '📚', '🎓', '📝',
];

/// A sheet with a grid of emojis; resolves to the one tapped (null when dismissed).
Future<String?> showEmojiPicker(BuildContext context) => showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: 260,
          child: GridView.count(
            crossAxisCount: 8,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: [for (final e in _emojis) InkWell(borderRadius: BorderRadius.circular(8), onTap: () => Navigator.pop(ctx, e), child: Center(child: Text(e, style: const TextStyle(fontSize: 26))))],
          ),
        ),
      ),
    );

/// What the person chose on a message: reply to it, or react with [emoji] ('' removes their reaction).
class MessageChoice {
  const MessageChoice.reply() : reply = true, emoji = null;
  const MessageChoice.react(String this.emoji) : reply = false;
  final bool reply;
  final String? emoji;
}

/// Long-press menu on a message: a row of quick reactions (tap the current one again to remove it) and "Reply".
Future<MessageChoice?> showMessageActions(BuildContext context, {String? current}) => showModalBottomSheet<MessageChoice>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (final e in kQuickReactions)
                InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => Navigator.pop(ctx, MessageChoice.react(current == e ? '' : e)),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: current == e ? Theme.of(ctx).colorScheme.primary.withValues(alpha: 0.15) : null),
                    child: Text(e, style: const TextStyle(fontSize: 28)),
                  ),
                ),
            ]),
          ),
          ListTile(leading: const Icon(Icons.reply_rounded), title: const Text('Reply'), onTap: () => Navigator.pop(ctx, const MessageChoice.reply())),
        ]),
      ),
    );

/// The bar above the reply box while replying: who / what is being answered, with a ✕.
class ChatReplyBar extends StatelessWidget {
  const ChatReplyBar({super.key, required this.who, required this.text, required this.onCancel});
  final String who;
  final String text;
  final VoidCallback onCancel;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(8, 6, 8, 0),
        padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(10), border: const Border(left: BorderSide(color: Color(0xFF25D366), width: 4))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Replying to $who', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF128C7E))),
              Text(text.isEmpty ? 'Message' : text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
            ]),
          ),
          IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.close_rounded, size: 18), onPressed: onCancel),
        ]),
      );
}

/// The quoted message shown inside a reply's bubble.
class QuotedMessage extends StatelessWidget {
  const QuotedMessage({super.key, required this.who, required this.text});
  final String who;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(6), border: const Border(left: BorderSide(color: Color(0xFF25D366), width: 3))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(who, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF128C7E))),
          Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
        ]),
      );
}

/// The little emoji badge hanging off a bubble once a reaction was sent.
class ReactionBadge extends StatelessWidget {
  const ReactionBadge(this.emoji, {super.key});
  final String emoji;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: Theme.of(context).dividerColor)),
        child: Text(emoji, style: const TextStyle(fontSize: 14)),
      );
}

/// 🎙 — tap to record, then "Send" (or ✕ to throw the recording away). [onRecorded] gets the audio file's path; the phone's own format is kept
/// (AAC / m4a) and the server converts it to the Ogg/Opus WhatsApp plays as a voice message.
class VoiceRecordButton extends StatefulWidget {
  const VoiceRecordButton({super.key, required this.onRecorded, this.busy = false});
  final void Function(String path) onRecorded;
  final bool busy;
  @override
  State<VoiceRecordButton> createState() => _VoiceRecordButtonState();
}

class _VoiceRecordButtonState extends State<VoiceRecordButton> {
  static const _maxSeconds = 300;
  final _rec = AudioRecorder();
  Timer? _timer;
  bool _on = false;
  int _secs = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _rec.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      if (!await _rec.hasPermission()) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Allow the microphone to record a voice note.')));
        return;
      }
      final dir = await getTemporaryDirectory();
      await _rec.start(const RecordConfig(encoder: AudioEncoder.aacLc, numChannels: 1), path: '${dir.path}/voice-${DateTime.now().millisecondsSinceEpoch}.m4a');
      _secs = 0;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _secs++);
        if (_secs >= _maxSeconds) _finish(send: true);
      });
      setState(() => _on = true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not start recording.')));
    }
  }

  Future<void> _finish({required bool send}) async {
    _timer?.cancel();
    final path = await _rec.stop();
    if (mounted) setState(() => _on = false);
    if (path == null) return;
    if (!send || _secs < 1) {
      try { await File(path).delete(); } catch (_) {}
      if (send && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nothing was recorded.')));
      return;
    }
    widget.onRecorded(path);
  }

  String get _clock => '${_secs ~/ 60}:${(_secs % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    if (_on) {
      return Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Discard', icon: const Icon(Icons.close_rounded), onPressed: () => _finish(send: false)),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600, padding: const EdgeInsets.symmetric(horizontal: 12), visualDensity: VisualDensity.compact),
          onPressed: () => _finish(send: true),
          icon: const Icon(Icons.stop_rounded, size: 18),
          label: Text('Send $_clock'),
        ),
      ]);
    }
    return IconButton(tooltip: 'Record a voice note', onPressed: widget.busy ? null : _start, icon: widget.busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.mic_rounded));
  }
}

/// Writes [bytes] to a temp file (named with [ext]) and returns its path — how a file fetched on request is handed to the players.
Future<String> saveTempFile(List<int> bytes, String ext) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/chat-${DateTime.now().microsecondsSinceEpoch}.$ext');
  await f.writeAsBytes(bytes, flush: true);
  return f.path;
}

String extForMime(String mime, {String fallback = 'bin'}) {
  final m = mime.toLowerCase();
  if (m.contains('ogg') || m.contains('opus')) return 'ogg';
  if (m.contains('mp4') && m.startsWith('audio')) return 'm4a';
  if (m.contains('mpeg') && m.startsWith('audio')) return 'mp3';
  if (m.contains('webm')) return 'webm';
  if (m.contains('mp4')) return 'mp4';
  if (m.contains('jpeg') || m.contains('jpg')) return 'jpg';
  if (m.contains('png')) return 'png';
  if (m.contains('webp')) return 'webp';
  if (m.contains('pdf')) return 'pdf';
  return fallback;
}

/// A media message. When the file is already known ([media]['url']) it is drawn at once; when the thread left it out (too large / old) a button
/// fetches it through [loader] — which resolves to a local file path — so a long thread never downloads every old voice note and video.
class LazyChatMedia extends StatefulWidget {
  const LazyChatMedia({super.key, required this.type, required this.media, required this.textColor, this.loader});
  final String type;
  final Map media;
  final Color textColor;
  final Future<String> Function()? loader;
  @override
  State<LazyChatMedia> createState() => _LazyChatMediaState();
}

class _LazyChatMediaState extends State<LazyChatMedia> {
  String? _path;
  bool _busy = false;
  String _err = '';

  String get _t => widget.type == 'voice' || widget.type == 'ptt' ? 'audio' : widget.type;

  Future<void> _load() async {
    setState(() { _busy = true; _err = ''; });
    try {
      final p = await widget.loader!();
      if (mounted) setState(() => _path = p);
    } catch (e) {
      if (mounted) setState(() => _err = '$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUrl = '${widget.media['url'] ?? ''}'.isNotEmpty && widget.media['omitted'] != true;
    final voice = widget.media['voice'] == true || widget.type == 'voice' || widget.type == 'ptt';
    if (hasUrl || _path != null) {
      final m = {...widget.media, if (_path != null) 'url': 'file://$_path', if (voice) 'voice': true};
      return InboxMedia(type: _t, media: m, textColor: widget.textColor);
    }
    final label = switch (_t) { 'audio' => voice ? '🎤 Voice message' : '🎵 Audio', 'video' => '🎥 Video', 'image' || 'sticker' => '📷 Photo', _ => '📄 ${widget.media['filename'] ?? 'File'}' };
    final verb = switch (_t) { 'audio' => 'Play', 'video' => 'Play video', 'image' || 'sticker' => 'Show photo', _ => 'Open file' };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(child: Text(label, style: TextStyle(color: widget.textColor))),
        if (widget.loader != null) ...[
          const SizedBox(width: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 10)),
            onPressed: _busy ? null : _load,
            child: _busy ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : Text(verb, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ]),
      if (_err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(_err, style: const TextStyle(color: Colors.red, fontSize: 11))),
    ]);
  }
}

/// Decodes a `data:` url's payload (used by the WA Chat thread, which inlines small files).
List<int>? decodeDataUrl(String url) {
  final i = url.indexOf('base64,');
  if (!url.startsWith('data:') || i < 0) return null;
  try { return base64Decode(url.substring(i + 7)); } catch (_) { return null; }
}
