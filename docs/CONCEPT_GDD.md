# AREA KING — Master Game Concept & Product Blueprint (GDD v1.0)

> **Tagline:** *Battle Your Street. Rule Your Spot.*
> **Genre:** Hyper-Local Territory Arcade (Async-First + Real-Time Live Duels)
> **Design Language:** Matte Obsidian (`#0B0B0A`) + Molten Gold (`#F5BA18`) + AR Street Compass HUD
> **Platform:** Flutter (Android & iOS) + Supabase (Auth, Postgres, Realtime, Edge Functions)

---

## 1. The Core Vision & Hook

**Area King** turns everyday physical locations—bus stands, tea shops, college gates, hostels, metro stations, and neighborhood streets—into live 150m × 150m battlegrounds (`geohash_7` Spots).

Instead of waiting for matchmaking lobbies, players pull out their phone at any real-world spot, play an intense **10–14 second skill micro-game**, capture the **Area Boss Crown**, plant **Virtual Traps** for rivals who pass by later, and team up with **3–5 friends in a Street/College Crew** to conquer entire blocks before the **Sunday Midnight Weekly Reset**.

> [!IMPORTANT]
> **Why This Wins on Day 1 (Zero "Dead Room" Problem):**
> Traditional hyper-local multiplayer games die on launch because nobody else is online within 500m at the same second. **Area King is Async-First with a Live 2× Bonus**: you can *always* raid a Spot immediately against the Area Boss Ghost or AI Street Guardian—and whenever a real player comes within 500m, a glowing golden **LIVE DUEL (2× XP)** alert triggers instant real-time clash.

---

## 2. Core Gameplay Loop

```mermaid
flowchart LR
    A["Arrive at Street Spot (150m geohash_7)"] --> B{"Live Rival within 500m?"}
    B -- "Yes" --> C["LIVE DUEL 2x XP (10s Lobby)"]
    B -- "No (Async-First)" --> D["Ghost Boss / AI Guardian Raid"]
    C --> E["10-14s Micro-Game (Fast Tap / Compass Lock / Pass Bomb)"]
    D --> E
    E --> F["Edge Function Anti-Cheat Verification"]
    F --> G{"Beat High Score or Won Duel?"}
    G -- "Yes" --> H["Claim Area Boss Crown + Crew Turf XP"]
    G -- "No" --> I["Earn Effort XP + Instant Rematch"]
    H --> J["Plant Virtual Trap & Defend Shield"]
    J --> K["Rival Steals Spot -> Revenge Push Alert"]
    K --> A
```

### Session Rhythm (Built for 60-Second Commute / Chai-Break Bursts)
1. **Open App (2s):** Instant 1-tap anonymous guest session → lands on **Choose Your Turf** topographic trail showing nearby Spots & reigning Bosses.
2. **Enter Live Street AR (3s):** Compass locks onto the closest Spot Beacon or live rival within 500m.
3. **Battle (10–14s):** Play one of 3 distinct skill micro-games with heavy haptics, golden embers, and safe preset taunts.
4. **Conquer & Booby-Trap (5s):** Capture the Area Boss Crown, add points to your Crew's block control, and arm a **Virtual Trap** for the next player who walks into that `geohash_7` grid.
5. **Comeback Trigger (Async):** When someone trips your trap (`+25 XP`) or dethrones your spot, you receive a **Revenge Notification** pulling you back in.

---

## 3. Territory Rules: Weekly Reset, Crown Decay & Founding Spots

