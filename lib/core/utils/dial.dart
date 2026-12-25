/// The number to hand to the phone's dialer. Numbers are often stored with the country code but WITHOUT the "+" (919876543210) — dialled as
/// they are, the phone reads that as a local number and rings the wrong person. So:
///   +91 98765 43210        → +919876543210   (the + is kept)
///   0091 98765 43210       → +919876543210   (00 is the international prefix)
///   919876543210           → +919876543210   (11+ digits = country code already in front)
///   09876543210 / 9876543210 → as typed       (a local number — the phone's own region applies)
String dialNumber(Object? raw) {
  final t = '${raw ?? ''}'.trim();
  final d = t.replaceAll(RegExp(r'\D'), '');
  if (d.isEmpty) return '';
  if (t.startsWith('+')) return '+$d';
  if (d.startsWith('00') && d.length > 4) return '+${d.substring(2)}';
  if (d.startsWith('0')) return d;           // a trunk-prefixed local number
  if (d.length >= 11) return '+$d';          // country code without the +
  return d;
}

/// `tel:` link for [dialNumber] — '' when there is no number.
String dialUrl(Object? raw) {
  final n = dialNumber(raw);
  return n.isEmpty ? '' : 'tel:$n';
}
