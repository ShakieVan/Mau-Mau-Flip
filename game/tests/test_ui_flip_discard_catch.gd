extends SceneTree
# Beta 1.7.1, Nutzerbefunde 01.01.2027 (headless):
# 1. Flip-Karte gelegt, auf der Rückseite der bunte Ablegen-Joker (Flip-Überraschung), noch zwei Karten: Blau schon während des Stempels
#    angetippt zählt, die eigene „Mau!“-Blase verdeckt „Ablegen“ nicht, ohne Auswahl heißt der Knopf „Nichts ablegen“, „Mau!“ beendet den
#    Zug nicht, ein Doppeltipp wählt keine Farbe, eine Meldung bei offenem Farbrad verwirft die Farbwahl nicht.
# 2. „Erwischt!“: sichtbar heißt wirksam (auch wenn der Nächste schon gehandelt hat), zwei gleichzeitig = der Erste zählt, der Zweite
#    bekommt „… war schneller.“, ein Ruf in letzter Sekunde schützt, der Knopf verschwindet dann sofort.

const CleanExit := preload("res://tests/clean_exit.gd")

var ok := 0
var fails := 0
var sent: Array = []


func check(cond: bool, what: String) -> void:
	if cond:
		ok += 1
	else:
		fails += 1
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	root.size = Vector2i(1560, 720)
	_rules()
	for big in [false, true]:
		await _flip(big, true)
		await _flip(big, false)
	await _catch_view()
	print("RESULT: %d ok" % ok if fails == 0 else "RESULT: %d ok, %d FAIL" % [ok, fails])
	await CleanExit.finish(self, 1 if fails else 0)


func _table() -> TableView:
	var t := TableView.new()
	root.add_child(t)
	var h := HandView.new()
	t.set_hand(h)
	t.director.auto_process = false
	t.action.connect(func(a: Dictionary) -> void: sent.append(a))
	sent.clear()
	return t


