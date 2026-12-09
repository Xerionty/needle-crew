# QA

## Test: dev/mp_crewtest.gd

Two copies of the game on one PC, real connection (ENet, 127.0.0.1), real game calls, a fresh
standard pile (no player save needed), each copy with its own `APPDATA` so no real save is
touched.

1. Install the mod into a copy of the game folder; copy `dev/mp_crewtest.gd` to
   `mods/needle_party/mp_selftest.gd`; put `steam_appid.txt` (5160800) next to the exe.
2. Start the host: `APPDATA=<test>\appdata_host MP_SELFTEST=host MP_SYNC=<test>\sync FindTheNeedle.exe`
3. Three seconds later the guest: same with `appdata_guest` and `MP_SELFTEST=guest`.
4. Results: `<test>\sync\out_host.txt` and `out_guest.txt`, one PASS/FAIL line per check.

Asserts: guest loads the host's world; money, hay dug and building count match; a guest backup
holds the host's buildings and money; when the host quits a `host_left` backup appears; after the
session ends, restore adds exactly one save slot that the game reads as ok, named after the host;
no existing slot changes.

## Last result

2026-12-06, NEEDLE CREW 1.0.0, Find The Needle full game (Steam app 5160800), FindTheNeedle.exe
SHA-256 9af47c3bc47899cafe6aa130515959cec219528267d59c9605ecffb3700c019a, engine
4.7.2-stable (custom_build), Windows 11 x64. Guest output (host name replaced by `<host>`):

```
PASS guest_in_world after 9.0s
PASS money_matches
PASS buildings_match
PASS hay_matches
PASS backup_written user://crew_backups/2026-12-06_19-55-04_test.save
PASS backup_has_world
PASS backup_buildings
PASS backup_money
PASS host_left_backup 2026-12-06_19-55-15_host_left.save after 11.5s (had 1)
PASS session_ended
PASS restore_added_one_slot before [] after [0]
PASS restored_slot_readable
PASS restored_name_has_host <host>
PASS no_existing_save_changed
DONE fails=0
```
Host: `PASS guest_reached_world after 40.0s`.

## Factory test: dev/mp_duotest.gd (from NEEDLE PARTY)

2026-12-06, NEEDLE CREW 1.0.0, game EA V19.16 (title bar), same exe hash as above. A real save
(414 machines, about 1,500 belt records) loaded as slot 1 in each copy's own APPDATA; two copies on
one PC over ENet. The test builds, pours, sells, demolishes, cuts cables, runs a radar, drone,
crane and excavator, then compares a dump of every machine on host and guest. Results, compared
field by field (derived by a script over the dump files, not by the test itself):

- Machines: 414 on both at the start, 419 on both after 5 were built during the run. None missing,
  none extra.
- Power (`p.*`: supply, demand, satisfaction, share, line): 11 of 11 fields equal on every machine.
- State getters (`g.*`): 21 of 87 fields differ on some machines, all moment-to-moment values that
  run on each PC: belt flow and waiting (about 10% of belts at any moment), progress and clip
  timers, generator fuel seconds, a few alert texts.
- Guest backups on this save: a periodic one and a `host_left` one were written (1.26 MB each).
- No script errors in either log.

The test turns the camera to aim at machines, so screenshots taken during it can look upside down;
that is the test, not the mod.

## Belt and stand test: dev/mp_belttest.gd (1.0.4)

2026-12-07, NEEDLE CREW 1.0.4, game EA V19.17, two copies on one PC over ENet, fresh Day-0 game.
Two clean runs in a row on the final code (`runs\belt16_104_final1`, `runs\belt17_104_final2` in
the test folder). Host stand sales and shared `hay_sold` after each round:

```
run 16: far 13/13  near 27/27  host 39/39  off 51/51   guest HaySack scale 1.0 in 7 of 7 checks
run 17: far 12/12  near 25/25  host 39/39  off 52/52   guest HaySack scale 1.0 in 7 of 7 checks
```

No script errors in either log. Before the sack fix (run 15) the guest's `HaySack` was at scale 0
after the host's round and the pictures showed an empty scale plate. The price board reads the
same on host and guest in every round. One `rx market_sale` in the host trace per run (known, moves
prices only).

## Hay piles: dev/mp_piletest.gd (1.0.5)

2026-12-07, game EA V19.17, two copies on one PC over ENet, fresh Day-0 game (`runs\pile1`,
`pile2` on 1.0.4; `pile3_105`, `pile4_105` on 1.0.5). Strands in piles / loose straws near the
spot after each round, the same on host and guest unless noted:

```
                    1.0.4                                   1.0.5 (final)
host_drop     A: 40 in a pile                          A: 40 in a pile
guest_drop    B: 40 in a pile                          B: 40 in a pile
guest_onto_a  A: 40 + 30 loose (host: 30 ghosts)       A: 70 in the host's pile, 0 loose
host_onto_b   B: 40 + a new pile of 30 (or 30 loose)   B: 70 in the pile (host took it over), 0 loose
guest_pour    C: 40 in a pile                          C: 40 in a pile
host_pour     D: 40 in a pile                          D: 40 in a pile
belt          guest draws piles at ~40 % size          guest's belt pictures equal the host's
```

No script errors. `dev/mp_drawprobe.gd`: the game's pile picture is rest x poses_for[part] for
every part at 10, 40 and 120 strands; a copy of the other side's pile has takes_straw() false.

