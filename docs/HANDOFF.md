# Handoff: NEEDLE CREW (2026-12-07, 1.0.4 ready to release)

Read this first, then `docs/QA.md`, `CHANGELOG.md` and `dev/README.md`.

## What this is

NEEDLE CREW is a co-op mod for **Find The Needle** (Steam app 5160800, full game, Godot 4.7.2
custom build). It is a fork of **NEEDLE PARTY 1.3.1** by Luna and Lolfa (MIT). The upstream repo
`Luna7070/needle-party` was **archived on 2026-12-04**: no PRs or issues possible there.

- Repo: `github.com/Xerionty/needle-crew` (owner: Xerionty, Steam name HyperVize). Branch `main` =
  released code. Branch `guest-backups` = the backup feature on top of NEEDLE PARTY 1.3.1, kept for
  anyone continuing NEEDLE PARTY. No other branches should be left (see "Branches" below).
- **Released: 1.0.3** (2026-12-06, GitHub release `v1.0.3`, Latest, PR #1). **Next: 1.0.4** on
  branch `v1.0.4`, tested (see "Done in 1.0.4"), zips built; not yet merged or released. Versions
  cannot join each other: every player needs the same one.
- Directory write-up: draft PR #470 on `cranebeaker/coop-anything` (branch `game/find-the-needle`
  of `Xerionty/coop-anything`). That repo's `AGENTS.md` rules apply.

## Owner's rules

