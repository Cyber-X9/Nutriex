<p align="center">
  <img src="https://raw.githubusercontent.com/Cyber-X9/Nutriex/refs/heads/main/assets/C%C3%B3pia%20de%20Nutriex%20Hub_20261230_124010_0000.png" alt="Nutriex Hub — Launch date: January 5, 2027" width="100%" />
</p>

# Nutriex Hub

Official launch scheduled for **January 5, 2027, at 14:20 BRT** (following the testing and bug-fixing cycle from January 2 to January 4). Focused on stability, clean architecture, and a straightforward release without artificial hype.

## Repository Structure

* `Nutriex/Loader/` — core initialization (`Main.lua`), security layer (`Nutriex Security`), and configuration
* `Nutriex/Library/` — UI library under development on the `Interface` branch (`Core/`, `Modules/`, `UI/`, and `init.lua`)
* `Nutriex/Modules/` — feature modules (including `Settings.lua`)

## Loading Flow (Template)

1. `Loader/Main.lua` validates the environment and fetches the required modules.
2. `Nutriex Security` checks integrity before exposing the interface.
3. `Library/init.lua` builds the UI and attaches the active modules.

## Status & Schedule

| Stage | Window | Goal |
| :--- | :--- | :--- |
| Holiday break | Dec 31, 2026 – Jan 1, 2027 | No code changes |
| QA & fixes | Jan 2, 2027 – Jan 4, 2027 | Executor testing, anti-tamper checks, and build freeze |
| Launch | Jan 5, 2027 (14:20 BRT) | Release on ScriptBlox and RScripts |

# 🔥 Launch Highlights (v1.0)

**Brookhaven RP**
After weeks of development and polish, **Nutriex Hub v1.0** is officially ready for launch! Built with a clean, mobile-friendly interface, WindUI notifications, and full anti-fling protection.

---

### 🎯 Target & Combat
* **Smart Targeting:** Auto-select nearest player, lock camera (`View Player`), and instant `Goto Player`.
* **Multiple Methods:** `Couch`, `Ball`, `TowTruck`, and `Bus` kill/fling modes + `Fling Player Loop`.
* **Specials & Tools:** `Fling Canoe`, `Glitch Target`, `Fling All` (Ball & Canoe), and 3 mobile-friendly *Click Kill Tools*.

### 🔊 Audio System
* **100+ Built-in Presets:** Memes, jumpscares, and SFX ready for `Audio All` or `Loop Audio All`.
* **Custom Save/Load:** Save your own Roblox Audio IDs locally (`Nutriex_Audios.json`) and send them to any **Player** or **House**.

### 🛡️ Protection & Security
* **Full Anti-Fling Suite:** Protects against Vehicles, Canoes, Airport Jets, Helicopters, and Soccer Balls — automatically restoring objects when toggled off.
* **Extra Defense:** `Anti Sit`, `Anti-Lag Tools` (auto-deduplication), `Anti Fling Doors`, and `Anti Fling Block`.

### 🎨 Visuals, Animations & RP
* **15 Animation Packs:** Including the full special **Adidas** pack, Ninja, Levitation, Zombie, Vampire, and more.
* **RGB Everywhere:** `House RGB`, `House Text RGB`, `Car RGB`, `Name + Bio RGB`, `Bicycle RGB`, and `Radio RGB` with adjustable speed.
* **House & Vehicle Control:** Remove all house bans, clear/block props, loop garage door, spam lights/horn, and modify `MaxSpeed` & `Turbo`.

### ⚡ Extras & Mobility
* **22 Teleports:** Instant access to Secret Place, Agency Base, Criminal Area, Isolated Island, Main Bank, Climb Mountain, and more.
* **Child Control:** Spawn, send, return, and spectate `FollowCharacter` on any player.
* **Lag Server:** Configurable Bomb loop (`10–9000` tools/sec).
* **Mobile Ready:** Floating minimize button + built-in `Rejoin` and `Settings` tab.

### 🔪 Launch Highlights (Murder Mystery 2)

* **Visuals & ESP**
  * ESP for **Murderer, Sheriff, Innocent, GunDrop, Coins, and Traps** (`Highlight`, `Box 2D`, `Nametag` with distance, and optimized `Tracers`).
  * Customizable colors, coin distance limits, and tracer refresh presets.
* **Target & Combat**
  * Fast detection for **Murderer** and **Sheriff**, `View Player`, `Goto Player`, and **SkidFling** (target, roles, and all).
  * **Sheriff** tools (`Auto Shoot`, draggable floating button, prediction lead, and `Auto Get Gun Drop`).
  * **Combat** actions (`Kill All`, `Auto-kill all`, `Kill Nearest`, `Hitbox Expander` + Kill Aura — subject to server validation).
