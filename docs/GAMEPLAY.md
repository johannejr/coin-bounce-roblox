# Gameplay design

## Core loop

1. Each player receives a separate arena.
2. Coins enter that player's conveyor and travel through their chute.
3. Coins bounce inside the owner's arena and gradually lose energy.
4. Payout pads relaunch coins that settle on them.
5. The owner earns Bouncee Bucks, buys more coins, merges matching coins, and works towards rebirths.

## Per-player arena architecture

The server builds a reusable arena template and clones it for each player.

Each player arena:
- Is tagged with its owner's UserId.
- Has its own conveyor, dispenser, chute, payout pads, and coin folder.
- Is positioned in a circular arrangement around the future central hub.
- Is removed when its owner leaves the server.

Coins are parented to the owner's arena. Payouts, merges, purchases, and rebirth cleanup must validate the arena owner so one player's actions cannot affect another player's progress.

## First playable milestone

- Per-player arena creation and character placement.
- One starter coin per player.
- Personal coin purchase pad and dispenser queue.
- Personal conveyor and chute.
- Personal payout zones and piston pads.
- Server-side money and rebirth validation.
- Persistent player progression.

## Server authority

The server validates coin creation, arena ownership, purchases, payouts, merges, and rebirths. The client may display interfaces and send requests, but it must not decide how much money a player receives or which arena they own.

## Flow

```text
Player joins
    |
    v
Load saved progression
    |
    v
Clone and position private arena
    |
    v
Place player at their arena spawn
    |
    v
Create starter coin in their coin folder
    |
    v
Coins travel, bounce, merge, and earn payouts
    |
    v
Player purchases or rebirths
```

## Validation still required

The code is not yet Studio-tested. Verify character placement, circular arena spacing, independent conveyor/chute motion, payout piston collisions, owner checks, and multiplayer isolation before treating the feature as complete.
