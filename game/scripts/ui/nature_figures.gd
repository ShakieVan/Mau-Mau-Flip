extends RefCounted
# Mau-Mau Flip (Beta 1.6.21): „Natur-Figuren“ – 29 weitere Natur-Überraschungen (docs/module/natur.md Abschnitt 15). Zeichnungen und
# Bewegung stehen als Daten in nature_figures_data.gd (erzeugt von tools/natur/figuren.mjs); dieselben Daten und dieselbe Rechnung hat
# der Browser-Client in webclient/natur_figuren.js. Hier steht nur das Puppenspiel: Teile als Texturen, Bahnen, Reaktionen.
# NatureFx findet die Figuren über static func make(id) -> NatureCreature. Pose rein aus Samen und Zeit (Vertrag nature_creature.gd).
# Bahnen: quer (durch den Himmel), band (auf der Plattform), steht (wächst aus der Plattform), steigt und faellt (hinter der Plattform).

const DayScript := preload("res://scripts/ui/nature_day.gd")
const DataScript := preload("res://scripts/ui/nature_figures_data.gd")
const GR := 1.3            # Weltpixel je Zeichen-Einheit (mal „sk“ der Figur)
const SS := 1.6            # Auflösung der Teile (Handys zeigen den Tisch etwa 1,5-fach)
const TIP_GAP := 0.15      # die übrigen Exemplare reagieren nacheinander

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(DataScript.JSON_TEXT)
	return _data


static func make(id: String) -> NatureCreature:
	return Figur.new(data()[id]) if data().has(id) else null


