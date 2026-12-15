import 'package:material_ui/material_ui.dart';

import '../theme/rw_metrics.dart';
import '../theme/rw_tokens.dart';
import '../theme/rw_type.dart';
import 'rw_panel.dart';

/// A small capitalised heading over a group of rows: "APPEARANCE".
class RwSection extends StatelessWidget {
  const RwSection({required this.title, required this.child, super.key});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: RwSpace.xxs, bottom: RwSpace.xs),
          // Read as written ("Appearance"), not letter by letter.
          child: Semantics(
            header: true,
            label: title,
            excludeSemantics: true,
            child: Text(
              title.toUpperCase(),
              style: RwType.caption.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: t.inkMuted,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Rows in a panel with hairlines between them: settings, card controls.
class RwRowGroup extends StatelessWidget {
  const RwRowGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return RwPanel(
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: t.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// A setting that's on or off: the label, an optional line under it, and
/// an adaptive switch (iOS style on Apple devices).
class RwSwitchRow extends StatelessWidget {
  const RwSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String label;
  final bool value;

  /// Null disables the switch, for example while a change is saving.
  final ValueChanged<bool>? onChanged;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: _RowFrame(
        label: label,
        subtitle: subtitle,
        enabled: onChanged != null,
        trailing: Switch.adaptive(value: value, onChanged: onChanged),
      ),
    );
  }
}

/// A row that opens something (Change PIN, Licences) or just shows a value
/// (Running on). With [onTap] null it isn't tappable and has no chevron.
class RwLinkRow extends StatelessWidget {
  const RwLinkRow({
    required this.label,
    this.value,
    this.subtitle,
    this.onTap,
    super.key,
  });

  final String label;

  /// On the right, muted: "After 1 minute", "rw_ui".
  final String? value;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    final onTap = this.onTap;
    final row = _RowFrame(
      label: label,
      subtitle: subtitle,
      enabled: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value case final value?)
            ConstrainedBox(
              // Long values wrap rather than squeeze the label away.
              constraints: const BoxConstraints(maxWidth: 200),
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: RwType.label.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: t.inkMuted,
                ),
              ),
            ),
          if (onTap != null) ...[
            const SizedBox(width: RwSpace.xxs),
            Icon(Icons.chevron_right_rounded, size: 20, color: t.inkMuted),
          ],
        ],
      ),
    );

    return MergeSemantics(
      child: onTap == null
          ? row
          : Semantics(
              button: true,
              child: InkWell(onTap: onTap, child: row),
            ),
    );
  }
}

/// The shared layout: label (and subtitle) on the left, something on the
/// right, at least 52 tall.
class _RowFrame extends StatelessWidget {
  const _RowFrame({
    required this.label,
    required this.subtitle,
    required this.enabled,
    required this.trailing,
  });

  final String label;
  final String? subtitle;
  final bool enabled;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: RwSpace.xs),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: RwType.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: enabled ? t.ink : t.disabledInk,
                    ),
                  ),
                  if (subtitle case final subtitle?) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: RwType.caption.copyWith(color: t.inkMuted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: RwSpace.sm),
            trailing,
          ],
        ),
      ),
    );
  }
}
