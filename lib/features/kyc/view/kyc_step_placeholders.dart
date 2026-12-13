// Placeholder screens for every KYC step after Intro: plain titles and
// buttons, but real cubit calls and real navigation, so the whole flow can
// be walked with the mocks before any design work. Replace them one at a
// time with the real screens, moving each into its own file.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_ui/rw_ui.dart';
import 'package:rwizi/features/result/result_screen.dart';

import '../bloc/kyc_flow_cubit.dart';
import '../bloc/kyc_flow_state.dart';
import '../kyc_flow.dart';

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

class KycReviewPage extends StatelessWidget {
  const KycReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<KycFlowCubit, KycFlowState>(
      listenWhen: (previous, current) => previous.submit != current.submit,
      listener: (context, state) async {
        final kind = switch (state.submit) {
          SubmitStatus.submitted => ResultKind.kycSubmitted,
          SubmitStatus.offline => ResultKind.kycOffline,
          SubmitStatus.rejected => ResultKind.kycRejected,
          SubmitStatus.failed => ResultKind.kycFailed,
          SubmitStatus.idle || SubmitStatus.submitting => null,
        };
        if (kind == null) return;
        final flow = context.read<KycFlowCubit>();

        if (kind == ResultKind.kycSubmitted) {
          // Replace: once it's sent there's nothing to go back to.
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (context) => ResultScreen(
                kind: kind,
                onAction: (_) => leaveKycFlow(context, KycOutcome.submitted),
              ),
            ),
          );
          return;
        }

        final action = await Navigator.of(context)
            .push(ResultScreen.route(kind));
        if (!context.mounted) return;
        switch (action) {
          case ResultAction.tryAgain:
            flow.submit(); // the photos are still in the vault
          case ResultAction.startAgain:
            await flow.cancel();
            if (context.mounted) {
              Navigator.of(context).popUntil((route) => route.isFirst);
            }
          case ResultAction.later || null:
            await flow.cancel();
            if (context.mounted) leaveKycFlow(context, KycOutcome.cancelled);
          case ResultAction.done:
            return;
        }
      },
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
