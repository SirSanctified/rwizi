import 'package:material_ui/material_ui.dart';

import '../theme/rw_metrics.dart';
import '../theme/rw_tokens.dart';
import '../theme/rw_type.dart';

/// A small icon and a line of quiet text: "The rate and fee are fixed once
/// you approve", "Once it’s sent, a transfer can’t be cancelled".
class RwNote extends StatelessWidget {
  const RwNote(
    this.text, {
    this.icon = Icons.info_outline_rounded,
    this.iconColor,
    super.key,
  });

  final String text;
  final IconData icon;

  /// Muted ink unless given, like the primary colour for a reassurance.
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: iconColor ?? t.inkMuted),
        ),
        const SizedBox(width: RwSpace.xs),
        Expanded(
          child: Text(
            text,
            style: RwType.caption.copyWith(
              fontWeight: FontWeight.w500,
              color: t.inkMuted,
            ),
          ),
        ),
      ],
    );
  }
}
