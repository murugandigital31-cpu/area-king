import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/game_models.dart';
import 'game_rules_service.dart';
import 'geohash_service.dart';
import 'supabase_repository.dart';

class AreaKingController extends ChangeNotifier {
  static const List<String> rangeLabels = ['500 m', '2.0 km', '5.0 km', 'Town'];

  final bool supabaseEnabled;
  final SupabaseRepository _repo = SupabaseRepository();
  final math.Random _rng = math.Random();

  PlayerProfile profile = PlayerProfile(
    id: 'guest_local_01',
    username: 'NeonTiger_42',
    avatarId: 0,
    totalPoints: 120,
  );

  CrewInfo crew = const CrewInfo(
    id: 'crew_bus_stand',
    name: 'Bus Stand Kings',
    tag: 'BSK',
    inviteCode: 'TURF42',
    memberCount: 3,
    spotsControlled: 2,
    totalPoints: 940,
  );

  late List<TurfSpot> spots;
  late List<RivalBlip> rivals;
  late List<RivalBlip> shadowBots;
  final List<AreaTrap> traps = [];
  final Set<String> blockedIds = {};

  int selectedSpotIndex = 0;
  int selectedRivalIndex = 0;
  int rangeIndex = 0;
  bool emptyRoomSim = false;
  String? statusToast;
  Timer? _toastTimer;

  AreaKingController({this.supabaseEnabled = false}) {
    final now = DateTime.now();
    spots = [
      TurfSpot(
        geohash7: 'tf34b7x',
        geohash6: 'tf34b7',
        spotName: 'Bus Stand Road',
        mapX: 0.44,
        mapY: 0.18,
        bossId: 'rv1',
        bossName: 'VoltCobra_99',
        crewTag: 'VPR',
        highScore: 58,
        gameType: MicroGameType.fastTap,
        shieldPct: 85,
        lastDefendedAt: now.subtract(const Duration(hours: 14)),
      ),
      TurfSpot(
        geohash7: 'tf34c2q',
        geohash6: 'tf34b7',
        spotName: 'T. Nagar Bazaar',
        mapX: 0.47,
        mapY: 0.46,
        bossId: 'rv2',
        bossName: 'BazaarKing_01',
        crewTag: 'BSK',
        highScore: 120,
        gameType: MicroGameType.compassLock,
        shieldPct: 100,
        lastDefendedAt: now.subtract(const Duration(hours: 3)),
      ),
      TurfSpot(
        geohash7: 'tf34a9k',
        geohash6: 'tf34b7',
        spotName: 'Campus Tea Stall',
        mapX: 0.58,
        mapY: 0.69,
        bossId: 'rv3',
        bossName: 'PixelFox_17',
        crewTag: 'BSK',
        highScore: 52,
        gameType: MicroGameType.fastTap,
        shieldPct: 70,
        lastDefendedAt: now.subtract(const Duration(hours: 26)),
      ),
      TurfSpot(
        geohash7: 'tf34f1m',
        geohash6: 'tf34f1',
        spotName: 'Marina Beach Pier',
        mapX: 0.62,
        mapY: 0.88,
        bossId: 'rv4',
        bossName: 'StreetLion_88',
        crewTag: 'MRC',
        highScore: 145,
        gameType: MicroGameType.compassLock,
        shieldPct: 100,
        lastDefendedAt: now.subtract(const Duration(hours: 5)),
      ),
    ];

    rivals = const [
      RivalBlip(
        id: 'rv1',
        username: 'VoltCobra_99',
        avatarId: 1,
        distanceMeters: 85,
        bearingDegrees: 22,
        rangeTier: 0,
        skillRate: 5.0,
        points: 480,
      ),
      RivalBlip(
        id: 'rv2',
        username: 'PixelFox_17',
        avatarId: 2,
        distanceMeters: 140,
        bearingDegrees: 118,
        rangeTier: 0,
        skillRate: 4.5,
        points: 310,
      ),
      RivalBlip(
        id: 'rv3',
        username: 'MadrasBull_07',
        avatarId: 3,
        distanceMeters: 260,
        bearingDegrees: 228,
        rangeTier: 0,
        skillRate: 4.2,
        points: 255,
      ),
      RivalBlip(
        id: 'rv4',
        username: 'StreetLion_88',
        avatarId: 5,
        distanceMeters: 1300,
        bearingDegrees: 68,
        rangeTier: 1,
        skillRate: 5.4,
        points: 540,
      ),
    ];

    shadowBots = const [
      RivalBlip(
        id: 'bot1',
        username: 'ShadowBot_X',
        avatarId: 4,
        distanceMeters: 280,
        bearingDegrees: 42,
        rangeTier: 1,
        skillRate: 4.1,
        points: 210,
        isBot: true,
      ),
      RivalBlip(
        id: 'bot2',
        username: 'EchoDrone_09',
        avatarId: 5,
        distanceMeters: 620,
        bearingDegrees: 196,
        rangeTier: 1,
        skillRate: 3.8,
        points: 185,
        isBot: true,
      ),
    ];
  }

