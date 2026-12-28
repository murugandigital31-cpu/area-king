import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../theme/area_king_theme.dart';

class ObsidianGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;
  final Color? backgroundColor;
  final VoidCallback? onTap;

  const ObsidianGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 24,
    this.borderColor,
    this.backgroundColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final box = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: backgroundColor ?? AreaKingColors.glass,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: borderColor ?? AreaKingColors.hairline,
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: box,
      ),
    );
  }
}

class MoltenGoldButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  const MoltenGoldButton({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = 20,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AreaKingColors.goldBright, AreaKingColors.gold],
          ),
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: const [
            BoxShadow(
              color: Color(0x47F5BA18),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: DefaultTextStyle.merge(
          style: const TextStyle(
            color: Color(0xFF100F0B),
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Clean circular avatar portrait (no raw emojis) matching the reference aesthetic.
class RivalAvatar extends StatelessWidget {
  final int avatarId;
  final double size;
  final bool highlightGold;

  const RivalAvatar({
    super.key,
    required this.avatarId,
    this.size = 34,
    this.highlightGold = false,
  });

  static const _palettes = [
    (Color(0xFF2B2418), Color(0xFFE6B89C), Color(0xFF3A3326)),
    (Color(0xFF1E252B), Color(0xFFC68B67), Color(0xFF2B3540)),
    (Color(0xFF2A1F24), Color(0xFFF1C7AD), Color(0xFF422C34)),
    (Color(0xFF1F2922), Color(0xFFA86E4C), Color(0xFF2B3B30)),
    (Color(0xFF27232C), Color(0xFFD8A180), Color(0xFF3A3342)),
    (Color(0xFF2B221B), Color(0xFFB97E5A), Color(0xFF453528)),
  ];

  @override
  Widget build(BuildContext context) {
    final pal = _palettes[avatarId % _palettes.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: pal.$1,
        border: Border.all(
          color: highlightGold
              ? AreaKingColors.gold
              : AreaKingColors.hairlineGold,
          width: highlightGold ? 1.8 : 1.2,
        ),
      ),
      child: ClipOval(
        child: CustomPaint(
          painter: _PortraitPainter(skin: pal.$2, shirt: pal.$3),
        ),
      ),
    );
  }
}

class _PortraitPainter extends CustomPainter {
  final Color skin;
  final Color shirt;

  _PortraitPainter({required this.skin, required this.shirt});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    canvas.drawCircle(
      Offset(cx, size.height * 1.02),
      size.width * 0.38,
      Paint()..color = shirt,
    );
    canvas.drawCircle(
      Offset(cx, size.height * 0.45),
      size.width * 0.2,
      Paint()..color = skin,
    );
    final hairPath = Path()
      ..addArc(
        Rect.fromCircle(
          center: Offset(cx, size.height * 0.42),
          radius: size.width * 0.21,
        ),
        3.14,
        3.14,
      );
    canvas.drawPath(hairPath, Paint()..color = const Color(0xFF1B1815));
  }

  @override
  bool shouldRepaint(covariant _PortraitPainter oldDelegate) =>
      oldDelegate.skin != skin || oldDelegate.shirt != shirt;
}
