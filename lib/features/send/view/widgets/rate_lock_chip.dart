import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:rw_ui/rw_ui.dart';

/// "Rate locked for 29:41", counting down; "Rate lock ended" with a way to
/// get a new rate once it's over.
///
/// It keeps its own one-second timer and works the time out from
/// [lockedUntil] on every tick, so only this chip rebuilds each second, and
/// it's right again straight after the app comes back from the background.
class RateLockChip extends StatefulWidget {
  const RateLockChip({
    required this.lockedUntil,
    required this.onRefresh,
    this.refreshing = false,
    super.key,
  });

  final DateTime lockedUntil;
  final VoidCallback onRefresh;
  final bool refreshing;

  @override
  State<RateLockChip> createState() => _RateLockChipState();
}

class _RateLockChipState extends State<RateLockChip> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RwTokens.of(context);
    final left = widget.lockedUntil.difference(DateTime.now());

    if (left <= Duration.zero) {
      return Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              'Rate lock ended',
              style: RwType.caption.copyWith(
                fontWeight: FontWeight.w800,
                color: tokens.failedInk,
              ),
            ),
          ),
          TextButton(
            onPressed: widget.refreshing ? null : widget.onRefresh,
            child: Text(widget.refreshing ? 'Getting a rate…' : 'Get a new rate'),
          ),
        ],
      );
    }

    final minutes = left.inMinutes;
    final seconds = left.inSeconds % 60;
    final clock = '$minutes:${seconds.toString().padLeft(2, '0')}';

    // Read out in whole minutes: a screen reader announcing every second
    // would talk over everything else.
    return Semantics(
      label: 'Rate locked for ${(left.inSeconds / 60).ceil()} minutes',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.accentTint,
            borderRadius: BorderRadius.circular(RwRadius.pill),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline_rounded, size: 14, color: tokens.accentInk),
                const SizedBox(width: 6),
                Text(
                  'Rate locked for $clock',
                  style: RwType.caption.tabular.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.accentInk,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
