import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/rw_metrics.dart';
import '../theme/rw_tokens.dart';
import '../theme/rw_type.dart';

/// Whether a result is good news or bad.
enum RwResultTone { success, failure }

/// A button on a result page: its label and what it does.
typedef RwResultButton = ({String label, VoidCallback onPressed});

/// The one layout for every result in the app: a picture, a title, a
/// message, an optional reference, and one or two buttons.
///
/// It knows nothing about the app's results or pictures: the app passes
/// them in (see ResultKind), so the gallery can show every state.
class RwResultPage extends StatefulWidget {
  const RwResultPage({
    required this.tone,
    required this.illustration,
    required this.title,
    required this.message,
    required this.primary,
    this.secondary,
    this.reference,
    this.details,
    super.key,
  });

  final RwResultTone tone;
  final Widget illustration;
  final String title;
  final String message;
  final RwResultButton primary;
  final RwResultButton? secondary;
  final String? reference;

  /// Extra content under the message, like a transfer's details card.
  final Widget? details;

  @override
  State<RwResultPage> createState() => _RwResultPageState();
}

class _RwResultPageState extends State<RwResultPage> {
  @override
  void initState() {
    super.initState();
    // Good news gets a tap you can feel. Nothing on phones without haptics.
    if (widget.tone == RwResultTone.success) HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final reference = widget.reference;
    final secondary = widget.secondary;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(RwSpace.lg),
                  child: Column(
                    children: [
                      widget.illustration,
                      const SizedBox(height: RwSpace.lg),
                      // Read first when the page opens.
                      Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text(
                          widget.title,
                          textAlign: TextAlign.center,
                          style: RwType.headline.copyWith(color: tokens.ink),
                        ),
                      ),
                      const SizedBox(height: RwSpace.xs),
                      Text(
                        widget.message,
                        textAlign: TextAlign.center,
                        style: RwType.body.copyWith(color: tokens.inkMuted),
                      ),
                      if (widget.details case final details?) ...[
                        const SizedBox(height: RwSpace.lg),
                        details,
                      ],
                      if (reference != null) ...[
                        const SizedBox(height: RwSpace.md),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(RwRadius.md),
                            border: Border.all(color: tokens.line),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: RwSpace.md,
                              vertical: RwSpace.xs,
                            ),
                            child: SelectableText(
                              'Reference $reference',
                              style: RwType.label.copyWith(color: tokens.ink),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                RwSpace.lg,
                0,
                RwSpace.lg,
                RwSpace.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: widget.primary.onPressed,
                    child: Text(widget.primary.label),
                  ),
                  if (secondary != null) ...[
                    const SizedBox(height: RwSpace.xs),
                    TextButton(
                      onPressed: secondary.onPressed,
                      child: Text(secondary.label),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
