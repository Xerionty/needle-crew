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

## Not covered

- A save with a real factory: the fresh pile has 0 buildings and 0 money, so the number checks
  are weak. NEEDLE PARTY's `dev/mp_duotest.gd` covers machines and belts but needs a save in slot 1.
- Steam relay between two PCs, more than two players, long sessions, the 5-minute timer itself
  (the test calls the backup directly).
