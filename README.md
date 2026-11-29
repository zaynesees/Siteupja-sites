# 🌇 Sunset City RP

A life-sim roleplay game for Roblox, set in a modern American city. Get a job, earn money, buy a house, park a nice car out front, and dress the part.

Built with [Rojo](https://rojo.space): the code lives here as files and syncs live into Roblox Studio.

---

## Easiest way to play (no installs)

1. Download **[`build/SunsetCityRP.rbxlx`](build/SunsetCityRP.rbxlx)**: open it on GitHub, then click the **Download raw file** button.
2. Open it in Roblox Studio: double-click the file, or use **File → Open from File**.
3. Press **Play** ▶️

Studio runs on Windows and Mac only, not phones. The place file is rebuilt from `src/` with `python3 tools/build_place.py`.

## Quick start (Rojo, for live-syncing code)

1. **Install the tools** (one time). Install [Aftman](https://github.com/LPGhatguy/aftman), then from this folder run:
   ```bash
   aftman install
   ```
   This installs the pinned versions of Rojo, Selene (linter) and StyLua (formatter).
2. **Install the Rojo Studio plugin**: `rojo plugin install`, or get it from the Creator Store.
3. **Start syncing**:
   ```bash
   rojo serve
   ```
4. In Studio, open a place (a plain **Baseplate** works), click **Rojo → Connect**, then press **Play**.

On an empty baseplate, Studio builds a small test area automatically (house plots, a road with car spawns, and one glowing task pad per job), so every system works straight away. See `src/server/DevWorld.luau`. It never runs on live servers.

> **Testing saves in Studio:** turn on *Game Settings → Security → Enable Studio Access to API Services*. Without it, the game still runs but nothing is saved.

To build a place file without Studio: `rojo build -o SunsetCityRP.rbxlx`

---

## Project layout

```
default.project.json            Rojo map: files → Roblox instances
src/
├── shared/   → ReplicatedStorage.Shared
│   ├── Config/
│   │   ├── Economy.luau          starting cash, autosave, starter car
│   │   ├── Jobs.luau             every job: wages, task pay, team colour, uniform
│   │   ├── Houses.luau           houses + prices
│   │   ├── Vehicles.luau         dealership list + prices
│   │   └── Customization.luau    whitelisted skin tones, clothes, hair, height
│   ├── Net.luau                  every remote, defined in one place (+ rate limiting)
│   └── Format.luau               money formatting, sorted config lists
├── server/   → ServerScriptService.Server
│   ├── init.server.luau          boots services (Init → Start)
│   ├── DevWorld.luau             Studio-only test map
│   └── Services/
│       ├── DataService.luau          load/save profiles, push state to clients
│       ├── MoneyService.luau         cash, bank, leaderboard (the only code that changes money)
│       ├── JobService.luau           clock in/out, wages, task prompts, teams
│       ├── HouseService.luau         plots, buying and placing houses, Go Home
│       ├── VehicleService.luau       buying, spawning and parking cars
│       └── CustomizationService.luau outfits + job uniforms
└── client/   → StarterPlayerScripts.Client
    ├── init.client.luau          boots controllers
    ├── UI/Kit.luau               UI helpers + the sunset colour theme
    └── Controllers/
        ├── StateController.luau        latest state from the server
        ├── NotifyController.luau       toasts + Notify.Request(action, ...)
        ├── MenuController.luau         sidebar + window that panels plug into
        ├── MoneyController.luau        money HUD + Bank panel
        ├── JobController.luau          Jobs panel, hides other jobs' prompts
        ├── HouseController.luau        Houses panel
        ├── VehicleController.luau      Vehicles panel (garage + dealership)
        └── CustomizationController.luau Style panel
```

### How it fits together

```
Client panel button ──Notify.Request("BuyHouse", id)──▶ RemoteFunction (Net)
                                                          │  rate-limited, pcall'd
                                                          ▼
                                           HouseService validates everything
                                           MoneyService:TrySpend(...)
                                           DataService:Push(player)
                                                          │
Client StateController ◀──── StateChanged event ──────────┘
   └─▶ HUD + open panel re-render
```

**The server is the only source of truth.** Clients only ever *ask*. Every handler re-checks ownership, prices and inputs (no NaN, negative or fractional money, and only whitelisted outfit ids), so exploiters can't hand themselves cash or cars.

---

## Building the map

Systems find map pieces by **CollectionService tag**. Add tags with Studio's built-in *Tag Editor* (View → Tags).

| Tag            | Put it on                     | Notes |
|----------------|-------------------------------|-------|
| `HousePlot`    | A flat Part (about 70×1×64)   | The top surface is the build area. The front faces the part's **−Z (LookVector)** side, toward the street. |
| `VehicleSpawn` | A thin Part on the road       | Cars spawn facing its LookVector. Players get the nearest one. |
| `JobTask`      | Any Part                      | Add a **string attribute `JobId`** matching a key in `Config/Jobs.luau` (e.g. `Police`). The server adds the prompt. |

### Adding real models

Placeholders spawn until real models exist. To use your builds:

- **Houses:** put a Model in `ServerStorage.HouseModels` named after the house's `ModelName`. Set its pivot to the bottom-centre, with the front door facing −Z.
- **Vehicles:** put a Model in `ServerStorage.VehicleModels` named after the vehicle's `ModelName`. It needs a `VehicleSeat` and a `PrimaryPart`, and must be unanchored to drive. Any chassis works: your own, or a free chassis kit from the Creator Store. The placeholder cars can be sat in but don't drive.

> Models placed in Studio are saved in your **place file**, not in this repo (Rojo leaves those folders' contents alone). Save the place regularly, or export the models as `.rbxm` into an `assets/` folder and map them in `default.project.json`.

---

## Adding content (no code changes needed)

- **New job:** add an entry to `Config/Jobs.luau` and tag some parts `JobTask` with that `JobId`. A team, a menu card and prompts appear automatically.
- **New house or car:** add an entry to `Config/Houses.luau` or `Config/Vehicles.luau`.
- **New clothes:** add an entry with a real `AssetId` to `Config/Customization.luau`. The current clothing and hair entries are `0` placeholders (**TODO**).
- **New remote:** add its name to `FUNCTIONS` or `EVENTS` in `Shared/Net.luau`, then `Net.Handle(...)` it on the server.

---

## Roadmap ideas

- [ ] Furniture placement inside houses (grid build mode)
- [ ] House door locks + roommates/permissions
- [ ] Phone UI (texting, calling police/EMS, map)
- [ ] Driving chassis + fuel/garage repairs for the Mechanic job
- [ ] Day/night cycle with real sunsets 🌅
- [ ] Swap DataService storage to ProfileStore for session locking before launch
- [ ] Gamepasses (premium cars, VIP houses) via MarketplaceService
