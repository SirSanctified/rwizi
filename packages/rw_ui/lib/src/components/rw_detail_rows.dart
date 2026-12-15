import 'package:material_ui/material_ui.dart';

import '../theme/rw_metrics.dart';
import '../theme/rw_tokens.dart';
import '../theme/rw_type.dart';
import 'rw_panel.dart';

/// One row of [RwDetailRows]: a label on the left, and on the right either
/// [value] as text or any [trailing] widget (a chip, a copy button).
class RwDetailRow {
  const RwDetailRow(
    this.label, {
    this.value,
    this.trailing,
    this.below,
    this.strong = false,
    this.tabular = false,
  }) : assert(
         (value == null) != (trailing == null),
         'Give a value or a trailing widget, not both',
       );

  final String label;
  final String? value;
  final Widget? trailing;

  /// Under the value, right-aligned: the rate lock under the rate.
  final Widget? below;

  /// Bigger and darker, for a total like "You pay".
  final bool strong;

  /// Lines digits up, for amounts and references.
  final bool tabular;
}

/// Label–value rows with hairlines between them, in a panel: the review
/// screen, a receipt, the details on a result page.
class RwDetailRows extends StatelessWidget {
  const RwDetailRows({required this.rows, super.key});

  final List<RwDetailRow> rows;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return RwPanel(
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: t.line),
            _Row(row: rows[i]),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row});

  final RwDetailRow row;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    final strong = row.strong;
    final labelStyle = (strong ? RwType.body : RwType.label).copyWith(
      fontSize: strong ? null : 14,
      fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
      color: strong ? t.ink : t.inkMuted,
    );
    final valueStyle = (strong ? RwType.title : RwType.label).copyWith(
      fontSize: strong ? null : 14,
      fontWeight: FontWeight.w800,
      color: t.ink,
      fontFeatures: row.tabular ? const [FontFeature.tabularFigures()] : null,
    );

    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: RwSpace.sm),
          child: Row(
            children: [
              Expanded(child: Text(row.label, style: labelStyle)),
              const SizedBox(width: RwSpace.sm),
              Flexible(
                flex: 2,
                child: Align(
                  alignment: AlignmentGeometry.centerEnd,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (row.value case final value?)
                        Text(value, textAlign: TextAlign.end, style: valueStyle)
                      else
                        row.trailing!,
                      if (row.below case final below?) ...[
                        const SizedBox(height: RwSpace.xs),
                        below,
                      ],
                    ],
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
