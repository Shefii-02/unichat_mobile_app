import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:unichat_mobile_app/features/attendance/attendance_location.dart';
import 'package:unichat_mobile_app/features/attendance/widgets/swipe_action_button.dart';

/// "Mark attendance" camera screen. Shows the live time (h:mm:ss am/pm) and date, reads the location by itself while the camera opens
/// (latitude / longitude, no map), then capture → review → swipe to mark attendance.
/// Selfie camera screen: live front-camera preview at its normal aspect ratio, a shutter button, and — once a shot is taken — a
/// review step with Retake / OK before the photo is handed back to the
/// caller. Pushed with `Navigator.push<XFile>`; returns null if cancelled.
class SelfieCapturePage extends StatefulWidget {
  const SelfieCapturePage({super.key});

  @override
  State<SelfieCapturePage> createState() => _SelfieCapturePageState();
}

class _SelfieCapturePageState extends State<SelfieCapturePage> {
  CameraController? _controller;
  XFile? _captured;
  String? _error;
  bool _initializing = true;
  bool _capturing = false;

  /// Opening the camera can hang (another app is using it, a permission prompt was dismissed) — never leave the person on a spinner.
  static const cameraOpenLimit = Duration(seconds: 12);

  Timer? _clock;
  DateTime _now = DateTime.now();

  /// The location read while the camera is open: null = not yet / not available.
  Position? _fix;
  bool _locating = true;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _init();
    _locate();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final p = await bestEffortPosition(limit: const Duration(seconds: 12));
    if (!mounted) return;
    if (p != null) rememberCameraScreenFix(p);
    setState(() {
      _fix = p;
      _locating = false;
    });
  }

  Future<void> _init() async {
    setState(() {
      _initializing = true;
      _error = null;
    });
    try {
      final cameras = await availableCameras().timeout(cameraOpenLimit);
      if (cameras.isEmpty) {
        setState(() {
          _error = 'No camera available on this device.';
          _initializing = false;
        });
        return;
      }
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize().timeout(
        cameraOpenLimit,
        onTimeout: () {
          controller.dispose();
          throw TimeoutException('camera did not open');
        },
      );
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _initializing = false;
      });
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _error =
              'The camera is taking too long to open. Close other apps that use the camera, then try again.';
          _initializing = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
              'Could not open the camera. Check camera permission in Settings.';
          _initializing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    final c = _controller;
    if (c == null ||
        !c.value.isInitialized ||
        c.value.isTakingPicture ||
        _capturing)
      return;
    setState(() {
      _capturing = true;
      _error = null;
    });
    try {
      final file = await c.takePicture().timeout(const Duration(seconds: 8));
      if (mounted)
        setState(() {
          _captured = file;
          _capturing = false;
        });
    } catch (_) {
      // say so — a silent failure looked like a dead Capture button
      if (mounted)
        setState(() {
          _capturing = false;
          _notice = 'Could not take the photo — please try again.';
        });
    }
  }

  String? _notice;

  /// The live time and today's date, in the person's own clock.
  Widget _timeBar() {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            DateFormat('h:mm:ss a').format(_now),
            key: const ValueKey('camera-time'),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: primary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            DateFormat('EEEE, d MMMM yyyy').format(_now),
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  /// Where the person is, read automatically: coordinates and accuracy, or a clear "not available" with a retry.
  Widget _locationRow() {
    final p = _fix;
    final Widget icon, text;
    if (_locating) {
      icon = const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
      text = const Text(
        'Getting your location…',
        style: TextStyle(fontSize: 12.5),
      );
    } else if (p != null) {
      icon = const Icon(
        Icons.location_on_rounded,
        size: 18,
        color: Color(0xFF16A34A),
      );
      text = Text(
        '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}  ·  ±${p.accuracy.round()} m',
        key: const ValueKey('camera-location'),
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
      );
    } else {
      icon = const Icon(
        Icons.location_off_rounded,
        size: 18,
        color: Color(0xFFDC2626),
      );
      text = const Text(
        'Location not available',
        style: TextStyle(fontSize: 12.5, color: Color(0xFFDC2626)),
      );
    }
    return Row(
      children: [
        icon,
        const SizedBox(width: 8),
        Expanded(child: text),
        if (!_locating && p == null)
          TextButton(onPressed: _locate, child: const Text('Retry')),
      ],
    );
  }

  void _retake() => setState(() => _captured = null);

  @override
  Widget build(BuildContext context) {
    // Modal card (same look as the web "Take a selfie" dialog) — shown via showDialog.
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _captured == null ? '📷 Take a selfie' : '📷 Mark attendance',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            _timeBar(),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ColoredBox(
                color: Colors.black,
                child: Center(child: _frame()),
              ),
            ),
            if (_notice != null && _captured == null) ...[
              const SizedBox(height: 10),
              Text(
                _notice!,
                key: const ValueKey('selfie-notice'),
                style: const TextStyle(color: Colors.red, fontSize: 13),
              ),
            ],
            const SizedBox(height: 10),
            _locationRow(),
            const SizedBox(height: 14),
            _actions(),
          ],
        ),
      ),
    );
  }

  /// The app theme makes every FilledButton "full width × 52" (`minimumSize: Size.fromHeight(52)`). Inside this dialog's Row that means an
  /// INFINITE width, so the dialog failed to lay out and the selfie screen never appeared. Give these buttons a normal, content-sized minimum.
  static final _buttonStyle = FilledButton.styleFrom(
    minimumSize: const Size(0, 44),
  );

  Widget _actions() {
    if (_captured != null) {
      return Column(
        children: [
          SwipeActionButton(
            label: 'Swipe to mark attendance',
            icon: Icons.fingerprint_rounded,
            color: Theme.of(context).colorScheme.primary,
            height: 52,
            onSwipe: () async {
              if (mounted) Navigator.pop(context, _captured);
            },
          ),
          TextButton(onPressed: _retake, child: const Text('Retake')),
        ],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 8),
        if (_error == null)
          FilledButton(
            style: _buttonStyle,
            key: const ValueKey('selfie-capture'),
            onPressed:
                (_initializing || _capturing)
                    ? null
                    : () {
                      _notice = null;
                      _capture();
                    },
            child:
                _capturing
                    ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                    : const Text('Capture'),
          )
        else
          FilledButton(
            style: _buttonStyle,
            key: const ValueKey('selfie-retry'),
            onPressed: _init,
            child: const Text('Try again'),
          ),
      ],
    );
  }

  Widget _frame() {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _error!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
      );
    }
    final c = _controller;
    if (_initializing || c == null || !c.value.isInitialized) {
      return const SizedBox(
        height: 260,
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    final ratio = 1 / c.value.aspectRatio;
    return AspectRatio(
      aspectRatio: ratio,
      child:
          _captured != null
              ? Image.file(File(_captured!.path), fit: BoxFit.cover)
              : Transform.scale(scaleX: -1, child: CameraPreview(c)),
    );
  }
}
