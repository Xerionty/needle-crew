extends Node
# The update hint, without a session: run with VERSION lowered (e.g. 1.0.2) so the Latest
# release on GitHub is newer. Takes upd_<n>.png of the main menu every 3 s (the hint card),
# then upd_panel.png with the panel open (the UPDATE NOW button), writes upd.txt, and quits.
# Nothing is downloaded: the button is not pressed.
var mp: Node


func sleep(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(img.get_width() / 2, img.get_height() / 2)
	img.save_png(OS.get_environment("MP_SYNC") + "/" + name)


func _ready() -> void:
	var o := FileAccess.open(OS.get_environment("MP_SYNC") + "/upd.txt", FileAccess.WRITE)
	for i in 9:
		await sleep(3.0)
		await shot("upd_%d.png" % i)
	o.store_line("VERSION=%s latest=%s zip=%s digest=%s" % [mp.VERSION, mp.latest_version, mp.latest_zip, mp.latest_digest])
	o.store_line("button: %s / blocked=%s" % [mp.update_text(), mp.update_blocked()])
	o.store_line("plain_version(crew-1.0.4p13)=%s newer(1.0.4,1.0.3)=%s newer(1.0.3,1.0.4)=%s newer(1.0.10,1.0.9)=%s" % [
		mp.plain_version("crew-1.0.4p13"), mp._newer("1.0.4", "1.0.3"), mp._newer("1.0.3", "1.0.4"), mp._newer("1.0.10", "1.0.9")])
	mp.ui.open_panel()
	await sleep(1.5)
	await shot("upd_panel.png")
	mp.ui.close_panel()
	o.close()
	await sleep(1.0)
	get_tree().quit()
