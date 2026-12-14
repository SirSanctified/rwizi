import 'package:material_ui/material_ui.dart';
import 'package:rw_ui/rw_ui.dart';

/// A small status chip: "Completed", "In review", "Not in wallet".
///
/// It only knows a tone, not what the status means; each caller maps its own
/// status onto an RwTone. (Move it into rw_ui as RwStatusChip whenever you
/// like: nothing in it is app-specific.)
class StatusPill extends StatelessWidget {
  const StatusPill({required this.label, required this.tone, super.key});

  final String label;
  final RwTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = RwTokens.of(context).tone(tone);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.tint,
        borderRadius: BorderRadius.circular(RwRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: RwSpace.xs, vertical: 3),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: RwType.caption.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: colors.onTint,
          ),
        ),
      ),
    );
  }
}
