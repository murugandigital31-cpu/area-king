import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/game_models.dart';
import '../services/area_king_controller.dart';
import '../theme/area_king_theme.dart';
import '../widgets/obsidian_glass.dart';
import 'arena_screen.dart';
import 'choose_turf_screen.dart';
import 'live_street_ar_screen.dart';
import 'turf_progress_screen.dart';

class HomeShell extends StatefulWidget {
  final AreaKingController controller;

  const HomeShell({super.key, required this.controller});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _activeIndex = 0; // 0=Turf, 1=Live Street AR, 2=Progress

  @override
  void initState() {
    super.initState();
    widget.controller.initAnonymousSession();
  }

  void _openDuelLobby({MicroGameType? preselected}) {
    final rival = widget.controller.currentRival;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ChallengeLobbySheet(
        rival: rival,
        initialGame: preselected,
        onBlock: () {
          Navigator.of(context).pop();
          widget.controller.blockRival(rival);
        },
        onLaunch: (game) {
          Navigator.of(context).pop();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ArenaScreen(
                controller: widget.controller,
                gameType: game,
                rival: rival,
              ),
            ),
          );
        },
      ),
    );
  }

  void _launchGhostBoss() {
    final spot = widget.controller.currentSpot;
    final ghost = RivalBlip(
      id: spot.bossId,
      username: '${spot.bossName} (Ghost)',
      avatarId: 1,
      distanceMeters: 0,
      bearingDegrees: 0,
      rangeTier: 0,
      skillRate: widget.controller.currentSpotEffectiveTarget / 10.0,
      points: 500,
      isBot: true,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArenaScreen(
          controller: widget.controller,
          gameType: spot.gameType == MicroGameType.passBomb
              ? MicroGameType.fastTap
              : spot.gameType,
          rival: ghost,
          isGhostMatch: true,
          ghostTargetScore: widget.controller.currentSpotEffectiveTarget,
        ),
      ),
    );
  }

  void _openLoadoutDrawer() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => ListenableBuilder(
        listenable: widget.controller,
        builder: (ctx, _) {
          final c = widget.controller;
          return Container(
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AreaKingColors.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AreaKingColors.hairline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Tactical Loadout',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                _LoadoutTile(
                  title: 'Ghost Mode',
                  subtitle: c.profile.isGhostMode
                      ? 'Hidden from nearby radars'
                      : 'Visible on street radar',
                  trailing: c.profile.isGhostMode ? 'ON' : 'OFF',
                  active: c.profile.isGhostMode,
                  onTap: c.toggleGhostMode,
                ),
                const SizedBox(height: 8),
                _LoadoutTile(
                  title: 'Plant Area Trap (${c.activeTrapCount}/2)',
                  subtitle: 'Async mine in #${c.currentSpot.geohash7} (+25 XP)',
                  trailing: 'ARM',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    c.plantAreaTrap();
                  },
                ),
                const SizedBox(height: 8),
                _LoadoutTile(
                  title: 'Drop Bomb (Party 4P)',
                  subtitle: '14s hot-potato with nearby rivals',
                  trailing: 'PLAY',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _openDuelLobby(preselected: MicroGameType.passBomb);
                  },
                ),
                const SizedBox(height: 8),
                _LoadoutTile(
                  title: 'Crew: [${c.crew.tag}] ${c.crew.name}',
                  subtitle:
                      '${c.crew.memberCount}/5 members · Invite: ${c.crew.inviteCode}',
                  trailing: '${c.crew.spotsControlled}/3',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    c.showToast(
                      'Share Crew Code ${c.crew.inviteCode} to dominate #${c.currentSpot.geohash6}!',
                    );
                  },
                ),
                const SizedBox(height: 8),
                _LoadoutTile(
                  title: 'Empty-Room Simulation',
                  subtitle: 'Auto-expand + AI Shadow Bots',
                  trailing: c.emptyRoomSim ? 'ON' : 'OFF',
                  active: c.emptyRoomSim,
                  onTap: c.toggleEmptyRoomSim,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openProfileSheet() {
    final textCtrl =
        TextEditingController(text: widget.controller.profile.username);
    var avatarId = widget.controller.profile.avatarId;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AreaKingColors.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AreaKingColors.hairline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Guest Profile & GPS Privacy',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () =>
                          setModalState(() => avatarId = (avatarId + 1) % 6),
                      child: RivalAvatar(
                        avatarId: avatarId,
                        size: 46,
                        highlightGold: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: textCtrl,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AreaKingColors.obsidian,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AreaKingColors.hairline,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ObsidianGlassCard(
                        onTap: () {
                          Navigator.of(ctx).pop();
                          widget.controller.syncRealLocation();
                        },
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        child: const Center(
                          child: Text(
                            'Sync Real GPS',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MoltenGoldButton(
                        borderRadius: 16,
                        onTap: () {
                          widget.controller
                              .updateGuestProfile(textCtrl.text, avatarId);
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Save'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return Scaffold(
          body: Stack(
            children: [
              IndexedStack(
                index: _activeIndex,
                children: [
                  ChooseTurfScreen(
                    controller: widget.controller,
                    onEnterStreetAr: () => setState(() => _activeIndex = 1),
                    onOpenDuelLobby: _openDuelLobby,
                    onOpenProfile: _openProfileSheet,
                  ),
                  LiveStreetArScreen(
                    controller: widget.controller,
                    onOpenTurf: () => setState(() => _activeIndex = 0),
                    onOpenProgress: () => setState(() => _activeIndex = 2),
                    onOpenDuelLobby: _openDuelLobby,
                    onOpenLoadout: _openLoadoutDrawer,
                  ),
                  TurfProgressScreen(
                    controller: widget.controller,
                    onBackToAr: () => setState(() => _activeIndex = 1),
                    onChallengeBossGhost: _launchGhostBoss,
                  ),
                ],
              ),
              if (widget.controller.statusToast != null)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 8,
                  left: 18,
                  right: 18,
                  child: ObsidianGlassCard(
                    borderRadius: 16,
                    borderColor: AreaKingColors.hairlineGold,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Text(
                      widget.controller.statusToast!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _LoadoutTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String trailing;
  final bool active;
  final VoidCallback onTap;

  const _LoadoutTile({
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return ObsidianGlassCard(
      onTap: onTap,
      borderRadius: 18,
      borderColor: active ? AreaKingColors.gold : AreaKingColors.hairline,
      backgroundColor: active ? AreaKingColors.goldSoft : AreaKingColors.glass,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AreaKingColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            trailing,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: active ? AreaKingColors.gold : AreaKingColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeLobbySheet extends StatefulWidget {
  final RivalBlip rival;
  final MicroGameType? initialGame;
  final VoidCallback onBlock;
  final ValueChanged<MicroGameType> onLaunch;

  const _ChallengeLobbySheet({
    required this.rival,
    required this.onBlock,
    required this.onLaunch,
    this.initialGame,
  });

  @override
  State<_ChallengeLobbySheet> createState() => _ChallengeLobbySheetState();
}

class _ChallengeLobbySheetState extends State<_ChallengeLobbySheet> {
  MicroGameType? _selected; // null = Auto-Select
  int _countdown = 10;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialGame;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_countdown <= 1) {
        Navigator.of(context).pop();
      } else {
        setState(() => _countdown -= 1);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = <(MicroGameType?, String, String)>[
      (null, 'Auto-Select', 'Instant random duel'),
      (MicroGameType.fastTap, 'Fast Tap', '10s speed clash'),
      (MicroGameType.compassLock, 'Compass Lock', '12s precision timing'),
      (MicroGameType.passBomb, 'Pass the Bomb', '14s 4-player chaos'),
    ];

    return Container(
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AreaKingColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AreaKingColors.hairline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              RivalAvatar(avatarId: widget.rival.avatarId, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.rival.username,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${widget.rival.distanceMeters} m away · ${_countdown}s left',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AreaKingColors.gold,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: widget.onBlock,
                icon: const Icon(
                  Icons.flag_outlined,
                  color: AreaKingColors.danger,
                ),
                tooltip: 'Report / Block Player',
              ),
            ],
          ),
          const SizedBox(height: 14),
          GridView.count(
            shrinkWrap: true,
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.2,
            physics: const NeverScrollableScrollPhysics(),
            children: options.map((opt) {
              final active = _selected == opt.$1;
              return ObsidianGlassCard(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selected = opt.$1);
                },
                borderRadius: 16,
                borderColor: active ? AreaKingColors.gold : AreaKingColors.hairline,
                backgroundColor:
                    active ? AreaKingColors.goldSoft : AreaKingColors.glass,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      opt.$2,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      opt.$3,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AreaKingColors.textMuted,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          MoltenGoldButton(
            onTap: () {
              final pick = _selected ??
                  MicroGameType.values[math.Random().nextInt(3)];
              widget.onLaunch(pick);
            },
            child: const Text('Send Challenge'),
          ),
        ],
      ),
    );
  }
}
