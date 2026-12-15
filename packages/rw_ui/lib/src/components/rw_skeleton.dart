import 'package:material_ui/material_ui.dart';

import '../theme/rw_metrics.dart';
import '../theme/rw_tokens.dart';

/// A grey shape that stands in for content while it loads.
///
/// Decoration only: put one Semantics label ("Loading recipients") on the
/// group, not on each shape.
class RwSkeleton extends StatelessWidget {
  /// A rounded bar, for a line of text or a circle (equal sides).
  const RwSkeleton.bar({required this.width, required this.height, super.key})
    : _block = false;

  /// A whole section's placeholder: full width, card corners, the paler
  /// colour.
  const RwSkeleton.block({required this.height, super.key})
    : width = null,
      _block = true;

  final double? width;
  final double height;
  final bool _block;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: _block ? t.skeletonBase : t.skeleton,
          borderRadius: BorderRadius.circular(
            _block ? RwRadius.xl : height / 2,
          ),
        ),
      ),
    );
  }
}
