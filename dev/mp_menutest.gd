extends Node
# Main-menu lobby check, by hand: the host opens a lobby in the main menu (like CREATE LOBBY, over
# ENet instead of Steam) and stays there; the guest joins it. Then look at the lobby card, press F9
# on the host and try CONTINUE / LOAD GAME / NEW GAME. Both quit after MP_VIEW_SECS (default 420).
# Run as mods/needle_party/mp_selftest.gd with MP_SELFTEST=host|guest and a separate APPDATA each.
var mp: Node
const PORT := 7795


func sleep(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _ready() -> void:
	var role := OS.get_environment("MP_SELFTEST")
	var secs := float(OS.get_environment("MP_VIEW_SECS")) if OS.get_environment("MP_VIEW_SECS") != "" else 420.0
	await sleep(8.0)
	if role == "host":
		mp.host(PORT)
	else:
		await sleep(15.0)
		mp.join("127.0.0.1", PORT)
	await sleep(secs)
	get_tree().quit()
