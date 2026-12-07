extends Node
# How big a hay pile (kind 1, TUFT) and a wad (kind 0) are drawn on a belt: the game's own drawer
# (BeltRunBatch) against mp_belt_show's sums (_kd, _locals_for). 2026-12-07: on a guest a 40-strand
# pile on the stand's belt was drawn at about a third of the host's size (mp_piletest belt rounds).
# Host makes a fresh game, guest joins; both write MP_SYNC/draw_<role>.txt and quit.
# Run as mods/needle_party/mp_selftest.gd with MP_SELFTEST=host|guest and a separate APPDATA each.
var mp: Node
var o: FileAccess
var dir := ""
var role := ""
const PORT := 7797


func w(s) -> void:
	o.store_line(str(s)); o.flush()


func sleep(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func sc(t: Variant) -> String:
	if t is Transform3D:
		return str((t as Transform3D).basis.get_scale().snapped(Vector3.ONE * 0.0001))
	return "?" + type_string(typeof(t))


func dump_kd(tag: String, kd: Variant) -> void:
	if not (kd is Object):
		w("%s kd: %s" % [tag, kd])
		return
	var bits := PackedStringArray()
	for p in (kd as Object).get_property_list():
		var nm := String(p["name"])
		if nm.begins_with("_") or nm in ["script", "RefCounted", "Built-in script"] or int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = (kd as Object).get(nm)
		var vs := str(v)
		if v is Array:
			vs = "Array[%d]" % (v as Array).size()
		bits.append("%s=%s" % [nm, vs.substr(0, 80)])
	w("%s kd props: %s" % [tag, ", ".join(bits)])


func probe() -> void:
	var cls: Variant = null
	for c in ProjectSettings.get_global_class_list():
		if String(c["class"]) == "BeltRunBatch":
			cls = load(String(c["path"]))
	var host: Variant = cls.get("instance") if cls != null else null
	w("BeltRunBatch.instance: %s" % host)
	var show: Variant = mp.get("belt_show")
	w("mp.belt_show: %s active=%s" % [show, show.get("active") if show != null else "-"])
	for kind in [0, 1]:
		var kd: Variant = host.call("_kind_draw", kind) if host != null else null
		dump_kd("kind %d" % kind, kd)
		for n in [1, 10, 40, 62, 120]:
			var line := "kind %d strands %d:" % [kind, n]
			if host != null and kd != null:
				line += " _scale_for=%s" % host.call("_scale_for", kd, n)
				var poses: Variant = host.call("poses_for", kd, n, 1.0, true)
				line += " poses_for=%s" % ("Array[%d] first %s" % [(poses as Array).size(), sc((poses as Array)[0]) if (poses as Array).size() > 0 else "-"] if poses is Array else str(poses).substr(0, 120))
				var locs: Variant = host.call("_locals_for", kd, kind, n, 1.0)
				line += " _locals_for=%s" % ("Array[%d] first %s" % [(locs as Array).size(), sc((locs as Array)[0]) if (locs as Array).size() > 0 else "-"] if locs is Array else str(locs).substr(0, 120))
			var pic: Variant = cls.call("picture_of", kind, n, true) if cls != null else null
			if pic is Array:
				var ss := PackedStringArray()
				for p in pic:
					if p is Dictionary:
						ss.append(sc(p.get("local")))
				line += " picture_of=[%s]" % ", ".join(ss)
			if show != null:
				var mk: Variant = show.call("_kd", kind)
				if mk is Array and (mk as Array).size() >= 8:
					line += " | mod base_scale=%s by_strands=%s fallback=%s" % [mk[2], mk[6], pow(maxf(float(n), 1.0) / 50.0, 1.0 / 3.0) * 0.42]
			w(line)
	# (2) how picture_of is put together for a pile: rest * pose * part local, or pose * rest * local
	var kd1: Variant = host.call("_kind_draw", 1) if host != null else null
	if kd1 != null:
		var lv: Array = kd1.get("levels")
		for li in lv.size():
			var parts: Variant = lv[li]
			var ds := PackedStringArray()
			if parts is Array:
				for q in parts:
					ds.append("%s:%s" % [type_string(typeof(q)), (q as Dictionary).keys() if q is Dictionary else ""])
			w("kind 1 level %d: %s" % [li, ", ".join(ds)])
		var rest: Basis = kd1.get("rest")
		for n in [10, 40, 120]:
			var poses: Array = host.call("poses_for", kd1, n, 1.0, true)
			var pic: Array = cls.call("picture_of", 1, n, true)
			var l0: Array = lv[0]
			for i in mini(mini(poses.size(), pic.size()), l0.size()):
				var loc: Transform3D = (l0[i] as Dictionary).get("local", Transform3D())
				var want: Transform3D = (pic[i] as Dictionary).get("local")
				var pa: Transform3D = Transform3D(rest, Vector3.ZERO) * (poses[i] as Transform3D) * loc
				var pb: Transform3D = (poses[i] as Transform3D) * Transform3D(rest, Vector3.ZERO) * loc
				var pc: Transform3D = Transform3D(rest, Vector3.ZERO) * loc * (poses[i] as Transform3D)
				w("pile %d part %d: A=%s B=%s C=%s pose=%s want=%s" % [n, i, pa.is_equal_approx(want), pb.is_equal_approx(want),
					pc.is_equal_approx(want), poses[i], want])
	# (3) guest: would the host's pile copy take our straw?
	var props0: Node = mp.world_sync.world.get("props")
	var live: Node = mp.world_sync.world.get("live")
	for it in props0.get("items"):
		if it is HayTuft and is_instance_valid(it):
			w("pile %d copy=%s takes_straw=%s claim=%s frozen=%s _tuft_taking=%s reach=%s" % [int(it.get_meta("mp_id", 0)),
				it.has_meta("mp_copy"), it.call("takes_straw"), it.get_meta("machine_claim", null), (it as RigidBody3D).freeze,
				live.call("_tuft_taking", (it as Node3D).global_position), it.call("reach")])
	# a real pile: what its own model is drawn at
	var props: Node = mp.world_sync.world.get("props")
	var made: Variant = props.call("spawn", "hay_tuft", Transform3D(Basis(), Vector3(0, -50, 0)), {})
	if made != null:
		for n in [1, 10, 40, 62, 120]:
			made.call("set_strands", n)
			var model: Variant = made.call("model_node")
			w("HayTuft strands %d: size_index=%s scale_for_count=%s size_for=%s scale_for=%s model=%s draw_scale=%s" % [n,
				made.get("_size_index"), made.call("scale_for_count", n), made.call("size_for", n), made.call("scale_for", n),
				(model as Node3D).scale if model is Node3D else "-", made.get("_draw_scale")])
		props.call("remove", made)


func _ready() -> void:
	role = OS.get_environment("MP_SELFTEST")
	dir = OS.get_environment("MP_SYNC")
	o = FileAccess.open(dir + "/draw_" + role + ".txt", FileAccess.WRITE)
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
	while t < 240.0 and not (mp.world_sync != null and mp.world_sync.world != null and (mp.is_host or mp.phase == mp.Phase.IN_WORLD)):
		await sleep(1.0)
		t += 1.0
		SaveManager.block_save = true
	await sleep(8.0)
	if role == "host":
		# a pile of the host's for the guest to look at
		var lv0: Node = mp.world_sync.world.get("live")
		var pl := mp.world_sync.player as Node3D
		var at := pl.global_position + pl.global_basis.z * -3.0
		for k in 40:
			lv0.call("spawn", at + Vector3(randf_range(-0.2, 0.2), 0.3 + 0.02 * k, randf_range(-0.2, 0.2)), Basis(), Vector3.ZERO, Color(1, 1, 1), false)
	await sleep(15.0)
	w("ready after %ss" % t)
	probe()
	w("done")
	var other := "guest" if role == "host" else "host"
	var u := 0.0
	while u < 60.0 and not FileAccess.get_file_as_string(dir + "/draw_" + other + ".txt").contains("done"):
		await sleep(1.0)
		u += 1.0
	get_tree().quit()
