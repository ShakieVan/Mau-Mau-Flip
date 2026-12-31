extends SceneTree
# Kartenhilfe im Spiel (1.6.22): langer Text blättert per Wischen, das Fenster bleibt im Bild, „Verstanden“ bleibt erreichbar.
#   godot_run.ps1 -Script res://tests/test_ui_help_scroll.gd -Headless
# Kontrollbild (ohne -Headless): -EnvPairs 'SHOT=<Datei.png>'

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


func frames(n := 3) -> void:
	for i in n:
		await process_frame


func touch(pos: Vector2, down: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.position = pos
	t.pressed = down
	Input.parse_input_event(t)
	await frames(1)


func swipe(from: Vector2, to: Vector2) -> void:
	await touch(from, true)
	var last := from
	for i in range(1, 11):
		var d := InputEventScreenDrag.new()
		d.position = from.lerp(to, i / 10.0)
		d.relative = d.position - last
		last = d.position
		Input.parse_input_event(d)
		await frames(1)
	await touch(to, false)
	await frames(2)


func body(lines: Array) -> String:
	var b := ""
	for i in lines.size():
		b += ("[b]%s[/b]" % lines[i]) if i == 0 else ("\n\n" + str(lines[i]))
	return b


func run() -> void:
	root.size = Vector2i(1600, 720)
	var hp := HelpPopup.new()
	hp.theme = UiTheme.get_theme()
	root.add_child(hp)
	await frames()
	var closed := [0]
	hp.closed.connect(func() -> void: closed[0] += 1)
	var screen := Rect2(0, 0, 1600, 720)
	var cfg := RuleConfig.preset("familie")
	var faces := ["hell_rot_7", "hell_wuenscher_plus2", "dunkel_farbjagd", "dunkel_lila_plus5", "hell_rot_flip", "hell_blau_richtungswechsel"]
	var longest := ""
	var most := 0
	for lvl in [1.0, 1.15, 1.3]:
		UiFonts.scale = lvl
		for f in faces:
			hp.show_help(f, RulesText.face_title(f), body(RulesText.card_help(f, cfg)))
			await frames()
			var pr := Rect2(hp._panel.position, hp._panel.size)
			check(screen.encloses(pr), "%s Stufe %.2f: Fenster im Bild %s" % [f, lvl, pr])
			check(pr.encloses(hp._close_btn.get_global_rect()), "%s Stufe %.2f: Knopf im Fenster" % [f, lvl])
			var over := int(hp._body.size.y - hp._scroll.size.y)
			if lvl == 1.0 and over > 0:
				print("Text länger als das Fenster: %s um %d px" % [f, over])
			if hp._body.get_content_height() > most:
				most = hp._body.get_content_height()
				longest = f
	print("längster Text: %s, %d px" % [longest, most])
	hp.show_help(longest, RulesText.face_title(longest), body(RulesText.card_help(longest, cfg)))
	await create_timer(0.3).timeout
	var bar := hp._scroll.get_v_scroll_bar()
	var reach := int(bar.max_value - bar.page)
	check(reach > 40, "langer Text: es gibt etwas zu blättern (%d px)" % reach)
	check(hp._scroll.scroll_vertical == 0, "beginnt oben")
	var c := hp._scroll.get_global_rect().get_center()
	await swipe(c + Vector2(0, 100), c - Vector2(0, 100))
	check(hp._scroll.scroll_vertical > 20, "Wischen blättert (%d)" % hp._scroll.scroll_vertical)
	check(hp.visible and closed[0] == 0, "Wischen schließt die Hilfe nicht")
	var shot := OS.get_environment("SHOT")
	if shot != "":
		root.get_texture().get_image().save_png(shot)
	for i in 8:
		await swipe(c + Vector2(0, 110), c - Vector2(0, 110))
	await create_timer(0.8).timeout
	check(hp._scroll.scroll_vertical >= reach - 1, "Ende erreichbar (%d von %d)" % [hp._scroll.scroll_vertical, reach])
	hp.close()
	hp.show_help(longest, "x", body(RulesText.card_help(longest, cfg)))
	await frames()
	check(hp._scroll.scroll_vertical == 0, "neu geöffnet: wieder oben")
	# kurzer Text: kein Bildlauf, Fenster schmiegt sich an
	UiFonts.scale = 1.0
	hp.show_help("hell_rot_7", "Rot 7", "Kurzer Text.")
	await frames()
	check(not hp._scroll.get_v_scroll_bar().visible, "kurzer Text ohne Bildlauf")
	var btn := hp._close_btn.get_global_rect().get_center()
	await touch(btn, true)
	await touch(btn, false)
	await frames()
	check(not hp.visible, "Knopf schließt")
	hp.show_help("hell_rot_7", "Rot 7", "Kurzer Text.")
	await frames()
	await touch(Vector2(20, 700), true)
	await touch(Vector2(20, 700), false)
	await frames()
	check(not hp.visible, "Tipp daneben schließt")
	print("RESULT: %d ok, %d failed" % [ok, 1 if failed else 0])
	await CleanExit.finish(self, 1 if failed else 0)
