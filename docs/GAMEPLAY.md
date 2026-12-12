# Gameplay design

## Core loop

1. Coins bounce around inside an enclosed arena.
2. A coin bouncing on a payout pad awards money to the player.
3. The player spends money to add coins, buy pads, or merge coins.
4. Upgrades make the arena more productive.
5. The player works toward a money goal to acquire rebirths and it loops back.

## First playable milestone

For the first version, keep the scope small:

- One arena.
- One coin type.
- One payout zone.
- A simple money counter.
- A server-side reward handler.

## Server authority

The server should validate coin creation and money rewards. The client may display the interface and send purchase requests, but it should not decide how much money a player receives.

## Flow

```text
Player joins
    |
    v
Server sets up the arena
    |
    v
Coins bounce around
    |
    v
Coin bounces on payout pad?
    |
    +——— No ———> Keep bouncing
    |
   Yes
    |
    v
Server awards money
    |
    v
Player can buy more coins
```
