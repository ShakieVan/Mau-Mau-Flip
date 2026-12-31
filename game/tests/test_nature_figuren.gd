extends SceneTree
# Mau-Mau Flip (Beta 1.6.21): Natur-Figuren (docs/module/natur.md Abschnitt 15; nature_figures.gd). Headless an einer echten TableView:
#   - Daten: jede Figur hat einen Tabelleneintrag und umgekehrt (kein Bestand, nicht in nature_day/nature_night), 15 Tag, 14 Nacht,
#   - Zeichnungen: jedes Teil lässt sich rastern und ist nicht leer; der Aufbau einer Figur dauert nicht lange,
#   - nature_check je Figur (Größen × 2/4/8 Spieler: Sichtbarkeit, Aufräumen, Treffer, Abgang ≤ 0,5 s, Bestimmtheit),
#   - Antippen: jede Figur reagiert sichtbar (Lage, Größe oder Deckkraft anders als ohne Tipp) und kehrt zurück bzw. ist voraus,
#   - Bodenfiguren bleiben auf der Plattform, Blick in Laufrichtung.
# NUR=<id,…> beschränkt auf einzelne Figuren.

const CleanExit := preload("res://tests/clean_exit.gd")
const NatureCheck := preload("res://tests/nature_check.gd")
const NT := preload("res://scripts/ui/nature_table.gd")
const Fig := preload("res://scripts/ui/nature_figures.gd")
const Day := preload("res://scripts/ui/nature_day.gd")
const Night := preload("res://scripts/ui/nature_night.gd")

var ok := 0
var fails := 0
var t: TableView
var nf: NatureFx


func check(cond: bool, what: String) -> void:
	if cond:
		ok += 1
	else:
		fails += 1
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	t = NatureCheck.make_table(self)
	nf = t.nature
	t.fun.cat_chance = 0.0
	data_checks()
	var only := OS.get_environment("NUR")
	var slow := 0
	for id in Fig.data():
		if only != "" and not only.split(",").has(id):
			continue
		slow = maxi(slow, art_checks(id))
		var errs := NatureCheck.check_creature(nf, id)
		check(errs.is_empty(), "nature_check %s: %d Funde %s" % [id, errs.size(), str(errs.slice(0, 6))])
	NatureCheck.resize(t, Vector2(1600, 720))
	NatureCheck.show(t, 4, 1)
	for id in Fig.data():
		if only == "" or only.split(",").has(id):
			tap_checks(id)
			ground_checks(id)
	print("Aufbau der aufwendigsten Figur: %d ms" % slow)
	print("RESULT: %d ok, %d failed" % [ok, fails])
	await CleanExit.finish(self, 0 if fails == 0 else 1)


func data_checks() -> void:
	var n := {"tag": 0, "nacht": 0}
	for id in Fig.data():
		var e := NT.entry(id)
		check(not e.is_empty() and not bool(e["bestand"]), "%s steht in der Tabelle" % id)
		check(Day.make(id) == null and Night.make(id) == null, "%s gibt es nur als Figur" % id)
		check(nf.can_make(id), "NatureFx kennt %s" % id)
		check(str(e["tipp"]) == str(Fig.data()[id]["tipp"]), "%s: Reaktion wie in der Tabelle" % id)
		n[e["seite"]] += 1
	check(n["tag"] == 15 and n["nacht"] == 14, "15 Tag- und 14 Nacht-Figuren (%s)" % str(n))
	check(Fig.make("eule") == null and Fig.make("") == null, "make: Unbekanntes und andere Tiere = null")


func art_checks(id: String) -> int:
	var t0 := Time.get_ticks_msec()
	nf.spawn(id, 3)
	var ms := Time.get_ticks_msec() - t0
	var c := nf.creature()
	var parts: Array = c.get("parts")
	check(parts.size() == (Fig.data()[id]["teile"] as Array).size(), "%s: alle Teile gerastert" % id)
	for i in parts.size():
		var img: Image = (parts[i]["tex"] as Texture2D).get_image()
		check(img.get_used_rect().has_area(), "%s: Teil %d ist nicht leer" % [id, i])
	return ms


func tap_checks(id: String) -> void:
	nf.spawn(id, 5, {"still": true})
	var c := nf.creature() as NatureCreature
	var at := lerpf(c.in_s, c.dur - c.out_s, 0.4)
	var times := [0.12, 0.2, 0.3, 0.5, 0.8]
	var plain: Array = times.map(func(x: float) -> Dictionary: return c.call("state", 0, at + x))
	nf.seek(at)
	c.tap_at = at
	c.on_tap((c.call("hull", (c.get("pose") as Array)[0]) as Rect2).get_center())
	check(int(c.get("tip_i")) == 0, "%s: der Tipp gilt dem nächsten Exemplar" % id)
	var most := 0.0
	for i in times.size():
		var a: Dictionary = plain[i]
		var b: Dictionary = c.call("state", 0, at + float(times[i]))
		most = maxf(most, (a["p"] as Vector2).distance_to(b["p"]) / 8.0)
		most = maxf(most, absf(float(a["rot"]) - float(b["rot"])) * 8.0)
		most = maxf(most, maxf(absf(float(a["sy"]) - float(b["sy"])), absf(float(a["a"]) - float(b["a"]))) * 8.0)
	check(most >= 1.0 or c.get("tip") == "zieht", "%s: Reaktion „%s“ ist zu sehen (%.2f)" % [id, c.get("tip"), most])
	for x in [0.1, 0.4, 1.0, 2.0]:
		nf.seek(at + float(x))


func ground_checks(id: String) -> void:
	nf.spawn(id, 9, {"still": true})
	var c := nf.creature() as NatureCreature
	if str(c.get("art")) == "band":
		var a: Dictionary = c.call("state", 0, c.in_s)
		var b: Dictionary = c.call("state", 0, c.dur - c.out_s)
		var dx := (b["g"] as Vector2).x - (a["g"] as Vector2).x
		check(signf(dx) == float(c.get("f")) and absf(dx) > 40.0, "%s: läuft in Blickrichtung (%.0f px)" % [id, dx])
	if NT.entry(id)["ort"] == "band_vorn_seite":
		for i in (c.get("cop") as Array).size():
			for x in [0.2, 0.5, 0.8]:
				var g: Vector2 = c.call("state", i, c.dur * float(x))["g"]
				var best := INF
				for w in range(80, 641):
					best = minf(best, g.distance_to(c.band(w * 0.25, 0.55)))
				check(best < 6.0, "%s: Exemplar %d steht auf der Plattform (%.1f px)" % [id, i, best])
