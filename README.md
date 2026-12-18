# Coin Bounce Roblox

A Roblox coin-bouncing game inspired by a game seen in an ad. Built with **Luau** as a hands-on learning project.

The project is being developed incrementally, with server-side scripts handling important gameplay and progression systems.

## Current status

Coin Bounce is an early gameplay-systems prototype. Core systems and the first per-player arena architecture have been added to the repository, but the project is **not yet tested in Roblox Studio** and is not ready for release.

### Implemented in code

- **Per-player arena provisioning** — the completed arena template is cloned for each player and placed around the hub area in expandable circular rings.
- **Arena ownership and entrance identity** — each arena records its owner's UserId and name, has a rectangular front entrance, displays the owner's @username above it, and shows the owner's Roblox headshot beside it.
- **Persistent arena permissions** — owners open a permission manager from a physical entrance prompt and independently grant Enter, base upgrades, rebirth upgrades, Rebirth, and Toggle Automation permissions to individual UserIds.
- **Visitor entry checks** — visitors without Enter permission are redirected outside the entrance zone.
- **Upgrade permissions and cost sharing** — Buy Coins and Conveyor Speed use `UpgradeBase`; Auto Dispensing Speed and Instant Dispense Chance use `UpgradeRebirth`. Permitted visitors buying coins pay 1% while the arena owner pays 99%; both balances are checked before charging.
- **Separate coin folders** — each player's coins are stored inside that player's arena.
- **Player spawning** — players are moved to the spawn point inside their own arena.
- **Coin creation and appearance** — coins have 25 visual tiers, from Bronze through Cosmic, Celestial, Nebula, Pulsar, Quasar, Supernova, Galaxy, Void, Astral, Eternal, and Singularity. Each tier has its own metallic colour and progressively larger dimensions. Levels 16+ emit coloured sparkles; Levels 20+ also glow; Levels 23+ leave a short coloured trail. The original five tiers are unchanged. Level 25 reaches a 5.60-stud diameter; levels above 25 use the Level 25 appearance cap.
- **Coin physics** — coins bounce with energy loss so they can eventually settle.
- **Coin merging** — eligible coins merge only inside the same player's arena and must have the same owner and level.
- **Payout zones** — each arena has its own payout detectors and physical payout pads.
- **Payout pistons** — when a coin settles on a payout pad, only the pad or pads touching it retract and snap forward to relaunch it.
- **Conveyor** — each arena has its own belt and guide rails, with independent coin movement.
- **Shared Conveyor Speed upgrades** — a separate shared stat starts at 5 studs/s, adds 1 stud/s per purchase, and caps at 38 studs/s (33 upgrades). The first upgrade costs ƀ100,000; each next cost is multiplied by 1.8. The upgrade uses `UpgradeBase`, supports the existing visitor 1% / owner 99% cost split, and applies the same speed to all belt parts in an arena.
- **Major 1: Coin Acceleration Zone** — unlocks after the first Conveyor Speed purchase and costs ƀ250,000. Its transparent red zone starts at 8 studs long and adds 2 studs/s while coins are inside. Five minor upgrades each add 1 stud/s and 2 studs of zone length; the first costs ƀ400,000 and later costs multiply by 1.8. Ownership and minor level are saved.
- **Major 2: Second Conveyor Lane** — unlocks after all five Major 1 minor upgrades and costs ƀ5,500,000. Adds a parallel second belt with its own guide rails. Both lanes share the same speed. Five minor upgrades add 1 stud/s to both lanes; the first costs ƀ6,400,000 and later costs multiply by 1.8. Major 1 acceleration zones are also created over both lanes.
- **Major 3: Capacity Increase** — unlocks after all five Major 2 minor upgrades and costs ƀ70,000,000. Five minor upgrades each widen both conveyor belts by 0.5 studs, from 3.9 to 6.4 studs per belt; the first costs ƀ80,000,000 and later costs multiply by 1.8. Guide rails, lane spacing, and acceleration-zone widths are adjusted with the belts. Ownership and minor level are saved.
- **Arena Expansion** — a standalone `UpgradeBase` purchase costing ƀ50,000,000 initially, with each next purchase costing 1.5× more. Each purchase scales the arena, conveyors, chute, guide rails, acceleration zones, and payout pads by up to 15%, with a hard cap of 100× the original size at expansion level 33. The final purchase clamps exactly to 100×. Expansion levels are saved; coins and Coin Level Upgrader station dimensions remain unchanged. Arena spacing dynamically adjusts to prevent expanded arenas from overlapping.
- **Maximum-size arena spacing** — each slot is reserved using the actual template bounding-box corners, expanded to the 100× maximum, plus a 100-stud safety gap. Twelve arenas fit around each ring; ring radius and later ring spacing are calculated from that reserved footprint, so growing arenas do not clip into neighbouring tycoons.
- **Arena teleporters** — the central hub teleporter opens a live list of available player arenas. Each arena has a return-to-hub portal. Server-side checks validate destinations and apply a short cooldown.
- **Public Server Selector** — a second hub pad lists every registered public server in the same place, including full servers, with live-ish player counts out of 12. Full and current servers remain visible but cannot be selected. Players can refresh the list and request a transfer to another server. Servers publish their counts to a MemoryStore sorted map every 20 seconds; inactive records expire after 65 seconds.
- **Central hub speed pads** — six free pads set the player's permanent WalkSpeed to 16, 24, 32, 48, 64, or 100 studs/s. Touching another pad replaces the previous selection; the selected speed is saved and restored after respawn/rejoining.
- **Arena camera controls** — `F` toggles an orbit camera centred on the player's own arena and keeps the full arena framed; mouse drag rotates and the scroll wheel zooms out. `G` toggles independent freecam with WASD, vertical movement, right-mouse look, mobile movement buttons, and a 10–500 speed slider. `R` returns to the player camera.
- **Major 4: Coin Level Upgrader** — unlocks after all five Major 3 minor upgrades and costs ƀ950,000,000. Coins passing the first upgrader have a 20% chance to gain one level. Minor 4.1 raises the chance to 25%, 4.2 raises the successful gain to +2 levels, 4.3 raises the chance to 30%, 4.4 raises the gain to +3 levels, and 4.5 adds a second upgrader stage. One 30% roll controls both stages, so a successful coin receives both +3 level gains. The stations work on both conveyor lanes; ownership and minor level are saved.
- **Dispenser and queue** — each player has a separate purchase pad and dispenser queue; coins wait if that player's outlet is occupied.
- **Chute** — each arena has its own enclosed sloped chute, with gradual coin rotation and an inward exit boost.
- **Coin shop logic** — supports GUI and physical-pad purchases in the player's own arena or a permitted visitor's arena. Visitor purchases require `UpgradeBase` and use the 1% / 99% cost split.
- **Rebirth logic** — validates rebirth requirements, awards a rebirth bonus, updates the rebirth boost, and removes only the requesting player's coins.
- **Player data saving** — saves and loads Bouncee Bucks (stored internally as `Money`), rebirth count, the Auto Dispensing unlock, dispensing-speed upgrade level, shared Conveyor Speed upgrade level, and Major 1/Major 2 ownership and minor levels.
- **Basic player HUD** — displays the live balance, rebirth count, and coin boost; includes mobile-friendly coin purchase, rebirth, Auto Dispensing, dispensing-speed, instant-chance, and shared Conveyor Speed controls.
- **Purchase feedback** — shows green success, red failure, or amber queued messages above the GUI purchase button or the player's physical purchase pad. Queued purchases receive a success message when their coin is eventually spawned.
- **Auto Dispensing** — unlocks at 5 rebirths, can be toggled on/off, and automatically purchases coins through the same per-player queue. It stops when the player cannot afford the next coin.
- **Dispensing-speed upgrades** — 20 levels with a curved progression from 6–7 seconds down to 0.5–1.5 seconds. The interval is random within the current level's range.
- **Instant Dispense Chance** — a one-time ƀ500T upgrade giving a 5% chance to dispense one extra coin immediately after a normal automatic purchase.