## Belt and stand test on 1.0.5

2026-12-07, `dev/mp_belttest.gd` with the 1.0.5 build: host stand sales / shared `hay_sold`:
far 15/15, near 30/30, host 43/43, off 58/58 (the guest's 15 straws arrived in full in every
guest round; 1.0.4: 12 to 14). No `rx market_sale` in the host trace (1.0.4: one per run). The
guest's own stand made no sale this run, so the popup hiding and market hold were not reached.
No script errors.

## Pitchfork loads: dev/mp_forktest.gd (1.0.6)

2026-12-07, game EA V19.17, two copies on one PC over ENet. The game's own Pitchfork: a full
load (62 strands) scooped at the heap and dumped over the middle of a belt; guest with the host
near, guest with the host far, then the host (baseline). Only part of any load stays on a belt
(the belt gathers it into a pile row); the rest lands as a pile beside it, for the host too.

| Run | Where | Guest near | Guest far | Host |
|---|---|---|---|---|
| `fork4_mid` (1.0.5) | stand's belt, fresh game | 1 strand, sold at the guest's stand and taken back; host 0 | same | 6 |
| `fork6_conv2` (fix) | 0.35 m conveyor before the stand, owner's save | 3 | 4 | 6 |
| `fork7_conv0_fix` (fix) | 8 m conveyor to the stand, owner's save | 7 | 14 | 3 |

1.0.5: the guest's belt caught 4 to 6 straws per load, none went to the host (all were still
`protected` from the fork). With the fix: every caught straw went over (21 of 21 in `fork7`, guest
`mp_trace` "on the host now", host `rx straw_board` 21), shared `hay_sold` rose by the same, and the
piles beside the belt were the same on both sides (`tufts=[100, 54]`). No script errors.
Results in `D:\FTN-coop-test\runs\fork*`.

Belt test (`dev/mp_belttest.gd`) on 1.0.6, `runs\belt19_106`: shared `hay_sold` equals the host
stand's sales after every round (14, 28, 42, 56; 1.0.5: 15, 30, 43, 58, the known loss of a straw or
two that merge into a tuft first), the guest's sack at scale 1, no script errors.

## Belt rows taken off twice on a guest (1.0.7, issue #8)

2026-12-09, `dev/mp_belttest.gd` with the 1.0.7 fix (`_restore` takes each belt row off once),
`runs\belt20_107`: shared `hay_sold` equals the host stand's sales after every round (13, 26, 39,
54), the guest's sack at scale 1, no `ERROR`, `SCRIPT ERROR` or `remove_at` lines in either
`godot.log`. The last round (guest with belt replay off) runs the changed code. This run probably
never made the doubled row that set the bug off: a real session where the guest's replay falls back
is the real check.

## Scanner drawer on a guest (1.0.7, issue #10)

2026-12-09, `dev/mp_drawertest.gd` (fresh Day-0 game, the host places a scanner and banks needle
1, the guest takes it with the game's own `NeedleDrawer`). Without the fix (`runs\drawer1`): the
guest's drawer list was empty for 2 s after the take, then `[1]` again for good; the host's list
kept `[1]` throughout; a second take found a card again. The first try of the fix did nothing
(`runs\drawer2`): `banked` is a `PackedInt32Array`, not an `Array`. With the fix
(`runs\drawer3_fix`): the guest sent the take (`ev=bank_take`), the host's list went to `[]`
(`bank_done=1`), both lists stayed `[]` for 8 s (past the 3 s full field pass), the second take
found no card, the host has the guest as the needle's holder. The put back went over too
(`ev=bank_put ... ok`, both lists `[1]`). No "already in the world" warning, no script errors.
The put used `rebank()` directly, which leaves the needle in the hand: a player's real put (the
game's own way of handing a needle back to the drawer) is not covered.

## Forcetron near another player (1.0.7, issue #6)

2026-12-09, `dev/mp_magnettest.gd` (fresh Day-0 game, the host pulls 6 hay bales; the Forcetron
does not take buckets: `pulls_kind("bucket")` is false). Before the fix (`runs\mag5`): host alone
6 of 6; guest 1.2 m beside the bales 0 of 6 (the Forcetron's `_keeps()` false, `hold_until` from
`mp_props._keep_near_players`); the same with the mark wiped 6 of 6; bales the guest owns 6 of 6
(ownership is not it: the host takes them over). With the fix (`runs\mag8_fix`): 6 of 6 in every
round; in the guest round all 6 bales carried our mark before the Forcetron was drawn (the test
waits out the game's own hold on new items first) and all 6 marks came off (`keep_spared=6`).
Runs `mag1`..`mag4` were the harness finding its feet (locked tool, buckets). No script errors.

## Update hint: dev/mp_updtest.gd (1.0.4)

2026-12-07, one copy with `VERSION` set to 1.0.2 against the Latest release v1.0.3: the check found
1.0.3, its zip and sha256 digest; the card "NEEDLE CREW 1.0.3 is out (you have 1.0.2). F9, then
UPDATE NOW." showed on the language/menu screen and the panel showed UPDATE NOW: v1.0.3. The owner
pressed it during the run: the zip was downloaded, checked and installed (`updated to 1.0.3` in
the log, old folder in `mods_backup`).

## Not covered

- Steam relay between two PCs, more than two players, long sessions, the 5-minute timer itself
  (the test calls the backup directly).
