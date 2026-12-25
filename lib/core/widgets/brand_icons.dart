import 'package:flutter/material.dart';

/// The phone-call and WhatsApp pictures (assets/images/call.png, assets/images/whatsapp-icon.png) — used wherever a button means "call" or
/// "WhatsApp" instead of a Material glyph. They are rounded squares, so they need no circle or tint behind them.
class CallBrandIcon extends StatelessWidget {
  const CallBrandIcon({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) => Image.asset('assets/images/call.png', width: size, height: size, semanticLabel: 'Call');
}

class WhatsAppBrandIcon extends StatelessWidget {
  const WhatsAppBrandIcon({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) => Image.asset('assets/images/whatsapp-icon.png', width: size, height: size, semanticLabel: 'WhatsApp');
}
