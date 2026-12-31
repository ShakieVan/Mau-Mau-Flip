extends "res://tests/test_nature_tag_shot.gd"
# Kontrollbilder der Natur-Figuren (Beta 1.6.21; docs/module/natur.md Abschnitt 15; „_shot“: vom Testlauf ausgenommen):
#   tools/godot_run.ps1 -Script res://tests/test_nature_figuren_shot.gd -Resolution 1600x720 -Timeout 100 -Extra '--rendering-driver','opengl3_angle'
# Je Seite eine Übersicht (Ausschnitt um die Figur in der Hauptphase, am echten Tisch): optik_<Stand>_figuren_tag.png / _nacht.png, dazu
# optik_<Stand>_figuren_tisch.png (ganzer Tisch mit vier Figuren). SPIELER=<n> (Standard 4, Zusatz _<n>sp), STAND (Standard 1621), SHOT_DIR,
# TIPP=<s> (so viele Sekunden nach einem Tipp, Zusatz _tipp), SEED (Standard 5).

const Fig := preload("res://scripts/ui/nature_figures.gd")
const NT := preload("res://scripts/ui/nature_table.gd")


func run() -> void:
	dir = OS.get_environment("SHOT_DIR")
	if dir == "":
		dir = ProjectSettings.globalize_path("res://").path_join("../docs/module").simplify_path()
	stand = OS.get_environment("STAND") if OS.get_environment("STAND") != "" else "1621"
	var n := maxi(OS.get_environment("SPIELER").to_int(), 0)
	var tipp := OS.get_environment("TIPP")
	var sd := OS.get_environment("SEED").to_int() if OS.get_environment("SEED") != "" else 5
	var zusatz := ("_%dsp" % n if n > 0 else "") + ("_tipp" if tipp != "" else "")
	await open_table(n if n > 0 else 4)
	var full: Array[Image] = []
	for side in ["tag", "nacht"]:
		ts.table.set_night(0.0 if side == "tag" else 1.0)
		await frames()
		var cuts: Array[Image] = []
		for id in Fig.data():
			if NT.entry(id)["seite"] != side:
				continue
			nf.spawn(id, sd, {"still": true})
			var c := nf.creature() as NatureCreature
			var at := lerpf(c.in_s, c.dur - c.out_s, 0.5)
			for u in [0.5, 0.4, 0.6, 0.3, 0.7, 0.2, 0.8]:
				at = lerpf(c.in_s, c.dur - c.out_s, float(u))
				nf.seek(at)
				if nf.world_bounds().has_area() and float(c.call("covered", nf.world_bounds())) < 0.1:
					break
			if tipp != "":
				c.tap_at = at
				c.on_tap(c.bounds().get_center())
				nf.seek(at + tipp.to_float())
			await frames()
			var img := root.get_texture().get_image()
			var k := img.get_width() / 1600.0
			var w := Vector2(400, 260) * k
			var p := (focus(c) - w * 0.5).clamp(Vector2.ZERO, Vector2(img.get_size()) - w)
			cuts.append(img.get_region(Rect2i(Vector2i(p), Vector2i(w))))
			if id in ["entenfamilie", "wolkenwal", "pinguine", "nachtzug"]:
				full.append(img)
		_sheet(cuts, 5, 380, dir.path_join("optik_%s_figuren_%s%s.png" % [stand, side, zusatz]))
	_sheet(full, 2, 950, dir.path_join("optik_%s_figuren_tisch%s.png" % [stand, zusatz]))
	Engine.time_scale = 1.0
	print("RESULT: 1 ok")
	quit(0)
