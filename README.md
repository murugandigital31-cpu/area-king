# AREA KING (TurfWar)

> **Battle Your Street. Rule Your Spot.**

Hyper-local **Async-First + Live 2× Bonus** territory arcade game built with **Flutter** and **Supabase**. Capture 150m × 150m street Spots (`geohash_7`), defend your decaying Crown Shield, team up with **3–5 friends in Street/College Crews**, and compete before the **Sunday Midnight Weekly Turf Reset**.

---

## Live Interactive Web Prototype

- **Play Live:** https://murugandigital31-cpu.github.io/area-king/
- Features the Matte Obsidian + Molten Gold design system (`Choose Your Turf`, `Live Street AR Radar`, `Your Turf Progress`), `3-Screen Showcase` toggle, and all 3 core skill micro-games (**Fast Tap**, **Compass Lock**, **Pass the Bomb**).

---

## Repository Structure

```text
area-king/
├── app/                                                 # Native Flutter MVP (Android, iOS, Web)
│   ├── lib/
│   │   ├── main.dart                                    # Entrypoint + optional Supabase init
│   │   ├── theme/area_king_theme.dart                   # Matte Obsidian & Molten Gold tokens
│   │   ├── models/game_models.dart                      # Profiles, Crews, TurfSpots, Traps, Matches
│   │   ├── services/
│   │   │   ├── geohash_service.dart                     # Privacy-safe geohash_7/6 + GPS teleport guard
│   │   │   ├── game_rules_service.dart                  # Crown Decay math, Ranks, Anti-Cheat checks
│   │   │   └── area_king_controller.dart                # State, Auth, GPS, Crews, Traps, Scoring
│   │   ├── widgets/                                     # Glass cards, Compass/Crown/Trail CustomPainters
│   │   └── screens/                                     # ChooseTurf, LiveStreetAR, TurfProgress, Arena
│   └── test/widget_test.dart                            # Unit + widget verification suite
├── supabase/
│   ├── migrations/001_initial_schema.sql                # GDD v1.0 PostgreSQL schema + RLS + Weekly Reset RPC
│   └── functions/validate-match-score/index.ts          # Deno Edge Function (anti-cheat + velocity + crew capture)
├── docs/CONCEPT_GDD.md                                  # Approved Master Game Concept & GDD v1.0
├── assets/street-bg.jpg                                 # Atmospheric twilight street AR backdrop
└── index.html                                           # Interactive web prototype (GitHub Pages)
```

---

## Running the Flutter App Locally

```bash
cd app
flutter pub get
flutter analyze
flutter test

# Demo Mode (runs instantly without backend keys)
flutter run

# Connected to Supabase
flutter run \
  --dart-define=SUPABASE_URL=https://<your-project>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<your-publishable-anon-key>
```

## Deploying Supabase Backend

```bash
# Apply GDD v1.0 schema (Profiles, Crews, Area Bosses, Traps, Weekly Seasons)
supabase db push

# Deploy anti-cheat & territory capture Edge Function
supabase functions deploy validate-match-score
```
