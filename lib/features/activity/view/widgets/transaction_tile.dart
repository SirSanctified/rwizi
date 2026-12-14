import 'package:material_ui/material_ui.dart';
import 'package:rw_core/rw_core.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../../core/ui/status_pill.dart';
import '../../transaction_row.dart';

/// One transaction in a list: avatar, who and how, amount and status.
///
/// Everything it shows is already in [row], so build() only lays it out.
/// Screen readers hear the row as one sentence ([TransactionRow.semanticsLabel])
/// instead of six separate pieces.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    required this.row,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(vertical: 10),
    super.key,
  });

  final TransactionRow row;

  /// Inside the tap area, so on a card the ripple reaches the edges.
  final EdgeInsetsGeometry padding;

  /// Opens the transfer details. Null makes the row plain text.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final amountColor = row.isVoid
        ? tokens.inkMuted
        : row.isCredit
        ? tokens.successInk
        : tokens.ink;

    final content = Padding(
      padding: padding,
      child: Row(
        children: [
          _Avatar(row: row),
          const SizedBox(width: RwSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  row.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: RwType.body.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  row.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: RwType.caption.copyWith(color: tokens.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: RwSpace.xs),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                row.amount,
                style: RwType.body.tabular.copyWith(
                  fontWeight: FontWeight.w800,
                  color: amountColor,
                  decoration: row.isVoid ? TextDecoration.lineThrough : null,
                  decorationColor: amountColor,
                ),
              ),
              const SizedBox(height: 3),
              StatusPill(label: row.status.label, tone: row.status.tone),
            ],
          ),
        ],
      ),
    );

    // The Semantics node sits outside the InkWell, so the tap action and the
    // sentence land on the same node.
    return Semantics(
      container: true,
      button: onTap != null,
      label: row.semanticsLabel,
      child: onTap == null
          ? ExcludeSemantics(child: content)
          : InkWell(onTap: onTap, child: ExcludeSemantics(child: content)),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.row});

  final TransactionRow row;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final (fill, ink) = switch (row.palette) {
      RowPalette.teal => (tokens.primaryTint, tokens.primary),
      RowPalette.apricot => (tokens.accentTint, tokens.accentInk),
      RowPalette.blue => (tokens.processingTint, tokens.processingInk),
      RowPalette.sand => (tokens.sandTint, tokens.ink),
    };
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
      child: switch (row.avatar) {
        RowAvatar.initials => Text(
          row.initials,
          // Two letters must fit the circle at any text size.
          textScaler: TextScaler.noScaling,
          style: RwType.label.copyWith(fontWeight: FontWeight.w800, color: ink),
        ),
        RowAvatar.school => Icon(Icons.school_outlined, size: 19, color: ink),
        RowAvatar.topUp => Icon(Icons.add_rounded, size: 20, color: ink),
      },
    );
  }
}

extension on TransactionStatus {
  RwTone get tone => switch (this) {
    TransactionStatus.completed => RwTone.success,
    TransactionStatus.processing => RwTone.processing,
    TransactionStatus.failed => RwTone.failed,
  };
}
