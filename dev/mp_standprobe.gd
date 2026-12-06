extends Node
# The sell stand on host and guest: the host loads save slot 1 and hosts, the guest joins; both
# dump the stand's sack and price board to MP_SYNC/stand_<role>_<n>.txt a few times, then quit.
# Run as mods/needle_party/mp_selftest.gd with MP_SELFTEST=host|guest and a separate APPDATA each.
var mp: Node
const PORT := 7797


func sleep(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func node_info(n: Variant) -> String:
	if not (n is Node) or not is_instance_valid(n):
		return str(n)
	var s := "%s(%s)" % [(n as Node).name, (n as Node).get_class()]
	if n is Node3D:
		var n3 := n as Node3D
		s += " visible=%s in_tree_visible=%s scale=%s pos=%s" % [n3.visible, n3.is_visible_in_tree(), n3.scale, n3.global_position]
	return s


func dump(tag: String) -> void:
	var role := OS.get_environment("MP_SELFTEST")
	var f := FileAccess.open("%s/stand_%s_%s.txt" % [OS.get_environment("MP_SYNC"), role, tag], FileAccess.WRITE)
	var world: Variant = mp.world_sync.world if mp.world_sync != null else null
	var builds: Variant = world.get("builds") if world != null else null
	var s: Variant = builds.get("stand") if builds != null else null
	if s == null:
		f.store_line("no stand")
		return
	for v in ["_sack_fill", "_strand_bank", "_notches", "_notch_queue", "_grow", "_hold", "_sack_idle",
			"_pending", "_pending_hay", "_combo", "_scale_strands", "_weigh", "_flyer", "live"]:
		var val: Variant = s.get(v)
		f.store_line("%s = %s" % [v, node_info(val) if val is Node else str(val).substr(0, 200)])
	for v in ["_sack", "_sack_body", "_sack_mesh", "_plate", "_needle", "_price_board", "_buyers_board"]:
		f.store_line("%s = %s" % [v, node_info(s.get(v))])
	var pb: Variant = s.get("_price_board")
	if pb is Object and is_instance_valid(pb) and (pb as Object).has_method("rows"):
		f.store_line("price_board.rows() = %s" % str(pb.call("rows")).substr(0, 600))
	if s.has_method("_price_text"):
		f.store_line("_price_text() = %s" % str(s.call("_price_text")).substr(0, 300))
	f.store_line("money=%s hay_sold=%s" % [GameState.money, GameState.get("hay_sold")])


func _ready() -> void:
	var role := OS.get_environment("MP_SELFTEST")
	await sleep(6.0)
	SaveManager.block_save = true
	if role == "host":
		mp.host(PORT)
		await sleep(1.0)
		SaveManager.block_save = true
		SaveManager.begin_load(1)
		Loading.enter_scene("res://scenes/main.tscn")
	else:
		await sleep(30.0)
		mp.join("127.0.0.1", PORT)
	var t := 0.0
	while t < 200.0 and not (mp.phase == mp.Phase.IN_WORLD and mp.in_world()):
		await sleep(1.0)
		t += 1.0
		SaveManager.block_save = true
	await sleep(25.0)
	await dump("a")
	await sleep(20.0)
	await dump("b")
	await sleep(5.0)
	get_tree().quit()
