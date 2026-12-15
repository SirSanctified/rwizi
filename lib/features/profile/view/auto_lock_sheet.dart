import 'package:material_ui/material_ui.dart';
import 'package:rw_ui/rw_ui.dart';

import '../../../core/settings/auto_lock_delay.dart';

/// Picks how long Rwizi may sit in the background before it locks. Returns
/// the choice, or null if the sheet was closed without one.
Future<AutoLockDelay?> showAutoLockSheet(
  BuildContext context, {
  required AutoLockDelay current,
}) {
  return showModalBottomSheet<AutoLockDelay>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _AutoLockSheet(current: current),
  );
}

class _AutoLockSheet extends StatelessWidget {
  const _AutoLockSheet({required this.current});

  final AutoLockDelay current;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        RwSpace.screen,
        0,
        RwSpace.screen,
        RwSpace.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Auto-lock',
              style: RwType.headline.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: RwSpace.xxs),
          Text(
            'Rwizi asks for your PIN when it has been in the background this '
            'long.',
            style: RwType.body.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: RwSpace.md),
          RwRowGroup(
            children: [
              for (final delay in AutoLockDelay.values)
                _Choice(
                  delay: delay,
                  selected: delay == current,
                  onTap: () => Navigator.of(context).pop(delay),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One option: its label, and a tick when it's the current one.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.delay,
    required this.selected,
    required this.onTap,
  });

  final AutoLockDelay delay;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: delay.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  delay.label,
                  style: RwType.body.copyWith(
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
              if (selected)
                Icon(Icons.check_rounded, size: 22, color: tokens.primary),
            ],
          ),
        ),
      ),
    );
  }
}
