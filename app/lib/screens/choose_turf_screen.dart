import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../services/area_king_controller.dart';
import '../theme/area_king_theme.dart';
import '../widgets/custom_painters.dart';
import '../widgets/obsidian_glass.dart';

class ChooseTurfScreen extends StatelessWidget {
  final AreaKingController controller;
  final VoidCallback onEnterStreetAr;
  final VoidCallback onOpenDuelLobby;
  final VoidCallback onOpenProfile;

  const ChooseTurfScreen({
    super.key,
    required this.controller,
    required this.onEnterStreetAr,
    required this.onOpenDuelLobby,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    final spot = controller.currentSpot;
    final rivals = controller.visibleRivals;
    final shield = controller.currentSpotDecayedShield;

    return Stack(
      children: [
        // Ambient warm gold radial glow over obsidian
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.2, -0.35),
              radius: 0.9,
              colors: [Color(0x1CF5BA18), AreaKingColors.obsidian],
            ),
          ),
        ),
        // Topographic contours + golden street trail
        Positioned.fill(
          child: CustomPaint(painter: TopographicTrailPainter()),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 31,
                          fontWeight: FontWeight.w700,
                          height: 1.12,
                          letterSpacing: -0.6,
                          color: AreaKingColors.textPrimary,
                        ),
                        children: [
                          TextSpan(text: 'Choose Your\n'),
                          TextSpan(
                            text: 'Turf',
                            style: TextStyle(color: AreaKingColors.gold),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: onOpenProfile,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                        decoration: BoxDecoration(
                          color: AreaKingColors.glassStrong,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AreaKingColors.hairline),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RivalAvatar(
                              avatarId: controller.profile.avatarId,
                              size: 24,
                              highlightGold: true,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${controller.profile.totalPoints} XP',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AreaKingColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Interactive Golden Trail Nodes
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: List.generate(controller.spots.length, (i) {
                          final s = controller.spots[i];
                          final selected = i == controller.selectedSpotIndex;
                          return Positioned(
                            left: constraints.maxWidth * s.mapX - 18,
                            top: constraints.maxHeight * s.mapY - 18,
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                controller.selectSpot(i);
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    width: selected ? 26 : 18,
                                    height: selected ? 26 : 18,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: const RadialGradient(
                                        colors: [
                                          Color(0xFFFFF8D6),
                                          AreaKingColors.gold,
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AreaKingColors.gold
                                              .withValues(alpha: selected ? 0.85 : 0.55),
                                          blurRadius: selected ? 22 : 12,
                                          spreadRadius: selected ? 3 : 1,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AreaKingColors.glassStrong,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: selected
                                            ? AreaKingColors.hairlineGold
                                            : AreaKingColors.hairline,
                                      ),
                                    ),
                                    child: Text(
                                      s.spotName,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: selected
                                            ? AreaKingColors.textPrimary
                                            : AreaKingColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),
                ),

                // 2x2 Bento Glass Dock
                Row(
                  children: [
                    Expanded(
                      flex: 15,
                      child: ObsidianGlassCard(
                        onTap: onEnterStreetAr,
                        padding: const EdgeInsets.all(15),
                        child: SizedBox(
                          height: 92,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.workspace_premium_outlined,
                                    color: AreaKingColors.gold,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          spot.spotName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          '#${spot.geohash7} · Shield $shield%',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AreaKingColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AreaKingColors.textSecondary,
                                  ),
                                  children: [
                                    const TextSpan(text: 'Boss: '),
                                    TextSpan(
                                      text:
                                          '${spot.bossName.split('_').first} · ${controller.currentSpotEffectiveTarget}',
                                      style: const TextStyle(
                                        color: AreaKingColors.gold,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      flex: 10,
                      child: ObsidianGlassCard(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          controller.cycleRange();
                        },
                        padding: const EdgeInsets.all(15),
                        child: SizedBox(
                          height: 92,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                color: AreaKingColors.gold,
                                size: 22,
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    controller.currentRangeLabel,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Text(
                                    'Auto-Expand',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AreaKingColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                Row(
                  children: [
                    Expanded(
                      flex: 15,
                      child: ObsidianGlassCard(
                        onTap: onOpenDuelLobby,
                        padding: const EdgeInsets.all(15),
                        child: SizedBox(
                          height: 92,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                controller.emptyRoomSim
                                    ? '${rivals.length} AI Shadow Bots'
                                    : '${rivals.length} Rivals Live',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(
                                height: 34,
                                child: Stack(
                                  children: [
                                    for (var i = 0;
                                        i < rivals.take(4).length;
                                        i++)
                                      Positioned(
                                        left: i * 24.0,
                                        child: RivalAvatar(
                                          avatarId: rivals[i].avatarId,
                                          size: 34,
                                        ),
                                      ),
                                    Positioned(
                                      left: rivals.take(4).length * 24.0,
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: const Color(0xFF2A2924),
                                          border: Border.all(
                                            color: AreaKingColors.surface,
                                            width: 2,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          '+${rivals.length}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      flex: 10,
                      child: SizedBox(
                        height: 122,
                        child: MoltenGoldButton(
                          borderRadius: 24,
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            onEnterStreetAr();
                          },
                          child: const Text(
                            'Start\nBattle',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              height: 1.18,
                              color: Color(0xFF100F0B),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
