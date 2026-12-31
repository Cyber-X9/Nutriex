<p align="center">
  <img src="https://raw.githubusercontent.com/Cyber-X9/Nutriex/refs/heads/main/assets/C%C3%B3pia%20de%20Nutriex%20Hub_20261230_124010_0000.png" alt="Nutriex Hub — Launch date: January 5, 2027" width="100%" />
</p>

# Nutriex Hub

> **v1.0 Release Schedule:** **January 5, 2027, at 14:20 BRT** (following the QA and bug-fixing cycle from January 2 to January 4).

Modular Roblox script hub engineered for stability, clean architecture, and a straightforward release — featuring a custom UI library (`Nutriex Library`), native hub notifications, and layered integrity checks (`Nutriex Security`) without external UI wrappers.

## Table of Contents

- [Architecture & Loading Flow](#architecture--loading-flow)
- [Release Schedule](#release-schedule)
- [Supported Games](#supported-games)
  - [Brookhaven RP](#brookhaven-rp)
  - [Murder Mystery 2](#murder-mystery-2)
  - [Forsaken](#forsaken)
  - [Doors](#doors)
- [Notes & Disclaimers](#notes--disclaimers)

## Architecture & Loading Flow

### Repository Structure

- `Nutriex/Loader/` — core initialization (`Main.lua`), security layer (`Nutriex Security`), and configuration.
- `Nutriex/Library/` — modular UI library on the `Interface` branch (`Core/`, `Modules/`, `UI/`, and `init.lua`, including component-level initialization).
- `Nutriex/Modules/` — feature modules (including `Settings.lua`).

### Boot Sequence

1. `Loader/Main.lua` validates the execution environment and resolves required modules.
2. `Nutriex Security` verifies integrity before exposing the interface.
3. `Library/init.lua` boots the UI framework, registers components, and attaches active modules.
4. `Nutriex/Scripts`Load the listed game script.

## Release Schedule

| Stage | Window (2026–2027) | Objective |
| :--- | :--- | :--- |
| Holiday break | Dec 31 – Jan 1 | Build freeze / no code changes |
| QA & fixes | Jan 2 – Jan 4 | Executor testing, anti-tamper checks, latency profiling, and final freeze |
| Launch | Jan 5 (14:20 BRT) | Public release on ScriptBlox and RScripts |

## Supported Games

### Brookhaven RP

Built for mobile-friendly controls, native hub notifications, and anti-fling recovery.

- **Target & Combat:** Auto-select nearest player, camera lock (`View Player`), `Goto Player`, `Couch` / `Ball` / `TowTruck` / `Bus` modes, `Fling Player Loop`, `Fling Canoe`, `Glitch Target`, `Fling All` (Ball & Canoe), and 3 *Click Kill Tools*.
- **Audio System:** 100+ built-in presets (`Audio All`, `Loop Audio All`) plus local custom Audio ID save/load (`Nutriex_Audios.json`) targeting players or houses.
- **Protection & Security:** Anti-fling suite covering vehicles, canoes, airport jets, helicopters, and soccer balls (with object restoration on toggle off), `Anti Sit`, `Anti-Lag Tools` (auto-deduplication), `Anti Fling Doors`, and `Anti Fling Block`.
- **Visuals, Animations & RP:** 15 animation packs (including the **Adidas** pack, Ninja, Levitation, Zombie, and Vampire), RGB controls (`House`, `House Text`, `Car`, `Name + Bio`, `Bicycle`, `Radio` with speed tuning), house ban removal, prop clearing/blocking, garage loop, light/horn spam, and `MaxSpeed` / `Turbo`.
- **Extras & Mobility:** 22 teleports (Secret Place, Agency Base, Criminal Area, Isolated Island, Main Bank, Climb Mountain, and more), `FollowCharacter` controls, configurable bomb loop (`10–9000` tools/sec), floating minimize button, `Rejoin`, and `Settings`.

### Murder Mystery 2

- **Visuals & ESP:** `Highlight`, `Box 2D`, distance `Nametag`, and pooled/optimized `Tracers` for Murderer, Sheriff, Innocent, GunDrop, Coins, and Traps (with color customization, coin distance limits, and refresh presets).
- **Target & Combat:** Role detection (Murderer/Sheriff), `View Player`, `Goto Player`, `SkidFling` (target, roles, all), Sheriff tools (`Auto Shoot`, draggable button, prediction lead, `Auto Get Gun Drop`), and combat actions (`Kill All`, `Auto-kill all`, `Kill Nearest`, `Hitbox Expander` + Kill Aura — subject to server validation).
- **Smart Autofarm:** Coin routing with noclip, Murderer `Danger Radius` avoidance, `GunDrop` priority, and route overlays.
- **Security & Movement:** Speed-capped `Anti-Fling`, `Anti-Void`, `Anti-AFK`, `Safe Spot` with marker, `Fly`, `Noclip`, `Infinite Jump`, and `Speed`/`Jump` loops.

### Forsaken

- **Informations & Utilities:** Built-in Discord invite, hub/security/library version readouts, credits, and quick instance `Rejoin`.
- **Stamina:** Infinite stamina, max lock, per-stat overrides (*Max Stamina*, *Gain*, *Loss*, *Sprint Speed*), respawn re-apply, and value restoration.
- **Security:** Client-side `Anti-Kick` (`__namecall`), `Anti 1x1x1x1 Popups`, `Anti Stun`, `Anti Slow`, `Anti Blindness`, `Anti Subspace`, and `Anti Hidden Stats` (with privacy restoration).
- **Visuals & ESP:** *Highlight/Chams*, *Box 2D*, *Nametags* (HP + distance), *Lines* (*Drawing*/*GUI* pooling with configurable refresh), and **Killer Proximity Alert** for Killers, Survivors, Generators, Tools/Items, Gears/Cogs, and Traps (with culling and distance limits).
- **Puzzles (Smart Solver):** Hooks and auto-solvers for **Flow**, **Connect**, **Lock**, and **Gear** (*Smart*, *Safe*, *Fast* modes, auto-submit, hook retry, and tolerance/budget sliders).
- **Aimbot:** Smooth aim with role-aware *Smart Distance*, *Team Check*, *Wall Check*, *Low HP Focus* (weight & threshold), target part/random selection, and *FOV*.
- **Hitbox & Reach:** Contextual attack step, *Team Check*, *Wall Check*, *Face Target*, velocity reset, and reach/stand-off tuning.
- **Map:** Active map detection (`Ingame` / `Lobby`), teleports (Lobby, nearest generator, scanned targets), `Fullbright`, `Disable Fog`, lighting restore, and local visual cleanup.

### Doors

- **Informations:** Discord invite with dynamic player avatar, hub/security/library versions, credits, quick `Rejoin`, and mobile-tuned minimize control.
- **Entities (Alerts, ESP & Anti-Hazards):**
  - Multi-select alerts (including **All**), sound presets, volume control, and test trigger.
  - Entity ESP (*Highlight*, *Box 2D*, distance, *Tracers*) for *Rush*, *Ambush*, *A-60*, *A-120*, *Blitz*, *Dread*, *Drone*, *Eyes*, *Lookman*, *Figure*, *Grumble*, and *Giggle*.
  - Protections: *Anti-Eyes*, *Anti-Lookman*, *Anti-Screech* (hook), *Anti-A90* (hook), *Anti-Giggle*, *Anti-Snare*, *Anti-Seek Arms*, *Anti-Chandelier*, *Anti-Gloombat*, *No Haste Effect*, and *No Shade*.
- **Doors & Loot:** ESP for **Doors** (hiding opened doors), **Keys**, **Items** (fuses, books, breaker pole, levers, and pickup list), and **Coins / Gold** (with value when available), plus independent *Box* and *Lines* overlays with *Drawing/GUI* fallback.
- **Visuals & Move:** `Fullbright` + custom `Ambience`, `No Fog`, `Rush Pathfind Nodes`, custom `FOV`, camera/effect toggles (*No Camera Shake*, *No Look Bob*, *No Hiding Vignette*, *No Timothy Jumpscare*, *No Glitch/Void/Seek Tease*, *No Revive Cutscene*), and movement options (*Custom WalkSpeed*, *Always Jump*, *No Acceleration*, *Speed Bypass*).
- **Auto:** `Auto-Interact` (range multiplier, cooldown, filters including *Use Lockpick*, *Ignore Light Sources*, *Ignore Evil Candy*) plus *Auto-Solve Padlock (Room 50)*, *Auto-Solve Anchors (The Nest)*, *Auto-Push Minecarts*, and *Auto-Eat Safe Candy*.

## Notes & Disclaimers

- Server-authoritative mechanics (such as combat/hit validation) vary by place and update.
- Use responsibly and expect post-patch adjustments during the QA window.