> **Testing note:** These systems have been written to the repository, but their behaviour and physical interactions still need to be verified in Roblox Studio. DataStore testing requires a published experience and Studio API access enabled.

## Gameplay flow

```text
Player joins
    |
    v
Server loads player data
    |
    v
Server clones a private arena
    |
    v
Player receives a starter coin
    |
    v
Purchase more coins
    |
    v
Personal dispenser queue
    |
    v
Personal conveyor transports coins
    |
    v
Personal chute rotates coins upright
    |
    v
Coins bounce and lose energy
    |
    v
Personal payout pads relaunch stopped coins
    |
    v
Earn Bouncee Bucks and merge eligible coins
    |
    v
Buy more coins or rebirth
```

## Player data

Player progression uses the Roblox DataStore `CoinBounce_PlayerData_v1`. Arena permissions are stored separately in `CoinBounce_ArenaPermissions_v1`, keyed by arena owner UserId.

It currently stores:

| Field | Stored data |
|---|---|
| `Money` | Current Bouncee Bucks balance |
| `Rebirths` | Rebirth count |
| `AutoDispensingUnlocked` | Whether the permanent unlock has been earned |
| `DispenseSpeedLevel` | Current dispensing-speed upgrade level (0–20) |
| `InstantDispenseChanceUnlocked` | Whether the permanent 5% instant-extra-coin upgrade is owned |
| `ConveyorSpeedLevel` | Shared Conveyor Speed upgrade level (0–33) |
| `Major1Owned` | Whether the Coin Acceleration Zone is unlocked and purchased |
| `Major1MinorLevel` | Coin Acceleration Zone minor upgrade level (0–5) |
| `Major2Owned` | Whether the second conveyor lane is unlocked |
| `Major2MinorLevel` | Shared conveyor speed bonus from Major 2 (0–5) |
| `Major3Owned` | Whether Capacity Increase is unlocked |
| `Major3MinorLevel` | Conveyor width upgrade level (0–5) |
| `Major4Owned` | Whether Coin Level Upgrader is unlocked |
| `Major4MinorLevel` | Coin Level Upgrader minor level (0–5) |
| `ArenaExpansionLevel` | Number of arena expansion purchases (0–33; capped at 100×) |
| `SelectedWalkSpeed` | Current centre-hub speed-pad selection (16, 24, 32, 48, 64, or 100) |