  TurfSpot get currentSpot => spots[selectedSpotIndex];
  String get currentRangeLabel => rangeLabels[rangeIndex];

  List<RivalBlip> get visibleRivals {
    if (emptyRoomSim) return shadowBots;
    return rivals
        .where((r) => !blockedIds.contains(r.id) && r.rangeTier <= rangeIndex)
        .toList();
  }

  RivalBlip get currentRival {
    final list = visibleRivals;
    if (list.isEmpty) return shadowBots.first;
    return list[selectedRivalIndex % list.length];
  }

  int get activeTrapCount => traps.where((t) => !t.isTriggered).length;

  int get spotsCapturedByMe =>
      spots.where((s) => s.bossId == profile.id).length;

  int get currentSpotDecayedShield => GameRulesService.computeDecayedShield(
        currentShieldPct: currentSpot.shieldPct,
        lastDefendedAt: currentSpot.lastDefendedAt,
      );

  int get currentSpotEffectiveTarget => GameRulesService.effectiveBossTarget(
        highScore: currentSpot.highScore,
        shieldPct: currentSpotDecayedShield,
      );

  /// Bootstraps anonymous Supabase auth and joins the live geohash_6 Presence radar.
  Future<void> initAnonymousSession() async {
    if (!supabaseEnabled) return;
    try {
      final loaded = await _repo.ensureGuestProfile(profile);
      if (loaded != null) {
        profile = loaded;
        await _repo.joinBlockRadar(
          profile: profile,
          geohash6: currentSpot.geohash6,
          geohash7: currentSpot.geohash7,
          latApprox: 13.082,
          lngApprox: 80.271,
          onPresenceSync: (liveBlips) {
            if (liveBlips.isNotEmpty) {
              rivals = liveBlips;
              notifyListeners();
            }
          },
        );
        notifyListeners();
      }
    } catch (_) {
      // Fall back gracefully to local playable session if offline.
    }
  }