* **Smart Autofarm**
  * Coin collection with noclip, Murderer avoidance (`Danger Radius`), `GunDrop` priority, and route visuals.
* **Security & Movement**
  * `Anti-Fling` (with speed cap), `Anti-Void`, `Anti-AFK`, `Safe Spot` with marker, `Fly`, `Noclip`, `Infinite Jump`, and `Speed`/`Jump` loops.

### ✨ Launch Highlights (Forsaken)

* **Informations & Utilities**
  * Built-in Discord invite, hub/security/library version readouts, credits, and quick **Rejoin** in the current instance.
* **Stamina**
  * **Infinite Stamina**, max lock, individual overrides for *Max Stamina*, *Gain*, *Loss*, and *Sprint Speed*, plus auto re-apply on respawn and original value restoration.
* **Security**
  * **Anti-Kick** (client-side via `__namecall`), **Anti 1x1x1x1 Popups**, **Anti Stun**, **Anti Slow**, **Anti Blindness**, **Anti Subspace**, and **Anti Hidden Stats** (with privacy restoration).
* **Visuals & ESP**
  * ESP for **Killers, Survivors, Generators, Tools/Items, Gears/Cogs, and Traps** with *Highlight/Chams*, *Box 2D*, *Nametags* (HP + distance), *Lines* (*Drawing*/*GUI* with pooling and configurable refresh), and **Killer Proximity Alert**.
  * Customizable colors, tracer origin presets, distance limits, and culling for steady FPS.
* **Puzzles (Smart Solver)**
  * Hooks and auto-solving for **Flow**, **Connect**, **Lock**, and **Gear**, featuring *Smart*, *Safe*, and *Fast* modes, auto-submit, hook retry, and tolerance/budget sliders.
* **Aimbot**
  * Smooth aim with *Smart Distance* (by role), *Team Check*, *Wall Check*, *Low HP Focus* (with weight and HP threshold), body-part or random selection, and *FOV*.
* **Hitbox & Reach**
  * Contextual step on attack abilities, *Team Check*, *Wall Check*, *Face Target*, velocity reset, and fine-tuned reach/stand-off.
* **Map**
  * Active map detection (`Ingame` / `Lobby`), teleports to **Lobby**, **nearest generator**, or scanned targets, **Fullbright**, **Disable Fog**, lighting restoration, and local visual cleanup.

### ✨ Launch Highlights (Doors)

* **Informations**
  * Built-in Discord invite with dynamic player avatar, hub/security/library versions, credits, and quick **Rejoin** in the current instance.
  * Minimize button tuned for mobile users.
* **Entities (Alerts, ESP & Anti-Hazards)**
  * **Configurable alerts** with multi-select (including **All**), sound presets, volume control, and a test button.
  * **Entity ESP** (*Highlight*, *Box 2D*, distance, and *Tracers*) for *Rush*, *Ambush*, *A-60*, *A-120*, *Blitz*, *Dread*, *Drone*, *Eyes*, *Lookman*, *Figure*, *Grumble*, and *Giggle*.
  * **Protections & Anti-Hazards:** *Anti-Eyes*, *Anti-Lookman*, *Anti-Screech* (hook), *Anti-A90* (hook), *Anti-Giggle*, *Anti-Snare*, *Anti-Seek Arms*, *Anti-Chandelier*, *Anti-Gloombat*, *No Haste Effect*, and *No Shade*.
* **Doors & Loot**
  * Dedicated ESP for **Doors** (hiding already opened doors), **Keys**, **Items** (broad pickup list, fuses, books, breaker pole, levers), and **Coins / Gold** (with value when available).
  * Independent visual overlays (**ESP Box** and **ESP Lines**) with *Drawing/GUI* fallback.
* **Visuals & Move**
  * **Lighting & camera:** *Fullbright* with customizable *Ambience* color, *No Fog*, *Rush Pathfind Nodes* visibility, *Custom FOV*, *No Camera Shake*, *No Look Bob*, and *No Hiding Vignette*.
  * **Effect & cutscene removal:** *No Timothy Jumpscare*, *No Glitch Effect*, *No Void Effect*, *No Seek Tease Effect*, and *No Revive Cutscene*.
  * **Movement:** *Custom WalkSpeed* (with climb/speed boosts), *Always Jump*, *No Acceleration*, and *Speed Bypass (Collision)*.
* **Auto**
  * **Auto-Interact** with range multiplier, per-prompt cooldown, and filters (*Use Lockpick* on doors/other, *Ignore Light Sources*, *Ignore Evil Candy*).
  * **Route & puzzle automations:** *Auto-Solve Padlock (Room 50)* via clue/icon reading, *Auto-Solve Anchors (The Nest)* with offset calculation, *Auto-Push Minecarts*, and *Auto-Eat Safe Candy*.
    
