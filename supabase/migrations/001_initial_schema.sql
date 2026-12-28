-- Area King (TurfWar) GDD v1.0 Database Schema
-- Async-First + Live 2x Hyper-Local Territory Arcade
-- Includes: Profiles, Crews (3-5 friends), Geo-fenced Radar, Matches, Area Bosses w/ Crown Decay, Virtual Traps, Weekly Seasons & Safety Reports

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Users / Profiles
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT NOT NULL UNIQUE,
  avatar_id INT DEFAULT 0,
  avatar_url TEXT,
  is_guest BOOLEAN DEFAULT TRUE,
  is_ghost_mode BOOLEAN DEFAULT FALSE,
  total_wins INT DEFAULT 0,
  total_points INT DEFAULT 0,
  weekly_crowns INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. College / Street Crews (3-5 Players)
CREATE TABLE IF NOT EXISTS public.crews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  tag TEXT NOT NULL CHECK (char_length(tag) BETWEEN 2 AND 5),
  crest_id INT DEFAULT 0,
  home_geohash_6 TEXT NOT NULL,
  leader_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  invite_code TEXT NOT NULL UNIQUE DEFAULT upper(substr(encode(gen_random_bytes(4), 'hex'), 1, 6)),
  total_points INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.crew_members (
  crew_id UUID NOT NULL REFERENCES public.crews(id) ON DELETE CASCADE,
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'member' CHECK (role IN ('leader', 'member')),
  joined_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_crew_members_crew_id ON public.crew_members (crew_id);

-- Enforce max 5 members per crew
CREATE OR REPLACE FUNCTION public.enforce_crew_capacity()
RETURNS TRIGGER AS $$
BEGIN
  IF (SELECT count(*) FROM public.crew_members WHERE crew_id = NEW.crew_id) >= 5 THEN
    RAISE EXCEPTION 'Crew is full (maximum 5 players)';
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_enforce_crew_capacity ON public.crew_members;
CREATE TRIGGER trg_enforce_crew_capacity
  BEFORE INSERT ON public.crew_members
  FOR EACH ROW EXECUTE FUNCTION public.enforce_crew_capacity();

-- 3. Live Presence / Geo-fenced Radar (Privacy-Safe: exact GPS never stored)
CREATE TABLE IF NOT EXISTS public.active_locations (
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  geohash_6 TEXT NOT NULL, -- ~1.2km x 0.6km block/campus bucket
  geohash_7 TEXT NOT NULL, -- ~150m x 150m hyper-local spot bucket
  lat_approx DOUBLE PRECISION, -- rounded to 3 decimals (~110m precision)
  lng_approx DOUBLE PRECISION, -- rounded to 3 decimals
  status TEXT DEFAULT 'idle' CHECK (status IN ('idle', 'in_match', 'offline')),
  last_seen TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_active_locations_geohash_7 ON public.active_locations (geohash_7);
CREATE INDEX IF NOT EXISTS idx_active_locations_geohash_6 ON public.active_locations (geohash_6);
CREATE INDEX IF NOT EXISTS idx_active_locations_last_seen ON public.active_locations (last_seen DESC);

-- 4. Matches & Game History (3 Distinct Skill Games)
CREATE TABLE IF NOT EXISTS public.matches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  game_type TEXT NOT NULL CHECK (game_type IN ('fast_tap', 'compass_lock', 'pass_bomb')),
  geohash_7 TEXT NOT NULL,
  player_ids UUID[] NOT NULL,
  winner_id UUID REFERENCES public.profiles(id),
  scores JSONB NOT NULL DEFAULT '{}'::JSONB,
  is_ghost_match BOOLEAN DEFAULT FALSE,
  is_live_2x BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_matches_geohash_7 ON public.matches (geohash_7, created_at DESC);

-- 5. Area Bosses (Spot Territory with Crown Shield Decay & Crew Ownership)
CREATE TABLE IF NOT EXISTS public.area_bosses (
  geohash_7 TEXT PRIMARY KEY,
  geohash_6 TEXT NOT NULL,
  spot_name TEXT NOT NULL DEFAULT 'Local Turf',
  boss_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  crew_id UUID REFERENCES public.crews(id) ON DELETE SET NULL,
  high_score INT DEFAULT 45, -- Starter NPC Street Guardian benchmark
  game_type TEXT DEFAULT 'fast_tap' CHECK (game_type IN ('fast_tap', 'compass_lock', 'pass_bomb')),
  shield_pct INT DEFAULT 100 CHECK (shield_pct BETWEEN 25 AND 100),
  captured_at TIMESTAMPTZ DEFAULT NOW(),
  last_defended_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_area_bosses_geohash_6 ON public.area_bosses (geohash_6);
CREATE INDEX IF NOT EXISTS idx_area_bosses_crew_id ON public.area_bosses (crew_id);

-- View: Crew Turf Domination (3+ spots in same geohash_6 block)
CREATE OR REPLACE VIEW public.crew_block_domination AS
SELECT
  ab.geohash_6,
  ab.crew_id,
  c.name AS crew_name,
  c.tag AS crew_tag,
  count(*) AS spots_held,
  (count(*) >= 3) AS is_dominating
FROM public.area_bosses ab
JOIN public.crews c ON c.id = ab.crew_id
WHERE ab.crew_id IS NOT NULL
GROUP BY ab.geohash_6, ab.crew_id, c.name, c.tag;

-- 6. Asynchronous Virtual Traps (Max 2 active per player, 24h expiry)
CREATE TABLE IF NOT EXISTS public.area_traps (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  geohash_7 TEXT NOT NULL,
  planted_by UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  is_triggered BOOLEAN DEFAULT FALSE,
  triggered_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  expires_at TIMESTAMPTZ DEFAULT (NOW() + INTERVAL '24 hours'),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_area_traps_active
  ON public.area_traps (geohash_7)
  WHERE is_triggered = FALSE;

-- 7. Weekly Seasons & Hall of Fame Archives (Resets Sunday 11:59 PM IST)
CREATE TABLE IF NOT EXISTS public.seasons (
  season_number INT PRIMARY KEY,
  starts_at TIMESTAMPTZ NOT NULL,
  ends_at TIMESTAMPTZ NOT NULL,
  is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS public.season_archives (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  season_number INT NOT NULL REFERENCES public.seasons(season_number) ON DELETE CASCADE,
  geohash_7 TEXT NOT NULL,
  spot_name TEXT,
  winner_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  crew_id UUID REFERENCES public.crews(id) ON DELETE SET NULL,
  winning_score INT NOT NULL,
  archived_at TIMESTAMPTZ DEFAULT NOW()
);

-- Seed Season 1 if empty
INSERT INTO public.seasons (season_number, starts_at, ends_at, is_active)
SELECT 1, date_trunc('week', NOW()), date_trunc('week', NOW()) + INTERVAL '7 days', TRUE
WHERE NOT EXISTS (SELECT 1 FROM public.seasons);

-- Weekly Turf Reset Procedure (called by pg_cron every Sunday 18:29 UTC / 23:59 IST)
CREATE OR REPLACE FUNCTION public.run_weekly_turf_reset()
RETURNS VOID AS $$
DECLARE
  curr_season INT;
BEGIN
  SELECT season_number INTO curr_season FROM public.seasons WHERE is_active = TRUE ORDER BY season_number DESC LIMIT 1;
  IF curr_season IS NULL THEN
    curr_season := 1;
  END IF;

  -- Archive current winners
  INSERT INTO public.season_archives (season_number, geohash_7, spot_name, winner_id, crew_id, winning_score)
  SELECT curr_season, geohash_7, spot_name, boss_id, crew_id, high_score
  FROM public.area_bosses
  WHERE boss_id IS NOT NULL;

  -- Award +300 Season XP and +1 permanent Weekly Crown badge
  UPDATE public.profiles p
  SET
    total_points = p.total_points + (sub.crowns * 300),
    weekly_crowns = p.weekly_crowns + sub.crowns
  FROM (
    SELECT boss_id, count(*)::INT AS crowns
    FROM public.area_bosses
    WHERE boss_id IS NOT NULL
    GROUP BY boss_id
  ) sub
  WHERE p.id = sub.boss_id;

  -- Reset spots to NPC Street Guardian baseline for Monday morning Turf Rush
  UPDATE public.area_bosses
  SET boss_id = NULL, crew_id = NULL, high_score = 45, shield_pct = 100, captured_at = NOW(), last_defended_at = NOW();

  -- Advance season counter
  UPDATE public.seasons SET is_active = FALSE WHERE season_number = curr_season;
  INSERT INTO public.seasons (season_number, starts_at, ends_at, is_active)
  VALUES (curr_season + 1, NOW(), NOW() + INTERVAL '7 days', TRUE);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 8. Safety: Block / Report
CREATE TABLE IF NOT EXISTS public.user_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  reported_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  reason TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ==================== ROW LEVEL SECURITY (RLS) ====================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.crews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.crew_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.active_locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.area_bosses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.area_traps ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seasons ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.season_archives ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_reports ENABLE ROW LEVEL SECURITY;

-- Profiles
CREATE POLICY "Profiles readable by authenticated users" ON public.profiles FOR SELECT TO authenticated USING (true);
CREATE POLICY "Users insert own profile" ON public.profiles FOR INSERT TO authenticated WITH CHECK (auth.uid() = id);
CREATE POLICY "Users update own profile" ON public.profiles FOR UPDATE TO authenticated USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

-- Crews
CREATE POLICY "Crews readable by authenticated users" ON public.crews FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can create a crew" ON public.crews FOR INSERT TO authenticated WITH CHECK (auth.uid() = leader_id);
CREATE POLICY "Crew leader can update crew" ON public.crews FOR UPDATE TO authenticated USING (auth.uid() = leader_id);

CREATE POLICY "Crew members readable by authenticated users" ON public.crew_members FOR SELECT TO authenticated USING (true);
CREATE POLICY "Users can join a crew as themselves" ON public.crew_members FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can leave a crew" ON public.crew_members FOR DELETE TO authenticated USING (auth.uid() = user_id);

-- Active locations (respects Ghost Mode)
CREATE POLICY "Non-ghost locations readable by authenticated users"
  ON public.active_locations FOR SELECT TO authenticated
  USING (
    auth.uid() = user_id
    OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = active_locations.user_id AND p.is_ghost_mode = FALSE)
  );
CREATE POLICY "Users upsert own active location"
  ON public.active_locations FOR ALL TO authenticated
  USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Matches, Area Bosses, Seasons (writes go through Edge Function validate-match-score)
CREATE POLICY "Matches readable by authenticated users" ON public.matches FOR SELECT TO authenticated USING (true);
CREATE POLICY "Area bosses readable by authenticated users" ON public.area_bosses FOR SELECT TO authenticated USING (true);
CREATE POLICY "Seasons readable by authenticated users" ON public.seasons FOR SELECT TO authenticated USING (true);
CREATE POLICY "Season archives readable by authenticated users" ON public.season_archives FOR SELECT TO authenticated USING (true);

-- Virtual Traps
CREATE POLICY "Active traps readable by authenticated users" ON public.area_traps FOR SELECT TO authenticated USING (true);
CREATE POLICY "Users plant own traps" ON public.area_traps FOR INSERT TO authenticated WITH CHECK (auth.uid() = planted_by);

-- Safety Reports
CREATE POLICY "Users submit safety reports" ON public.user_reports FOR INSERT TO authenticated WITH CHECK (auth.uid() = reporter_id);
CREATE POLICY "Users read own reports" ON public.user_reports FOR SELECT TO authenticated USING (auth.uid() = reporter_id);