  /// Acquires privacy-safe rounded GPS location and guards against mock GPS apps.
  Future<void> syncRealLocation() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        showToast('Location services disabled — using simulated turf');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        showToast('Location permission skipped — continuing on local turf');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (pos.isMocked) {
        showToast('Mock GPS detected — territory capture blocked');
        return;
      }
      final lat = GeohashService.roundApprox(pos.latitude);
      final lng = GeohashService.roundApprox(pos.longitude);
      final gh7 = GeohashService.encode(lat, lng, precision: 7);
      final gh6 = gh7.substring(0, 6);
      spots[0] = TurfSpot(
        geohash7: gh7,
        geohash6: gh6,
        spotName: 'Your Street Spot',
        mapX: spots[0].mapX,
        mapY: spots[0].mapY,
        bossId: spots[0].bossId,
        bossName: spots[0].bossName,
        crewTag: spots[0].crewTag,
        highScore: spots[0].highScore,
        gameType: spots[0].gameType,
        shieldPct: spots[0].shieldPct,
        lastDefendedAt: spots[0].lastDefendedAt,
      );
      selectedSpotIndex = 0;
      showToast('Privacy geohash locked: #$gh7 (~150m)');
      notifyListeners();
    } catch (_) {
      showToast('GPS unavailable — continuing with simulated turf');
    }
  }

  void selectSpot(int index) {
    selectedSpotIndex = index.clamp(0, spots.length - 1);
    notifyListeners();
  }

  void cycleRange() {
    rangeIndex = (rangeIndex + 1) % rangeLabels.length;
    showToast('Radar expanded to $currentRangeLabel');
    notifyListeners();
  }

  void selectRival(int index) {
    selectedRivalIndex = index;
    notifyListeners();
  }

  void cycleRival() {
    selectedRivalIndex += 1;
    showToast('Bearing locked on ${currentRival.username} (${currentRival.distanceMeters} m)');
    notifyListeners();
  }

  void toggleGhostMode() {
    profile = profile.copyWith(isGhostMode: !profile.isGhostMode);
    showToast(
      profile.isGhostMode
          ? 'Ghost Mode ON — Hidden from nearby radars'
          : 'Ghost Mode OFF — Live on street radar',
    );
    notifyListeners();
  }

  void toggleEmptyRoomSim() {
    emptyRoomSim = !emptyRoomSim;
    rangeIndex = emptyRoomSim ? 1 : 0;
    showToast(
      emptyRoomSim
          ? 'Empty room simulated — Auto-expanded to 2.0 km + AI Bots'
          : 'Live nearby rivals restored',
    );
    notifyListeners();
  }

  void blockRival(RivalBlip rival) {
    blockedIds.add(rival.id);
    if (supabaseEnabled) {
      unawaited(
        _repo.reportUser(
          reporterId: profile.id,
          reportedId: rival.id,
          reason: 'Blocked by user',
        ),
      );
    }
    showToast('${rival.username} reported & blocked');
    notifyListeners();
  }

  void plantAreaTrap() {
    if (activeTrapCount >= 2) {
      showToast('Max 2 active traps allowed per player');
      return;
    }
    final trap = AreaTrap(
      id: 'trp_${_rng.nextInt(99999)}',
      geohash7: currentSpot.geohash7,
      plantedBy: profile.id,
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
    );
    traps.add(trap);
    if (supabaseEnabled) {
      unawaited(_repo.plantTrap(geohash7: currentSpot.geohash7, userId: profile.id));
    }
    showToast('Virtual Trap armed at ${currentSpot.spotName} (#${currentSpot.geohash7})');
    notifyListeners();

    // Simulate async rival triggering the trap
    Timer(const Duration(seconds: 7), () {
      final idx = traps.indexWhere((t) => t.id == trap.id && !t.isTriggered);
      if (idx != -1) {
        traps[idx] = traps[idx].markTriggered();
        profile = profile.copyWith(totalPoints: profile.totalPoints + 25);
        showToast('Rival triggered your Area Trap — +25 XP earned');
        notifyListeners();
      }
    });
  }

  void updateGuestProfile(String name, int avatarId) {
    final trimmed = name.trim();
    profile = profile.copyWith(
      username: trimmed.isEmpty ? profile.username : trimmed,
      avatarId: avatarId,
    );
    notifyListeners();
  }

  MatchOutcome submitMatchResult({
    required MicroGameType gameType,
    required RivalBlip rival,
    required int myScore,
    required int rivalScore,
    required int durationMs,
    required bool isGhostMatch,
    List<int>? tapIntervalsMs,
  }) {
    final check = GameRulesService.validateScore(
      gameType: gameType,
      score: myScore,
      durationMs: durationMs,
      tapIntervalsMs: tapIntervalsMs,
    );

    final isLive2x = !isGhostMatch && !rival.isBot && rival.distanceMeters <= 500;
    final won = !check.flagged && myScore >= rivalScore;
    var crownedNewBoss = false;
    var xp = 0;

    if (!check.flagged) {
      if (supabaseEnabled) {
        unawaited(
          _repo.submitValidatedMatch(
            gameType: gameType,
            geohash7: currentSpot.geohash7,
            geohash6: currentSpot.geohash6,
            spotName: currentSpot.spotName,
            playerIds: [profile.id, rival.id],
            scores: {profile.id: myScore, rival.id: rivalScore},
            durationMs: durationMs,
            isGhostMatch: isGhostMatch,
            isLive2x: isLive2x,
            tapIntervalsMs: tapIntervalsMs,
          ),
        );
      }

      if (won) {
        final effectiveTarget = currentSpotEffectiveTarget;
        final base = (myScore > effectiveTarget || isGhostMatch) ? 120 : 50;
        xp = isLive2x ? base * 2 : base;

        if (myScore > effectiveTarget || isGhostMatch) {
          crownedNewBoss = true;
          final wasMine = currentSpot.bossId == profile.id;
          spots[selectedSpotIndex] = currentSpot.copyWith(
            bossId: profile.id,
            bossName: profile.username,
            crewTag: crew.tag,
            highScore: math.max(myScore, currentSpot.highScore + 1),
            gameType: gameType,
            shieldPct: 100,
            lastDefendedAt: DateTime.now(),
          );
          if (!wasMine) {
            crew = CrewInfo(
              id: crew.id,
              name: crew.name,
              tag: crew.tag,
              inviteCode: crew.inviteCode,
              memberCount: crew.memberCount,
              spotsControlled: crew.spotsControlled + 1,
              totalPoints: crew.totalPoints + xp,
            );
          }
        }

        profile = profile.copyWith(
          totalWins: profile.totalWins + 1,
          totalPoints: profile.totalPoints + xp,
        );
      } else {
        xp = 10;
        profile = profile.copyWith(totalPoints: profile.totalPoints + xp);
      }
    }

    notifyListeners();

    return MatchOutcome(
      matchId: 'M-${1000 + _rng.nextInt(8999)}',
      gameType: gameType,
      rivalName: rival.username,
      myScore: myScore,
      rivalScore: rivalScore,
      won: won,
      crownedNewBoss: crownedNewBoss,
      isGhostMatch: isGhostMatch,
      isLive2x: isLive2x,
      antiCheatFlagged: check.flagged,
      flagReason: check.reason,
      xpAwarded: xp,
    );
  }

  void showToast(String message) {
    statusToast = message;
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(milliseconds: 2600), () {
      statusToast = null;
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    unawaited(_repo.dispose());
    super.dispose();
  }
}