func _click(t: TableView, p: Vector2, on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.position = p
	t._gui_input(e)


func _flip(big: bool, early: bool) -> void:
	var what := "%s, Blau %s" % ["großer Modus" if big else "normal", "während des Stempels" if early else "nicht gewählt"]
	var c := RuleConfig.preset("familie")
	var g := RulesFixture.build(c, 3, {"finished": [2], "side": "dunkel", "hands": [["dunkel_pink_flip/hell_ablegen_joker",
		"dunkel_pink_1/hell_blau_1", "dunkel_lila_2/hell_rot_2"], ["dunkel_lila_5", "dunkel_lila_6", "dunkel_orange_6"], []],
		"top": "dunkel_pink_5/hell_gelb_3"})
	var t := _table()
	t.set_big(big)
	t.apply_view(g.view_for(0))
	var r := g.apply(0, {"a": "play", "card": RulesFixture.card(g, 0, "dunkel_pink_flip")})
	check(bool(r.ok) and g.phase() == "color", what + ": Flip-Karte gelegt, Joker oben")
	t.handle_state(g.events_for(0, r.events), g.view_for(0))
	for i in 6:
		t.director.step(30.0)
	await process_frame
	check(sent.size() == 1 and str(sent[0].get("color", "x")) == "", what + ": Ablegefarbe bleibt offen")
	r = g.apply(0, {"a": "color", "color": ""})
	t.handle_state(g.events_for(0, r.events), g.view_for(0))       # Stempel läuft, die Auswahl ist noch nicht da
	var blue := RulesFixture.card(g, 0, "hell_blau_1")
	t.hand.call("set_input_locked", false)
	t.input_locked = false
	if early:
		t.hand.call("_on_tap", blue)
		t.hand.call("touch_down", Vector2(1480, 620))               # Tipp auf „Mau!“ erreicht auch die Hand: Blau bleibt gewählt
	for i in 4:
		t.director.step(30.0)
	var b: PillButton = t._act_btns["pick"]
	check(b.visible and t.picked_cards() == ([blue] if early else []), what + ": Auswahl %s" % str(t.picked_cards()))
	check(b.text == (I18n.t("Ablegen (%d)") % 1 if early else "Nichts ablegen"), what + ": Knopf „%s“" % b.text)
	# „Mau!“: Zug und Auswahl bleiben, die Blase lässt den Knopf frei
	r = g.apply(0, {"a": "mau"})
	check(bool(r.ok) and g.phase() == "discard_pick" and g.current_seat() == 0, what + ": „Mau!“ beendet den Zug nicht")
	t.handle_state(g.events_for(0, r.events), g.view_for(0))
	var bubbles := 0
	for n in t.fx_top.get_children():
		if n is TableEffects.MauBubbleFx:
			bubbles += 1
			var ext: Rect2 = n.extent()
			check(not Rect2(n.position + ext.position, ext.size).intersects(Rect2(b.position, b.size)), what + ": Blase verdeckt den Knopf nicht")
	check(bubbles == 1, what + ": eine Blase")
	for i in 3:
		t.director.step(30.0)
	check(b.visible and t.picked_cards() == ([blue] if early else []), what + ": nach „Mau!“ unverändert")
	# Doppeltipp: zweiter Druck gleich nach dem Öffnen wählt nichts
	sent.clear()
	b.pressed.emit()
	check(t.wish_picker.mode == "wheel", what + ": Farbrad offen")
	check(t.wish_picker.title.begins_with("Du legst nichts") != early, what + ": Frage „%s“" % t.wish_picker.title)
	var q := t.wish_picker.to_global(t.wish_picker.wheel_center) + Vector2(80, 80)
	_click(t, q, true)
	_click(t, q, false)
	check(sent.is_empty() and t.wish_picker.mode == "wheel", what + ": Doppeltipp wählt keine Farbe")
	t.pick_retry()                                                  # z. B. Meldung auf ein zweites „Mau!“
	check(not b.visible and t.wish_picker.mode == "wheel", what + ": Meldung lässt das Farbrad offen")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 400:
		await process_frame
	_click(t, q, true)
	_click(t, q, false)
	check(sent.size() == 1 and str(sent[0].a) == "discard_pick" and sent[0].cards == ([blue] if early else []) and str(sent[0].color) != "",
		what + ": Farbwahl danach gesendet (%s)" % str(sent))
	t.queue_free()
	await process_frame


# Platz 0 legt ohne „Mau!“ auf 1 Karte; drei weitere Spieler
func _forgot() -> MauGame:
	var c := RuleConfig.preset("familie")
	var g := RulesFixture.build(c, 4, {"hands": [["hell_rot_1", "hell_blau_2"], ["hell_rot_3", "hell_gelb_4", "hell_gelb_5"],
		["hell_rot_6", "hell_gruen_4", "hell_gruen_5"], ["hell_gruen_6", "hell_gruen_7", "hell_gruen_8"]], "top": "hell_rot_5"})
	g.apply(0, {"a": "play", "card": RulesFixture.card(g, 0, "hell_rot_1")})
	return g


func _rules() -> void:
	var g := _forgot()
	var no := int(g.view_for(2).hints.get("catch_no", -1))
	check(g.mau_open == 0 and no > 0 and g.view_for(2).hints.catch == [0], "Fenster offen, Nummer %d" % no)
	g.apply(1, {"a": "play", "card": RulesFixture.card(g, 1, "hell_rot_3")})
	check(g.view_for(2).hints.catch == [] and not g.view_for(2).hints.has("catch_no"), "Nächster hat gelegt: neue Sicht ohne Knopf")
	check(not bool(g.apply(2, {"a": "catch", "target": 0}).ok), "ohne Nummer (ältere App): zu spät wie bisher")
	check(not bool(g.apply(2, {"a": "catch", "target": 0, "no": no + 1}).ok), "falsche Nummer zählt nicht")
	var r := g.apply(2, {"a": "catch", "target": 0, "no": no})
	check(bool(r.ok) and (g.hands[0] as Array).size() == 1 + g.config.mau_penalty and g.current_seat() == 2, "angezeigter Knopf wirkt noch, der Zug bleibt")
	r = g.apply(3, {"a": "catch", "target": 0, "no": no})
	check(not bool(r.ok) and str(r.reason) == "%s war schneller." % g.players[2].name, "zweiter Erwischer: „%s“" % r.reason)
	check((g.hands[0] as Array).size() == 1 + g.config.mau_penalty, "nur einmal Strafe")
	check(RulesFixture.invariants(g) == "", "Zustand in Ordnung: " + RulesFixture.invariants(g))
	# fast gleichzeitig, bevor der Nächste handelt
	g = _forgot()
	no = int(g.view_for(1).hints.catch_no)
	check(bool(g.apply(3, {"a": "catch", "target": 0, "no": no}).ok), "gleichzeitig: der Erste erwischt")
	check(str(g.apply(1, {"a": "catch", "target": 0, "no": no}).reason).ends_with("war schneller."), "gleichzeitig: der Zweite erfährt es")
	# Ruf in letzter Sekunde, auch wenn der Nächste schon gelegt hat
	g = _forgot()
	g.apply(1, {"a": "play", "card": RulesFixture.card(g, 1, "hell_rot_3")})
	check(bool(g.apply(0, {"a": "mau"}).ok), "später Ruf schützt noch")
	check(not bool(g.apply(2, {"a": "catch", "target": 0, "no": no}).ok) and (g.hands[0] as Array).size() == 1, "nach dem Ruf kein Erwischen")
	# Der Vergessliche war selbst wieder dran: vorbei
	g = _forgot()
	g.apply(1, {"a": "play", "card": RulesFixture.card(g, 1, "hell_rot_3")})
	g.apply(2, {"a": "play", "card": RulesFixture.card(g, 2, "hell_rot_6")})
	g.apply(3, {"a": "play", "card": RulesFixture.card(g, 3, "hell_gruen_6")})
	check(g.current_seat() == 0, "Vergesslicher wieder dran")
	g.apply(0, {"a": "draw"})
	check(not bool(g.apply(2, {"a": "catch", "target": 0, "no": no}).ok), "nach seinem nächsten Zug kein Erwischen")
	var g2 := MauGame.from_dict(_forgot().to_dict())
	check(int(g2.view_for(1).hints.catch_no) == no, "Nummer bleibt im Spielstand")


func _catch_view() -> void:
	var g := _forgot()
	var t := _table()
	t.apply_view(g.view_for(2))
	await process_frame
	var node: OpponentSeat = t.seat_node(0)
	check(node.catchable, "Knopf sichtbar")
	var p := node.to_global(node._catch_rect().get_center())
	# Nächster legt: Der Knopf steht noch (Animation läuft) und wirkt beim Drücken, auch während der Flip-Sperre
	var r := g.apply(1, {"a": "play", "card": RulesFixture.card(g, 1, "hell_rot_3")})
	t.handle_state(g.events_for(2, r.events), g.view_for(2))
	check(node.catchable, "während der Animation weiter sichtbar")
	t.input_locked = true
	_click(t, p, true)
	check(sent.size() == 1 and str(sent[0].a) == "catch", "Drücken genügt (%s)" % str(sent))
	_click(t, p, false)
	check(sent.size() == 1, "Loslassen sendet nicht noch einmal")
	t.input_locked = false
	check(not sent.is_empty() and bool(g.apply(2, sent[0]).ok), "sichtbarer Knopf hat erwischt")
	t.queue_free()
	# jemand war schneller bzw. „Mau!“ in letzter Sekunde: Knopf sofort weg, auch hinter laufenden Animationen
	for a in [[3, {"a": "catch", "target": 0}], [0, {"a": "mau"}]]:
		g = _forgot()
		t = _table()
		t.apply_view(g.view_for(1))
		t.handle_state([], g.view_for(1))
		t.handle_state([{"e": "draw", "seat": 3, "count": 1}], g.view_for(1))
		node = t.seat_node(0)
		r = g.apply(int(a[0]), a[1])
		t.handle_state(g.events_for(1, r.events), g.view_for(1))
		check(not node.catchable, "%s: Knopf sofort weg" % str(a[1].a))
		for i in 3:
			t.director.step(0.01)
		check(not node.catchable, "%s: eine ältere Sicht bringt ihn nicht zurück" % str(a[1].a))
		t.queue_free()
	await process_frame
