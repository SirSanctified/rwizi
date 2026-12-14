import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../core/ui/status_pill.dart';
import '../bloc/transaction_detail_cubit.dart';
import '../transaction_details.dart';
import '../transaction_row.dart';
import 'widgets/transaction_tile.dart';

// One set of widgets, two frames. Phones and narrow tablets push
// TransactionDetailPage; from 840 dp, Activity shows TransactionDetailPane
// beside the list. Both put the same _DetailBody inside; `wide` only changes
// the header, the spacing and the card colours.

/// The details as their own page, with a back button.
class TransactionDetailPage extends StatelessWidget {
  const TransactionDetailPage({required this.id, super.key});

  final String id;

  static Route<void> route(String id) =>
      MaterialPageRoute<void>(builder: (_) => TransactionDetailPage(id: id));

  @override
  Widget build(BuildContext context) {
    return _DetailProvider(
      id: id,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Transfer details',
            style: RwType.title.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          actions: const [_CopyAction()],
        ),
        body: const _DetailBody(wide: false),
      ),
    );
  }
}

/// The details beside the Activity list, on wide screens.
class TransactionDetailPane extends StatelessWidget {
  const TransactionDetailPane({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    return _PaneFrame(
      child: _DetailProvider(id: id, child: const _DetailBody(wide: true)),
    );
  }
}

/// The pane before anything is picked.
class TransactionDetailPlaceholder extends StatelessWidget {
  const TransactionDetailPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return _PaneFrame(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(RwSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 40,
                color: tokens.inkMuted,
              ),
              const SizedBox(height: RwSpace.sm),
              Text(
                'Pick a transfer',
                style: RwType.title.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Its progress and details show here.',
                textAlign: TextAlign.center,
                style: RwType.body.copyWith(color: tokens.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White, with a line between it and the list.
class _PaneFrame extends StatelessWidget {
  const _PaneFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(left: BorderSide(color: tokens.line)),
      ),
      child: child,
    );
  }
}

/// A cubit per transaction. The key makes a new one whenever the id changes,
/// so picking another row never shows the previous transfer's state.
class _DetailProvider extends StatelessWidget {
  const _DetailProvider({required this.id, required this.child});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      key: ValueKey(id),
      create: (context) => TransactionDetailCubit(
        transactions: context.read<TransactionRepository>(),
        id: id,
      )..load(),
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// The body

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TransactionDetailCubit, TransactionDetailState>(
      builder: (context, state) => switch (state.status) {
        TransactionDetailStatus.loading => _DetailSkeleton(wide: wide),
        TransactionDetailStatus.failed => _Problem(
          title: 'We couldn’t load this transfer',
          message: 'Your money is safe. Check your connection and try again.',
          onRetry: () => context.read<TransactionDetailCubit>().load(),
        ),
        TransactionDetailStatus.notFound => const _Problem(
          title: 'We couldn’t find this transfer',
          message: 'Go back to your activity and open it again.',
        ),
        TransactionDetailStatus.loaded => _Loaded(
          details: state.details!,
          wide: wide,
        ),
      },
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.details, required this.wide});

  final TransactionDetails details;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final gap = SizedBox(height: wide ? 22 : 14);
    final failure = details.failure;

    return ListView(
      padding: wide
          ? const EdgeInsets.fromLTRB(36, 30, 36, 30)
          : const EdgeInsets.fromLTRB(
              RwSpace.screen,
              10,
              RwSpace.screen,
              RwSpace.lg,
            ),
      children: [
        if (wide) ...[
          _PaneHeader(details: details),
          gap,
          _AmountLine(details: details),
        ] else
          _Hero(details: details),
        gap,
        if (failure != null) ...[
          _FailureBanner(message: failure, note: details.failureNote),
          gap,
        ],
        if (details.steps.isNotEmpty) ...[
          _ProgressCard(steps: details.steps, wide: wide),
          SizedBox(height: wide ? RwSpace.md : 14),
        ],
        _LinesCard(lines: details.lines, wide: wide),
        const SizedBox(height: RwSpace.xs),
        Align(
          alignment: wide ? Alignment.centerLeft : Alignment.center,
          child: TextButton(
            onPressed: () => _say(context, 'Help isn’t built yet.'),
            child: const Text('Get help with this transfer'),
          ),
        ),
      ],
    );
  }
}

/// Phones: everything centred, with the amount large.
class _Hero extends StatelessWidget {
  const _Hero({required this.details});

