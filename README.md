# Coin Bounce Roblox

A Roblox coin-bouncing game inspired by a game seen in an ad. Built with **Luau** as a hands-on learning project.

The project is being developed incrementally, with server-side scripts handling important gameplay and progression systems.

## Current status

Coin Bounce is an early playable-systems prototype. Several core systems have been implemented in code, but the full game is **not yet tested in Roblox Studio** and is not ready for release.

### Implemented in code

- **Coin creation and appearance** — coins are created with tier-based sizing and metallic colours.
- **Coin physics** — coins bounce with energy loss so they can eventually settle.
- **Coin merging** — eligible coins belonging to the same player and having the same level can merge.
- **Payout zones** — coins touching payout detectors award money, with a payout cooldown.
- **Payout pistons** — when a coin settles on a payout pad, the pad or pads touching it retract and snap forward to relaunch it through physical movement.
- **Conveyor** — a belt with guide rails transports coins towards the arena.
- **Dispenser and queue** — purchased coins are queued and dispensing pauses while the outlet is occupied.
- **Chute** — an enclosed sloped chute is scripted to rotate coins from flat to upright as they enter the arena.
- **Coin shop logic** — supports purchase requests from a screen-button RemoteEvent and a physical purchase pad.
- **Rebirth logic** — validates rebirth requirements, awards a rebirth bonus, updates the rebirth boost, and removes only the rebirthing player's coins.
- **Player data saving** — saves and loads Bouncee Bucks (stored internally as `Money`), rebirth count, the Auto Dispensing unlock, and dispensing-speed upgrade level.

> **Testing note:** These systems have been written to the repository, but their behaviour and physical interactions still need to be verified in Roblox Studio. DataStore testing requires a published experience and Studio API access enabled.

## Gameplay flow

```text
Purchase a coin
    |
    v
Coin enters the dispenser queue
    |
    v
Conveyor transports the coin
    |
    v
Chute rotates the coin upright
    |
    v
Coin enters the arena and bounces
    |
    +----> Coin loses energy and settles
    |              |
    |              v
    |       Touching payout pad(s)?
    |              |
    |              v
    |       Pad(s) retract and snap forward
    |              |
    |              v
    |       Physical pad movement relaunches coin
    |              |
    +--------------+
    |
    v
Payouts build the player's money
    |
    +----> Merge eligible coins
    |
    +----> Buy more coins or rebirth
```

## Player data

The server-side data system uses the Roblox DataStore named `CoinBounce_PlayerData_v1`.

It currently stores:

| Field | Stored data |
|---|---|
| `Money` | Current Bouncee Bucks balance |
| `Rebirths` | Rebirth count |
| `AutoDispensingUnlocked` | Whether the permanent unlock has been earned |
| `DispenseSpeedLevel` | Current dispensing-speed upgrade level |

The rebirth boost is recalculated from the saved rebirth count when data loads. The current script attempts to load and save data up to three times and autosaves approximately every 60 seconds.

**Important:** lifetime earnings, highest individual coin value, coin inventory, and other future progression are not currently included in the saved data structure.

## Roadmap

1. **Studio validation** — test spawning, conveyor movement, chute alignment, coin physics, payout pistons, merging, and DataStore persistence.
2. **Multiplayer arenas** — give each player a separate arena and ensure coins and purchases are isolated correctly.
3. **Player interfaces** — build shop, rebirth, upgrade, and settings interfaces.
4. **Progression** — finish Auto Dispensing and dispensing/conveyor speed upgrades.
5. **Central hub** — add the coin fountain and global leaderboards.
6. **Polish** — improve visuals, animations, sounds, feedback, and overall balance.

## Project layout

```text
game/
  ReplicatedStorage/
    Config.lua
    CoinColors.lua
    CoinFactory.lua
  ServerScriptService/
    ArenaBuilder.server.lua
    ChuteBuilder.server.lua
    CoinMerge.server.lua
    CoinPhysics.server.lua
    CoinShop.server.lua
    CoinSpawner.server.lua
    ConveyorBuilder.server.lua
    ConveyorMotion.server.lua
    DispenserBuilder.server.lua
    PayoutSystem.server.lua
    PlayerData.server.lua
    RebirthSystem.server.lua
docs/
  GAMEPLAY.md
```

## Development

Scripts are written in **Luau** for Roblox. Important game state—such as purchases, coin spawning, payouts, rebirths, and saved progression—is intended to be controlled by the server.

For DataStore testing:
1. Publish the experience from Roblox Studio.
2. In Studio, enable **Game Settings → Security → Enable Studio Access to API Services** for a test environment.
3. Test with a separate test experience where possible; avoid experimenting with valuable live player data.

## Licence

This project is released under **CC0 1.0 Universal**. See [LICENSE](LICENSE).