| Mechanic | Exact Rule | Why It Matters |
| --- | --- | --- |
| **Spot Grid Size** | `geohash_7` (~150m × 150m) | Tight enough to feel like *your* bus stand or college gate, wide enough to protect exact GPS privacy. |
| **Block / Campus Grid** | `geohash_6` (~1.2km × 0.6km) | Used for Street Leaderboard & **Crew Turf Domination**. |
| **Unclaimed Spots (Day 1)** | Held by an NPC **Street Guardian** (starter score ~45 pts) | Even in a brand-new town, every street has a target to conquer. First human winner gets **+150 First-Blood XP**. |
| **Area Boss Capture** | Beat the Spot's Ghost score **or** win a Live 1v1 Duel at that Spot | Clear, fair victory condition. Your winning score becomes the new Ghost benchmark for challengers. |
| **Crown Shield & Decay** | Starts at `100%`. Decays `-15%` every 12h without a visit/defense (floor `25%`). Lower shield reduces the Ghost target score by up to `15%`. | Prevents one hardcore player from permanently locking a Spot; rewards returning daily to "Defend Turf". |
| **Weekly Turf Reset** | Every **Sunday 11:59 PM IST** | Current Spot Bosses bank permanent **Season Crown Trophies** + `+300 Season XP`. Scores reset cleanly for Monday's fresh Turf Rush! |
| **Virtual Traps (Async)** | Each player can hold up to **2 active traps** in `geohash_7` spots (`24h` expiry). Next rival entering triggers a mini-ambush and gives planter `+25 XP`. | Creates hilarious async street interaction even when players visit at different hours. |

---

## 4. The 3 Core Skill Micro-Games (MVP Roster)

Every game lasts **10–14 seconds**, works cleanly one-handed on mobile, and tests a **different core skill** so players never burn out:

