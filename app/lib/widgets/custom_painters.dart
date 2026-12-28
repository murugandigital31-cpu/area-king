import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/area_king_theme.dart';

/// Matte dark topographic contours + glowing molten gold street trail.
class TopographicTrailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final contourPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (var i = 0; i < 6; i++) {
      final y = size.height * (0.14 + i * 0.12);
      final p = Path()
        ..moveTo(-20, y)
        ..cubicTo(
          size.width * 0.28,
          y - 36,
          size.width * 0.52,
          y + 42,
          size.width + 20,
          y - 12,
        );
      canvas.drawPath(p, contourPaint);
    }

    final trail = Path()
      ..moveTo(size.width * 0.14, size.height * 0.22)
      ..cubicTo(
        size.width * 0.42,
        size.height * 0.20,
        size.width * 0.48,
        size.height * 0.30,
        size.width * 0.47,
        size.height * 0.44,
      )
      ..cubicTo(
        size.width * 0.46,
        size.height * 0.56,
        size.width * 0.62,
        size.height * 0.58,
        size.width * 0.60,
        size.height * 0.72,
      );

    canvas.drawPath(
      trail,
      Paint()
        ..color = AreaKingColors.gold.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      trail,
      Paint()
        ..color = AreaKingColors.goldBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Precision circular compass with rotating golden north needle.
class PrecisionCompassPainter extends CustomPainter {
  final double bearingDegrees;
  final double? targetArcStartRad;
  final double? targetArcSweepRad;

  PrecisionCompassPainter({
    required this.bearingDegrees,
    this.targetArcStartRad,
    this.targetArcSweepRad,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    canvas.drawCircle(
      center,
      radius,
      Paint()..color = const Color(0x8A0E0E0D),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Tick marks around perimeter
    final tickPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 1.1;
    for (var deg = 0; deg < 360; deg += 15) {
      final rad = deg * math.pi / 180;
      final isMajor = deg % 90 == 0;
      final inner = radius - (isMajor ? 9 : 5);
      canvas.drawLine(
        Offset(center.dx + inner * math.cos(rad), center.dy + inner * math.sin(rad)),
        Offset(center.dx + (radius - 2) * math.cos(rad), center.dy + (radius - 2) * math.sin(rad)),
        tickPaint,
      );
    }

    // Optional Compass Lock target sweet-spot arc
    if (targetArcStartRad != null && targetArcSweepRad != null) {
      final rect = Rect.fromCircle(center: center, radius: radius - 10);
      canvas.drawArc(
        rect,
        targetArcStartRad!,
        targetArcSweepRad!,
        false,
        Paint()
          ..color = AreaKingColors.gold.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawArc(
        rect,
        targetArcStartRad!,
        targetArcSweepRad!,
        false,
        Paint()
          ..color = AreaKingColors.goldBright
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
    }

    // Rotating Compass Needle
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(bearingDegrees * math.pi / 180);

    final needleLen = radius * 0.64;
    final northPath = Path()
      ..moveTo(0, -needleLen)
      ..lineTo(-5.5, 0)
      ..lineTo(5.5, 0)
      ..close();
    canvas.drawPath(northPath, Paint()..color = AreaKingColors.gold);

    final southPath = Path()
      ..moveTo(0, needleLen)
      ..lineTo(-5.5, 0)
      ..lineTo(5.5, 0)
      ..close();
    canvas.drawPath(
      southPath,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );

    canvas.drawCircle(
      Offset.zero,
      4.2,
      Paint()..color = const Color(0xFF0D0D0B),
    );
    canvas.drawCircle(
      Offset.zero,
      4.2,
      Paint()
        ..color = AreaKingColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PrecisionCompassPainter old) =>
      old.bearingDegrees != bearingDegrees ||
      old.targetArcStartRad != targetArcStartRad ||
      old.targetArcSweepRad != targetArcSweepRad;
}

/// 3D-shaded molten gold Area King Sovereign Crown emblem.
class GoldenCrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final outer = Path()
      ..moveTo(w * 0.18, h * 0.72)
      ..lineTo(w * 0.11, h * 0.28)
      ..lineTo(w * 0.33, h * 0.47)
      ..lineTo(w * 0.50, h * 0.16)
      ..lineTo(w * 0.67, h * 0.47)
      ..lineTo(w * 0.89, h * 0.28)
      ..lineTo(w * 0.82, h * 0.72)
      ..close();

    canvas.drawPath(
      outer,
      Paint()
        ..color = AreaKingColors.gold.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawPath(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF4B8),
            AreaKingColors.gold,
            AreaKingColors.goldDeep,
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    canvas.drawPath(
      outer,
      Paint()
        ..color = const Color(0xFFFFF2B2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );

    final band = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.17, h * 0.72, w * 0.66, h * 0.13),
      const Radius.circular(5),
    );
    canvas.drawRRect(band, Paint()..color = AreaKingColors.gold);
    canvas.drawRRect(
      band,
      Paint()
        ..color = const Color(0xFFFFF2B2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Crown jewels
    for (final pt in [
      Offset(w * 0.50, h * 0.13),
      Offset(w * 0.11, h * 0.25),
      Offset(w * 0.89, h * 0.25),
    ]) {
      canvas.drawCircle(pt, 4.0, Paint()..color = const Color(0xFFFFF6CC));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Winding golden S-curve spine for Your Turf Progress screen.
class ProgressSpinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final spine = Path()
      ..moveTo(w * 0.62, h * 0.04)
      ..cubicTo(w * 0.44, h * 0.12, w * 0.34, h * 0.18, w * 0.38, h * 0.27)
      ..cubicTo(w * 0.42, h * 0.36, w * 0.54, h * 0.42, w * 0.47, h * 0.53)
      ..cubicTo(w * 0.40, h * 0.65, w * 0.34, h * 0.74, w * 0.40, h * 0.84)
      ..cubicTo(w * 0.46, h * 0.92, w * 0.58, h * 0.96, w * 0.68, h * 0.99);

    canvas.drawPath(
      spine,
      Paint()
        ..color = AreaKingColors.gold.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      spine,
      Paint()
        ..color = AreaKingColors.goldBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    final nodes = [
      Offset(w * 0.39, h * 0.22),
      Offset(w * 0.48, h * 0.42),
      Offset(w * 0.42, h * 0.62),
      Offset(w * 0.38, h * 0.78),
      Offset(w * 0.52, h * 0.93),
    ];
    for (final n in nodes) {
      canvas.drawCircle(
        n,
        9,
        Paint()
          ..color = AreaKingColors.gold.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(n, 5.2, Paint()..color = const Color(0xFFFFF4C2));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
