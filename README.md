# NEEDLE CREW: Find The Needle co-op mod

Online co-op for [Find The Needle](https://store.steampowered.com/app/5160800/Find_The_Needle/)
(full game) over Steam, up to 8 players: same haystack, same factory, shared money.

**A fork of [NEEDLE PARTY](https://github.com/Luna7070/needle-party) by Luna and Lolfa**, which
does all the hard sync work. NEEDLE CREW changes two things:

- **No telemetry.** The anonymous log upload to Discord is removed. The only network use besides
  playing is the update check against this repo's releases.
- **Guest backups.** Only the host saves. Guests now keep a copy of the shared world every 5
  minutes and when the host leaves, in `%APPDATA%\Godot\app_userdata\FindTheNeedle\crew_backups\`.

NEEDLE CREW and NEEDLE PARTY cannot join each other's games. Everyone needs the same version.

## Status

QA: see [docs/QA.md](docs/QA.md). To continue a backup: F9, gear, **RESTORE NEWEST CO-OP BACKUP**.
It is written as a new save (never over an existing one); load it with LOAD GAME and host.

## Install

1. Download the zip from [Releases](../../releases/latest).
2. Close the game, unzip, run **`install.bat`** (replaces NEEDLE PARTY if installed; keeps a backup).
3. Start the game from Steam, then **NEEDLE CREW** in the main menu.

Keys, playing and troubleshooting: see [docs/README.txt](docs/README.txt).

## Credits

NEEDLE CREW by HyperVize. NEEDLE PARTY by Luna and Lolfa (MIT), based on [AleDev11's co-op mod](https://github.com/AleDev11/FindTheNeedle-Coop-Mod)
(MIT), with ideas from xRangerDE's *Multiplayer Enhanced* (MIT). Farmer model by Quaternius (CC0).
Unofficial mod, not affiliated with FindTheNeedleDev. MIT licence, see [LICENSE](LICENSE).
