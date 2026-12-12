# Coin Bounce Roblox

A Roblox game project inspired by a coin-bouncing game I saw in an ad. Built with Luau and vibecoded by ChatGPT as a learning project.

## Current status

This repository is in its early setup stage. The first milestone is a simple arena where coins bounce and award money when they reach a payout zone.

## Roadmap

1. **Core arena** — create the arena and bouncing coins.
2. **Payout system** — award money when a coin reaches the payout zone.
3. **Shop** — let players buy additional coins and pads.
4. **Upgrades and merging** — improve coin values and combine coins.
5. **Polish** — add UI feedback, sounds, animations, and progression.

## Project layout

```
game/
  ReplicatedStorage/
    Config.lua
  ServerScriptService/
docs/
  GAMEPLAY.md
```

## Development

Scripts are written in Luau for Roblox. The server will own important game state, such as coin spawning and player money, so clients cannot simply award themselves cash.

## Licence

This project is released under CC0 1.0 Universal. See [LICENSE](LICENSE).
