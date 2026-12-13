// Placeholder screens for every KYC step after Intro: plain titles and
// buttons, but real cubit calls and real navigation, so the whole flow can
// be walked with the mocks before any design work. Replace them one at a
// time with the real screens, moving each into its own file.

import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../services/permission_service.dart';
import '../bloc/kyc_flow_cubit.dart';
import '../bloc/kyc_flow_state.dart';
import '../kyc_flow.dart';
import '../liveness/bloc/liveness_bloc.dart';

/// Pushes [page] on the flow's own Navigator (the nearest one).
void _next(BuildContext context, Widget page, {bool replace = false}) {
  final route = MaterialPageRoute<void>(builder: (_) => page);
  final navigator = Navigator.of(context);
  if (replace) {
    navigator.pushReplacement(route);
  } else {
    navigator.push(route);
  }
}

/// Shared frame: a title, a close button that asks before leaving, and the
/// step's content. The AppBar shows Back by itself when the flow's
/// Navigator has a step to go back to.
class _StepScaffold extends StatelessWidget {
  const _StepScaffold({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Leave verification',
            onPressed: () => confirmLeaveKycFlow(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(RwSpace.screen),
        children: [
          for (final child in children)
            Padding(
              padding: const EdgeInsets.only(bottom: RwSpace.sm),
              child: child,
            ),
        ],
      ),
    );
  }
}

class KycDocTypePage extends StatelessWidget {
  const KycDocTypePage({super.key});

  Future<void> _choose(BuildContext context, DocumentType type) async {
    context.read<KycFlowCubit>().chooseDocument(type);
    // Skip the permission step when access was already granted: a listener
    // would never fire for a state the screen opens in.
    final access = await context.read<PermissionService>().cameraStatus();
    if (!context.mounted) return;
    _next(
      context,
      access == CameraAccess.granted
          ? const KycCapturePage(side: PhotoSide.front)
          : const KycPermissionPage(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'Choose your document',
      children: [
        for (final type in DocumentType.values)
          OutlinedButton(
            onPressed: () => _choose(context, type),
            child: Text(type.name),
          ),
      ],
    );
  }
}

class KycPermissionPage extends StatelessWidget {
  const KycPermissionPage({super.key});

  Future<void> _request(BuildContext context) async {
    final access = await context.read<PermissionService>().requestCamera();
    if (!context.mounted) return;
    switch (access) {
      case CameraAccess.granted:
        // Replace: going back to a permission prompt makes no sense.
        _next(
          context,
          const KycCapturePage(side: PhotoSide.front),
          replace: true,
        );
      case CameraAccess.permanentlyDenied || CameraAccess.restricted:
        _next(context, const KycCameraOffPage());
      case CameraAccess.denied:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Rwizi needs the camera to photograph your document.',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'Camera access',
      children: [
        const Text(
          'We use the camera only to photograph your document and face.',
        ),
        FilledButton(
          onPressed: () => _request(context),
          child: const Text('Allow camera'),
        ),
      ],
    );
  }
}

class KycCameraOffPage extends StatelessWidget {
  const KycCameraOffPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'Camera access is off',
      children: [
        const Text(
          'Turn on camera access for Rwizi in Settings, then come back.',
        ),
        FilledButton(
          onPressed: () => context.read<PermissionService>().openSettings(),
          child: const Text('Open Settings'),
        ),
      ],
    );
  }
}

class KycCapturePage extends StatelessWidget {
  const KycCapturePage({required this.side, super.key});

  final PhotoSide side;

