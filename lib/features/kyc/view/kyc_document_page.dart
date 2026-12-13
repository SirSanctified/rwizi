import 'dart:io' show File;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../services/file_pick_service.dart';
import '../bloc/camera_permission_cubit.dart';
import '../bloc/kyc_flow_cubit.dart';
import '../bloc/kyc_flow_state.dart';
import '../kyc_flow.dart';
// Until the real Liveness and Photo review screens replace them.
import 'kyc_step_placeholders.dart' show KycReviewPage, KycSelfiePage;

/// The camera UI stays dark in both themes, like the system camera app.
const Color _cameraBackground = Color(0xFF1C2422);

/// Step 1 of 3: pick the document and photograph it, or upload it.
///
/// One screen does what five did. The preview box shows the live camera or,
/// when the camera can't be used yet, a panel that explains why and what to
/// do: allow it, ask again, open Settings, or use the sample document.
/// Upload a file works in every state.
///
/// The camera belongs to this screen's State, not a cubit: it must be
/// released whenever the screen is covered or the app is hidden.
class KycDocumentPage extends StatefulWidget {
  const KycDocumentPage({super.key});

  @override
  State<KycDocumentPage> createState() => _KycDocumentPageState();
}

class _KycDocumentPageState extends State<KycDocumentPage> with RouteAware {
  CameraController? _camera;
  bool _starting = false;

  /// False once the camera should stop, so a start that finishes late
  /// throws its controller away instead of showing it.
  bool _wantCamera = false;

  /// The last upload that failed UploadRules, shown under the tips.
  ({String title, String message})? _uploadProblem;

