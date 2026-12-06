extends Node
# Guest backup test: two copies, real connection, real game calls, a fresh game (no player save
# needed). Run as mods/needle_party/mp_selftest.gd with MP_SELFTEST=host|guest, MP_SYNC=<folder>,
# each copy with its own APPDATA. Result lines in <folder>/out_<role>.txt, PASS/FAIL per check.
# Checks: guest joins and loads the host's world; money, hay and building count match; a guest
# backup has the host's numbers; when the host quits the guest writes a host_left backup; the
# guest can restore the newest backup into a free save slot that the game can read.
var mp: Node
var role := ""
var o: FileAccess
var dir := ""
var fails := 0
const PORT := 7793


func w(s) -> void:
	o.store_line(str(s)); o.flush()


func check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		fails += 1
	w("%s %s %s" % ["PASS" if ok else "FAIL", name, detail])


func mark(x: String) -> void:
	FileAccess.open(dir + "/" + role + "_" + x, FileAccess.WRITE).store_string("1")


func put(x: String, v: Variant) -> void:
	FileAccess.open(dir + "/val_" + x, FileAccess.WRITE).store_var(v)
	mark("val_" + x)


func grab(x: String) -> Variant:
	await wait_for("val_" + x)
	var f := FileAccess.open(dir + "/val_" + x, FileAccess.READ)
	return f.get_var() if f != null else null


func wait_for(x: String, limit := 120.0) -> bool:
	var other := "guest" if role == "host" else "host"
	var t := 0.0
	while t < limit and not FileAccess.file_exists(dir + "/" + other + "_" + x):
		await sleep(0.2)
		t += 0.2
	if t >= limit:
		w("TIMEOUT waiting " + x)
		return false
	return true


func both(x: String) -> void:
	mark(x)
	await wait_for(x)


func sleep(s: float) -> void:
	# keeps running in the menu, where the game may stop time
	await get_tree().create_timer(s, true, false, true).timeout


func numbers() -> Dictionary:
	var b: Object = mp.world_sync.world.get("builds")
	return {
		"money": int(GameState.money),
		"hay_dug": int(GameState.hay_dug),
		"buildings": (b.to_array() as Array).size(),
	}


func finish() -> void:
	w("DONE fails=%d" % fails)
	mark("done")
	await sleep(2.0)
	get_tree().quit()


func _ready() -> void:
	role = OS.get_environment("MP_SELFTEST")
	dir = OS.get_environment("MP_SYNC")
	o = FileAccess.open(dir + "/out_" + role + ".txt", FileAccess.WRITE)
	w("VERSION %s role %s engine %s" % [mp.VERSION, role, Engine.get_version_info().string])
	await sleep(6.0)
	SaveManager.block_save = true
	if role == "host":
		await _host()
	else:
		await _guest()


func _host() -> void:
	mp.host(PORT)
	await sleep(1.0)
	var free := int(SaveManager.next_free_slot())
	w("new game in slot %d" % free)
	SaveManager.begin_new_game(free, true, SaveManager.DEFAULT_MAP, "standard", false, false, false)
	Loading.enter_scene("res://scenes/main.tscn")
	var t := 0.0
	var ok := false
	while t < 300.0 and not ok:
		await sleep(1.0)
		t += 1.0
		SaveManager.block_save = true
		for pid in mp.players:
			if int(pid) != 1 and str(mp.players[pid].get("state", "")) == "world":
				ok = true
	check("guest_reached_world", ok, "after %ss" % t)
	if not ok:
		await finish()
		return
	await sleep(10.0)
	await both("settled")
	put("host_numbers", numbers())
	await wait_for("backup_checked", 120.0)
	# the host goes away without warning, like a crash or a quit
	w("host quitting now")
	o.flush()
	get_tree().quit()


func _guest() -> void:
	await sleep(25.0)
	mp.join("127.0.0.1", PORT)
	var t := 0.0
	while t < 280.0:
		await sleep(1.0)
		t += 1.0
		if mp.phase == mp.Phase.IN_WORLD and mp.in_world():
			break
	check("guest_in_world", mp.phase == mp.Phase.IN_WORLD, "after %ss" % t)
	if mp.phase != mp.Phase.IN_WORLD:
		await finish()
		return
	await sleep(10.0)
	await both("settled")
	var host_n: Variant = await grab("host_numbers")
	var host_name: String = mp.player_name(1)
	var mine := numbers()
	w("host %s guest %s" % [host_n, mine])
	check("money_matches", host_n is Dictionary and host_n["money"] == mine["money"])
	check("buildings_match", host_n is Dictionary and host_n["buildings"] == mine["buildings"])
	check("hay_matches", host_n is Dictionary and absi(int(host_n["hay_dug"]) - int(mine["hay_dug"])) <= 1)

	# a backup taken now holds the host's world
	var path: String = mp.backup_world("test")
	check("backup_written", path != "" and FileAccess.file_exists(path), path)
	var f := FileAccess.open(path, FileAccess.READ) if path != "" else null
	var p: Variant = f.get_var(true) if f != null else null
	var ok_shape: bool = p is Dictionary and p.has("buildings") and p.has("heights") and p.has("meta")
	check("backup_has_world", ok_shape)
	if ok_shape and host_n is Dictionary:
		check("backup_buildings", (p["buildings"] as Array).size() == int(host_n["buildings"]))
		check("backup_money", int(p["meta"].get("money", -1)) == int(host_n["money"]))
	mark("backup_checked")

	# the host quits: a host_left backup must appear
	var before: int = mp.backup_files().size()
	t = 0.0
	var left_file := ""
	while t < 60.0 and left_file == "":
		await sleep(0.5)
		t += 0.5
		for n in mp.backup_files():
			if str(n).ends_with("_host_left.save"):
				left_file = n
	check("host_left_backup", left_file != "", "%s after %ss (had %d)" % [left_file, t, before])

	# back in the menu, the newest backup becomes a save the game can read
	t = 0.0
	while t < 60.0 and mp.active():
		await sleep(0.5)
		t += 0.5
	check("session_ended", not mp.active())
	var used_before: Array = SaveManager.existing_slots()
	var msg: String = mp.restore_latest_backup()
	w("restore said: " + msg)
	var used_after: Array = SaveManager.existing_slots()
	var added: Array = []
	for s in used_after:
		if not used_before.has(s):
			added.append(s)
	check("restore_added_one_slot", added.size() == 1, "before %s after %s" % [used_before, used_after])
	if added.size() == 1:
		var summary: Variant = SaveManager.slot_summary(int(added[0]))
		w("slot summary: %s" % str(summary).substr(0, 400))
		check("restored_slot_readable", summary is Dictionary and not (summary as Dictionary).is_empty())
		check("restored_name_has_host", summary is Dictionary and str(summary.get("name", "")).contains(host_name), host_name)
	check("no_existing_save_changed", used_before.all(func(s): return used_after.has(s)))
	await finish()