### 1. Fast Tap *(Speed & Burst — 10 Seconds · 1v1 / Ghost)*
- **Mechanic:** Rapidly strike the molten-gold reactor dial to outscore your rival (or race the Area Boss's recorded Ghost pace line).
- **Juice:** Golden glow bloom scales with taps/sec, subtle screen shake every 10 hits, rising harmonic chime, heavy haptic impact.
- **Anti-Cheat:** Max `180` taps in 10s (`18/s` ceiling) + tap-interval jitter check (blocks robotic fixed-interval auto-clickers).

### 2. Compass Lock *(Timing & Precision — 12 Seconds · 1v1 / Ghost)*
- **Mechanic:** Built directly around Area King's signature **Circular Compass UI**. A razor-sharp golden compass needle sweeps continuously around the dial (`N → E → S → W`) while a glowing golden target arc spawns at a random bearing.
  - Tap right as the needle enters the golden arc to **Lock Bearing** (`+10` Good / `+20` Perfect Center).
  - Every consecutive hit shrinks the target arc slightly, increases needle speed, reverses spin direction, and builds a **Streak Multiplier** (`1× → 2× → 3×`).
  - Missing resets your streak multiplier to `1×` with a dull metallic thud.
- **Juice:** Precision watch-tick audio, crisp haptic click on Perfect Lock, golden arc shatter sparks.
- **Anti-Cheat:** Deterministic match seed lets the server verify that submitted tap timestamps actually correspond to needle angles inside the target arc.

### 3. Pass the Bomb *(Chaos & Mind Games — 14 Seconds · 3–4 Player Party)*
- **Mechanic:** Hot-potato fuse brawl triggered via **Drop Bomb (3+)** or Crew Party mode (auto-fills missing slots with AI Shadow Bots if <4 live players).
  - Hidden randomized fuse duration (`12–16s`). Heartbeat pulse and red/gold aura accelerate as detonation nears.
  - Whoever holds the fuse taps any rival portrait to hurl the bomb across the arena.
  - Hold it when the fuse hits zero → **Detonation!** All survivors earn victory XP; player with the most clutch passes gets **Daredevil Bonus (+15 XP)**.
- **Anti-Cheat:** Server-synced Realtime Broadcast timestamps prevent client clock manipulation.

---

## 5. College & Street Crews (Viral Growth Engine)

Solo play hooks players on Day 1; **Crews** make Area King spread across entire colleges, hostels, offices, and friend circles organically.

- **Crew Size:** `3 to 5 players` (tight friend-group scale—small enough that every member matters).
- **Zero-Friction Invite:** 1-tap **WhatsApp Share Link** or in-person **QR Code** (*"Join Hostel Block B Crew — 2 spots left to rule Campus Gate!"*).
- **Turf Domination Mechanic:**
  - Each Spot (`geohash_7`) captured by a Crew member counts toward their Crew's control of the parent Block (`geohash_6`, ~1.2km).
  - Holding **3+ Spots** in the same `geohash_6` block activates **TURF DOMINATION**—displaying the Crew's name & golden crest on every player's **Choose Your Turf** map in that block!
- **Crew Synergy Perks (Zero Pay-to-Win):**
  - **+25% Squad XP** when 2+ Crew members battle in the same block on the same day.
  - **Shield Reinforce:** Teammates can recharge a Crewmate's decaying Spot Shield when passing by that street.
  - **Crew War Feed:** Live log inside the Progress screen showing who captured, defended, or got dethroned.

---

## 6. Progression, Ranks & Retention Economy

### Player Title Ladder (Earned Purely Through Play)
| Rank Tier | Lifetime XP | Badge Visual |
| --- | --- | --- |
| **Street Rookie** | `0 – 499 XP` | Matte Bronze Pin |
| **Block Runner** | `500 – 1,999 XP` | Brushed Silver Compass |
| **Turf Captain** | `2,000 – 5,999 XP` | Burnished Gold Crest |
| **Area King** | `6,000 – 14,999 XP` | Molten Gold Sovereign Crown |
| **Town Legend** | `15,000+ XP` | Radiant Obsidian & Gold Halo |

### Safe Social Layer (Play Store & App Store Friendly)
- **No Open Text Chat:** Strictly preset taunts (`Too slow`, `Rematch?`, `Area Boss`, `My street!`, `GG`, plus optional Tamil/Tanglish pack in Phase 2 like `Area Raja`, `Vaa Machi!`).
- **Location Privacy:** Exact GPS coordinates are **never stored or transmitted**. Only `geohash_7` (~150m grid), `geohash_6` (~1.2km block), and rounded 3-decimal coordinates are persisted.
- **One-Tap Ghost Mode:** Instantly hides your presence blip from nearby radars while still allowing async Ghost Boss raids.
- **Report & Block:** 1-tap flag hides the player permanently and logs into `user_reports`.

### Anti-Cheat & GPS Spoof Defense
1. **Mock GPS Rejection (Client + Server):** Flutter `geolocator` rejects mock location providers (`isMocked == true`).
2. **Impossible Travel Guard (Edge Function):** Tracks last `geohash_6` + timestamp; teleporting >30km in <10 minutes flags & blocks territory capture.
3. **Server Score Validation (`validate-match-score`):** Every match score passes through Deno Edge Function sanity bounds (tap cap, variance check, compass seed check) before writing to `matches` or updating `area_bosses`.

---

## 7. Updated Supabase Database Architecture (MVP + Crews + Seasons)

```mermaid
erDiagram
    profiles ||--o{ active_locations : "broadcasts_grid"
    profiles ||--o{ matches : "wins"
    profiles ||--o{ area_bosses : "rules"
    profiles ||--o{ area_traps : "plants"
    crews ||--o{ crew_members : "contains"
    profiles ||--o| crew_members : "joins"
    crews ||--o{ area_bosses : "dominates"
    seasons ||--o{ season_archives : "records"

    profiles {
        uuid id PK
        text username UNIQUE
        int avatar_id
        boolean is_guest
        boolean is_ghost_mode
        int total_wins
        int total_points
        int weekly_crowns
        timestamptz created_at
    }
    crews {
        uuid id PK
        text name UNIQUE
        text tag
        int crest_id
        text home_geohash_6
        uuid leader_id FK
        int total_points
        timestamptz created_at
    }
    crew_members {
        uuid crew_id FK
        uuid user_id PK
        text role
        timestamptz joined_at
    }
    active_locations {
        uuid user_id PK
        text geohash_6
        text geohash_7
        double lat_approx
        double lng_approx
        text status
        timestamptz last_seen
    }
    area_bosses {
        text geohash_7 PK
        text geohash_6
        text spot_name
        uuid boss_id FK
        uuid crew_id FK
        int high_score
        text game_type
        int shield_pct
        timestamptz captured_at
        timestamptz last_defended_at
    }
    matches {
        uuid id PK
        text game_type
        text geohash_7
        uuid[] player_ids
        uuid winner_id FK
        jsonb scores
        boolean is_ghost_match
        boolean is_live_2x
        timestamptz created_at
    }
    area_traps {
        uuid id PK
        text geohash_7
        uuid planted_by FK
        boolean is_triggered
        timestamptz expires_at
        timestamptz created_at
    }
    seasons {
        int season_number PK
        timestamptz starts_at
        timestamptz ends_at
        boolean is_active
    }
    season_archives {
        uuid id PK
        int season_number FK
        text geohash_7
        uuid winner_id FK
        uuid crew_id FK
        int winning_score
    }
```

---

## 8. Approved UI/UX System (Locked Design Tokens)

Our approved interactive prototype ([index.html](file:///home/antigravity/area-king/index.html)) locks the exact design tokens to carry directly into Flutter `ThemeData`:

- **Palette:**
  - Obsidian Canvas: `#0B0B0A` | Elevated Surface: `#141412` | Frosted Glass: `rgba(22, 22, 20, 0.82)`
  - Hero Molten Gold: `#F5BA18` | Highlight Gold: `#FFD95E` | Danger/Fuse: `#E5484D`
  - Hairline Borders: `rgba(255, 255, 255, 0.09)` | Gold Active Hairline: `rgba(245, 186, 24, 0.34)`
- **Typography:** `Plus Jakarta Sans` (editorial headlines & UI) + `JetBrains Mono` (timers, scores, geohash tags).
- **Iconography:** Custom thin-stroke (`1.6–1.8px`) vector SVG icons and illustrated circular portraits—**zero raw emojis in HUD chrome**.
- **3 Core Navigation Pillars:**
  1. **Choose Your Turf:** Topographic contour map + glowing golden street trail + 2×2 Bento Dock (`Spot/Boss`, `Auto-Expand Radius`, `Live Rivals Stack`, Gold `Start Battle`).
  2. **Live Street AR Radar:** Atmospheric backdrop + floating target pill + rotating precision Compass + glowing 3D golden Crown beacon + right-edge curved `Loadout` drawer + bottom 3-orb dock (`Turf` / `Duel` / `Progress`).
  3. **Your Turf Progress:** Winding vertical golden S-curve journey + milestone cards + left `Back` tab + right `Ranks` leaderboard toggle (`Spot` / `Street` / `Town` / `Crew`) + bottom `Keep Battling!` Ghost Boss card.

---

## 9. Phased Delivery Plan

### Phase 1 — 2-Week Flutter + Supabase MVP
| Sprint | Focus | Concrete Deliverables |
| --- | --- | --- |
| **Day 1–3** | Foundation & Auth | Flutter project scaffold with Obsidian + Gold `ThemeData`, Supabase Anonymous Login + Google/Phone upgrade path, deploy full Postgres migration (with `crews` & `seasons`). |
| **Day 4–6** | Geohash, Turf Map & Compass AR | `geolocator` + mock-GPS guard, `geohash_7`/`geohash_6` encoder, **Choose Your Turf** topographic trail, **Live Street AR** screen with real magnetometer Compass + Supabase Realtime Presence. |
| **Day 7–10** | 3 Core Micro-Games | Build **Fast Tap**, **Compass Lock**, and **Pass the Bomb** with native Flutter animations, `HapticFeedback`, synthesized SFX, live Realtime Broadcast sync, and safe preset taunts. |
| **Day 11–12** | Async Loop, Crews & Weekly Reset | Area Boss Ghost recording/replay, Crown Decay math, Virtual Traps, **Crews** creation & invite link, Spot/Street/Town/Crew Leaderboards, Sunday reset cron (`pg_cron`). |
| **Day 13–14** | Anti-Cheat, Polish & Street Beta | Deploy `validate-match-score` Edge Function (score + velocity checks), FCM Revenge Push Notifications, Ghost Mode, release APK/TestFlight & run real-world street tests with friends! |

### Phase 2 — Growth & Monetization (Post-Traction)
- **Cosmetic Store (Non-P2W):** Custom Crown finishes, Compass needles, AR ground halo effects, Crew crests.
- **Sponsored Local Spots:** Tea shops, cafes, gaming zones & turf grounds sponsor their `geohash_7` spot with real-world freebies/coupons for the weekly Area Boss.
- **Offline Bluetooth / Wi-Fi Direct Mode:** `nearby_connections` for zero-data college/train party play.
