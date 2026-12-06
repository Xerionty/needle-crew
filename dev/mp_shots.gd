extends Node
# Screenshots for docs/guides: the host opens a lobby in the main menu, the guest joins; the host
# takes shot_1_menu_lobby.png, opens the panel for shot_2_panel.png, presses CONTINUE and takes
# shot_3_world.png in the yard. PNGs go to MP_SYNC. Both quit afterwards.
# Run as mods/needle_party/mp_selftest.gd with MP_SELFTEST=host|guest and a separate APPDATA each.
var mp: Node
const PORT := 7796


func sleep(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("MP_SYNC") + "/" + name)


func _ready() -> void:
	var role := OS.get_environment("MP_SELFTEST")
	await sleep(8.0)
	if role != "host":
		await sleep(12.0)
		mp.join("127.0.0.1", PORT)
		await sleep(200.0)
		get_tree().quit()
		return
	mp.host(PORT)
	await sleep(30.0)
	await shot("shot_1_menu_lobby.png")
	mp.ui.open_panel()
	await sleep(1.5)
	await shot("shot_2_panel.png")
	mp.ui.close_panel()
	await sleep(0.5)
	mp.ui.refresh()
	mp.ui._on_continue()
	await sleep(75.0)
	await shot("shot_3_world.png")
	await sleep(3.0)
	get_tree().quit()