  final TransactionDetails details;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Semantics(
      container: true,
      label: details.semanticsSummary,
      child: ExcludeSemantics(
        child: Column(
          children: [
            TransactionAvatar(
              avatar: details.avatar,
              palette: details.palette,
              initials: details.initials,
              size: 56,
            ),
            const SizedBox(height: 10),
            Text(
              details.title,
              textAlign: TextAlign.center,
              style: RwType.body.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              details.subtitle,
              textAlign: TextAlign.center,
              style: RwType.label.copyWith(
                fontWeight: FontWeight.w500,
                color: tokens.inkMuted,
              ),
            ),
            const SizedBox(height: 6),
            _Amount(details: details, size: 36),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: RwSpace.xs,
              runSpacing: RwSpace.xxs,
              children: [
                StatusPill(
                  label: details.status.label,
                  tone: details.status.tone,
                ),
                Text(
                  details.statusNote,
                  style: RwType.label.copyWith(color: tokens.inkMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Wide: avatar and title on the left, Copy details on the right.
class _PaneHeader extends StatelessWidget {
  const _PaneHeader({required this.details});

  final TransactionDetails details;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Row(
      children: [
        TransactionAvatar(
          avatar: details.avatar,
          palette: details.palette,
          initials: details.initials,
          size: 52,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              header: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    details.title,
                    style: RwType.title.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    details.subtitle,
                    style: RwType.label.copyWith(
                      fontWeight: FontWeight.w500,
                      color: tokens.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: RwSpace.sm),
        OutlinedButton.icon(
          onPressed: () => _copy(context, details),
          icon: const Icon(Icons.copy_rounded, size: 16),
          label: const Text('Copy details'),
        ),
      ],
    );
  }
}

/// Wide: the amount with its status beside it, wrapping when narrow.
class _AmountLine extends StatelessWidget {
  const _AmountLine({required this.details});

  final TransactionDetails details;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 14,
      runSpacing: 6,
      children: [
        _Amount(details: details, size: 40),
        StatusPill(label: details.status.label, tone: details.status.tone),
        Text(
          details.statusNote,
          style: RwType.label.copyWith(
            fontWeight: FontWeight.w600,
            color: RwTokens.of(context).inkMuted,
          ),
        ),
      ],
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({required this.details, required this.size});

  final TransactionDetails details;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final color = details.isVoid
        ? tokens.inkMuted
        : details.isCredit
        ? tokens.successInk
        : tokens.ink;
    // Scales down instead of wrapping at large text sizes.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        details.amount,
        semanticsLabel: details.spokenAmount,
        style: RwType.display.copyWith(
          fontSize: size,
          letterSpacing: -1,
          color: color,
          decoration: details.isVoid ? TextDecoration.lineThrough : null,
          decorationColor: color,
        ),
      ),
    );
  }
}

class _FailureBanner extends StatelessWidget {
  const _FailureBanner({required this.message, this.note});

  final String message;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final note = this.note;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.failedTint,
        borderRadius: BorderRadius.circular(RwRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 20, color: tokens.failedInk),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: RwType.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.failedInk,
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    note,
                    style: RwType.label.copyWith(
                      fontWeight: FontWeight.w500,
                      color: tokens.failedInk,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// The timeline

/// White with a border on phones; on the white pane, sand without one.
BoxDecoration _cardDecoration(RwTokens tokens, {required bool wide}) =>
    BoxDecoration(
      color: wide ? tokens.background : tokens.surface,
      border: wide ? null : Border.all(color: tokens.line),
      borderRadius: BorderRadius.circular(RwRadius.xl),
    );

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.steps, required this.wide});

  final List<TimelineStep> steps;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(wide ? 18 : 16, 16, wide ? 18 : 16, 4),
      decoration: _cardDecoration(RwTokens.of(context), wide: wide),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Progress',
              style: RwType.body.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: RwSpace.sm),
          for (var i = 0; i < steps.length; i++)
            _StepRow(
              step: steps[i],
              next: i + 1 < steps.length ? steps[i + 1] : null,
            ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, this.next});

  final TimelineStep step;

  /// The step below, which decides how the line down to it looks. Null for
  /// the last step: no line.
  final TimelineStep? next;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final next = this.next;
    final titleColor = switch (step.state) {
      TimelineStepState.done => tokens.ink,
      TimelineStepState.current => tokens.processingInk,
      TimelineStepState.failed => tokens.failedInk,
    };

    return Semantics(
      container: true,
      label: step.semanticsLabel,
      child: ExcludeSemantics(
        // IntrinsicHeight + stretch: the left column is as tall as the text,
        // so the line reaches the next dot however the text wraps.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    _StepDot(state: step.state),
                    if (next != null)
                      Expanded(
                        child: _Connector(
                          // Solid into a step that happened, dashed into
                          // the one still to come.
                          color: switch (next.state) {
                            TimelineStepState.done => tokens.success,
                            TimelineStepState.failed => tokens.failed,
                            TimelineStepState.current => tokens.switchOff,
                          },
                          dashed: next.state == TimelineStepState.current,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: RwSpace.sm),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.title,
                          style: RwType.label.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          step.time,
                          style: RwType.caption.tabular.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.state});

  final TimelineStepState state;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    const size = 24.0;
    return switch (state) {
      TimelineStepState.done => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tokens.success,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.check_rounded, size: 15, color: tokens.onSuccess),
      ),
      TimelineStepState.current => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tokens.processingTint,
          shape: BoxShape.circle,
          border: Border.all(color: tokens.processing, width: 2),
        ),
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: tokens.processing,
            shape: BoxShape.circle,
          ),
        ),
      ),
      TimelineStepState.failed => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tokens.failed,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.close_rounded, size: 15, color: tokens.onFailed),
      ),
    };
  }
}

