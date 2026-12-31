extends SceneTree
# Einstellungen (Hauptmenü und im Spiel) bleiben in jeder Sprache und Schriftgröße im Bild (1.6.23): Fenster, „Schließen“ und
# Bildlauf ragen nicht über den Rand; passen die zwei Spalten nicht nebeneinander, stehen sie untereinander.
#   godot_run.ps1 -Script res://tests/test_ui_settings_fit.gd -Headless
# Kontrollbild (ohne -Headless): -EnvPairs 'SHOT=<Datei.png>' → im Spiel, englisch, „Sehr groß“

const CleanExit := preload("res://tests/clean_exit.gd")

var ok := 0
var failed := false


func _initialize() -> void:
	call_deferred("run")


func check(cond: bool, what: String) -> void:
	if cond:
		ok += 1
	else:
		failed = true
		print("FAIL: " + what)


func frames(n := 4) -> void:
	for i in n:
		await process_frame


# Rechter Rand aller sichtbaren Bedienelemente und Texte
func right_edge(n: Node, out: Array) -> void:
	if n is Control and not (n as Control).is_visible_in_tree():
		return
	if n is Button or n is Label or n is Slider or n is LineEdit:
		var r := (n as Control).get_global_rect()
		if r.end.x > float(out[0]):
			out[0] = r.end.x
			out[1] = str(n.name) + " „" + str(n.get("text")) + "“"
	for c in n.get_children():
		right_edge(c, out)


func fits(node: Control, what: String, limit: float) -> void:
	var e := [0.0, ""]
	right_edge(node, e)
	check(float(e[0]) <= limit, "%s: %s bis x = %.0f (höchstens %.0f)" % [what, e[1], e[0], limit])


func run() -> void:
	root.size = Vector2i(1600, 720)
	var shot := OS.get_environment("SHOT")
	for lang in ["de", "en"]:
		I18n.set_language(lang)
		UiFonts.set_level("normal", root)
		var nav := ScreenNav.new()
		root.add_child(nav)
		await frames()
		var scr := SettingsScreen.new()
		nav.push(scr, false)
		var ov := IngameSettings.open(root, true)
		await frames()
		for lvl in ["normal", "gross", "sehr_gross", "normal"]:
			UiFonts.set_level(lvl, root)
			await frames(6)
			fits(ov, "im Spiel %s %s" % [lang, lvl], 1600.0 - 90.0)
			check(ov._card.get_global_rect().end.x <= 1511.0, "im Spiel %s %s: Karte im Bild %s" % [lang, lvl, ov._card.get_global_rect()])
			fits(scr, "Hauptmenü %s %s" % [lang, lvl], 1600.0)
			var pick := ov.find_child("Schrift", true, false) as Control
			var area := ov.find_child("Inhalt", true, false) as Control
			check(area.get_global_rect().grow(2.0).encloses(pick.get_global_rect()), "%s %s: Schriftauswahl bleibt im Blick" % [lang, lvl])
			var cols := ov.find_child("Spalten", true, false) as BoxContainer
			print("%s %s: im Spiel %s" % [lang, lvl, "untereinander" if cols != null and cols.vertical else "nebeneinander"])
			if lvl == "normal":
				check(cols != null and not cols.vertical, "%s normal: zwei Spalten nebeneinander" % lang)
			if shot != "" and lang == "en" and lvl == "sehr_gross":
				await create_timer(0.4).timeout
				root.get_texture().get_image().save_png(shot)
		# gleich mit großer Schrift geöffnet
		ov.queue_free()
		UiFonts.set_level("sehr_gross", root)
		ov = IngameSettings.open(root, true)
		await frames(6)
		fits(ov, "im Spiel %s, mit sehr großer Schrift geöffnet" % lang, 1510.0)
		ov.queue_free()
		nav.queue_free()
		await frames()
	UiFonts.set_level("normal", root)
	I18n.set_language("de")
	print("RESULT: %d ok, %d failed" % [ok, 1 if failed else 0])
	await CleanExit.finish(self, 1 if failed else 0)
