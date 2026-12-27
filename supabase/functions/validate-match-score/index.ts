// Supabase Edge Function: validate-match-score
// Server-side anti-cheat validation for Area King micro-games.
// Deploy: supabase functions deploy validate-match-score

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

interface ScoreSubmission {
  game_type: "fast_tap" | "tug_of_war" | "pass_bomb";
  geohash_7: string;
  spot_name?: string;
  player_ids: string[];
  scores: Record<string, number>;
  duration_ms: number;
  is_ghost_match?: boolean;
}

const ANTI_CHEAT_LIMITS: Record<
  ScoreSubmission["game_type"],
  { maxScore: number; maxPerSecond: number; minDurationMs: number }
> = {
  fast_tap: { maxScore: 180, maxPerSecond: 18, minDurationMs: 8500 },
  tug_of_war: { maxScore: 220, maxPerSecond: 20, minDurationMs: 3000 },
  pass_bomb: { maxScore: 100, maxPerSecond: 15, minDurationMs: 5000 },
};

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

    const durationSec = Math.max(body.duration_ms / 1000, 1);
    for (const [playerId, score] of Object.entries(body.scores)) {
      if (score < 0 || score > rules.maxScore || score / durationSec > rules.maxPerSecond) {
        return Response.json(
          {
            flagged: true,
            player_id: playerId,
            score,
            reason: `Score ${score} exceeds human limit (${rules.maxScore} max / ${rules.maxPerSecond}/sec) for ${body.game_type}`,
          },
          { status: 422 },
        );
      }
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    );

    // Determine winner
    const sorted = Object.entries(body.scores).sort((a, b) => b[1] - a[1]);
    const [winnerId, winningScore] = sorted[0] ?? [null, 0];

    const { data: match, error: matchErr } = await supabase
      .from("matches")
      .insert({
        game_type: body.game_type,
        geohash_7: body.geohash_7,
        player_ids: body.player_ids,
        winner_id: winnerId,
        scores: body.scores,
        is_ghost_match: Boolean(body.is_ghost_match),
      })
      .select()
      .single();

    if (matchErr) throw matchErr;

    // Check if winner claims Area Boss crown for this geohash_7 spot
    let crownedNewBoss = false;
    if (winnerId && winningScore > 0) {
      const { data: currentBoss } = await supabase
        .from("area_bosses")
        .select("*")
        .eq("geohash_7", body.geohash_7)
        .maybeSingle();

      if (!currentBoss || winningScore > (currentBoss.high_score ?? 0)) {
        await supabase.from("area_bosses").upsert({
          geohash_7: body.geohash_7,
          spot_name: body.spot_name ?? currentBoss?.spot_name ?? "Local Turf",
          boss_id: winnerId,
          high_score: winningScore,
          game_type: body.game_type,
          captured_at: new Date().toISOString(),
        });
        crownedNewBoss = true;
      }
    }

    return Response.json({
      verified: true,
      match_id: match.id,
      winner_id: winnerId,
      winning_score: winningScore,
      crowned_new_boss: crownedNewBoss,
      points_awarded: crownedNewBoss ? 120 : 50,
    });
  } catch (err) {
    return Response.json({ error: String(err) }, { status: 500 });
  }
});