class _Connector extends StatelessWidget {
  const _Connector({required this.color, required this.dashed});

  final Color color;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: dashed
          ? CustomPaint(
              size: const Size(2, double.infinity),
              painter: _DashedLinePainter(color),
            )
          : Center(child: Container(width: 2, color: color)),
    );
  }
}

/// A vertical dashed line down the middle: 4 px dash, 3 px gap.
class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final x = size.width / 2;
    for (var y = 0.0; y < size.height; y += 7) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, math.min(y + 4, size.height)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

// ---------------------------------------------------------------------------
// The details card

class _LinesCard extends StatelessWidget {
  const _LinesCard({required this.lines, required this.wide});

  final List<DetailLine> lines;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: wide ? 18 : 16,
        vertical: wide ? 6 : 4,
      ),
      decoration: _cardDecoration(tokens, wide: wide),
      child: Column(
        children: [
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) Divider(height: 1, color: tokens.line),
            _Line(line: lines[i]),
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.line});

  final DetailLine line;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final valueStyle = RwType.label.tabular.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w800,
    );
    // Label and value read together: "Mum gets, $190.26".
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                line.label,
                style: RwType.label.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: tokens.inkMuted,
                ),
              ),
            ),
            const SizedBox(width: RwSpace.sm),
            Flexible(
              child: line.selectable
                  ? SelectableText(
                      line.value,
                      textAlign: TextAlign.right,
                      style: valueStyle,
                    )
                  : Text(
                      line.value,
                      textAlign: TextAlign.right,
                      style: valueStyle,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Copy, loading and problems

/// The app bar's copy button, once there's something to copy.
class _CopyAction extends StatelessWidget {
  const _CopyAction();

  @override
  Widget build(BuildContext context) {
    final details = context.select(
      (TransactionDetailCubit cubit) => cubit.state.details,
    );
    if (details == null) return const SizedBox.shrink();
    return IconButton(
      tooltip: 'Copy details',
      onPressed: () => _copy(context, details),
      icon: const Icon(Icons.copy_rounded, size: 21),
    );
  }
}

void _copy(BuildContext context, TransactionDetails details) {
  unawaited(Clipboard.setData(ClipboardData(text: details.copyText)));
  _say(context, 'Details copied');
}

void _say(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final inCard = wide ? tokens.skeleton : tokens.skeletonBase;

    Widget bar(double width, double height, {Color? color}) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ?? tokens.skeleton,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );

    Widget card(int rows) => Container(
      padding: const EdgeInsets.all(RwSpace.md),
      decoration: _cardDecoration(tokens, wide: wide),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < rows; i++) ...[
            if (i > 0) const SizedBox(height: RwSpace.md),
            Row(
              children: [
                bar(i.isEven ? 120 : 96, 12, color: inCard),
                const Spacer(),
                bar(i.isEven ? 72 : 88, 12, color: inCard),
              ],
            ),
          ],
        ],
      ),
    );

    return ListView(
      padding: wide
          ? const EdgeInsets.fromLTRB(36, 30, 36, 30)
          : const EdgeInsets.fromLTRB(RwSpace.screen, 10, RwSpace.screen, 0),
      children: [
        Semantics(
          container: true,
          liveRegion: true,
          label: 'Loading transfer details',
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: wide
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                bar(wide ? 52 : 56, wide ? 52 : 56),
                const SizedBox(height: RwSpace.sm),
                bar(150, 14),
                const SizedBox(height: RwSpace.xs),
                bar(190, 10),
                const SizedBox(height: RwSpace.md),
                bar(140, 34),
                const SizedBox(height: RwSpace.lg),
                card(4),
                const SizedBox(height: RwSpace.md),
                card(4),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({required this.title, required this.message, this.onRetry});

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final onRetry = this.onRetry;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(RwSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: tokens.failedTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_off_outlined,
                size: 28,
                color: tokens.failedInk,
              ),
            ),
            const SizedBox(height: RwSpace.md),
            Semantics(
              liveRegion: true,
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: RwType.title.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: RwSpace.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: RwType.body.copyWith(color: tokens.inkMuted),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: RwSpace.screen),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ],
        ),
      ),
    );
  }
}
