import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

bool _isLocal(String url) => url.startsWith('file://');
bool _isData(String url) => url.startsWith('data:');

/// A local file for a `file://` or inline `data:` url (an inline one is written to a temp file first); null for a normal web url.
Future<String?> _localFile(String url, String name) async {
  if (_isLocal(url)) return url.substring(7);
  if (_isData(url)) {
    final i = url.indexOf('base64,');
    if (i < 0) return null;
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/${DateTime.now().microsecondsSinceEpoch}-$name');
    await f.writeAsBytes(base64Decode(url.substring(i + 7)), flush: true);
    return f.path;
  }
  return null;
}

/// Real photo / voice note / video / file of a WA Cloud inbox message (`content.media`), drawn
/// the way WhatsApp does instead of a "[image]" placeholder.
class InboxMedia extends StatelessWidget {
  const InboxMedia({super.key, required this.type, required this.media, required this.textColor});

  final String type;
  final Map media;
  final Color textColor;

  String get _url => '${media['url'] ?? ''}';

  @override
  Widget build(BuildContext context) {
    switch (type) {
      case 'image':
      case 'sticker':
        return _image(context);
      case 'audio':
      case 'voice':
      case 'ptt':
        return _AudioBubble(url: _url, voice: media['voice'] == true || type != 'audio', color: textColor);
      case 'video':
        return _video(context);
      default:
        return _document(context);
    }
  }

  /// The picture itself: a web url, a file on the phone, or inline data.
  Widget _picture({double? width, double? height, required BoxFit fit, Widget Function(BuildContext, String)? placeholder, Widget Function(BuildContext, String, Object)? error}) {
    if (_isLocal(_url)) return Image.file(File(_url.substring(7)), width: width, height: height, fit: fit, errorBuilder: (c, e, s) => error?.call(c, _url, e) ?? const SizedBox());
    if (_isData(_url)) {
      final i = _url.indexOf('base64,');
      return Image.memory(base64Decode(i < 0 ? '' : _url.substring(i + 7)), width: width, height: height, fit: fit, errorBuilder: (c, e, s) => error?.call(c, _url, e) ?? const SizedBox());
    }
    return CachedNetworkImage(imageUrl: _url, width: width, height: height, fit: fit, placeholder: placeholder, errorWidget: error);
  }

  Widget _image(BuildContext context) {
    final sticker = type == 'sticker';
    return GestureDetector(
      onTap: () => showDialog(
        context: context,
        builder: (_) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(children: [
            Center(child: InteractiveViewer(child: _picture(fit: BoxFit.contain))),
            Positioned(
              top: 32,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ]),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(sticker ? 0 : 8),
        child: _picture(
          width: sticker ? 130 : 220,
          height: sticker ? 130 : null,
          fit: sticker ? BoxFit.contain : BoxFit.cover,
          placeholder: (_, __) => const SizedBox(width: 220, height: 160, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
          error: (_, __, ___) => _fallback(Icons.broken_image_rounded, 'Photo unavailable'),
        ),
      ),
    );
  }

  Widget _video(BuildContext context) => InkWell(
        onTap: () async {
          final local = await _localFile(_url, 'video.mp4');
          if (local != null && context.mounted) { await showDialog(context: context, builder: (_) => _VideoDialog(path: local)); return; }   // a file on the phone plays right here
          launchUrl(Uri.parse(_url), mode: LaunchMode.externalApplication);
        },
        child: Container(
          width: 220,
          height: 140,
          decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(8)),
          child: const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 52)),
        ),
      );

  Widget _document(BuildContext context) {
    final name = '${media['filename'] ?? 'Document'}';
    final mime = '${media['mime'] ?? ''}'.split('/').last.toUpperCase();
    final size = _size(media['size']);
    return InkWell(
      onTap: () async {
        final local = await _localFile(_url, name);
        if (local != null) { await Share.shareXFiles([XFile(local, name: name)]); return; }   // a file on the phone: hand it to whatever app opens it
        launchUrl(Uri.parse(_url), mode: LaunchMode.externalApplication);
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: textColor.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(mime == 'PDF' ? Icons.picture_as_pdf_rounded : Icons.insert_drive_file_rounded, size: 30, color: textColor),
          const SizedBox(width: 10),
          Flexible(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: textColor)),
              Text([mime, size].where((e) => e.isNotEmpty).join(' · '),
                  style: TextStyle(fontSize: 11, color: textColor.withValues(alpha: 0.6))),
            ]),
          ),
          const SizedBox(width: 6),
          Icon(Icons.download_rounded, size: 20, color: textColor.withValues(alpha: 0.7)),
        ]),
      ),
    );
  }

  Widget _fallback(IconData icon, String label) => Padding(
        padding: const EdgeInsets.all(8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: textColor.withValues(alpha: 0.6)),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontStyle: FontStyle.italic, color: textColor.withValues(alpha: 0.6))),
        ]),
      );

  static String _size(Object? v) {
    final n = num.tryParse('${v ?? ''}');
    if (n == null || n <= 0) return '';
    if (n < 1024) return '$n B';
    if (n < 1024 * 1024) return '${(n / 1024).toStringAsFixed(0)} KB';
    return '${(n / 1024 / 1024).toStringAsFixed(1)} MB';
  }
}