  /// Stands in for the camera: writes a small file and hands it to the
  /// cubit exactly as a real capture will.
  Future<void> _takeTestPhoto(BuildContext context) async {
    final cubit = context.read<KycFlowCubit>();
    final file = File(
      '${Directory.systemTemp.path}/placeholder_${side.name}_'
      '${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await file.writeAsBytes(List<int>.filled(1024, side.index + 1));
    await cubit.photoCaptured(side, file.path);
    if (!context.mounted || cubit.state.photoSaveFailed) return;

    final needsBack = cubit.state.documentType?.needsBack ?? false;
    _next(
      context,
      side == PhotoSide.front && needsBack
          ? const KycCapturePage(side: PhotoSide.back)
          : const KycSelfiePage(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (saving, failed) = context.select(
      (KycFlowCubit cubit) =>
          (cubit.state.isSavingPhoto, cubit.state.photoSaveFailed),
    );
    return _StepScaffold(
      title: side == PhotoSide.front ? 'Front of document' : 'Back of document',
      children: [
        if (failed) const Text('That photo couldn’t be saved. Try again.'),
        FilledButton(
          onPressed: saving ? null : () => _takeTestPhoto(context),
          child: Text(saving ? 'Saving…' : 'Take test photo'),
        ),
      ],
    );
  }
}

/// The liveness bloc is screen-scoped: created here, closed (timers
/// cancelled) when the screen goes.
class KycSelfiePage extends StatelessWidget {
  const KycSelfiePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LivenessBloc(),
      child: const _SelfieView(),
    );
  }
}

class _SelfieView extends StatelessWidget {
  const _SelfieView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<LivenessBloc, LivenessState>(
      listenWhen: (previous, current) =>
          previous.phase != current.phase &&
          (current.phase == LivenessPhase.passed ||
              current.phase == LivenessPhase.failed),
      listener: (context, state) {
        final passed = state.phase == LivenessPhase.passed;
        context.read<KycFlowCubit>().livenessFinished(
          passed ? LivenessResult.passed : LivenessResult.failed,
        );
        _next(
          context,
          passed ? const KycReviewPage() : const KycLivenessFailedPage(),
          replace: true,
        );
      },
      child: _StepScaffold(
        title: 'Liveness check',
        children: [
          const _LivenessStatus(),
          FilledButton(
            onPressed: () =>
                context.read<LivenessBloc>().add(const LivenessStarted()),
            child: const Text('Start'),
          ),
          TextButton(
            onPressed: () =>
                context.read<LivenessBloc>().add(const LivenessTimeoutForced()),
            child: const Text('Debug: force a timeout'),
          ),
        ],
      ),
    );
  }
}

/// Selects only what it shows, so the camera preview (later) isn't rebuilt
/// every second with the countdown.
class _LivenessStatus extends StatelessWidget {
  const _LivenessStatus();

  static String _instruction(LivenessCheck check) => switch (check) {
    LivenessCheck.turnLeft => 'Turn your head left',
    LivenessCheck.turnRight => 'Turn your head right',
    LivenessCheck.lookStraight => 'Look straight at the camera',
    LivenessCheck.blink => 'Blink',
    LivenessCheck.smile => 'Smile',
  };

  @override
  Widget build(BuildContext context) {
    final (check, seconds, index, total) = context.select(
      (LivenessBloc bloc) => (
        bloc.state.currentCheck,
        bloc.state.secondsLeft,
        bloc.state.current,
        bloc.state.checks.length,
      ),
    );
    return Text(
      check == null
          ? 'Tap Start when you’re ready.'
          : '${_instruction(check)} · ${seconds}s · ${index + 1} of $total',
      style: RwType.title,
    );
  }
}

class KycReviewPage extends StatelessWidget {
  const KycReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final flow = context.watch<KycFlowCubit>().state;
    final submitting = flow.submit == SubmitStatus.submitting;

    return BlocListener<KycFlowCubit, KycFlowState>(
      listenWhen: (previous, current) => previous.submit != current.submit,
      listener: (context, state) {
        final problem = switch (state.submit) {
          SubmitStatus.offline =>
            'You’re offline. Check your connection and try again.',
          SubmitStatus.rejected =>
            'We couldn’t accept this check. Please start again.',
          SubmitStatus.failed => 'Something went wrong. Please try again.',
          _ => null,
        };
        if (state.submit == SubmitStatus.submitted) {
          _next(context, const KycSubmittedPage(), replace: true);
        } else if (problem != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(problem)));
        }
      },
      child: _StepScaffold(
        title: 'Review',
        children: [
          Text('Document: ${flow.documentType?.name ?? '—'}'),
          Text('Photos: ${flow.photos.length}'),
          Text('Liveness: ${flow.liveness.name}'),
          FilledButton(
            onPressed: flow.canSubmit
                ? () => context.read<KycFlowCubit>().submit()
                : null,
            child: Text(submitting ? 'Submitting…' : 'Submit for review'),
          ),
        ],
      ),
    );
  }
}

class KycSubmittedPage extends StatelessWidget {
  const KycSubmittedPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Back behaves like Done: there's nothing to go back to.
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) leaveKycFlow(context, KycOutcome.submitted);
      },
      child: _StepScaffold(
        title: 'Submitted',
        children: [
          const Text(
            'We’re checking your details. This usually takes under an hour.',
          ),
          FilledButton(
            onPressed: () => leaveKycFlow(context, KycOutcome.submitted),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

class KycLivenessFailedPage extends StatelessWidget {
  const KycLivenessFailedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _StepScaffold(
      title: 'We couldn’t confirm it’s you',
      children: [
        FilledButton(
          onPressed: () => _next(context, const KycSelfiePage(), replace: true),
          child: const Text('Try again'),
        ),
        TextButton(
          onPressed: () async {
            await context.read<KycFlowCubit>().cancel();
            if (context.mounted) leaveKycFlow(context, KycOutcome.failed);
          },
          child: const Text('Try later'),
        ),
      ],
    );
  }
}
