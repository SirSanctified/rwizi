import 'package:material_ui/material_ui.dart';

import '../theme/rw_metrics.dart';
import '../theme/rw_tokens.dart';
import '../theme/rw_type.dart';

import 'rw_skeleton.dart';

/// The Rwizi card as a picture: active, frozen or loading.
///
/// It only draws what it's given: the app decides the status words, so the
/// gallery can show every state without the app's models.
class RwCardTile extends StatelessWidget {
  const RwCardTile({
    required this.last4,
    required this.holderName,
    required this.statusLabel,
    this.frozen = false,
    this.kindLabel = 'DEBIT',
    super.key,
  }) : _loading = false;

  /// A grey placeholder of the same size, while the card loads.
  const RwCardTile.loading({super.key})
    : last4 = '',
      holderName = '',
      statusLabel = '',
      frozen = false,
      kindLabel = '',
      _loading = true;

  final String last4;

  /// Printed in capitals, as on a real card.
  final String holderName;

  /// The chip at the top right: "Active", "Frozen".
  final String statusLabel;
  final bool frozen;
  final String kindLabel;
  final bool _loading;

  /// A bank card's shape: 85.6 × 54 mm.
  static const double aspectRatio = 1.586;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: _loading ? const _Skeleton() : _face(context),
        ),
      ),
    );
  }

  Widget _face(BuildContext context) {
    final t = RwTokens.of(context);
    const tabular = [FontFeature.tabularFigures()];

    return Semantics(
      container: true,
      label:
          'Rwizi ${kindLabel.toLowerCase()} card ending $last4, '
          '$holderName, $statusLabel',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: RwMotion.of(context, RwMotion.medium),
        curve: RwMotion.standard,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: frozen ? t.cardFrozen : t.card,
          borderRadius: BorderRadius.circular(RwRadius.xl),
        ),
        // The card is a fixed shape, so its text stops growing at 130%.
        // The same words are read out in full by screen readers.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Stack(
            children: [
              Positioned(
                right: -30,
                bottom: -24,
                child: CustomPaint(
                  size: const Size(260, 160),
                  painter: _RiverPainter(
                    accent: frozen ? t.onCard.withValues(alpha: 0.3) : t.accent,
                    line: t.onCard,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(RwSpace.screen),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Rwizi',
                          style: RwType.title.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: t.onCard,
                          ),
                        ),
                        const Spacer(),
                        _Chip(label: statusLabel, frozen: frozen),
                      ],
                    ),
                    CustomPaint(
                      size: const Size(40, 30),
                      painter: _ChipPainter(
                        fill: frozen ? t.cardMuted : t.accent,
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '•••• $last4',
                            style: RwType.title.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                              fontFeatures: tabular,
                              color: t.onCard,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                holderName.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _small(t),
                              ),
                            ),
                            Text(kindLabel, style: _small(t)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle _small(RwTokens t) => RwType.caption.copyWith(
    fontWeight: FontWeight.w800,
    letterSpacing: 1,
    color: t.cardMuted,
  );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.frozen});

  final String label;
  final bool frozen;

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.onCard.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(RwRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (frozen) ...[
              Icon(Icons.ac_unit_rounded, size: 12, color: t.onCard),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: RwType.caption.copyWith(
                fontWeight: FontWeight.w800,
                color: t.onCard,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final t = RwTokens.of(context);
    return Semantics(
      label: 'Loading your card',
      liveRegion: true,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.skeletonBase,
          borderRadius: BorderRadius.circular(RwRadius.xl),
        ),
        child: Padding(
          padding: const EdgeInsets.all(RwSpace.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RwSkeleton.bar(width: 64, height: 16),
                  RwSkeleton.bar(width: 56, height: 20),
                ],
              ),
              const RwSkeleton.bar(width: 40, height: 30),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RwSkeleton.bar(width: 120, height: 16),
                  SizedBox(height: 8),
                  RwSkeleton.bar(width: 160, height: 10),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The three river lines from the designs, in a 260 × 160 box.
class _RiverPainter extends CustomPainter {
  const _RiverPainter({required this.accent, required this.line});

  final Color accent;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    // The SVG's "S" curves, written out: the first control point mirrors
    // the previous one.
    canvas
      ..drawPath(
        Path()
          ..moveTo(36, 102)
          ..cubicTo(72, 78, 104, 114, 142, 88)
          ..cubicTo(180, 62, 206, 46, 260, 58),
        stroke(line.withValues(alpha: 0.12), 2),
      )
      ..drawPath(
        Path()
          ..moveTo(16, 146)
          ..cubicTo(58, 118, 90, 156, 134, 130)
          ..cubicTo(178, 104, 202, 86, 260, 100),
        stroke(line.withValues(alpha: 0.22), 2),
      )
      ..drawPath(
        Path()
          ..moveTo(0, 124)
          ..cubicTo(42, 96, 74, 138, 118, 110)
          ..cubicTo(162, 82, 190, 62, 260, 80),
        stroke(accent, 2.5),
      );
  }

  @override
  bool shouldRepaint(_RiverPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.line != line;
}

/// The card's contact chip: a rounded square with its pad lines.
class _ChipPainter extends CustomPainter {
  const _ChipPainter({required this.fill});

  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, Paint()..color = fill);

    final lines = Paint()
      ..color = Color.lerp(fill, const Color(0xFF000000), 0.22)!
      ..strokeWidth = 1.5;
    final w = size.width;
    final h = size.height;
    final pad = w * 0.3; // 12 of 40
    for (final y in [h / 3, h * 2 / 3]) {
      canvas
        ..drawLine(Offset(0, y), Offset(pad, y), lines)
        ..drawLine(Offset(w - pad, y), Offset(w, y), lines);
    }
    canvas
      ..drawLine(Offset(pad, 0), Offset(pad, h), lines)
      ..drawLine(Offset(w - pad, 0), Offset(w - pad, h), lines);
  }

  @override
  bool shouldRepaint(_ChipPainter oldDelegate) => oldDelegate.fill != fill;
}