class _AudioBubble extends StatefulWidget {
  const _AudioBubble({required this.url, required this.voice, required this.color});
  final String url;
  final bool voice;
  final Color color;
  @override
  State<_AudioBubble> createState() => _AudioBubbleState();
}

class _AudioBubbleState extends State<_AudioBubble> {
  final _player = AudioPlayer();
  final _subs = <StreamSubscription>[];
  bool _playing = false;
  Duration _pos = Duration.zero;
  Duration _dur = Duration.zero;

  @override
  void initState() {
    super.initState();
    _subs.addAll([
      _player.onPlayerStateChanged.listen((s) => mounted ? setState(() => _playing = s == PlayerState.playing) : null),
      _player.onPositionChanged.listen((p) => mounted ? setState(() => _pos = p) : null),
      _player.onDurationChanged.listen((d) => mounted ? setState(() => _dur = d) : null),
      _player.onPlayerComplete.listen((_) => mounted ? setState(() { _playing = false; _pos = Duration.zero; }) : null),
    ]);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.pause();
    } else {
      final local = await _localFile(widget.url, 'voice');
      await _player.play(local != null ? DeviceFileSource(local) : UrlSource(widget.url));
    }
  }

  String _fmt(Duration d) => '${d.inMinutes}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final total = _dur.inMilliseconds;
    final progress = total > 0 ? (_pos.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;
    return SizedBox(
      width: 230,
      child: Row(children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: widget.color, size: 30),
          onPressed: _toggle,
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LinearProgressIndicator(value: progress, minHeight: 3, color: widget.color, backgroundColor: widget.color.withValues(alpha: 0.2)),
            const SizedBox(height: 4),
            Text(_dur == Duration.zero ? (widget.voice ? 'Voice message' : 'Audio') : _fmt(_playing || _pos > Duration.zero ? _pos : _dur),
                style: TextStyle(fontSize: 11, color: widget.color.withValues(alpha: 0.7))),
          ]),
        ),
        if (widget.voice) Icon(Icons.mic_rounded, size: 18, color: widget.color.withValues(alpha: 0.7)),
      ]),
    );
  }
}

/// Full-screen player for a video that is a file on the phone.
class _VideoDialog extends StatefulWidget {
  const _VideoDialog({required this.path});
  final String path;
  @override
  State<_VideoDialog> createState() => _VideoDialogState();
}

class _VideoDialogState extends State<_VideoDialog> {
  late final VideoPlayerController _c = VideoPlayerController.file(File(widget.path));
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _c.initialize().then((_) { if (mounted) { setState(() => _ready = true); _c.play(); } });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(children: [
          Center(child: _ready ? GestureDetector(onTap: () => setState(() => _c.value.isPlaying ? _c.pause() : _c.play()), child: AspectRatio(aspectRatio: _c.value.aspectRatio, child: VideoPlayer(_c))) : const CircularProgressIndicator()),
          Positioned(top: 32, right: 8, child: IconButton(icon: const Icon(Icons.close_rounded, color: Colors.white), onPressed: () => Navigator.of(context).pop())),
        ]),
      );
}
