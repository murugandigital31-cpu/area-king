import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../services/area_king_controller.dart';
import '../services/game_rules_service.dart';
import '../theme/area_king_theme.dart';
import '../widgets/custom_painters.dart';
import '../widgets/obsidian_glass.dart';

class TurfProgressScreen extends StatefulWidget {
  final AreaKingController controller;
  final VoidCallback onBackToAr;
  final VoidCallback onChallengeBossGhost;

  const TurfProgressScreen({
    super.key,
    required this.controller,
    required this.onBackToAr,
    required this.onChallengeBossGhost,
  });

  @override
  State<TurfProgressScreen> createState() => _TurfProgressScreenState();
}

class _TurfProgressScreenState extends State<TurfProgressScreen> {
  bool _showRanks = false;
  int _scopeIndex = 0; // 0=Spot, 1=Street, 2=Crew

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final spot = c.currentSpot;
    final rankTitle = GameRulesService.rankTitleForXp(c.profile.totalPoints);

    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.1),
              radius: 0.9,
              colors: [Color(0x16F5BA18), AreaKingColors.obsidian],
            ),
          ),
        ),

        // Left Curved Back Tab
        Positioned(
          left: 0,
          bottom: 138,
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              widget.onBackToAr();
            },
            child: Container(
              width: 36,
              height: 112,
              decoration: BoxDecoration(
                color: AreaKingColors.glassStrong,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                border: Border.all(color: AreaKingColors.hairline),
              ),
              alignment: Alignment.center,
              child: const RotatedBox(
                quarterTurns: 1,
                child: Text(
                  'Back',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ),

        // Right Vertical Ranks / Path Pill
        Positioned(
          right: 12,
          bottom: 146,
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _showRanks = !_showRanks);
            },
            child: Container(
              width: 34,
              height: 110,
              decoration: BoxDecoration(
                color: AreaKingColors.glassStrong,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: _showRanks
                      ? AreaKingColors.hairlineGold
                      : AreaKingColors.hairline,
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('∧', style: TextStyle(fontSize: 10)),
                  RotatedBox(
                    quarterTurns: 3,
                    child: Text(
                      _showRanks ? 'Path' : 'Ranks',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Text('∨', style: TextStyle(fontSize: 10)),
                ],
              ),
            ),
          ),
        ),

        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      TextSpan(text: 'Your Turf\n'),
                      TextSpan(
                        text: 'Progress',
                        style: TextStyle(color: AreaKingColors.gold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$rankTitle · ${spot.spotName} · #${spot.geohash7}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AreaKingColors.textSecondary,
                  ),
                ),

                Expanded(
                  child: _showRanks
                      ? _buildLeaderboardPanel(c)
                      : _buildGoldenJourneySpine(c),
                ),

                // Bottom Keep Battling Banner -> Ghost Boss Raid
                ObsidianGlassCard(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    widget.onChallengeBossGhost();
                  },
                  borderColor: AreaKingColors.hairlineGold,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 15,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Keep Battling!',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AreaKingColors.gold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Beat ${spot.bossName} Ghost (${c.currentSpotEffectiveTarget} pts)',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AreaKingColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        height: 36,
                        child: CustomPaint(painter: GoldenCrownPainter()),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoldenJourneySpine(AreaKingController c) {
    return LayoutBuilder(
      builder: (context, box) {
        return Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: ProgressSpinePainter())),
            _MilestonePill(
              left: box.maxWidth * 0.45,
              top: box.maxHeight * 0.08,
              value: '${c.spotsCapturedByMe} / ${c.spots.length}',
              label: 'Spots Captured',
            ),
            _MilestonePill(
              left: box.maxWidth * 0.50,
              top: box.maxHeight * 0.30,
              value: '[${c.crew.tag}] ${c.crew.spotsControlled}/3',
              label: c.crew.isDominatingBlock
                  ? 'Crew Dominating!'
                  : 'Crew Domination',
            ),
            _MilestonePill(
              left: 16,
              top: box.maxHeight * 0.48,
              value: '${c.profile.totalWins} Wins',
              label: 'Weekly Season',
            ),
            _MilestonePill(
              left: box.maxWidth * 0.44,
              top: box.maxHeight * 0.66,
              value: '${c.activeTrapCount} / 2',
              label: 'Traps Armed',
            ),
            _MilestonePill(
              left: box.maxWidth * 0.50,
              top: box.maxHeight * 0.82,
              value: '+${c.profile.totalPoints} XP',
              label: 'Area Points',
              goldValue: true,
            ),
          ],
        );
      },
    );
  }

  Widget _buildLeaderboardPanel(AreaKingController c) {
    final tabs = ['Spot', 'Street', 'Crews'];
    final rows = <(String, int, int, bool)>[];
    if (_scopeIndex == 2) {
      rows.addAll([
        ('[${c.crew.tag}] ${c.crew.name}', 0, c.crew.totalPoints, true),
        ('[VPR] Bus Stand Vipers', 1, 1180, false),
        ('[HBG] Hostel Block B', 2, 860, false),
        ('[MRC] Marina Riders', 5, 690, false),
      ]);
    } else {
      rows.add((c.profile.username, c.profile.avatarId, c.profile.totalPoints, true));
      for (final r in c.rivals) {
        rows.add((r.username, r.avatarId, r.points, false));
      }
      if (_scopeIndex == 1) {
        rows.add(('BazaarKing_01', 1, 720, false));
        rows.add(('ChaiMaster_64', 3, 590, false));
      }
    }
    rows.sort((a, b) => b.$3.compareTo(a.$3));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 30),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AreaKingColors.hairline),
            ),
            child: Row(
              children: List.generate(tabs.length, (i) {
                final active = i == _scopeIndex;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _scopeIndex = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        color: active ? AreaKingColors.gold : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        tabs[i],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: active
                              ? const Color(0xFF100F0B)
                              : AreaKingColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, idx) {
                final item = rows[idx];
                return ObsidianGlassCard(
                  borderRadius: 16,
                  borderColor: item.$4 ? AreaKingColors.hairlineGold : null,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text(
                          '#${idx + 1}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AreaKingColors.gold,
                          ),
                        ),
                      ),
                      RivalAvatar(avatarId: item.$2, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item.$4 ? '${item.$1} (You)' : item.$1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${item.$3} XP',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AreaKingColors.gold,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestonePill extends StatelessWidget {
  final double left;
  final double top;
  final String value;
  final String label;
  final bool goldValue;

  const _MilestonePill({
    required this.left,
    required this.top,
    required this.value,
    required this.label,
    this.goldValue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      child: ObsidianGlassCard(
        borderRadius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: goldValue
                    ? AreaKingColors.gold
                    : AreaKingColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                color: AreaKingColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
