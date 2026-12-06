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
- Current version 1.0.2: no telemetry, guest backups + restore, start playing from the panel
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

## Bug 1 (gameplay): a guest's hay on a belt vanishes

**Seen:** the guest (friend, OneTrickTony) puts loose hay on a conveyor: it does not show and is
never collected. The host's hay on belts works. Owner says "conveyor", likely the sell stand's own
intake belt (`HaySellingStand._belt`) in a fresh game, possibly placed conveyors too: unknown.

**Evidence** (owner's logs from that session, both PCs on NEEDLE CREW 1.0.2, game build 27187539):
- Host `mp_trace.log`: zero `rx straw_board` from the guest all session; repeated
  `straw_del=15` (19 times) and smaller deletes coming from the guest. `rx market_sale` from the
  guest about 40 times (his sales do reach the host). No mod errors on either side.
- Guest `godot.log`: no script errors; belt smooth/replay probation passed on build 27187539.
- API diff V19.16 to V19.17: only CrashReport changed. `LiveStrandManager._stand_belt_under(b)`
  and `strand_load()` exist in both. So this is probably not the update.

**Code path** (`mods/needle_party/mp_strands.gd`, from NEEDLE PARTY 1.1.7, GitHub #17): when a
guest-owned straw leaves the tree, `_on_body_left` asks `_belt_under(b)`
(= `live._stand_belt_under(b)`). With a belt and `strand_load()`, it queues
`[sid, pos, belt, load_before]`; `_check_belt_takes` runs **one frame later** and sends
`_rx_straw_board` to the host only if `strand_load()` went up, else `_rx_straw_del`. Without a
belt it sends `_rx_straw_del` right away. All of the guest's handfuls ended as deletes.

**Hypotheses, not tested yet:**
1. `_stand_belt_under` returns null for these straws (wrong belt type, or the body is no longer
   over the belt at `tree_exiting`), so the delete happens right away.
2. The belt counts the straw later than one frame (the game glides straws onto belts:
   `glide_into_riding`, `_tick_belt_glide`), so the one-frame check reads "not taken".
3. On a guest the belt never takes it (its belts mirror the host's; see `mp_belts.gd` replay).

**Diagnostics prepared (branch `wip/guest-belt-diag`, not on main):**
- `mp_strands.gd` notes each guest decision in `mp_trace`: `straw <sid> left: belt=... has_load=...`
  (case 1) and `straw <sid> on belt ...: load A -> B, took=...` (case 2).
- `dev/mp_belttest.gd`: host starts a fresh pile, guest joins, guest spawns 15 straws
  (`live.spawn(pos, Basis(), Vector3.ZERO, Color(1,1,1), false)`) above
  `stand.belt_entry_point()`. Writes `duo_sync/belt_<role>.txt` with money and the stand's
  `_scale_strands` before and after. Not run yet (the owner was playing).

**Next steps:** run `mp_belttest.gd` with the diag `mp_strands.gd` (both from the branch). Read the
guest's `mp_trace_guest.log` and `belt_*.txt`, then fix by the case found. For case 2, wait several
frames (for example up to about 1 s) before deciding. Watch for duplicated hay: a straw scooped off
a belt must stay gone. Also test a placed conveyor, not only the stand's belt. Then a test that
asserts the host gets `straw_board` and sells the guest's hay.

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

- The panel header still lists "F11 bug"; in NEEDLE CREW F11 cannot send reports (no logs). Remove
  the hint or make F11 save a local bug bundle.
- Release v1.0.2 may still need publishing on GitHub (the session could not create releases or
  push tags). Zip: build like `scripts/build_release.ps1` does, with CRLF line endings and the BOM
  on `install.ps1` kept.
- Not tested yet: two PCs over Steam relay beyond tonight's session, more than two players, long
  sessions.
