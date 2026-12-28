import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../services/area_king_controller.dart';
import '../theme/area_king_theme.dart';
import '../widgets/custom_painters.dart';
import '../widgets/obsidian_glass.dart';

class LiveStreetArScreen extends StatelessWidget {
  final AreaKingController controller;
  final VoidCallback onOpenTurf;
  final VoidCallback onOpenProgress;
  final VoidCallback onOpenDuelLobby;
  final VoidCallback onOpenLoadout;

  const LiveStreetArScreen({
    super.key,
    required this.controller,
    required this.onOpenTurf,
    required this.onOpenProgress,
    required this.onOpenDuelLobby,
    required this.onOpenLoadout,
  });

  @override
  Widget build(BuildContext context) {
    final rival = controller.currentRival;
    final spot = controller.currentSpot;
    final rivals = controller.visibleRivals;
    final isLive2x = !rival.isBot && rival.distanceMeters <= 500;

    return Stack(
      children: [
        // Atmospheric twilight street plaza backdrop
        Positioned.fill(
          child: ColorFiltered(
            colorFilter: controller.profile.isGhostMode
                ? const ColorFilter.mode(Color(0x990B0B0A), BlendMode.darken)
                : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
            child: Image.asset(
              'assets/images/street_bg.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(color: AreaKingColors.obsidian),
            ),
          ),
        ),
        // Warm golden horizon & bottom readability vignette
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0x6B0A0A09),
                  const Color(0x220A0A09),
                  const Color(0xEB080807),
                ],
                stops: const [0.0, 0.48, 1.0],
              ),
            ),
          ),
        ),

        // Precision Circular Compass (top-right)
        Positioned(
          top: 158,
          right: 18,
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              controller.cycleRival();
            },
            child: SizedBox(
              width: 94,
              height: 94,
              child: CustomPaint(
                painter: PrecisionCompassPainter(
                  bearingDegrees: rival.bearingDegrees,
                ),
              ),
            ),
          ),
        ),

        // Right-edge Curved Loadout Tab (exact reference silhouette)
        Positioned(
          right: 0,
          bottom: 156,
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onOpenLoadout();
            },
            child: Container(
              width: 38,
              height: 118,
              decoration: BoxDecoration(
                color: AreaKingColors.glassStrong,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                ),
                border: Border.all(color: AreaKingColors.hairline),
              ),
              alignment: Alignment.center,
              child: const RotatedBox(
                quarterTurns: 3,
                child: Text(
                  'Loadout',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AreaKingColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),

        // Foreground HUD Layout
        SafeArea(
          child: Column(
            children: [
              // Top Floating Direction & Boss Card
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: ObsidianGlassCard(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.cycleRival();
                  },
                  borderRadius: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AreaKingColors.goldSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AreaKingColors.hairlineGold),
                        ),
                        child: const Icon(
                          Icons.workspace_premium_outlined,
                          color: AreaKingColors.gold,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    rival.username,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (isLive2x) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AreaKingColors.goldSoft,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: AreaKingColors.hairlineGold,
                                      ),
                                    ),
                                    child: const Text(
                                      'LIVE 2X',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: AreaKingColors.gold,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '↑ ${rival.distanceMeters} m   ${rival.isBot ? 'AI Shadow Bot' : 'Spot Boss: ${controller.currentSpotEffectiveTarget} pts'}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AreaKingColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Center AR Distance Orb + Glowing Golden Crown Beacon
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AreaKingColors.glassStrong,
                        border: Border.all(
                          color: AreaKingColors.gold.withValues(alpha: 0.72),
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x52F5BA18),
                            blurRadius: 22,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${rival.distanceMeters}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              height: 1,
                            ),
                          ),
                          const Text(
                            'm',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AreaKingColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 1.5,
                      height: 40,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [AreaKingColors.gold, Color(0x22F5BA18)],
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        onOpenDuelLobby();
                      },
                      child: SizedBox(
                        width: 230,
                        height: 136,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Glowing Perspective Ground Halo
                            Positioned(
                              bottom: 8,
                              child: Container(
                                width: 220,
                                height: 74,
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.all(
                                    Radius.elliptical(220, 74),
                                  ),
                                  border: Border.all(
                                    color: AreaKingColors.goldBright
                                        .withValues(alpha: 0.78),
                                    width: 1.5,
                                  ),
                                  gradient: const RadialGradient(
                                    colors: [
                                      Color(0x52F5BA18),
                                      Color(0x0CF5BA18),
                                    ],
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x66F5BA18),
                                      blurRadius: 28,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Floating 3D Molten Gold Sovereign Crown
                            Positioned(
                              top: 6,
                              child: SizedBox(
                                width: 112,
                                height: 88,
                                child: CustomPaint(painter: GoldenCrownPainter()),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Nearby Rival Switcher Strip
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 44, 10),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(rivals.take(3).length, (i) {
                      final r = rivals[i];
                      final active = i == (controller.selectedRivalIndex % rivals.length);
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            controller.selectRival(i);
                          },
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(5, 4, 10, 4),
                            decoration: BoxDecoration(
                              color: active
                                  ? AreaKingColors.goldSoft
                                  : AreaKingColors.glassStrong,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: active
                                    ? AreaKingColors.gold
                                    : AreaKingColors.hairline,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                RivalAvatar(avatarId: r.avatarId, size: 18),
                                const SizedBox(width: 6),
                                Text(
                                  '${r.username.split('_').first} · ${r.distanceMeters}m',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: active
                                        ? AreaKingColors.textPrimary
                                        : AreaKingColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),

              // Instruction Pill
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ObsidianGlassCard(
                  borderRadius: 18,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 11,
                  ),
                  child: Text(
                    controller.profile.isGhostMode
                        ? 'Ghost Mode active — invisible on nearby radars'
                        : 'Approach ${rival.username.split('_').first} or tap Duel\nto claim ${spot.spotName}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: AreaKingColors.textPrimary,
                    ),
                  ),
                ),
              ),

              // Bottom 3-Orb Circular Dock (Turf / Duel / Progress)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _DockOrb(
                      label: 'Turf',
                      icon: Icons.map_outlined,
                      onTap: onOpenTurf,
                    ),
                    const SizedBox(width: 26),
                    _DockOrb(
                      label: 'Duel',
                      icon: Icons.bolt_rounded,
                      isHero: true,
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        onOpenDuelLobby();
                      },
                    ),
                    const SizedBox(width: 26),
                    _DockOrb(
                      label: 'Progress',
                      icon: Icons.emoji_events_outlined,
                      badgeCount: controller.activeTrapCount > 0
                          ? controller.activeTrapCount
                          : controller.profile.totalWins,
                      onTap: onOpenProgress,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DockOrb extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isHero;
  final int? badgeCount;
  final VoidCallback onTap;

  const _DockOrb({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isHero = false,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    final dim = isHero ? 72.0 : 54.0;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: dim,
                height: dim,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AreaKingColors.glassStrong,
                  border: Border.all(
                    color: isHero
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.18),
                    width: isHero ? 2.4 : 1.4,
                  ),
                  boxShadow: isHero
                      ? const [
                          BoxShadow(
                            color: Color(0x44F5BA18),
                            blurRadius: 28,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  icon,
                  size: isHero ? 30 : 22,
                  color: isHero ? AreaKingColors.gold : Colors.white,
                ),
              ),
              if (badgeCount != null && badgeCount! > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: const BoxDecoration(
                      color: AreaKingColors.gold,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF100F0B),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AreaKingColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
