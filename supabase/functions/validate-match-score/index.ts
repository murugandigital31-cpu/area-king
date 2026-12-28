// Supabase Edge Function: validate-match-score (Area King GDD v1.0)
// Server-side anti-cheat validation for Fast Tap, Compass Lock, and Pass the Bomb,
// plus GPS teleport velocity guard, Crown Decay effective target check, Live 2x XP, and Crew capture.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

interface ScoreSubmission {
  game_type: "fast_tap" | "compass_lock" | "pass_bomb";
  geohash_7: string;
  geohash_6?: string;
  spot_name?: string;
  lat_approx?: number;
  lng_approx?: number;
  is_mock_location?: boolean;
  player_ids: string[];
  scores: Record<string, number>;
  tap_intervals_ms?: number[]; // Optional client telemetry for auto-clicker variance check
  duration_ms: number;
  is_ghost_match?: boolean;
  is_live_2x?: boolean;
}

const ANTI_CHEAT_LIMITS: Record<
  ScoreSubmission["game_type"],
  { maxScore: number; maxPerSecond: number; minDurationMs: number }
> = {
  fast_tap: { maxScore: 180, maxPerSecond: 18, minDurationMs: 8500 },
  compass_lock: { maxScore: 360, maxPerSecond: 32, minDurationMs: 9000 },
  pass_bomb: { maxScore: 140, maxPerSecond: 14, minDurationMs: 6000 },
};

