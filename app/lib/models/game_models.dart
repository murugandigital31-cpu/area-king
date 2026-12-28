enum MicroGameType { fastTap, compassLock, passBomb }

extension MicroGameTypeExt on MicroGameType {
  String get dbKey => switch (this) {
        MicroGameType.fastTap => 'fast_tap',
        MicroGameType.compassLock => 'compass_lock',
        MicroGameType.passBomb => 'pass_bomb',
      };

  String get displayName => switch (this) {
        MicroGameType.fastTap => 'Fast Tap',
        MicroGameType.compassLock => 'Compass Lock',
        MicroGameType.passBomb => 'Pass the Bomb',
      };

  String get subtitle => switch (this) {
        MicroGameType.fastTap => '10s speed clash',
        MicroGameType.compassLock => '12s precision timing',
        MicroGameType.passBomb => '14s 4-player chaos',
      };

  int get durationSeconds => switch (this) {
        MicroGameType.fastTap => 10,
        MicroGameType.compassLock => 12,
        MicroGameType.passBomb => 14,
      };
}

class PlayerProfile {
  final String id;
  final String username;
  final int avatarId;
  final bool isGuest;
  final bool isGhostMode;
  final int totalWins;
  final int totalPoints;
  final int weeklyCrowns;

  const PlayerProfile({
    required this.id,
    required this.username,
    this.avatarId = 0,
    this.isGuest = true,
    this.isGhostMode = false,
    this.totalWins = 0,
    this.totalPoints = 120,
    this.weeklyCrowns = 0,
  });

  PlayerProfile copyWith({
    String? username,
    int? avatarId,
    bool? isGhostMode,
    int? totalWins,
    int? totalPoints,
    int? weeklyCrowns,
  }) {
    return PlayerProfile(
      id: id,
      username: username ?? this.username,
      avatarId: avatarId ?? this.avatarId,
      isGuest: isGuest,
      isGhostMode: isGhostMode ?? this.isGhostMode,
      totalWins: totalWins ?? this.totalWins,
      totalPoints: totalPoints ?? this.totalPoints,
      weeklyCrowns: weeklyCrowns ?? this.weeklyCrowns,
    );
  }
}

class CrewInfo {
  final String id;
  final String name;
  final String tag;
  final String inviteCode;
  final int memberCount;
  final int spotsControlled;
  final int totalPoints;

  const CrewInfo({
    required this.id,
    required this.name,
    required this.tag,
    required this.inviteCode,
    required this.memberCount,
    required this.spotsControlled,
    required this.totalPoints,
  });

  bool get isDominatingBlock => spotsControlled >= 3;
}

class TurfSpot {
  final String geohash7;
  final String geohash6;
  final String spotName;
  final double mapX;
  final double mapY;
  final String bossId;
  final String bossName;
  final String? crewTag;
  final int highScore;
  final MicroGameType gameType;
  final int shieldPct;
  final DateTime lastDefendedAt;

  const TurfSpot({
    required this.geohash7,
    required this.geohash6,
    required this.spotName,
    required this.mapX,
    required this.mapY,
    required this.bossId,
    required this.bossName,
    this.crewTag,
    required this.highScore,
    required this.gameType,
    this.shieldPct = 100,
    required this.lastDefendedAt,
  });

  TurfSpot copyWith({
    String? bossId,
    String? bossName,
    String? crewTag,
    int? highScore,
    MicroGameType? gameType,
    int? shieldPct,
    DateTime? lastDefendedAt,
  }) {
    return TurfSpot(
      geohash7: geohash7,
      geohash6: geohash6,
      spotName: spotName,
      mapX: mapX,
      mapY: mapY,
      bossId: bossId ?? this.bossId,
      bossName: bossName ?? this.bossName,
      crewTag: crewTag ?? this.crewTag,
      highScore: highScore ?? this.highScore,
      gameType: gameType ?? this.gameType,
      shieldPct: shieldPct ?? this.shieldPct,
      lastDefendedAt: lastDefendedAt ?? this.lastDefendedAt,
    );
  }
}

class RivalBlip {
  final String id;
  final String username;
  final int avatarId;
  final int distanceMeters;
  final double bearingDegrees;
  final int rangeTier; // 0=500m, 1=2km, 2=5km, 3=Town
  final double skillRate;
  final int points;
  final bool isBot;

  const RivalBlip({
    required this.id,
    required this.username,
    required this.avatarId,
    required this.distanceMeters,
    required this.bearingDegrees,
    required this.rangeTier,
    required this.skillRate,
    required this.points,
    this.isBot = false,
  });
}

class AreaTrap {
  final String id;
  final String geohash7;
  final String plantedBy;
  final bool isTriggered;
  final DateTime expiresAt;

  const AreaTrap({
    required this.id,
    required this.geohash7,
    required this.plantedBy,
    this.isTriggered = false,
    required this.expiresAt,
  });

  AreaTrap markTriggered() => AreaTrap(
        id: id,
        geohash7: geohash7,
        plantedBy: plantedBy,
        isTriggered: true,
        expiresAt: expiresAt,
      );
}

class MatchOutcome {
  final String matchId;
  final MicroGameType gameType;
  final String rivalName;
  final int myScore;
  final int rivalScore;
  final bool won;
  final bool crownedNewBoss;
  final bool isGhostMatch;
  final bool isLive2x;
  final bool antiCheatFlagged;
  final String? flagReason;
  final int xpAwarded;

  const MatchOutcome({
    required this.matchId,
    required this.gameType,
    required this.rivalName,
    required this.myScore,
    required this.rivalScore,
    required this.won,
    required this.crownedNewBoss,
    required this.isGhostMatch,
    required this.isLive2x,
    required this.antiCheatFlagged,
    this.flagReason,
    required this.xpAwarded,
  });
}
