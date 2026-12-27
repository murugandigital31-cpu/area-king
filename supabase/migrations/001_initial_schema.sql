-- Area King (TurfWar) MVP Database Schema
-- Hyper-local 10-15s multiplayer arcade game

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Users / Profiles
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT NOT NULL UNIQUE,
  avatar_url TEXT,
  is_guest BOOLEAN DEFAULT TRUE,
  is_ghost_mode BOOLEAN DEFAULT FALSE,
  total_wins INT DEFAULT 0,
  total_points INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Live Presence / Geo-fenced Radar
-- Privacy rule: Exact GPS is never stored or broadcast.
CREATE TABLE IF NOT EXISTS public.active_locations (
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  geohash_6 TEXT NOT NULL, -- ~1.2km x 0.6km bucket (Privacy safe)
  geohash_7 TEXT NOT NULL, -- ~150m x 150m bucket (Hyper-local)
  lat_approx DOUBLE PRECISION, -- rounded to 3 decimals
  lng_approx DOUBLE PRECISION, -- rounded to 3 decimals
  status TEXT DEFAULT 'idle' CHECK (status IN ('idle', 'in_match', 'offline')),
  last_seen TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_active_locations_geohash_7 ON public.active_locations (geohash_7);
CREATE INDEX IF NOT EXISTS idx_active_locations_geohash_6 ON public.active_locations (geohash_6);
CREATE INDEX IF NOT EXISTS idx_active_locations_last_seen ON public.active_locations (last_seen DESC);

-- 3. Matches & Game History
CREATE TABLE IF NOT EXISTS public.matches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  game_type TEXT NOT NULL CHECK (game_type IN ('fast_tap', 'tug_of_war', 'pass_bomb')),
  geohash_7 TEXT NOT NULL,
  player_ids UUID[] NOT NULL,
  winner_id UUID REFERENCES public.profiles(id),
  scores JSONB NOT NULL DEFAULT '{}'::JSONB, -- {"user_uuid_1": 84, "user_uuid_2": 79}
  is_ghost_match BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_matches_geohash_7 ON public.matches (geohash_7, created_at DESC);

-- 4. Area Bosses (Street / Spot Territory)
CREATE TABLE IF NOT EXISTS public.area_bosses (
  geohash_7 TEXT PRIMARY KEY,
  spot_name TEXT, -- e.g. "Bus Stand Road"
  boss_id UUID REFERENCES public.profiles(id),
  high_score INT DEFAULT 0,
  game_type TEXT DEFAULT 'fast_tap' CHECK (game_type IN ('fast_tap', 'tug_of_war', 'pass_bomb')),
  captured_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. Asynchronous Traps / Mines
CREATE TABLE IF NOT EXISTS public.area_traps (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  geohash_7 TEXT NOT NULL,
  planted_by UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
  is_triggered BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_area_traps_active ON public.area_traps (geohash_7) WHERE is_triggered = FALSE;

-- 6. Safety: Block / Report
CREATE TABLE IF NOT EXISTS public.user_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
  reported_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
  reason TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Row Level Security (RLS)
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.active_locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.area_bosses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.area_traps ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_reports ENABLE ROW LEVEL SECURITY;

-- Profiles policies
CREATE POLICY "Profiles are readable by authenticated users"
  ON public.profiles FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Users can insert their own profile"
  ON public.profiles FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update their own profile"
  ON public.profiles FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Active locations policies (respects Ghost Mode)
CREATE POLICY "Visible players are readable by authenticated users"
  ON public.active_locations FOR SELECT
  TO authenticated
  USING (
    auth.uid() = user_id
    OR EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = active_locations.user_id
        AND p.is_ghost_mode = FALSE
    )
  );

CREATE POLICY "Users can upsert their own active location"
  ON public.active_locations FOR ALL
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Matches & Area Bosses (read for all authenticated; writes go through validated Edge Functions)
CREATE POLICY "Matches are readable by authenticated users"
  ON public.matches FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Area bosses are readable by authenticated users"
  ON public.area_bosses FOR SELECT
  TO authenticated
  USING (true);

-- Area traps
CREATE POLICY "Active traps in area are readable"
  ON public.area_traps FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Users can plant their own traps"
  ON public.area_traps FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = planted_by);

-- User reports
CREATE POLICY "Users can submit safety reports"
  ON public.user_reports FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = reporter_id);

CREATE POLICY "Users can view their own submitted reports"
  ON public.user_reports FOR SELECT
  TO authenticated
  USING (auth.uid() = reporter_id);