- **No Claude/AI signature anywhere public**: no `Co-Authored-By`, no session links, no
  "generated with" lines in commits, PRs or release notes. Commit as
  `Xerionty <Xerionty@users.noreply.github.com>`, **author and committer** (a cherry-pick or rebase
  in a session sets the committer to the session's identity: set `GIT_COMMITTER_NAME/EMAIL`).
- Never touch the real install (`D:\SteamLibrary\steamapps\common\Find The Needle`) or real saves.
  Work in the test copy. Ask before installing, publishing or using accounts.
- A runtime API dump of the game contains its save key and service keys: never commit one.
- The owner pushes and publishes himself unless a session has GitHub access. Hand over a git
  bundle plus exact PowerShell commands. He has git but **no `gh`**: use the github.com web pages
  for PRs and releases (or `winget install GitHub.cli` if he wants it).

## Test setup on the owner's PC (`D:\FTN-coop-test`)

- `game\`: copy of the install, **EA V19.17** (synced 2026-12-06), with `steam_appid.txt`
  (5160800) so it starts itself, and the `[autoload] MPMod=...` line in `override.cfg`.
  `game\mods\needle_party\` is **exactly NEEDLE CREW 1.0.3** (all files match `main`), plus
  `mp_selftest.gd` = `dev/mp_belttest.gd`.
- Every test copy runs with its own `APPDATA` set by a .bat, so `user://` never points at real saves:
  - `run_duo.bat` starts `run_duo_host.bat` + `run_duo_guest.bat` (APPDATA `duo_appdata_host|guest`,
    `MP_SELFTEST=host|guest`, `MP_SYNC=duo_sync`). Host and guest run on one PC over 127.0.0.1.
  - `probe.bat`: one copy, `MP_PROBE=1`, APPDATA `appdata_probe` (dump in
    `appdata_probe\Godot\app_userdata\FindTheNeedle\mp_probe_dump.txt`; the V19.16 one is kept as
    `mp_probe_dump_v19_16.txt`). Method and constant lists per game class: the quickest way to see
    what the game's scripts offer (no source is available).
  - `run_test.bat`: older, for `appdata_host|guest` + `sync`.
- Whatever dev script should run goes into `game\mods\needle_party\mp_selftest.gd` (the mod loads
  it when `MP_SELFTEST` is set). Dev scripts live in this repo's `dev/`; versions tried in the test
  copy are in `kit\`.
- Each run writes `duo_sync\belt_<role>.txt` and the traces
  `duo_appdata_<role>\Godot\app_userdata\FindTheNeedle\mp_trace_<role>.log` and `logs\godot.log`.
  Before the next run, move them to `runs\<name>\` (results of the belt runs: `runs\belt1`
  ... `runs\belt12`; `belt9_bad` is the run where 15 straws became 148).
- A save with a real factory is in `save_in\slot_0.dat` (owner-provided copy). Tests that need a
  save copy it to `duo_appdata_*\Godot\app_userdata\FindTheNeedle\saves\slot_1.dat`.
- `rm` in the test folder is not allowed from the device shell: move old results to `runs\` instead.
  The device shell can't overwrite a file it hasn't read either: write new versions under a new
  name in `kit\` and `cp` them into `game\` from the device shell.
- First start of a fresh APPDATA on a new game build compiles shaders for minutes; a guest can time
  out on its first join. Run once to warm the cache, or reuse an APPDATA folder.
- Starting a run: double-click `run_duo.bat`. The 2026-12-07 session did that itself with computer
  use (File Explorer at "click" tier: no typing, so navigate This PC → Data (D:) → FTN-coop-test
  and double-click; the game windows stay masked, results are read from files). If the owner is
  using the PC at the time, ask him instead. A belt test run takes about 8 to 10 minutes. Both
  copies quit by themselves. `run_upd.bat`: one copy for the update-hint test (`dev/mp_updtest.gd`).
- Parse check without the game: Godot 4.7.2 Linux headless `--check-only --script`; compare the
  error set with upstream's, since the game's autoloads (SaveManager, GameState, Loading, Audio,
  Cfg, ...) are unknown outside the game. Warning "inferred from a Variant" counts as an error there.
  Works in the cloud session: `Godot_v4.7.2-stable_linux.x86_64.zip` from the godotengine/godot
  GitHub release, checked against its `SHA512-SUMS.txt`. Compare the error set of `git archive HEAD`
  with the working tree. Script errors of a real run are in its `godot.log` (grep
  `^ERROR\|SCRIPT ERROR`).

## Done in 1.0.3 (2026-12-06)

**Bug 1: a guest's hay on a belt vanished.** Two causes, both on the guest:
- A guest's straw is only tracked (`mp_strands._scan`) within `RANGE` (26 m) of another player.
  Untracked straws were never handed to the host at all.
- Tracked ones: `_on_body_left` waited one frame for `strand_load()` to rise, but a guest's belt
  only mirrors the host's, so it never rose (it is also a fraction, 0.2258, which `int()` made 0).
  Every straw was deleted.
- Fix (`mp_strands.gd`): the guest listens to every belt's `caught` signal (`BeltPath._live`,
  `_hook_belts`). `_on_belt_caught` notes the catch (`mp_caught` meta: belt, row seq, sid); as
  the straw leaves the tree `_caught_left` sends `_rx_straw_board` to the host and `_drop_row`
  takes the guest's own row off a frame later. **Never take the row off at the catch itself:**
  the straw was still in the tree and the belt caught it again and again (15 straws became 148
  boards).

**A second, older bug found on the way: a guest's stand sold hay twice.** The guest's own stand
now and then sold hay that reached it (its own rows, and the host's replayed rows too, also the
host's own hay), and the money reached the host as more money (`ADD_F` deltas). Fix
(`mp_machines.gd`, `_watch_guest_sales` / `_on_guest_stand_sold`): a hay sale (strands > 0) at a
guest's stand is taken back at once: money, money_earned, hay_sold, and `tables_sync._note_market()`
now and a frame later. Item sales (no strands) are not touched.

**Also:** no F11 bug hint in the panel header and public lobby text (`mp_i18n.gd`); no
absolute-path error at quit (`mp_props._restore_floor_cap`).

**Test:** `dev/mp_belttest.gd`, 4 rounds: the guest drops 15 straws on the stand's belt with the
host 28 m away; again with the host 5 m away; the host drops 15 (baseline); the guest drops 15 with
its belt replay off (`mp.set_belt_replay(false)`). Each side logs its own stand's sales (the
game's `sold` signal), what it took back, and the shared `hay_sold`. Pass: shared `hay_sold`
equals the host stand's sales after every round. Two clean runs in a row on 1.0.3.

## Done in 1.0.4 (2026-12-07)

**Update hint.** The check itself existed since NEEDLE PARTY (`mp.gd _check_for_update`, the
Latest release of `Xerionty/needle-crew`, asset `NeedleCrew-<v>.zip` and its `digest`; UPDATE NOW
in `mp_update.gd` downloads, checks sha256 and swaps the folder). It only showed one card at start,
often during loading. Now `remind_update()` shows "NEEDLE CREW x is out (you have y). F9, then
UPDATE NOW." when the check answers while the menu or world is up, and again on every arrival in
the main menu outside a session (at most every 10 min). Strings are English-only via `t_or`, like
the other update strings. A version mismatch at the hello now names plain versions
(`plain_version`) and who must update; a host is told when a newer guest was turned away.
Tested with `dev/mp_updtest.gd` (VERSION lowered to 1.0.2): card and button seen; the owner pressed
UPDATE NOW and it installed 1.0.3 into the test copy (restored to 1.0.4 afterwards).

**Bug 2 (sell stand on a guest) fixed.** What it really was: host part poses for the stand's sack
(`Sack/HaySack`) reached the guest from the middle of the host's sack animation at scale 0, and
`_hold_pins` held them; the guest's sack stayed invisible until its own stand happened to sell.
Rounds where the guest's own stand sold (taken back) looked fine, which is why it seemed random.
- `mp_machines.gd _own_sack_part`: on a guest, poses and pins skip the stand's `_sack` subtree;
  the guest's own stand code runs the sack.
- `_sale` now carries the host's running strand total and this sale's strands (`[6]`, `[7]`);
  `_grow_guest_sack` calls the stand's `_earn_notch` with the difference and `_refresh_price_board`.
- `mp_tables._refresh_stand_board`: the board is written again on the first market and when the
  market's `ever` lists change.
- Note: the probe vars `_sack_fill`, `_notches`, `_strand_bank` read 0 on the host too, and the
  board's `rows()` is empty on both: they do not show what is on screen. Use the pictures.
- The board looked the same on host and guest in every round; "SELL SOMETHING" stays on the host
  too until an item (not hay) is sold.

Test: `dev/mp_belttest.gd` now also logs the sack nodes and takes pictures of the stand and the
board on both sides per round. Two clean runs in a row (results in `docs/QA.md`).

## Open

### Smaller items
- About once per run, the guest still sends the host a `market_sale` (seen in `mp_trace_host.log`
  as `rx market_sale`) right after a round, although its stand sale was taken back and the market
  noted. It moves prices a little, never money. Likely the game counts the market later than a
  frame after `sold`, or another path raises the guest's `Buyers` sold counter.
- The guest's stand still plays its own sale effect for a sale that is taken back (visual only).
- When two straws merge into a tuft on the guest before reaching the belt, the tuft is not
  handed over (2 of 15 in a round). Small loss.
- `mp_strands.gd` still has the fallback for the stand's belt without a catch (`_belt_check`,
  `BELT_WAIT_MS`); in the tests every straw came through `caught`. `DIAG := true` in
  `mp_strands.gd` notes every guest belt decision in `mp_trace`.
- Not tested yet: two PCs over Steam relay beyond the 2026-12-06 session with OneTrickTony, more
  than two players, long sessions.

## Release recipe (what 1.0.3 and 1.0.4 did)

1. Bump `const VERSION` in `mods/needle_party/mp.gd` and the top `CHANGELOG.md` entry.
2. Zip like `scripts/build_release.ps1`: `NeedleCrew-<v>.zip` (mods, installer\install.ps1,
   install.bat, uninstall.bat, LICENSE.txt, README.txt from docs) and `NeedleParty-<v>-manual.zip`
   (no scripts, its own README). Keep CRLF line endings and the BOM on `install.ps1`. Never ship
   `mp_selftest*`, `mp_probe*`, `mp_report*`, `mp_control*`, `mp_logs*`, `rig.dat`, `native\` or
   binaries. Compare the file list with the previous release zip.
   1.0.4's zips were built in the cloud session with Python (same names, order and bytes as the
   1.0.3 zips except the changed files; the manual README is 1.0.3's with the version swapped).
3. Owner: push the branch, open the PR on github.com, merge, then Releases → Draft a new release,
   tag `v<v>` on `main`, upload both zips. The mod's update check looks at the Latest release.