class Figur extends DayScript.Day:
	var d: Dictionary = {}
	var b: Dictionary = {}          # Bahn
	var art := ""
	var tip := ""
	var parts: Array = []           # [{tex, p, b, nur}]
	var cop: Array = []             # [[dx, dy, sk], …] Exemplare
	var vb := Rect2()
	var hu := Rect2()
	var f := 1.0
	var ph := 0.0
	var p0 := Vector2.ZERO
	var p1 := Vector2.ZERO
	var bt: Dictionary = {}
	var d0 := 0.0
	var way := 0.0
	var tip_i := 0
	var takt := PackedFloat32Array()   # Zeitanteile entlang des Wegs (hinter Plätzen und Karten zügiger)
	var pose: Array = []            # je Exemplar {p, g, rot, sx, sy, a, ta}

	func _init(p_data: Dictionary) -> void:
		d = p_data

	func setup(_c: Dictionary) -> void:
		b = d["bahn"]
		art = str(b["art"])
		tip = str(d["tipp"])
		cop = d["versatz"]
		s = float(d["sk"]) * GR
		var q: Array = d["vb"]
		vb = Rect2(float(q[0]), float(q[1]), float(q[2]), float(q[3]))
		q = d["huelle"]
		hu = Rect2(float(q[0]), float(q[1]), float(q[2]), float(q[3]))
		f = 1.0 if rng.randf() < 0.5 else -1.0
		ph = rng.randf() * TAU
		_make_parts()
		match art:
			"quer":
				_setup_quer()
			"band":
				_setup_band()
			"steht":
				_setup_band()
				in_s = 0.7
				out_s = 0.6
			_:
				_setup_auf_ab()

	func _make_parts() -> void:
		var head := "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='%s %s %s %s'><defs>%s</defs>" % [int(vb.size.x),
			int(vb.size.y), vb.position.x, vb.position.y, vb.size.x, vb.size.y, d["defs"]]
		for e in d["teile"]:
			var img := Image.new()
			if img.load_svg_from_string(head + str(e["svg"]) + "</svg>", s * SS) == OK:
				parts.append({"tex": ImageTexture.create_from_image(img), "p": Vector2(float(e["p"][0]), float(e["p"][1])), "b": e["b"], "nur": str(e.get("nur", ""))})

	func bv(key: String, def := 0.0) -> float:
		return float(b.get(key, def))

	# Hülle eines Exemplars (Maßstab sc, Blickrichtung f) am Ursprung p
	func hull_at(p: Vector2, sc: float) -> Rect2:
		var x := hu.position.x if f > 0.0 else -hu.end.x
		return Rect2(p + Vector2(x, hu.position.y) * s * sc, hu.size * s * sc)

	# Reicht das Gespann in Laufrichtung nach vorn bzw. nach hinten (Weltpixel ab Ursprung)?
	func reach(sign_x: float) -> float:
		var m := 0.0
		for c in cop:
			m = maxf(m, sign_x * float(c[0]) + (hu.end.x if sign_x > 0.0 else -hu.position.x) * float(c[2]))
		return m * s

	func _setup_quer() -> void:
		var r: Rect2 = ctx["ort"]
		var w := table_size().x
		var hr := reach(1.0)
		var hl := reach(-1.0)
		var wob := bv("welle")
		var ya := r.position.y - hu.position.y * s + wob + bv("hub")
		var yb := maxf(ya + 30.0, r.end.y - hu.end.y * s - wob)
		var best := INF
		for i in 9:
			var y := lerpf(ya, yb, i / 8.0)
			var cost := rng.randf() * 0.08
			for j in 24:
				cost += covered(hull_at(Vector2(w * (j + 0.5) / 24.0, y), 1.0)) / 24.0
			if cost < best:
				best = cost
				p0.y = y
		p0.x = -hr if f > 0.0 else w + hr
		p1 = Vector2(w + hl if f > 0.0 else -hl, p0.y)
		_setup_takt(func(v: float) -> Vector2: return p0.lerp(p1, v))
		in_s = dur * minf((hr + hl) / (w + hr + hl), 0.3)
		out_s = in_s

	func _setup_band() -> void:
		bt = band_track(160.0, 20.0, 0.55)
		var total := float(bt["len"])
		var hr := maxf(0.0, reach(1.0) - hu.end.x * s)
		var hl := maxf(0.0, reach(-1.0) + hu.position.x * s)
		way = minf(bv("tempo") * GR * dur, total - hr - hl)
		var lo := (hl if f > 0.0 else hr + way)
		var hi := (total - hr - way if f > 0.0 else total - hl)
		var best := INF
		for i in 25:
			var a := lerpf(lo, hi, i / 24.0)
			var cost := rng.randf() * 0.1
			for j in 8:
				cost += covered(hull_at(along(bt, a + f * way * j / 7.0), 1.0)) / 8.0
			if cost < best:
				best = cost
				d0 = a
		if way > 0.0:
			_setup_takt(func(v: float) -> Vector2: return along(bt, d0 + f * way * v))
		in_s = 0.6
		out_s = 0.6

	# Zeit entlang des Wegs verteilen: wo die Figur verdeckt wäre, läuft sie bis zu dreimal so schnell (sonst sieht man sie bei
	# 8 Spielern kaum). at: Anteil des Wegs → Ursprung
	func _setup_takt(at: Callable) -> void:
		var g: Array = []
		for j in 41:
			g.append(lerpf(1.0, 0.3, clampf((covered(hull_at(at.call(j / 40.0), 1.0)) - 0.25) / 0.2, 0.0, 1.0)))
		var sum := 0.0
		takt = PackedFloat32Array([0.0])
		for j in range(1, 41):
			sum += (float(g[maxi(j - 2, 0)]) + 2.0 * float(g[j - 1]) + 2.0 * float(g[j]) + float(g[mini(j + 1, 40)])) / 6.0
			takt.append(sum)
		for j in 41:
			takt[j] /= sum

	# Anteil der Zeit → Anteil des Wegs
	func warp(u: float) -> float:
		if takt.is_empty():
			return u
		var j := clampi(takt.bsearch(u), 1, 40)
		return (j - 1 + clampf((u - takt[j - 1]) / maxf(takt[j] - takt[j - 1], 1e-5), 0.0, 1.0)) / 40.0

	func _setup_auf_ab() -> void:
		var sz := table_size()
		var up := art == "steigt"
		var lo := INF
		var hi := -INF
		for c in cop:
			lo = minf(lo, (float(c[1]) + hu.position.y * float(c[2])) * s)
			hi = maxf(hi, (float(c[1]) + hu.end.y * float(c[2])) * s)
		var ground := sz.y * 0.44
		p0.y = ground if up else -hi
		p1.y = -hi if up else ground - minf(lo - hu.position.y * s, 0.0)
		var best := INF
		for i in 31:
			var x := sz.x * lerpf(0.14, 0.86, i / 30.0)
			var cost := rng.randf() * 0.08
			for j in 10:
				cost += covered(hull_at(Vector2(x, lerpf(0.05, 0.36, j / 9.0) * sz.y), 1.0)) / 10.0
			if cost < best:
				best = cost
				p0.x = x
		p1.x = p0.x
		in_s = 1.0 if up else dur * 0.18
		out_s = dur * 0.18 if up else 1.0

	# Zustand des Exemplars i zur Zeit tt
	func state(i: int, tt: float) -> Dictionary:
		var c: Array = cop[i]
		var off := Vector2(float(c[0]) * f, float(c[1])) * s
		var ta := since_tap(tt)
		if ta >= 0.0:
			ta -= TIP_GAP * absi(i - tip_i)
		var tau := tt
		if tip == "zieht" and tap_at >= 0.0 and tt > tap_at:
			tau -= minf(tt - tap_at, 1.6)
		var u := clampf(tau / maxf(dur, 0.01), 0.0, 1.0)
		if art == "quer" or art == "band":
			u = warp(u)
		if b.has("kurve"):
			u = pow(u, bv("kurve"))
		var dash := 0.0
		if tip == "weg" and tap_at >= 0.0 and tt > tap_at:
			var q := clampf((tt - tap_at) / 0.6, 0.0, 1.0)
			dash = 130.0 * (1.0 - (1.0 - q) * (1.0 - q))
		var p := Vector2.ZERO
		var rot := 0.0
		var a := 1.0
		var sx := float(c[2])
		var sy := sx
		var hz := bv("hz")
		var om := TAU * hz
		var hop := bv("hub") * absf(sin(PI * hz * tau + i * 0.9 + (ph if art == "band" else 0.0)))
		match art:
			"quer":
				p = Vector2(lerpf(p0.x, p1.x, u) + f * dash, p0.y) + off
				var wa := om * tt + ph - i * 0.7
				p.y += bv("welle") * sin(wa)
				rot = f * bv("neig") * atan2(bv("welle") * om * cos(wa), absf(p1.x - p0.x) / dur)
			"band":
				var total := float(bt["len"])
				p = along(bt, clampf(d0 + f * (way * u + dash) + off.x, 0.0, total))
			"steht":
				p = along(bt, d0)
			_:
				p = p0.lerp(p1, u) + off + Vector2(bv("pendel") * sin(om * tt + ph + i * 1.7), 0.0)
				if art == "steigt":
					p.y -= dash
					a = clampf((p0.y - p.y) / 60.0, 0.0, 1.0)
				else:
					a = clampf((table_size().y * 0.44 - p.y) / 60.0, 0.0, 1.0)
		if art == "band" or art == "steht":
			var ein := clampf(tt / in_s, 0.0, 1.0)
			var aus := clampf((dur - tt) / out_s, 0.0, 1.0)
			a = minf(minf(ein, aus) * 3.0, 1.0)
			if art == "steht":                  # wächst aus dem Boden
				sy *= maxf(0.02, _over(ein) * aus * (2.0 - aus))
			else:
				var g := 0.6 + 0.4 * minf(ein, aus)
				sx *= g
				sy *= g
		var ground := p
		p.y -= hop
		if ta >= 0.0:
			match tip:
				"huepft":
					if ta < 0.9:
						p.y -= 38.0 * absf(sin(PI * ta / 0.45)) * (1.0 if ta < 0.45 else 0.55)
				"dreht":
					var q := clampf(ta / 0.9, 0.0, 1.0)
					rot += TAU * q * q * (3.0 - 2.0 * q) * f
				"wackelt":
					rot += deg_to_rad(14.0) * sin(ta * 17.0) * exp(-2.2 * ta)
				"duckt":
					sy *= 1.0 - 0.55 * clampf(ta / 0.15, 0.0, 1.0) * clampf((1.5 - ta) / 0.25, 0.0, 1.0)
				"blass":
					a *= 1.0 - 0.8 * clampf(ta / 0.25, 0.0, 1.0) * clampf((1.9 - ta) / 0.5, 0.0, 1.0)
				"puls":
					var g := 1.0 + 0.2 * sin(ta * 11.0) * exp(-1.8 * ta)
					sx *= g
					sy *= g
		return {"p": p, "g": ground, "rot": rot, "sx": sx, "sy": sy, "a": a, "ta": ta}

	# 0 → 1 mit kleinem Überschwingen
	static func _over(u: float) -> float:
		var v := u - 1.0
		return 1.0 + 2.4 * v * v * v + 1.4 * v * v

	func pose_at(tt: float) -> void:
		pose = []
		for i in cop.size():
			pose.append(state(i, tt))

	func hull(st: Dictionary) -> Rect2:
		if float(st["a"]) < 0.05:
			return Rect2()
		var r := hull_at(Vector2.ZERO, 1.0)
		var sc := Vector2(float(st["sx"]), float(st["sy"]))
		return Rect2((st["p"] as Vector2) + r.position * sc, r.size * sc)

	func bounds() -> Rect2:
		var boxes := pose.map(func(x: Dictionary) -> Rect2: return hull(x))
		return boxes[0] if boxes.size() == 1 else visible_hull(boxes)

	func on_tap(p: Vector2) -> void:
		var best := INF
		for i in pose.size():
			var r := hull(pose[i])
			if r.has_area() and r.get_center().distance_to(p) < best:
				best = r.get_center().distance_to(p)
				tip_i = i

	func _draw() -> void:
		for i in pose.size():
			var st: Dictionary = pose[i]
			var a := float(st["a"])
			if a <= 0.003:
				continue
			if bool(d["schatten"]):
				var g: Vector2 = st["g"]
				var h := clampf(1.0 - (g.y - (st["p"] as Vector2).y) / 90.0, 0.35, 1.0)
				shadow(g + Vector2(0, 1), hu.size.x * 0.42 * s * float(st["sx"]) * h, 5.0 * s * float(st["sx"]) * h, 0.2 * a)
			var base := Transform2D(float(st["rot"]), Vector2(float(st["sx"]) * f, float(st["sy"])) * s, 0.0, st["p"])
			for e in parts:
				var ta := float(st["ta"])
				if (e["nur"] == "tipp" and (ta < 0.0 or ta > 0.45)) or (e["nur"] == "ruhe" and ta >= 0.05 and ta < 1.5):
					continue
				var m := part_xf(e, i)
				draw_set_transform_matrix(base * (m[0] as Transform2D))
				draw_texture_rect(e["tex"], vb, false, Color(1, 1, 1, clampf(float(m[1]), 0.0, 1.0) * a))
		reset_xf()
		_draw_funken()

	# Lage eines Teils im Figurensystem und seine Deckkraft
	func part_xf(e: Dictionary, i: int) -> Array:
		var rot := 0.0
		var mv := Vector2.ZERO
		var sc := Vector2.ONE
		var op := 1.0
		for q in e["b"]:
			var v := float(q[4]) + float(q[1]) * sin(TAU * (float(q[2]) * t + float(q[3]) + i * 0.21))
			match str(q[0]):
				"dreh":
					rot += deg_to_rad(v)
				"x":
					mv.x += v
				"y":
					mv.y += v
				"sx":
					sc.x *= v
				"sy":
					sc.y *= v
				"deck":
					op *= v
		var p: Vector2 = e["p"]
		return [Transform2D(rot, sc, 0.0, p + mv) * Transform2D(0.0, -p), op]

	func _draw_funken() -> void:
		var ta := since_tap()
		var cols: Array = d["funken"]
		if ta < 0.0 or ta > 0.8 or cols.is_empty():
			return
		var c := hull(state(tip_i, tap_at)).get_center()
		var u := ta / 0.8
		var r := maxf(hu.size.x, hu.size.y) * 0.5 * s * float(cop[tip_i][2])
		for i in 10:
			var w := TAU * i / 10.0 + ph
			var p := c + Vector2.from_angle(w) * (r * 0.5 + (r * 0.5 + 26.0) * (1.0 - (1.0 - u) * (1.0 - u))) + Vector2(0, 26.0 * u * u)
			draw_circle(p, 3.6 * (1.0 - u) + 0.8, Color(Color(str(cols[i % cols.size()])), 1.0 - u))
