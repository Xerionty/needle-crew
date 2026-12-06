extends Node
# Look-and-see session, no checks: the host loads save slot 1 and hosts, the guest joins, both stay
# in the world for MP_VIEW_SECS seconds (default 300) for screenshots, then quit. Saving is off.
# Run as mods/needle_party/mp_selftest.gd with MP_SELFTEST=host|guest and a separate APPDATA each.
var mp: Node
const PORT := 7794


func sleep(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _ready() -> void:
	var role := OS.get_environment("MP_SELFTEST")
	var secs := float(OS.get_environment("MP_VIEW_SECS")) if OS.get_environment("MP_VIEW_SECS") != "" else 300.0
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
	while t < secs + 60.0:
		await sleep(1.0)
		t += 1.0
		SaveManager.block_save = true
	get_tree().quit()
