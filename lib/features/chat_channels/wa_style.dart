import 'package:flutter/material.dart';

/// The WhatsApp look, shared by the chat landing pages (WA Cloud · WA Chat · Instagram · Messenger · Website widget):
/// a pill search bar, green filter pills, initial avatars and chat rows with the time on the right and a green unread badge.
const waGreen = Color(0xFF25D366);
const waGreenDark = Color(0xFF1FA855);
const waPillOn = Color(0xFFD9FDD3);
const waPillOnText = Color(0xFF14532D);

/// A round avatar with the first letter of the name (WhatsApp shows a photo; we have none).
class WaAvatar extends StatelessWidget {
  const WaAvatar(this.name, {super.key, required this.color, this.size = 52});
  final String name;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = name.trim();
    final letter = t.isEmpty ? '#' : String.fromCharCode(t.runes.first).toUpperCase();
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: color.withValues(alpha: 0.15),
      child: Text(letter, style: TextStyle(color: color, fontSize: size * 0.4, fontWeight: FontWeight.w700)),
    );
  }
}

/// The rounded grey search bar at the top of the list.
class WaSearchBar extends StatelessWidget {
  const WaSearchBar({super.key, required this.controller, required this.onChanged, this.hint = 'Search name or number'});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, __) => v.text.isEmpty ? const SizedBox.shrink() : IconButton(icon: const Icon(Icons.close_rounded), onPressed: () { controller.clear(); onChanged(''); }),
          ),
          filled: true,
          fillColor: dark ? const Color(0xFF202C33) : const Color(0xFFF0F2F5),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(26), borderSide: BorderSide.none),
        ),
      ),
    );
  }
}

/// One row of rounded filter pills (All · Unread · …); the picked one is light green.
class WaPills extends StatelessWidget {
  const WaPills({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          for (var i = 0; i < labels.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: i == index ? (dark ? const Color(0xFF103629) : waPillOn) : (dark ? const Color(0xFF202C33) : const Color(0xFFF0F2F5)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(labels[i], style: TextStyle(fontSize: 13.5, fontWeight: i == index ? FontWeight.w700 : FontWeight.w500, color: i == index ? (dark ? waGreen : waPillOnText) : null)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A chat row: avatar, name and time on the first line, the last message and the unread badge on the second.
class WaChatTile extends StatelessWidget {
  const WaChatTile({super.key, required this.title, required this.subtitle, required this.time, required this.color, required this.onTap, this.unread = 0, this.unreadDot = false, this.starred = false, this.extra});
  final String title, subtitle, time;
  final Color color;
  final VoidCallback onTap;
  final int unread;

  /// true = show a plain green dot instead of the number (for chats that only know "waiting for you", not how many).
  final bool unreadDot;
  final bool starred;

  /// Anything to show under the last message (a status chip, an Accept button …).
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).hintColor;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          WaAvatar(title, color: color),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16.5, fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w600))),
                const SizedBox(width: 8),
                Text(time, style: TextStyle(fontSize: 12, color: unread > 0 ? waGreenDark : muted, fontWeight: unread > 0 ? FontWeight.w600 : FontWeight.w400)),
              ]),
              const SizedBox(height: 3),
              Row(children: [
                Expanded(child: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: unread > 0 ? null : muted))),
                if (starred) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B))),
                if (unread > 0 && unreadDot)
                  Container(margin: const EdgeInsets.only(left: 8), width: 12, height: 12, decoration: const BoxDecoration(color: waGreen, shape: BoxShape.circle))
                else if (unread > 0)
                  Container(
                    margin: const EdgeInsets.only(left: 6),
                    constraints: const BoxConstraints(minWidth: 21, minHeight: 21),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: waGreen, borderRadius: BorderRadius.circular(11)),
                    child: Text(unread > 99 ? '99+' : '$unread', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
              ]),
              if (extra != null) Padding(padding: const EdgeInsets.only(top: 6), child: extra),
            ]),
          ),
        ]),
      ),
    );
  }
}
