import 'package:material_ui/material_ui.dart';

import '../theme/rw_metrics.dart';
import '../theme/rw_tokens.dart';
import '../theme/rw_type.dart';
import 'rw_panel.dart';

/// One tip on a failure page: what to do, and why if it helps.
class RwTip {
  const RwTip(this.title, {required this.icon, this.detail});

  final String title;
  final String? detail;
  final IconData icon;
}

/// What to do next, after something didn't work: tips with round icons in
/// a panel, and a footnote with the codes for support. The transfer-failed
/// and card-failed designs share it.
class RwTipList extends StatelessWidget {
  const RwTipList({required this.tips, this.footnote, super.key});

  final List<RwTip> tips;

  /// Like "Error NET-504 · Ref RWZ-8F3K-29QD". Selectable, so it can be
  /// pasted into a message to support.
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return Column(
      children: [
        RwPanel(
          child: Column(
            children: [
              for (var i = 0; i < tips.length; i++) ...[
                if (i > 0) Divider(height: 1, color: t.line),
                _TipRow(tip: tips[i]),
              ],
            ],
          ),
        ),
        if (footnote case final footnote?) ...[
          const SizedBox(height: RwSpace.sm),
          SelectableText(
            footnote,
            textAlign: TextAlign.center,
            style: RwType.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: t.inkMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}

class _TipRow extends StatelessWidget {
  const _TipRow({required this.tip});

  final RwTip tip;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: RwSpace.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: t.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(tip.icon, size: 18, color: t.primary),
              ),
            ),
            const SizedBox(width: RwSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tip.title,
                    style: RwType.body.copyWith(
                      fontWeight: FontWeight.w800,
                      color: t.ink,
                    ),
                  ),
                  if (tip.detail case final detail?) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: RwType.label.copyWith(
                        fontWeight: FontWeight.w500,
                        color: t.inkMuted,
                      ),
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
