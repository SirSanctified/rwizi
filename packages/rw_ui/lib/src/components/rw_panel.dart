import 'package:material_ui/material_ui.dart';

import '../theme/rw_metrics.dart';
import '../theme/rw_tokens.dart';

/// The white card with a hairline edge that most sections sit in: the
/// phone-wallet section, the review rows, the tips on a failure page.
class RwPanel extends StatelessWidget {
  const RwPanel({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: RwSpace.md),
    this.radius = RwRadius.xl,
    super.key,
  });

  final Widget child;

  /// Side padding only by default: rows inside bring their own height.
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.line),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
