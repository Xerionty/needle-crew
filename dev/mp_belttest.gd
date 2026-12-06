extends Node
# A guest's loose hay on the sell stand's intake belt, in two rounds:
#  far:  the host's player stays where it started; the guest spawns 15 straws above the belt entry
#  near: the host's player stands ~3 m from the belt entry, then the guest spawns 15 more
#  host: the host spawns 15 of its own (baseline: money for 15, and whether the guest also
#        reports a market sale for hay it never had)
#  off:  the guest turns its belt replay off and spawns 15: its own stand sells them, the host
#        must not get them as well (paid once, no straw_board)
# A guest's straw is only tracked (sent, watched as it leaves) within mp_strands.RANGE of
# another player, so the rounds tell "nobody near" from "near, and the belt hand-off fails".
# Out: MP_SYNC/belt_<role>.txt; the guest's belt decisions are in its mp_trace.
# Run as mods/needle_party/mp_selftest.gd with MP_SELFTEST=host|guest and a separate APPDATA each.
var mp: Node
var o: FileAccess
var dir := ""
const PORT := 7798


func w(s) -> void:
	o.store_line(str(s)); o.flush()


func sleep(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func stand() -> Node:
	var world: Variant = mp.world_sync.world if mp.world_sync != null else null
	var builds: Variant = world.get("builds") if world != null else null
	return builds.get("stand") if builds != null else null


func has_line(role: String, word: String) -> bool:
	return FileAccess.get_file_as_string(dir + "/belt_" + role + ".txt").contains(word)


func wait_for(role: String, word: String, limit: float) -> void:
	var t := 0.0
	while t < limit and not has_line(role, word):
		await sleep(1.0)
		t += 1.0


func state(tag: String, s: Node) -> void:
	var ws: Node = mp.world_sync
	var me: Vector3 = (ws.player as Node3D).global_position
	var at: Vector3 = s.call("belt_entry_point")
	var others := []
	for id in ws.avatars:
		var a: Variant = ws.avatars[id]
		if a != null and is_instance_valid(a):
			others.append("%s at %.1f m" % [id, (a as Node3D).global_position.distance_to(at)])
	var ss: Node = ws.get("strands_sync")
	var ts: Node = ws.get("tables_sync")
	var m: Variant = ts.call("_market_script") if ts != null and ts.has_method("_market_script") else null
	var sold: Variant = (m.call("to_dict") as Dictionary).get("sold") if m != null else null
	w("%s: market sold=%s" % [tag, sold])
	var ms: Variant = ws.get("machines_sync")
	w("%s: own stand sold %d times, %s strands, $%s (taken back here: %s); shared hay_sold=%s money_earned=%s" % [
		tag, own_sales, own_strands, own_amount, ms.get("guest_sales_undone") if ms != null else "?",
		GameState.get("hay_sold"), GameState.get("money_earned")])
	w("%s: money=%s scale_strands=%s belt_load=%s me %.1f m from the belt entry, others: %s, my tracked straws=%s" % [
		tag, GameState.money, s.get("_scale_strands"),
		s.get("_belt").call("strand_load") if s.get("_belt") != null else "?",
		me.distance_to(at), others, (ss.get("_mine") as Dictionary).size() if ss != null else "?"])


# this side's own stand: what it sold (the game's sold signal), apart from what reached
# us from the other side as shared money and stats
var own_strands := 0.0
var own_amount := 0.0
var own_sales := 0

func _on_sold(strands: Variant, amount: Variant) -> void:
	own_sales += 1
	own_strands += float(strands)
	own_amount += float(amount)


func spawn15(s: Node) -> void:
	var live: Node = mp.world_sync.world.get("live")
	var at: Vector3 = s.call("belt_entry_point")
	w("%s spawns 15 straws above the stand's belt entry %s" % ["host" if mp.is_host else "guest", at])
	for i in 15:
		live.call("spawn", at + Vector3(randf_range(-0.15, 0.15), 0.35 + 0.03 * i, randf_range(-0.15, 0.15)),
			Basis(), Vector3.ZERO, Color(1, 1, 1), false)


func _ready() -> void:
	var role := OS.get_environment("MP_SELFTEST")
	dir = OS.get_environment("MP_SYNC")
	o = FileAccess.open(dir + "/belt_" + role + ".txt", FileAccess.WRITE)
	await sleep(6.0)
	SaveManager.block_save = true
	if role == "host":
		mp.host(PORT)
		await sleep(1.0)
		SaveManager.begin_new_game(int(SaveManager.next_free_slot()), true, SaveManager.DEFAULT_MAP, "standard", false, false, false)
		Loading.enter_scene("res://scenes/main.tscn")
	else:
		await sleep(25.0)
		mp.join("127.0.0.1", PORT)
	var t := 0.0
	while t < 240.0 and not (mp.world_sync != null and stand() != null and (mp.is_host or mp.phase == mp.Phase.IN_WORLD)):
		await sleep(1.0)
		t += 1.0
		SaveManager.block_save = true
	w("ready after %ss" % t)
	var s := stand()
	if s.has_signal("sold"):
		s.connect("sold", _on_sold)
	if role == "host":
		await wait_for("guest", "far spawned", 240.0)
		await sleep(20.0)
		state("far after", s)
		# stand next to the belt entry (a free spot with floor, not on the belt)
		var at: Vector3 = s.call("belt_entry_point")
		var ws: Node = mp.world_sync
		var spot: Variant = ws.call("_safe_spot", at + Vector3(2.5, 0.0, 2.5), 0) if ws.has_method("_safe_spot") else null
		(ws.player as Node3D).global_position = spot if spot != null else at + Vector3(2.5, 0.5, 2.5)
		await sleep(2.0)
		state("host near", s)
		await wait_for("guest", "near after", 240.0)
		await sleep(5.0)
		state("near after", s)
		spawn15(s)
		w("host spawned")
		await sleep(25.0)
		state("host after", s)
		await wait_for("guest", "host after", 120.0)
		await wait_for("guest", "off after", 180.0)
		await sleep(5.0)
		state("off after", s)
	else:
		await sleep(15.0)
		state("far before", s)
		spawn15(s)
		w("far spawned")
		await sleep(20.0)
		state("far after", s)
		await wait_for("host", "host near", 240.0)
		await sleep(4.0)
		state("near before", s)
		spawn15(s)
		await sleep(25.0)
		state("near after", s)
		await wait_for("host", "host spawned", 120.0)
		await sleep(27.0)
		state("host after", s)
		mp.set_belt_replay(false)
		await sleep(5.0)
		w("replay_on=%s" % mp.world_sync.belts_sync.get("replay_on"))
		state("off before", s)
		spawn15(s)
		await sleep(30.0)
		state("off after", s)
		mp.set_belt_replay(true)
	await sleep(3.0)
	get_tree().quit()
