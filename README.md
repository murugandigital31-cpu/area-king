# AREA KING (TurfWar) 👑⚡

> **Battle Your Street. Rule Your Spot.**

Hyper-local 10–15 second multiplayer arcade game where nearby players (50m–500m radius) clash in rapid micro-games to capture the **"Area Boss"** title of their street, bus stand, cafe, or campus.

---

## Live Interactive Prototype

Open `index.html` in any modern browser (mobile or desktop) to test the full 5-screen Dark Neon MVP experience before building the Flutter + Supabase native app:

- **Screen 1 — Splash & Instant Onboarding:** 1-tap anonymous guest login, neon avatar & random handle generator (`NeonTiger_42`), and privacy-safe `geohash_7` location prompt.
- **Screen 2 — Sonar Radar Home:** Live sweeping neon radar with **Auto-Expanding Range** (`500m → 2km → 5km → Town`), Current Area Boss banner, nearby rivals (approximate distance only), **Empty-Room Simulation** (AI Shadow Bots + Ghost Challenge), **Ghost Mode** stealth toggle, **Drop Bomb** party launch, and player safety **Report/Block**.
- **Screen 3 — Challenge / Lobby Overlay:** 10-second live accept/decline countdown (supports both outgoing and simulated incoming challenges) + game picker (`Auto-Select`, `Fast Tap`, `Pass the Bomb`, `Tug of War`).
- **Screen 4 — Game Arena:**
  - ⚡ **Fast Tap (1v1, 10s):** High-intensity tap battle with live rival score sync, combo glow, particles, screen shake, synthesized arcade SFX, haptics, and real-time Anti-Cheat ceiling validation (`>180 taps / 10s`).
  - 💣 **Pass the Bomb (Party 4-Player, 15s):** Escalating fuse tension, tap rivals to throw the hot neon bomb before detonation.
  - 🪢 **Tug of War (1v1, 12s):** Real-time plasma rope pull battle with surge sparks and dynamic rival resistance.
  - 💬 **Preset Emoji / Taunt Bar:** Safe, Play Store–friendly preset reactions (`🔥`, `😂`, `⚡`, `Too slow!`, `Rematch?`, `Area Boss!`) — zero open chat.
- **Screen 5 — Result, Area Boss Crown & Traps:** Score breakdown, Area Boss crown capture, **Beat Boss (Ghost)** async race, **Leave a Trap** virtual mine placement, **Spot / Street / Town Leaderboard**, and a built-in **Live Supabase State Inspector**.

---

## Repository Structure

```text
area-king/
├── index.html                                           # Self-contained interactive web prototype
├── supabase/
│   ├── migrations/
│   │   └── 001_initial_schema.sql                       # PostgreSQL schema + RLS + indexes
│   └── functions/
│       └── validate-match-score/
│           └── index.ts                                 # Deno anti-cheat & Area Boss crown function
└── README.md
```

---

## Tech Stack (Flutter + Supabase MVP Roadmap)

| Layer | Technology |
| --- | --- |
| Mobile App | Flutter (iOS & Android), native animations + `HapticFeedback`, Flame Engine for Phase 2 |
| Backend & Realtime | Supabase (Anonymous Auth + Google/Phone OTP, PostgreSQL `geohash_6`/`geohash_7`, Realtime Broadcast & Presence) |
| Anti-Cheat | Supabase Edge Functions (Deno/TypeScript) |
| Offline Mode (Phase 2) | `nearby_connections` (Bluetooth + Wi-Fi Direct) |

## 2-Week MVP Sprint Plan

1. **Day 1–3:** Flutter project setup, Dark Neon theme, Supabase Anonymous Auth & SQL schema deploy.
2. **Day 4–6:** Location permission, `geohash_7` calculation, live Sonar Radar via Supabase Realtime Presence.
3. **Day 7–10:** Core mini-games (`Fast Tap`, `Pass the Bomb`, `Tug of War`) + Preset Taunt bar.
4. **Day 11–12:** Area Boss leaderboard, Ghost Challenge (async high score), AI Shadow Bot fallback.
5. **Day 13–14:** Haptics, sound effects, Ghost Mode, anti-cheat Edge Function, APK build & street testing.
