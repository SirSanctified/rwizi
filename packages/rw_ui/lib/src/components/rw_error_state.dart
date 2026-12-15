import 'package:material_ui/material_ui.dart';

import '../theme/rw_metrics.dart';
import '../theme/rw_tokens.dart';
import '../theme/rw_type.dart';

/// A whole screen that couldn't load: what went wrong, and Try again.
class RwErrorState extends StatelessWidget {
  const RwErrorState({
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Try again',
    this.icon = Icons.cloud_off_outlined,
    super.key,
  });

  final String title;
  final String message;

  /// Null hides the button.
  final VoidCallback? onRetry;
  final String retryLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(RwSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: t.failedInk),
            const SizedBox(height: RwSpace.sm),
            // Read out as soon as the error appears.
            Semantics(
              liveRegion: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: RwType.title.copyWith(
                  fontWeight: FontWeight.w800,
                  color: t.ink,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: RwType.body.copyWith(color: t.inkMuted),
            ),
            if (onRetry case final onRetry?) ...[
              const SizedBox(height: RwSpace.md),
              FilledButton(onPressed: onRetry, child: Text(retryLabel)),
            ],
          ],
        ),
      ),
    );
  }
}