function haversineKm(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const toRad = (d: number) => (d * Math.PI) / 180;
  const R = 6371;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function computeDecayedShield(currentShield: number, lastDefendedIso?: string): number {
  if (!lastDefendedIso) return currentShield;
  const hoursElapsed = (Date.now() - new Date(lastDefendedIso).getTime()) / 3_600_000;
  const decaySteps = Math.floor(Math.max(0, hoursElapsed) / 12);
  return Math.max(25, currentShield - decaySteps * 15);
}

function isRoboticAutoClicker(intervals?: number[]): boolean {
  if (!intervals || intervals.length < 20) return false;
  const mean = intervals.reduce((s, v) => s + v, 0) / intervals.length;
  const variance = intervals.reduce((s, v) => s + (v - mean) ** 2, 0) / intervals.length;
  const stdDev = Math.sqrt(variance);
  // Real human tapping has >6ms jitter; fixed-interval macros have near-zero stdDev
  return mean < 75 && stdDev < 4.5;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
      },
    });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return Response.json({ error: "Missing authorization header" }, { status: 401 });
    }

    const body: ScoreSubmission = await req.json();

    // 1. Mock GPS check
    if (body.is_mock_location) {
      return Response.json(
        { flagged: true, reason: "Mock GPS provider detected — territory capture blocked" },
        { status: 422 },
      );
    }

    // 2. Game-specific score ceiling check
    const rules = ANTI_CHEAT_LIMITS[body.game_type];
    if (!rules) {
      return Response.json({ error: "Invalid game_type" }, { status: 400 });
    }
    if (body.duration_ms < rules.minDurationMs) {
      return Response.json(
        { flagged: true, reason: "Match duration below physical minimum" },
        { status: 422 },
      );
    }
    if (body.game_type === "fast_tap" && isRoboticAutoClicker(body.tap_intervals_ms)) {
      return Response.json(
        { flagged: true, reason: "Robotic zero-variance tap cadence detected (auto-clicker)" },
        { status: 422 },
      );
    }

    const durationSec = Math.max(body.duration_ms / 1000, 1);
    for (const [playerId, score] of Object.entries(body.scores)) {
      if (score < 0 || score > rules.maxScore || score / durationSec > rules.maxPerSecond) {
        return Response.json(
          {
            flagged: true,
            player_id: playerId,
            score,
            reason: `Score ${score} exceeds human ceiling (${rules.maxScore} max) for ${body.game_type}`,
          },
          { status: 422 },
        );
      }
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    );

    const sorted = Object.entries(body.scores).sort((a, b) => b[1] - a[1]);
    const [winnerId, winningScore] = sorted[0] ?? [null, 0];

    // 3. Impossible Travel Velocity Guard (>30km in <10 minutes)
    if (winnerId && typeof body.lat_approx === "number" && typeof body.lng_approx === "number") {
      const { data: prevLoc } = await supabase
        .from("active_locations")
        .select("lat_approx, lng_approx, last_seen")
        .eq("user_id", winnerId)
        .maybeSingle();

      if (prevLoc?.lat_approx && prevLoc?.lng_approx && prevLoc?.last_seen) {
        const mins = (Date.now() - new Date(prevLoc.last_seen).getTime()) / 60_000;
        const distKm = haversineKm(prevLoc.lat_approx, prevLoc.lng_approx, body.lat_approx, body.lng_approx);
        if (mins < 10 && distKm > 30) {
          return Response.json(
            {
              flagged: true,
              reason: `Impossible travel velocity (${distKm.toFixed(1)} km in ${mins.toFixed(1)} min)`,
            },
            { status: 422 },
          );
        }
      }
    }

    // 4. Persist validated match
    const { data: match, error: matchErr } = await supabase
      .from("matches")
      .insert({
        game_type: body.game_type,
        geohash_7: body.geohash_7,
        player_ids: body.player_ids,
        winner_id: winnerId,
        scores: body.scores,
        is_ghost_match: Boolean(body.is_ghost_match),
        is_live_2x: Boolean(body.is_live_2x),
      })
      .select()
      .single();

    if (matchErr) throw matchErr;

    // 5. Evaluate Area Boss Capture with Crown Shield Decay + Crew attribution
    let crownedNewBoss = false;
    let firstBlood = false;
    if (winnerId && winningScore > 0) {
      const { data: currentBoss } = await supabase
        .from("area_bosses")
        .select("*")
        .eq("geohash_7", body.geohash_7)
        .maybeSingle();

      const decayedShield = currentBoss
        ? computeDecayedShield(currentBoss.shield_pct ?? 100, currentBoss.last_defended_at)
        : 100;
      const decayFactor = 1 - ((100 - decayedShield) / 100) * 0.15;
      const effectiveTarget = currentBoss ? Math.round((currentBoss.high_score ?? 45) * decayFactor) : 45;

      if (!currentBoss || !currentBoss.boss_id || winningScore > effectiveTarget) {
        firstBlood = !currentBoss || !currentBoss.boss_id;
        const { data: membership } = await supabase
          .from("crew_members")
          .select("crew_id")
          .eq("user_id", winnerId)
          .maybeSingle();

        await supabase.from("area_bosses").upsert({
          geohash_7: body.geohash_7,
          geohash_6: body.geohash_6 ?? body.geohash_7.slice(0, 6),
          spot_name: body.spot_name ?? currentBoss?.spot_name ?? "Local Turf",
          boss_id: winnerId,
          crew_id: membership?.crew_id ?? null,
          high_score: winningScore,
          game_type: body.game_type,
          shield_pct: 100,
          captured_at: new Date().toISOString(),
          last_defended_at: new Date().toISOString(),
        });
        crownedNewBoss = true;
      }
    }

    const baseXp = firstBlood ? 150 : crownedNewBoss ? 120 : 50;
    const pointsAwarded = body.is_live_2x ? baseXp * 2 : baseXp;

    return Response.json({
      verified: true,
      match_id: match.id,
      winner_id: winnerId,
      winning_score: winningScore,
      crowned_new_boss: crownedNewBoss,
      first_blood: firstBlood,
      live_2x_applied: Boolean(body.is_live_2x),
      points_awarded: pointsAwarded,
    });
  } catch (err) {
    return Response.json({ error: String(err) }, { status: 500 });
  }
});
