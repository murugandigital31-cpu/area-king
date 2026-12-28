import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/game_models.dart';

/// Production Supabase adapter for Area King GDD v1.0:
/// - Anonymous Guest Auth + Profile upsert
/// - Realtime Presence channel per `geohash_6` block (live nearby radar)
/// - Realtime Broadcast channel per match room (10-14s live score sync & taunts)
/// - `area_bosses`, `area_traps`, `crews`, `user_reports` Postgres queries
/// - Edge Function `validate-match-score` invocation for anti-cheat + Boss Crown capture
class SupabaseRepository {
  SupabaseClient get _client => Supabase.instance.client;

  RealtimeChannel? _radarChannel;
  RealtimeChannel? _matchChannel;

  /// Ensures an anonymous guest session exists and upserts the player's profile.
  Future<PlayerProfile?> ensureGuestProfile(PlayerProfile fallback) async {
    final auth = _client.auth;
    if (auth.currentSession == null) {
      await auth.signInAnonymously();
    }
    final uid = auth.currentUser?.id;
    if (uid == null) return null;

    final existing = await _client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();

    if (existing != null) {
      return PlayerProfile(
        id: uid,
        username: (existing['username'] as String?) ?? fallback.username,
        avatarId: (existing['avatar_id'] as int?) ?? fallback.avatarId,
        isGuest: (existing['is_guest'] as bool?) ?? true,
        isGhostMode: (existing['is_ghost_mode'] as bool?) ?? false,
        totalWins: (existing['total_wins'] as int?) ?? 0,
        totalPoints: (existing['total_points'] as int?) ?? 120,
        weeklyCrowns: (existing['weekly_crowns'] as int?) ?? 0,
      );
    }

    await _client.from('profiles').upsert({
      'id': uid,
      'username': fallback.username,
      'avatar_id': fallback.avatarId,
      'is_guest': true,
      'is_ghost_mode': fallback.isGhostMode,
      'total_wins': fallback.totalWins,
      'total_points': fallback.totalPoints,
    });

    return PlayerProfile(
      id: uid,
      username: fallback.username,
      avatarId: fallback.avatarId,
      totalPoints: fallback.totalPoints,
    );
  }

  /// Syncs privacy-safe geohash_6 / geohash_7 presence to `active_locations`
  /// and subscribes to live Realtime Presence for the block.
  Future<void> joinBlockRadar({
    required PlayerProfile profile,
    required String geohash6,
    required String geohash7,
    required double latApprox,
    required double lngApprox,
    required void Function(List<RivalBlip> liveRivals) onPresenceSync,
  }) async {
    await _client.from('active_locations').upsert({
      'user_id': profile.id,
      'geohash_6': geohash6,
      'geohash_7': geohash7,
      'lat_approx': latApprox,
      'lng_approx': lngApprox,
      'status': 'idle',
      'last_seen': DateTime.now().toUtc().toIso8601String(),
    });

    await _radarChannel?.unsubscribe();
    final channel = _client.channel('turf_radar_$geohash6');

    channel.onPresenceSync((_) {
      final states = channel.presenceState();
      final blips = <RivalBlip>[];
      var idx = 0;
      for (final single in states) {
        for (final presence in single.presences) {
          final payload = presence.payload;
          final uid = payload['user_id']?.toString();
          if (uid == null || uid == profile.id) continue;
          if (payload['is_ghost_mode'] == true) continue;
          blips.add(
            RivalBlip(
              id: uid,
              username: (payload['username'] as String?) ?? 'Rival_$idx',
              avatarId: (payload['avatar_id'] as int?) ?? (idx % 6),
              distanceMeters: (payload['dist_m'] as int?) ?? (90 + idx * 55),
              bearingDegrees: ((idx * 73) % 360).toDouble(),
              rangeTier: 0,
              skillRate: 4.8,
              points: (payload['points'] as int?) ?? 200,
              isBot: false,
            ),
          );
          idx += 1;
        }
      }
      onPresenceSync(blips);
    });

    channel.subscribe((status, _) async {
      if (status == RealtimeSubscribeStatus.subscribed) {
        await channel.track({
          'user_id': profile.id,
          'username': profile.username,
          'avatar_id': profile.avatarId,
          'geohash_7': geohash7,
          'is_ghost_mode': profile.isGhostMode,
          'points': profile.totalPoints,
        });
      }
    });
    _radarChannel = channel;
  }

  /// Subscribes to low-latency Broadcast channel for live 1v1 / Party match events.
  void joinMatchRoom({
    required String roomId,
    required void Function(Map<String, dynamic> event) onEvent,
  }) {
    _matchChannel?.unsubscribe();
    final ch = _client.channel('match_room_$roomId');
    ch.onBroadcast(
      event: 'game_event',
      callback: (payload) => onEvent(payload),
    );
    ch.subscribe();
    _matchChannel = ch;
  }

  Future<void> broadcastMatchEvent(Map<String, dynamic> payload) async {
    await _matchChannel?.sendBroadcastMessage(
      event: 'game_event',
      payload: payload,
    );
  }

  Future<void> leaveMatchRoom() async {
    await _matchChannel?.unsubscribe();
    _matchChannel = null;
  }

  /// Fetches Area Boss records inside a `geohash_6` block.
  Future<List<Map<String, dynamic>>> fetchBlockBosses(String geohash6) async {
    final rows = await _client
        .from('area_bosses')
        .select('*, profiles:boss_id(username), crews:crew_id(tag)')
        .eq('geohash_6', geohash6);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Plants an async Virtual Trap in `area_traps`.
  Future<void> plantTrap({
    required String geohash7,
    required String userId,
  }) async {
    await _client.from('area_traps').insert({
      'geohash_7': geohash7,
      'planted_by': userId,
    });
  }

  /// Submits a safety report to `user_reports`.
  Future<void> reportUser({
    required String reporterId,
    required String reportedId,
    required String reason,
  }) async {
    await _client.from('user_reports').insert({
      'reporter_id': reporterId,
      'reported_id': reportedId,
      'reason': reason,
    });
  }

  /// Calls the `validate-match-score` Edge Function for server-side anti-cheat
  /// verification and authoritative Area Boss Crown capture.
  Future<Map<String, dynamic>?> submitValidatedMatch({
    required MicroGameType gameType,
    required String geohash7,
    required String geohash6,
    required String spotName,
    required List<String> playerIds,
    required Map<String, int> scores,
    required int durationMs,
    required bool isGhostMatch,
    required bool isLive2x,
    List<int>? tapIntervalsMs,
  }) async {
    final res = await _client.functions.invoke(
      'validate-match-score',
      body: {
        'game_type': gameType.dbKey,
        'geohash_7': geohash7,
        'geohash_6': geohash6,
        'spot_name': spotName,
        'player_ids': playerIds,
        'scores': scores,
        'duration_ms': durationMs,
        'is_ghost_match': isGhostMatch,
        'is_live_2x': isLive2x,
        if (tapIntervalsMs != null && tapIntervalsMs.isNotEmpty)
          'tap_intervals_ms': tapIntervalsMs,
      },
    );
    if (res.data is Map<String, dynamic>) {
      return res.data as Map<String, dynamic>;
    }
    return null;
  }

  Future<void> dispose() async {
    await _radarChannel?.unsubscribe();
    await _matchChannel?.unsubscribe();
  }
}
