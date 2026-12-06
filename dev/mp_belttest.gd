extends Node
# A guest's loose hay on the sell stand's intake belt. The host starts a fresh pile, the guest
# joins, then the guest spawns 15 straws just above the stand's belt entry. Out: MP_SYNC/belt_<role>.txt
# (the guest's belt decisions are in its mp_trace too). The host writes its money and the stand's
# scale before and after, so a sale that went through shows on the host.
# Run as mods/needle_party/mp_selftest.gd with MP_SELFTEST=host|guest and a separate APPDATA each.
var mp: Node
var o: FileAccess
const PORT := 7798


func w(s) -> void:
	o.store_line(str(s)); o.flush()


func sleep(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func stand() -> Node:
	var world: Variant = mp.world_sync.world if mp.world_sync != null else null
	var builds: Variant = world.get("builds") if world != null else null
	return builds.get("stand") if builds != null else null


func _ready() -> void:
	var role := OS.get_environment("MP_SELFTEST")
	var dir := OS.get_environment("MP_SYNC")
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
	await sleep(20.0)
	var s := stand()
	w("before: money=%s scale_strands=%s belt=%s" % [GameState.money, s.get("_scale_strands"), s.get("_belt")])
	if role == "guest":
		var live: Node = mp.world_sync.world.get("live") if "live" in mp.world_sync.world else null
		if live == null:
			live = mp.world_sync.get("strands_sync").get("live")
		var at: Vector3 = s.call("belt_entry_point")
		w("guest spawns 15 straws above the stand's belt entry %s with %s" % [at, live])
		for i in 15:
			live.call("spawn", at + Vector3(randf_range(-0.15, 0.15), 0.35 + 0.03 * i, randf_range(-0.15, 0.15)),
				Basis(), Vector3.ZERO, Color(1, 1, 1), false)
	await sleep(25.0)
	w("after: money=%s scale_strands=%s" % [GameState.money, s.get("_scale_strands")])
	await sleep(3.0)
	get_tree().quit()