  late final AppLifecycleListener _lifecycle;
  RouteObserver<ModalRoute<void>>? _routeObserver;
  ModalRoute<void>? _subscribedRoute;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: _stopCamera, // the camera plugin's rule
      onResume: _resumeIfShown, // also covers coming back from Settings
    );
    _checkAndStart(); // checks only: the system prompt waits for a tap
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is! ModalRoute<void>) return;

    RouteObserver<ModalRoute<void>>? observer;
    for (final candidate in Navigator.of(context).widget.observers) {
      if (candidate is RouteObserver<ModalRoute<void>>) {
        observer = candidate;
        break;
      }
    }
    if (observer == null ||
        (identical(_routeObserver, observer) &&
            identical(_subscribedRoute, route))) {
      return;
    }

    if (_routeObserver != null && _subscribedRoute != null) {
      _routeObserver!.unsubscribe(this);
    }
    _routeObserver = observer;
    _subscribedRoute = route;
    observer.subscribe(this, route);
  }

  @override
  void dispose() {
    if (_routeObserver != null) _routeObserver!.unsubscribe(this);
    _lifecycle.dispose();
    _wantCamera = false;
    _camera?.dispose();
    super.dispose();
  }

  // RouteAware: Liveness or Photo review covers this screen, then Back or a
  // Retake uncovers it.

  @override
  void didPushNext() => _stopCamera();

  @override
  void didPopNext() => _checkAndStart();

  // Camera

  void _resumeIfShown() {
    // Resuming while Photo review covers this screen must not start the camera.
    if (ModalRoute.of(context)?.isCurrent ?? false) _checkAndStart();
  }

  Future<void> _checkAndStart() async {
    final access = await context.read<CameraPermissionCubit>().check();
    if (!mounted || access != CameraPermissionState.granted) return;
    await _startCamera();
  }

  Future<void> _allowCamera() async {
    final access = await context.read<CameraPermissionCubit>().request();
    if (!mounted || access != CameraPermissionState.granted) return;
    await _startCamera();
  }

  Future<void> _startCamera() async {
    if (_camera != null || _starting) return;
    _starting = true;
    _wantCamera = true;
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final back = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false, // photos only, so no microphone permission
      );
      await controller.initialize();
      if (!mounted || !_wantCamera) {
        await controller.dispose();
        return;
      }
      setState(() => _camera = controller);
    } on CameraException {
      await controller?.dispose();
      _showProblem('The camera didn’t start. Try again, or upload a file.');
    } finally {
      _starting = false;
    }
  }

  void _stopCamera() {
    _wantCamera = false;
    final controller = _camera;
    if (controller == null) return;
    setState(() => _camera = null); // drop the preview before disposing
    controller.dispose();
  }

  // Adding photos

  Future<void> _shoot() async {
    final controller = _camera;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      return;
    }
    final flow = context.read<KycFlowCubit>();
    try {
      final picture = await controller.takePicture();
      if (!mounted) {
        // The flow closed meanwhile: never leave the plain JPEG behind.
        await File(picture.path).delete();
        return;
      }
      setState(() => _uploadProblem = null);
      await flow.photoTaken(picture.path);
    } on CameraException {
      _showProblem('That photo didn’t work. Try again.');
    }
  }

  Future<void> _upload() async {
    final flow = context.read<KycFlowCubit>();
    final chosen = await context.read<FilePickService>().pickDocument();
    if (chosen == null) return; // the person cancelled

    final name = chosen.path.split(RegExp(r'[\\/]')).last;
    switch (UploadRules.check(
      header: chosen.header,
      sizeInBytes: chosen.sizeInBytes,
    )) {
      case UploadAccepted(:final kind):
        if (mounted) setState(() => _uploadProblem = null);
        await flow.fileUploaded(chosen.path, kind);
      case UploadTooLarge(:final sizeInBytes):
        await flow.uploadRejected(chosen.path);
        if (!mounted) return;
        setState(
          () => _uploadProblem = (
            title: 'That file is too big',
            message:
                '$name is ${_megabytes(sizeInBytes)}. The limit is '
                '${_megabytes(UploadRules.maxBytes)}, so try a smaller file.',
          ),
        );
      case UploadUnsupported():
        await flow.uploadRejected(chosen.path);
        if (!mounted) return;
        setState(
          () => _uploadProblem = (
            title: 'That file type can’t be used',
            message: 'Choose a JPG, PNG or PDF of your document.',
          ),
        );
    }
  }

  Future<void> _useSample() async {
    final flow = context.read<KycFlowCubit>();
    final side = flow.state.nextSide;
    if (side == null) return;
    final data = await rootBundle.load('assets/kyc/sample_id_${side.name}.jpg');
    await flow.sampleUsed(data.buffer.asUint8List());
  }

  // Moving on

  Future<void> _switchDocument(DocumentType type) async {
    final flow = context.read<KycFlowCubit>();
    if (type == flow.state.documentType) return;
    if (flow.state.front != null || flow.state.back != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Switch document?'),
          content: const Text('The photos you took will be deleted.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Switch'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() => _uploadProblem = null);
    flow.chooseDocument(type);
  }

  /// Every photo is in: Liveness next, or straight back to Photo review when
  /// liveness already passed (the person came here to retake a photo).
  void _goOn() {
    final passed =
        context.read<KycFlowCubit>().state.liveness == LivenessResult.passed;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => passed ? const KycReviewPage() : const KycSelfiePage(),
      ),
    );
  }

  void _close() {
    if (context.read<KycFlowCubit>().state.photos.isEmpty) {
      leaveKycFlow(context, KycOutcome.cancelled);
    } else {
      confirmLeaveKycFlow(context); // asks, deletes the photos, leaves
    }
  }

  void _showProblem(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Megabytes the way phones show file sizes: 1 MB = 1,000,000 bytes.
  static String _megabytes(int bytes) {
    final mb = bytes / 1000000;
    return mb == mb.roundToDouble()
        ? '${mb.round()} MB'
        : '${mb.toStringAsFixed(1)} MB';
  }

  static String _instruction(DocumentType type, PhotoSide? side) =>
      switch ((type.needsBack, side)) {
        (_, null) => 'All photos taken',
        (false, _) => 'Fit the photo page inside the frame',
        (true, PhotoSide.front) => 'Fit the front inside the frame',
        (true, PhotoSide.back) => 'Now the back of your card',
      };

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final flow = context.watch<KycFlowCubit>().state;
    final access = context.watch<CameraPermissionCubit>().state;
    final side = flow.nextSide;
    final canAdd = !flow.isSavingPhoto && side != null;

    return MultiBlocListener(
      listeners: [
        BlocListener<KycFlowCubit, KycFlowState>(
          // Once, when the last photo lands; not every time this screen
          // comes back into view.
          listenWhen: (previous, current) =>
              !previous.photosComplete && current.photosComplete,
          listener: (context, _) => _goOn(),
        ),
        BlocListener<KycFlowCubit, KycFlowState>(
          listenWhen: (previous, current) =>
              !previous.photoSaveFailed && current.photoSaveFailed,
          listener: (context, _) =>
              _showProblem('That photo couldn’t be saved. Try again.'),
        ),
      ],
      child: Scaffold(
        backgroundColor: tokens.background,
        body: SafeArea(
          child: Column(
            children: [
              _Header(onClose: _close),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    RwSpace.lg,
                    RwSpace.xs,
                    RwSpace.lg,
                    RwSpace.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _StepProgress(),
                      const SizedBox(height: RwSpace.md),
                      _DocumentSegments(
                        selected: flow.documentType,
                        onSelected: flow.isSavingPhoto ? null : _switchDocument,
                      ),
                      const SizedBox(height: RwSpace.md),
                      _PreviewBox(
                        access: access,
                        camera: _camera,
                        document: flow.documentType,
                        side: side,
                        onAllow: _allowCamera,
                        onOpenSettings: () => context
                            .read<CameraPermissionCubit>()
                            .openSettings(),
                        onUseSample: canAdd ? _useSample : null,
                      ),
                      const SizedBox(height: RwSpace.md),
                      // Announced when the side changes ("Now the back...").
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _instruction(flow.documentType, side),
                          textAlign: TextAlign.center,
                          style: RwType.title.copyWith(color: tokens.ink),
                        ),
                      ),
                      const SizedBox(height: RwSpace.sm),
                      const _Tips(),
                      if (_uploadProblem case final problem?) ...[
                        const SizedBox(height: RwSpace.md),
                        _ProblemBanner(
                          title: problem.title,
                          message: problem.message,
                        ),
                      ],
                      const SizedBox(height: RwSpace.md),
                      const _PrivacyNote(),
                    ],
                  ),
                ),
              ),
              _CaptureBar(
                onUpload: canAdd ? _upload : null,
                onShutter: canAdd && _camera != null ? _shoot : null,
                saving: flow.isSavingPhoto,
                taken: [flow.front, flow.back].nonNulls.length,
                needed: flow.documentType.needsBack ? 2 : 1,
                onReview: flow.photosComplete ? _goOn : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        RwSpace.xxs,
        RwSpace.xxs,
        RwSpace.lg,
        0,
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            color: tokens.ink,
            onPressed: onClose,
          ),
          Expanded(
            child: Text(
              'Verify identity',
              style: RwType.title.copyWith(color: tokens.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: i == 0 ? tokens.primary : tokens.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: RwSpace.sm),
        Text(
          'Step 1 of 3 · Your document',
          style: RwType.label.copyWith(
            color: tokens.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// Passport, National ID, Licence. Move it to rw_ui as RwSegmentedControl
/// once a second screen needs one.
class _DocumentSegments extends StatelessWidget {
  const _DocumentSegments({required this.selected, required this.onSelected});

  final DocumentType selected;

  /// Null while a photo is saving.
  final ValueChanged<DocumentType>? onSelected;

  static String _label(DocumentType type) => switch (type) {
    DocumentType.passport => 'Passport',
    DocumentType.nationalId => 'National ID',
    DocumentType.drivingLicence => 'Licence',
  };

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final onSelected = this.onSelected;
    return Semantics(
      container: true,
      label: 'Document',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(RwRadius.pill),
          border: Border.all(color: tokens.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(RwSpace.xxs),
          child: Row(
            children: [
              for (final type in DocumentType.values)
                Expanded(
                  child: _Segment(
                    label: _label(type),
                    selected: type == selected,
                    onTap: onSelected == null ? null : () => onSelected(type),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? tokens.ink : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: RwSpace.xxs),
                child: Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: RwType.label.copyWith(
                    color: selected ? tokens.onInk : tokens.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The live camera inside the document frame, or a panel saying why the
/// camera can't be used yet.
class _PreviewBox extends StatelessWidget {
  const _PreviewBox({
    required this.access,
    required this.camera,
    required this.document,
    required this.side,
    required this.onAllow,
    required this.onOpenSettings,
    required this.onUseSample,
  });

  final CameraPermissionState access;
  final CameraController? camera;
  final DocumentType document;
  final PhotoSide? side;
  final VoidCallback onAllow;
  final VoidCallback onOpenSettings;

  /// Null once every photo is in, or while one is saving.
  final VoidCallback? onUseSample;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final camera = this.camera;
    final radius = BorderRadius.circular(RwRadius.xxl);

    return LayoutBuilder(
      builder: (context, constraints) {
        // The designed shape: 342 x 288 on a 390-wide phone.
        final height = constraints.maxWidth * 288 / 342;

        if (access == CameraPermissionState.granted && camera != null) {
          return ClipRRect(
            borderRadius: radius,
            child: SizedBox(
              height: height,
              child: ColoredBox(
                color: _cameraBackground,
                child: _LiveCamera(
                  camera: camera,
                  document: document,
                  side: side,
                ),
              ),
            ),
          );
        }

        // A panel may grow past the camera's height with large text.
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: radius,
              border: Border.all(color: tokens.line),
            ),
            child: Padding(
              padding: const EdgeInsets.all(RwSpace.lg),
              child: Center(child: _panel()),
            ),
          ),
        );
      },
    );
  }

  Widget _panel() => switch (access) {
    // Checking, or allowed and the camera is still starting.
    CameraPermissionState.unknown ||
    CameraPermissionState.granted => const CircularProgressIndicator(),
    CameraPermissionState.notAsked => _AccessPanel(
      icon: Icons.photo_camera_outlined,
      tone: _Tone.primary,
      title: 'Allow camera access',
      message:
          'Rwizi uses the camera only to photograph your document. '
          'Photos are encrypted and deleted after review.',
      action: ('Allow camera', onAllow),
      caption: 'Your phone asks you next.',
    ),
    CameraPermissionState.denied => _AccessPanel(
      icon: Icons.no_photography_outlined,
      tone: _Tone.problem,
      title: 'Camera access is off',
      message:
          'Rwizi needs the camera to photograph your document. '
          'You can also upload a file.',
      action: ('Ask again', onAllow),
    ),
    CameraPermissionState.permanentlyDenied => _AccessPanel(
      icon: Icons.no_photography_outlined,
      tone: _Tone.problem,
      title: 'Camera access is off',
      message:
          'Turn on Camera for Rwizi in Settings, then come back here. '
          'Or upload a file.',
      action: ('Open Settings', onOpenSettings),
    ),
    CameraPermissionState.restricted => const _AccessPanel(
      icon: Icons.lock_outline,
      tone: _Tone.neutral,
      title: 'The camera is blocked',
      message:
          'Parental controls or a work profile block the camera on this '
          'phone. Upload a photo or PDF of your document instead.',
    ),
    CameraPermissionState.noCamera => _AccessPanel(
      icon: Icons.no_photography_outlined,
      tone: _Tone.neutral,
      title: 'No camera on this device',
      message:
          'This happens on simulators and computers. Use our sample '
          'document to try the flow, or upload a file.',
      action: switch (onUseSample) {
        final use? => ('Use the sample document', use),
        null => null,
      },
    ),
  };
}

class _LiveCamera extends StatelessWidget {
  const _LiveCamera({
    required this.camera,
    required this.document,
    required this.side,
  });

  final CameraController camera;
  final DocumentType document;
  final PhotoSide? side;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final chip = switch ((document.needsBack, side)) {
      (_, null) => null,
      (false, _) => 'Photo page',
      (true, PhotoSide.front) => 'Front · 1 of 2',
      (true, PhotoSide.back) => 'Back · 2 of 2',
    };
    return Semantics(
      label: 'Camera preview',
      child: Stack(
        fit: StackFit.expand,
        children: [
          _CoverPreview(camera),
          CustomPaint(
            painter: _FramePainter(
              aspectRatio: document.aspectRatio,
              color: tokens.accent,
            ),
          ),
          if (chip != null)
            Positioned(
              top: RwSpace.sm,
              left: 0,
              right: 0,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(RwRadius.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      chip,
                      style: RwType.caption.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// CameraPreview keeps the sensor's shape (usually 4:3). This crops it to
/// fill the box instead.
class _CoverPreview extends StatelessWidget {
  const _CoverPreview(this.controller);

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    // Reported landscape (width > height), so swapped for a portrait phone.
    final size = controller.value.previewSize ?? const Size(4, 3);
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.height,
          height: size.width,
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}

/// Dims the preview outside a frame the shape of the document, and draws
/// its four corners. Move it to rw_ui as RwCameraFrame when Liveness needs
/// a frame of its own.
class _FramePainter extends CustomPainter {
  const _FramePainter({required this.aspectRatio, required this.color});

  final double aspectRatio;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 0.79;
    final frame = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(const Offset(0, 8)), // room for the chip above
        width: width,
        height: width / aspectRatio,
      ),
      const Radius.circular(16),
    );

    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(frame),
      Paint()..color = const Color(0x80060A09),
    );

    const arm = 24.0;
    final r = frame.outerRect;
    canvas.drawPath(
      Path()
        ..moveTo(r.left, r.top + arm)
        ..lineTo(r.left, r.top)
        ..lineTo(r.left + arm, r.top)
        ..moveTo(r.right - arm, r.top)
        ..lineTo(r.right, r.top)
        ..lineTo(r.right, r.top + arm)
        ..moveTo(r.right, r.bottom - arm)
        ..lineTo(r.right, r.bottom)
        ..lineTo(r.right - arm, r.bottom)
        ..moveTo(r.left + arm, r.bottom)
        ..lineTo(r.left, r.bottom)
        ..lineTo(r.left, r.bottom - arm),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) =>
      oldDelegate.aspectRatio != aspectRatio || oldDelegate.color != color;
}

enum _Tone { primary, problem, neutral }

/// What the preview box shows when the camera can't be used. Liveness needs
/// the same panels: move it to view/widgets/ when that screen arrives.
class _AccessPanel extends StatelessWidget {
  const _AccessPanel({
    required this.icon,
    required this.tone,
    required this.title,
    required this.message,
    this.action,
    this.caption,
  });

  final IconData icon;
  final _Tone tone;
  final String title;
  final String message;

  /// The button's label and what it does.
  final (String, VoidCallback)? action;

  final String? caption;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final (background, foreground) = switch (tone) {
      _Tone.primary => (tokens.primaryTint, tokens.primary),
      _Tone.problem => (tokens.failedTint, tokens.failedInk),
      _Tone.neutral => (tokens.disabledFill, tokens.inkMuted),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: background, shape: BoxShape.circle),
          child: Icon(icon, color: foreground),
        ),
        const SizedBox(height: RwSpace.xs),
        Text(
          title,
          textAlign: TextAlign.center,
          style: RwType.title.copyWith(color: tokens.ink),
        ),
        const SizedBox(height: RwSpace.xxs),
        Text(
          message,
          textAlign: TextAlign.center,
          style: RwType.body.copyWith(color: tokens.inkMuted),
        ),
        if (action case (final label, final onPressed)) ...[
          const SizedBox(height: RwSpace.sm),
          FilledButton(onPressed: onPressed, child: Text(label)),
        ],
        if (caption case final text?) ...[
          const SizedBox(height: RwSpace.xs),
          Text(
            text,
            textAlign: TextAlign.center,
            style: RwType.caption.copyWith(color: tokens.inkMuted),
          ),
        ],
      ],
    );
  }
}

class _Tips extends StatelessWidget {
  const _Tips();

  static const List<String> _tips = [
    'No glare',
    'All corners visible',
    'In focus',
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: RwSpace.xs,
      runSpacing: RwSpace.xs,
      children: [
        for (final tip in _tips)
          DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(RwRadius.pill),
              border: Border.all(color: tokens.line),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              child: Text(
                tip,
                style: RwType.caption.copyWith(
                  color: tokens.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ProblemBanner extends StatelessWidget {
  const _ProblemBanner({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.failedTint,
          borderRadius: BorderRadius.circular(RwRadius.lg),
        ),
        child: Padding(
          padding: const EdgeInsets.all(RwSpace.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, color: tokens.failedInk, size: 20),
              const SizedBox(width: RwSpace.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: RwType.label.copyWith(
                        color: tokens.failedInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: RwSpace.xxs),
                    Text(
                      message,
                      style: RwType.caption.copyWith(color: tokens.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline, size: 16, color: tokens.primary),
        const SizedBox(width: RwSpace.xs),
        Flexible(
          child: Text(
            'Encrypted on this phone, deleted once you submit.',
            style: RwType.caption.copyWith(color: tokens.inkMuted),
          ),
        ),
      ],
    );
  }
}

/// Upload a file, the shutter, and the photo slot.
class _CaptureBar extends StatelessWidget {
  const _CaptureBar({
    required this.onUpload,
    required this.onShutter,
    required this.saving,
    required this.taken,
    required this.needed,
    required this.onReview,
  });

  final VoidCallback? onUpload;
  final VoidCallback? onShutter;
  final bool saving;
  final int taken;
  final int needed;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        RwSpace.lg,
        RwSpace.xs,
        RwSpace.lg,
        RwSpace.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onUpload,
                style: TextButton.styleFrom(
                  foregroundColor: tokens.primary,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 44),
                ),
                child: const Text(
                  'Upload a file',
                  style: TextStyle(decoration: TextDecoration.underline),
                ),
              ),
            ),
          ),
          _Shutter(onPressed: onShutter, saving: saving),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: _PhotoSlot(taken: taken, needed: needed, onTap: onReview),
            ),
          ),
        ],
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.onPressed, required this.saving});

  /// Null while the camera isn't running, while saving, or once done.
  final VoidCallback? onPressed;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final color = onPressed != null ? tokens.primary : tokens.disabledFill;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: 'Take photo',
      child: Material(
        color: Colors.transparent,
        shape: CircleBorder(side: BorderSide(color: color, width: 4)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 76,
            child: Center(
              child: saving
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    )
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox.square(dimension: 56),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How many photos are in. Opens the next step once all of them are.
class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    required this.taken,
    required this.needed,
    required this.onTap,
  });

  final int taken;
  final int needed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final any = taken > 0;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(RwRadius.md),
      side: any
          ? BorderSide.none
          : BorderSide(color: tokens.outline, width: 1.5),
    );
    return Semantics(
      button: onTap != null,
      label: '$taken of $needed photos taken',
      child: Material(
        color: any ? _cameraBackground : Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: SizedBox.square(
            dimension: 52,
            child: any
                ? Stack(
                    children: [
                      Center(
                        child: Text(
                          '$taken/$needed',
                          style: RwType.label.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: tokens.success,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check,
                            size: 11,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
