# Handoff: NEEDLE CREW, open bugs (2026-12-06)

Read this first, then `docs/QA.md`, `CHANGELOG.md` and `dev/README.md`.

## What this is

NEEDLE CREW is a co-op mod for **Find The Needle** (Steam app 5160800, full game, Godot 4.7.2
custom build). It is a fork of **NEEDLE PARTY 1.3.1** by Luna and Lolfa (MIT). The upstream repo
`Luna7070/needle-party` was **archived on 2026-12-04**: no PRs or issues possible there.

- Repo: `github.com/Xerionty/needle-crew` (owner: Xerionty, Steam name HyperVize). Branch `main` =
  released code (1.0.2). Branch `guest-backups` = the backup feature on top of 1.3.1, kept for
  anyone continuing NEEDLE PARTY.
- Directory write-up: draft PR #470 on `cranebeaker/coop-anything` (branch `game/find-the-needle`
  of `Xerionty/coop-anything`). That repo's `AGENTS.md` rules apply.
- Current version 1.0.3 (guest belt hay fix; 1.0.2 before it): no telemetry, guest backups + restore, start playing from the panel
  (CONTINUE / LOAD GAME / NEW GAME after CREATE GAME), lobby card in the main menu, player list
  bottom right in the world, installer banner "made by HyperVize".

## Owner's rules

- **No Claude/AI signature anywhere public**: no `Co-Authored-By`, no session links, no
  "generated with" lines in commits, PRs or release notes. Commit as
  `Xerionty <Xerionty@users.noreply.github.com>`.
- Never touch the real install (`D:\SteamLibrary\steamapps\common\Find The Needle`) or real saves.
  Work in the test copy. Ask before installing, publishing or using accounts.
- A runtime API dump of the game contains its save key and service keys: never commit one.

## Test setup on the owner's PC (`D:\FTN-coop-test`)

- `game\`: copy of the install, now **EA V19.17** (synced 2026-12-06), with `steam_appid.txt`
  (5160800) so it starts itself, NEEDLE CREW 1.0.2 in `mods\needle_party\`, and the
  `[autoload] MPMod=...` line in `override.cfg`.
- Every test copy runs with its own `APPDATA` set by a .bat, so `user://` never points at real saves:
  - `run_duo.bat` starts `run_duo_host.bat` + `run_duo_guest.bat` (APPDATA `duo_appdata_host|guest`,
    `MP_SELFTEST=host|guest`, `MP_SYNC=duo_sync`).
  - `probe.bat`: one copy, `MP_PROBE=1`, APPDATA `appdata_probe` (dump in
    `appdata_probe\Godot\app_userdata\FindTheNeedle\mp_probe_dump.txt`; the V19.16 one is kept as
    `mp_probe_dump_v19_16.txt`).
  - `run_test.bat`: older, for `appdata_host|guest` + `sync`.
- Whatever dev script should run goes into `game\mods\needle_party\mp_selftest.gd` (the mod loads
  it when `MP_SELFTEST` is set). Dev scripts live in this repo's `dev/` (and copies in `kit\`).
- A save with a real factory is in `save_in\slot_0.dat` (owner-provided copy). Tests that need a
  save copy it to `duo_appdata_*\Godot\app_userdata\FindTheNeedle\saves\slot_1.dat`.
- `rm` in the test folder is not allowed from the device shell: move old results to `runs\` instead.
- First start of a fresh APPDATA on a new game build compiles shaders for minutes; a guest can time
  out on its first join. Run once to warm the cache, or reuse an APPDATA folder.
- Explorer access by computer use is click-only; double-click the .bat files. The game windows are
  fullscreen on the primary monitor. **Check the owner is not playing before starting copies.**
- Parse check without the game: Godot 4.7.2 Linux headless `--check-only --script`; compare the
  error set with upstream's, since the game's autoloads (SaveManager, GameState, Loading, Audio,
  Cfg, ...) are unknown outside the game. Warning "inferred from a Variant" counts as an error there.

## Bug 1 (gameplay): a guest's hay on a belt vanished: FIXED (branch `fix/guest-belt-hay`)

Found with `dev/mp_belttest.gd` (4 rounds: guest drops 15 straws with the host 28 m away,
with the host 5 m away, the host drops 15, the guest drops 15 with its belt replay off; each
side logs its own stand's sales and the shared hay_sold). Results of the runs are in
`D:\FTN-coop-test\runs\belt*`.

- A guest's straw is only tracked within `RANGE` (26 m) of another player; untracked ones were
  never handed over at all.
- Tracked ones: the guest's belt only mirrors the host's, so `strand_load()` never rose (it is
  also a fraction, 0.2258, which `int()` made 0) and every straw was deleted.
- Fix (`mp_strands.gd`): the guest listens to every belt's `caught` (`BeltPath._live`); a caught
  straw (tracked or not) is handed to the host (`_rx_straw_board`) as it leaves the tree, and the
  guest's own row of it is taken off a frame later. Taking the row off at the catch made the belt
  catch the straw again and again (15 straws became 148 boards): never do that.
- Second bug found on the way (older than this): the guest's own stand now and then sold hay that
  reached it (its own rows, and the host's replayed rows too), and the money went to the host as
  more money: paid twice. Fix (`mp_machines.gd`, `_on_guest_stand_sold`): a hay sale at a
  guest's stand is taken back at once (money, money_earned, hay_sold, market noted).
- Two clean runs in a row after the fix: shared hay_sold equal to the host stand's sales in
  every round, no script errors.
- Still open: the guest's market sometimes echoes the host's sales back as `market_sale` (about
  once per run; prices only, not money). The guest's stand still plays its own sale effect for a
  taken-back sale (visual only).

## Bug 2 (cosmetic): the sell stand on a guest

**Seen** (owner's screenshots, fresh game, Day 0, V19.17): on the host the stand's hay sack sits on
the scale and the "TODAY'S PRICES" board shows "LOOSE HAY $0.0278 A STRAND". On the guest there is
no sack and the board still says "SELL SOMETHING". Selling works.

**Known:** `HaySellingStand` grows/fills its sack per sale (`_earn_notch(strands)`,
`_grow_sack`, `_set_sack_fill`, `_sack_fill`, `_notches`, `_launch_sack`). The board is
`_buyers_board` (a "BuyersBoard" Node3D; `_price_board` is null); its text comes from the `Buyers`
market (`loose_sold()`, `known()`, `to_dict/from_dict`). The mod sends stand fields `_combo` and a
made-up `_sale` (`mp_machines.gd`, `_watch_sales`, `_apply_stand`), which replay the celebration
on a guest. It does not replay sack growth or refresh the board. `mp_machines.gd` also pins host
poses onto stand parts on a guest every frame (`_hold_pins`, `_moved_here`), which may hold the
guest's sack.

**Not known:** why the guest's sack and board stay unchanged even though the guest itself sold.
Possibly the pins, possibly `Buyers` loose-sale counters not carried by the market sync
(`mp_tables.gd`).

**Prepared:** `dev/mp_standprobe.gd` dumps sack/board state on host and guest. The one run used an
old save, where the sack was already full on both sides, so it is not conclusive. Rerun it on a
fresh pile with a guest sale (combine with the belt test).

## Smaller items

- F11 hint: removed from the panel header and the public lobby text (in `fix/guest-belt-hay`).
- Releases v1.0.2 and v1.0.3 may still need publishing on GitHub (the session could not create releases or
  push tags). Zip: build like `scripts/build_release.ps1` does, with CRLF line endings and the BOM
  on `install.ps1` kept.
- Not tested yet: two PCs over Steam relay beyond tonight's session, more than two players, long
  sessions.
