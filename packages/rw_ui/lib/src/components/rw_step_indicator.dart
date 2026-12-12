import 'package:material_ui/material_ui.dart';

import '../theme/rw_tokens.dart';
import '../theme/rw_metrics.dart';

enum RwIndicatorType { bar, dot }

enum RwIndicatorSize {
  small(bar: 2, dot: 8, currentDot: 24),
  medium(bar: 4, dot: 12, currentDot: 28),
  large(bar: 8, dot: 16, currentDot: 36);

  const RwIndicatorSize({
    required this.bar,
    required this.dot,
    required this.currentDot,
  });
  final double bar;
  final double dot;
  final double currentDot;
}

class RwStepIndicator extends StatelessWidget {
  const RwStepIndicator({
    required this.total,
    required this.current,
    this.type = RwIndicatorType.bar,
    this.size = RwIndicatorSize.medium,
    super.key,
  }) : assert(total > 0, 'Total steps must be greater than 0'),
       assert(current > 0, 'Current step must be greater than 0'),
       assert(
         current <= total,
         'Current step must be less than or equal to total steps',
       );

  final int total;
  final int current;
  final RwIndicatorType type;
  final RwIndicatorSize size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step $current of $total',
      excludeSemantics: true,
      child: type == RwIndicatorType.bar
          ? _buildBarIndicator(context)
          : _buildDotIndicator(context),
    );
  }

  Color _colorFor(int index, RwTokens t) {
    final step = index + 1;
    if (step < current) return t.primary; // done
    if (step == current) return t.accent; // current
    return t.line; // upcoming
  }

  Row _buildDotIndicator(BuildContext context) {
    return Row(
      spacing: RwSpace.md,
      children: List.generate(
        total,
        (index) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(
              Radius.circular(RwRadius.pill),
            ),
            color: _colorFor(index, RwTokens.of(context)),
          ),
          // apply sizes, with the current step being longer than the others
          child: SizedBox(
            width: index + 1 == current ? size.currentDot : size.dot,
            height: size.dot,
          ),
        ),
      ),
    );
  }

  Row _buildBarIndicator(BuildContext context) {
    return Row(
      spacing: RwSpace.xxs,
      children: List.generate(
        total,
        (index) => Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _colorFor(index, RwTokens.of(context)),
              borderRadius: BorderRadius.all(Radius.circular(size.bar / 2)),
            ),
            child: SizedBox(height: size.bar),
          ),
        ),
      ),
    );
  }
}