The rebirth boost is recalculated from the saved rebirth count when data loads. The current script attempts to load and save data up to three times and autosaves approximately every 60 seconds.

**Important:** lifetime earnings, highest individual coin value, coin inventory, and other future progression are not currently included in the saved data structure.

## Per-player arena architecture

The server builds one arena template, then clones it for each player. Each clone is stored under `workspace.PlayerArenas` and has an `OwnerUserId` attribute.

Each arena contains its own:
- Conveyor, dispenser, and chute.
- Payout detectors and physical payout pads.
- `Coins` folder.
- Physical coin purchase pad.

The arena clones are arranged around the centre in circular rings. This is an initial layout for the future central hub; hub paths, decorations, and leaderboards are not implemented yet.

## Roadmap

1. **Studio validation** — test arena provisioning, character placement, spawning, conveyor movement, chute alignment, coin physics, payout pistons, merging, and DataStore persistence.
2. **Multiplayer isolation** — verify that purchases, payouts, merging, and rebirths cannot affect another player's arena.
3. **Player interfaces** — balance, purchase, rebirth, Auto Dispensing toggle, and dispensing upgrade controls are in the HUD.
4. **Progression** — tune Auto Dispensing and dispensing/conveyor speed upgrades after Studio testing.
5. **Central hub** — speed selector pads are implemented; add the coin fountain, paths, and global leaderboards.
6. **Arena access** — implement public/private controls, visitor permissions, and the gentle privacy pusher.
7. **Polish** — improve visuals, animations, sounds, feedback, and overall balance.

## Project layout

```text
game/
  ReplicatedStorage/
    Config.lua
    ArenaExpansionUtil.lua
    CoinColors.lua
    CoinFactory.lua
  ServerScriptService/
    ArenaBuilder.server.lua
    HubBuilder.server.lua
    ArenaProvisioner.server.lua
    ArenaTeleporters.server.lua
    ArenaExpansion.server.lua
    ChuteBuilder.server.lua
    CoinMerge.server.lua
    CoinPhysics.server.lua
    AutoDispensing.server.lua
    CoinShop.server.lua
    CoinSpawner.server.lua
    ConveyorBuilder.server.lua
    ConveyorMotion.server.lua
    ConveyorSpeedUpgrade.server.lua
    Major1Upgrade.server.lua
    Major2Upgrade.server.lua
    Major3Upgrade.server.lua
    Major4Upgrade.server.lua
    DispenserBuilder.server.lua
    PayoutSystem.server.lua
    PlayerData.server.lua
    RebirthSystem.server.lua
  StarterPlayer/
    StarterPlayerScripts/
      CoinBounceHUD.client.lua
      Major1UpgradeHUD.client.lua
      Major2UpgradeHUD.client.lua
      Major3UpgradeHUD.client.lua
      Major4UpgradeHUD.client.lua
      ArenaExpansionHUD.client.lua
      ArenaCamera.client.lua
      ArenaTeleporter.client.lua
      ServerSelector.client.lua
docs/
  GAMEPLAY.md
```

## Development

Scripts are written in **Luau** for Roblox. Important game state—such as purchases, coin spawning, payouts, rebirths, and saved progression—is intended to be controlled by the server.

For DataStore testing:
1. Publish the experience from Roblox Studio.
2. In Studio, enable **Game Settings → Security → Enable Studio Access to API Services** for a test environment. The public Server Selector also needs MemoryStore access in a published experience; Studio API access is needed to test it.
3. Test with a separate test experience where possible; avoid experimenting with valuable live player data.

## Licence

This project is released under **CC0 1.0 Universal**. See [LICENSE](LICENSE).
