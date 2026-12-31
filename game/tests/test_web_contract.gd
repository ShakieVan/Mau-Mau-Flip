extends SceneTree

# Modul E2 – Vertrag zwischen Browser-Client „Lite“ (webclient/) und echtem Gastgeber, headless und ohne Browser.
#  1. Was der Client kennt, wird aus seinen Quellen gelesen (eine Quelle der Wahrheit): Phasen, hints-Felder und Ereignisse aus
#     webclient/autotest.js, Ereignis-Effekte (case '…') aus tisch.js, gesendete Aktionen aus app.js/tisch.js.
#  2. Bot-Partien mit zufälligen Regeln (MauGame + MauBot): Jede Sicht jedes Platzes hat die Felder und Typen, die der Client nutzt;
#     jede Phase und jedes Ereignis ist dem Client bekannt; jede Aktion des Clients kennt das Regelwerk; NetProtocol lässt sie durch.
#  3. NetServer liefert eine aus webclient/ gepackte Zip aus: Seite, alle eingebundenen Skripte, Mau-Töne (mau, mau_mau als m4a/ogg),
#     Schrift, Kartenbild, Katzenbild – mit passenden MIME-Typen; sfx/index.json ist gültig, nennt „mau“, „mau_mau“ und die Spieltöne
#     der App (karte, ziehen, mischen, flip, dran, fehler, Jubel jubel_1/jubel_2 für „sieg“), jede genannte Datei liegt vor (m4a fürs iPhone, ogg als Rückfall).
#  4. Hausregeln (Kartentausch, Glücksspiel, Farbe mit ablegen): Bot-Partien mit allen drei Hausregeln; view.gamble und
#     hints.can_stake/can_press genau dann, wenn gamble_cards an ist; alle neuen Ereignisse kommen vor und sind dem Client bekannt;
#     Kartenbilder für alle 128 Gesichter; Kartenhilfe, Mock und die Einstellung „Spielbare Karten hervorheben“ im Client.
#  5. Tag und Nacht am Tisch (pruefe_tag_nacht): Tag = Papier mit Sonne wie in der App, Plattform und Schrift je Seite,
#     Schriftkontrast ≥ 4,5:1, weicher Wechsel beim Flip.
#  6. Natur-Überraschungen (pruefe_natur, Beta 1.6.12): Tabelle in natur.js gleich NatureTable.DATA, Ladereihenfolge, jede id mit Tier
#     in App und Lite, Haken, kein Ton/Netz in natur*.js und nature_*.gd.
# Der Ende-zu-Ende-Test mit echtem Chrome ist tools/webtest/web_e2e.ps1 (Gastgeber game/tests/web_host.gd).

const PORT := 24875
var ok := 0
var fails := 0
var web_dir := ""


func check(cond: bool, msg: String) -> void:
	if cond:
		ok += 1
	else:
		fails += 1
		print("FAIL: ", msg)


func _initialize() -> void:
	call_deferred("run")


func read_web(name: String) -> String:
	return FileAccess.get_file_as_string(web_dir.path_join(name))


# Liste von Zeichenketten aus „const NAME = [ '…', … ];“
func js_list(src: String, name: String) -> Array:
	var re := RegEx.create_from_string("const " + name + " = \\[([^\\]]*)\\]")
	var m := re.search(src)
	if m == null:
		return []
	var out: Array = []
	for s in RegEx.create_from_string("'([a-z_]+)'").search_all(m.get_string(1)):
		out.append(s.get_string(1))
	return out


# Schlüssel und Typen aus „const NAME = { key: 'typ', … };“
func js_types(src: String, name: String) -> Dictionary:
	var re := RegEx.create_from_string("const " + name + " = \\{([^}]*)\\}")
	var m := re.search(src)
	var out := {}
	if m == null:
		return out
	for s in RegEx.create_from_string("([a-z_]+): '([a-z]+)'").search_all(m.get_string(1)):
		out[s.get_string(1)] = s.get_string(2)
	return out


func js_type(v) -> String:
	match typeof(v):
		TYPE_ARRAY:
			return "array"
		TYPE_DICTIONARY:
			return "object"
		TYPE_BOOL:
			return "boolean"
		TYPE_INT, TYPE_FLOAT:
			return "number"
		TYPE_STRING:
			return "string"
	return "null"


# Inhalt des ersten CSS-Blocks, der mit sel beginnt (bis zur schließenden Klammer)
func css_block(css: String, sel: String) -> String:
	var i := css.find(sel)
	if i < 0:
		return ""
	return css.substr(i, css.find("}", i) - i)


# Wert der CSS-Variablen „--name: …;“ in einem Block
func css_var(block: String, name: String) -> String:
	var m := RegEx.create_from_string("--" + name + ":\\s*([^;]+);").search(block)
	return m.get_string(1).strip_edges() if m != null else ""


# Kontrast nach WCAG 2 (relative Luminanz aus linearem sRGB)
func kontrast(a: Color, b: Color) -> float:
	var la := a.srgb_to_linear()
	var lb := b.srgb_to_linear()
	var ya := 0.2126 * la.r + 0.7152 * la.g + 0.0722 * la.b
	var yb := 0.2126 * lb.r + 0.7152 * lb.g + 0.0722 * lb.b
	return (maxf(ya, yb) + 0.05) / (minf(ya, yb) + 0.05)


# Tisch im Browser bei Tag (helle Seite) und Nacht wie in der App (Nutzerbefund 06.10.2026: Tag war dunkel): Papier mit Sonne
# oben links (Farben und Lage aus table_background.gdshader), helle Karton-Plattform mit Druckfarben-Kontur, Schrift in
# Druckfarbe mit ausreichendem Kontrast, weicher Wechsel beim Flip über tisch.js setzeSeite.
# 0.1.4 (Browser): volles Logo, Rahmen statt „Bitte quer halten“, Mond, Strahlenkranz und Denkblase, eigene Kartenzahl,
# Strahlen am Rundenende, Flip-Überraschung (Regeltext, Kartenhilfe, Stempel, Mock, Selbsttest)
func pruefe_014(css: String, tisch: String, karten: String, mock: String, autotest: String, app: String, seite: String) -> void:
	check(css.contains("#start { background: radial-gradient(ellipse 80% 70% at 50% 40%, #FFF7E8") and seite.contains("theme-color\" content=\"#E6D7BC\"")
			and app.contains("this.screen === 'start' || (this.screen === 'lobby'"), "Startseite (Name eingeben) ist tagsüber hell, vor Spielbeginn gilt Tag")
	check(seite.contains("bilder/logo.webp") and FileAccess.file_exists(web_dir.path_join("bilder/logo.webp")) and css.contains(".start-logo.mit-bild"),
		"Startseite zeigt das volle Logo (Karten und „Mau!“-Blase)")
	check(app.contains("classList.toggle('rahmen'") and css.contains("body.rahmen #tisch") and css.contains("body.rahmen-hinweis[data-screen=\"tisch\"] .quer")
			and not css.contains("body.hoch[data-screen=\"tisch\"] .quer"),
		"Unpassendes Fenster: Tisch im Rahmen, Hinweis nur im Überstand")
	check(tisch.contains("class=\"mond\"") and css.contains("#tisch[data-seite=\"dunkel\"] .himmel .mond"), "Mond oben rechts auf der dunklen Seite")
	check(tisch.contains("class=\"kranz\"") and css.contains(".gg.dran .kranz") and css.contains("#tisch[data-seite=\"dunkel\"] { --kr-kern")
			and css.contains(".gg.dran .denk") and css.contains(" 5s both") and css.contains("body.reduziert .gg.dran .kranz"),
		"Wer dran ist: Strahlenkranz (Tag/Nacht), Denkblase nach 5 s, reduziert ohne Drehen")
	check(tisch.contains("ichZahl") and css.contains(".ich-zahl") and css.contains(".ich-kranz.an"), "Eigene Kartenzahl und Strahlen hinter der eigenen Hand")
	check(css.contains("#runde::before") and css.contains("body.reduziert #runde::before"), "Rundenende mit sanften Strahlen (voll und reduziert)")
	check(karten.contains("flip_surprise") and karten.contains("Flip-Überraschung") and tisch.contains("case 'flip_surprise'") and tisch.contains("stempel(")
			and css.contains(".stempel") and mock.contains("e: 'flip_surprise'") and js_list(autotest, "EREIGNISSE").has("flip_surprise"),
		"Flip-Überraschung: Regeltext, Kartenhilfe, Stempel, Mock und Selbsttest")


# Beta 1.0.2: „In der App spielen“ (Android, App-Link maumauflip://join?h=&p=) und „Regeln“/„So geht's“ im Spielmenü
func pruefe_102(css: String, karten: String, app: String, seite: String) -> void:
	check(seite.contains("id=\"app-link\"") and seite.contains(">In der App spielen<") and seite.contains("Noch nicht installiert? Dann holst du sie")
			and seite.contains("Die App ist noch nicht installiert – hier kannst du sie laden.") and seite.contains("href=\"/apk\""),
		"Startseite: Knopf „In der App spielen“ mit Zusatz, APK-Bereich mit Hinweis darunter")
	check(app.contains("'intent://join?h='") and app.contains("#Intent;scheme=maumauflip;package=de.maumauflip.game;S.browser_fallback_url=")
			and app.contains("'/?app=1'") and app.contains("params.get('app') === '1'") and app.contains("$('#app-spielen').hidden = !geht")
			and app.contains("const geht = IST_ANDROID"),
		"App-Link: Intent nur auf Android, Rückfall auf ?app=1 klappt den APK-Bereich auf")
	check(seite.contains("id=\"menue-regeln\"") and seite.contains("id=\"menue-sogehts\"") and seite.contains("id=\"regeln\"") and seite.contains("id=\"sogehts\"")
			and app.contains("M.Karten.besondereKarten(r)") and karten.contains("function besondereKarten(") and css.contains(".rk-bild")
			and css.contains(".sogehts-liste"),
		"Spielmenü: „Regeln“ (aktive Regeln und besondere Karten) und „So geht's“")
	for k in ["Karte lange drücken", "Ablage durchsehen", "tipp auf „Mau!“"]:
		check(seite.contains(k), "„So geht's“ erklärt: %s" % k)
	for k in ["hell_rot_tausch", "hell_gluecksspiel", "hell_ablegen_joker", "dunkel_farbjagd"]:
		check(karten.contains("'%s'" % k) and FileAccess.file_exists(web_dir.path_join("cards/%s.webp" % k)), "Besondere Karten: Bild für „%s“" % k)


func pruefe_tag_nacht(css: String, tisch: String) -> void:
	var shader := FileAccess.get_file_as_string("res://assets/shaders/table_background.gdshader")
	var tag_grund := RegEx.create_from_string("day = mix\\(vec3\\(([0-9.]+), ([0-9.]+), ([0-9.]+)\\)").search(shader)
	var css_grund := RegEx.create_from_string("\\.himmel \\.tag \\{ background: radial-gradient\\([^#]*(#[0-9A-Fa-f]{6})").search(css)
	var gleich := false
	if tag_grund != null and css_grund != null:
		var a := Color(float(tag_grund.get_string(1)), float(tag_grund.get_string(2)), float(tag_grund.get_string(3)))
		var b := Color(css_grund.get_string(1))
		gleich = absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01
	check(gleich, "Tag im Browser = Papier wie in der App (Tischgrund %s, Shader %s)" % [css_grund.get_string(1) if css_grund else "?", tag_grund.get_string(0) if tag_grund else "?"])
	check(not css.contains("#303C70"), "kein dunkelblauer Tagshimmel mehr (#303C70)")
	check(tisch.contains("<i class=\"sonne\"></i>") and css.contains(".himmel .sonne { position: absolute; left: 7%; top: 3%;")
		and shader.contains("vec2 sun = vec2(size.x * 0.07, size.y * (0.03"), "Sonne oben links an derselben Stelle wie in der App")
	check(css.contains(".himmel .tag::before") and css.contains("repeating-conic-gradient(from 0deg at 7% 3%"), "Sonnenstrahlen gehen von der Sonne aus")
	# Plattform: Tag heller Karton mit Druckfarben-Kontur und Winkeln in Druckfarbe, Nacht Glas mit Neon (zwei Winkel-Ebenen)
	check(css.contains(".pf-rand { fill: none; stroke: #211B2C;") and css.contains("#tisch[data-seite=\"dunkel\"] .pf-rand { stroke: #B7A8FF;")
		and css.contains(".pf .s1 { stop-color: #FFFAEF; }") and css.contains("#tisch[data-seite=\"dunkel\"] .pf .s1 { stop-color: #2C2266; }"),
		"Plattform: Tag Karton mit Kontur in Druckfarbe, Nacht dunkles Glas mit Neonkante")
	check(css.contains(".richtung .w b::before") and css.contains("stroke='%23211B2C'") and css.contains("#tisch[data-seite=\"dunkel\"] .richtung .w b::after { opacity: 1; }"),
		"Plattform-Winkel: Tag in Druckfarbe, Nacht Neon, als zwei überblendete Ebenen")
	# Schriftfarben und Kontrast (WCAG ≥ 4,5:1) auf Papier (Mitte und Rand des Verlaufs) bzw. Nachtgrund
	var tag := css_block(css, "#tisch { overflow: hidden;")
	var nacht := css_block(css, "#tisch[data-seite=\"dunkel\"] {")
	check(tag != "" and nacht != "" and Color(css_var(tag, "t-text")).is_equal_approx(UiPalette.INK) and Color(css_var(nacht, "t-text")).is_equal_approx(UiPalette.PAPER),
		"Schrift am Tisch: Tag Druckfarbe, Nacht Papier (UiPalette.INK/PAPER)")
	var schwach: Array = []
	for paar in [[tag, ["t-text", "t-muted", "t-zug-ich"], ["#F5ECDC", "#E0CDAF"]], [nacht, ["t-text", "t-muted", "t-zug"], ["#140F36", "#2A1C5E"]]]:
		for v in paar[1]:
			for grund in paar[2]:
				var k := kontrast(Color(css_var(paar[0], v)), Color(grund))
				if k < 4.5:
					schwach.append("%s auf %s: %.2f" % [v, grund, k])
		for p in [["t-dran-fg", "t-dran"], ["t-chip-fg", "t-chip"]]:
			var k := kontrast(Color(css_var(paar[0], p[0])), Color(css_var(paar[0], p[1])))
			if k < 4.5:
				schwach.append("%s auf %s: %.2f" % [p[0], p[1], k])
	check(schwach.is_empty(), "Schriftkontrast am Tisch mindestens 4,5:1 bei Tag und Nacht %s" % str(schwach))
	# Wechsel: eine Stelle setzt die Seite, Himmel blendet über (Nacht über Tag, Dämmerung), Schrift und Knöpfe nur beim Wechsel
	check(tisch.contains("setzeSeite(seite, sofort) {") and tisch.count("t.setzeSeite(e.side)") == 2 and not tisch.contains("dataset.seite = e.side")
		and tisch.contains("this.setzeSeite(v.side, !alt || (typeof v.round === 'number'"), "tisch.js: Seite nur über setzeSeite (Sicht und Flip), erstes Bild einer Partie und neue Runde sofort")
	check(css.contains(".himmel .nacht { opacity: 0; transition: opacity") and css.contains("#tisch[data-seite=\"dunkel\"] .himmel .tag { opacity: 0;")
		and css.contains(".himmel.wechsel .daemmerung") and css.contains("#tisch.wechselt .stapelzahl") and css.contains("#tisch.sofort"),
		"Flip blendet Himmel, Plattform, Schrift und Knöpfe weich über (erstes Bild ohne Überblenden)")
	pruefe_flip_lesbar(css, tisch)
	pruefe_tag_details(css, tisch)


# Prüfung 06.10.2026: Schrift war mitten im Flip 0,3–0,4 s lang unlesbar (Himmel dunkelte früh, Schrift folgte einer flachen
# Kurve). Jetzt: Himmel und Plattform mit derselben symmetrischen S-Kurve, Dämmerung auf halbem Weg am stärksten, Schrift und
# alles mit eigenen Tagesfarben wechselt genau dort (steps), dazwischen ein Schein in der Gegenfarbe um die Schrift.
func pruefe_flip_lesbar(css: String, tisch: String) -> void:
	var tisch_block := css_block(css, "#tisch { overflow: hidden;")
	var wd := css_var(tisch_block, "wd")
	var ms := RegEx.create_from_string("const WECHSEL_MS = (\\d+);").search(tisch)
	check(wd.ends_with("s") and ms != null and absf(float(wd.trim_suffix("s")) * 1000.0 - float(ms.get_string(1))) < 1.0,
		"Dauer des Wechsels: style.css --wd (%s) = tisch.js WECHSEL_MS (%s)" % [wd, ms.get_string(1) if ms else "?"])
	check(css_var(tisch_block, "ws") == "steps(2, jump-none)" and css_var(tisch_block, "tr").begins_with("color var(--wd) var(--ws)")
		and not css.contains("var(--we)"), "Schrift und Knöpfe wechseln auf halbem Weg (steps), nicht über eine flache Kurve")
	check(css.contains(".himmel .nacht { opacity: 0; transition: opacity var(--wd) var(--wg)") and css.contains(".pf stop { transition: stop-color var(--wd) var(--wg)")
		and css.contains(".pf path { transition: fill var(--wd) var(--wg)") and css.contains("@keyframes daemmerung { 0%, 100% { opacity: 0; } 50% {"),
		"Himmel und Plattform mit derselben S-Kurve, Dämmerung auf halbem Weg am stärksten (Mitte = Schriftwechsel)")
	var schein := true
	for k in ["scheinZurNacht", "scheinZumTag", "scheinSvgZurNacht", "scheinSvgZumTag"]:
		var i := css.find("@keyframes %s {" % k)
		var b := css.substr(i, css.find("} }", i) - i) if i >= 0 else ""
		schein = schein and b.contains("20%, 49.99% {") and b.contains("50%, 80% {")
	check(schein and css.contains("#tisch.wechselt .gg .name, #tisch.wechselt .stapelzahl, #tisch.wechselt .farbanzeige span, #tisch.wechselt .pill span")
		and css.contains("#tisch.wechselt .pill svg, #tisch.wechselt .rund svg"), "Schein in der Gegenfarbe um Schrift und Symbole während der Dämmerung, Wechsel zur Mitte")
	# Alles, was je Seite eigene Farben hat, wechselt beim Flip mit (sonst springt es zu Beginn auf die neue Seite, z. B. der
	# Leuchtrand des Stapels): jede Regel #tisch[data-seite="dunkel"] .x gehört zu einem Bauteil mit Regel #tisch.wechselt .x …
	# oder zu Himmel/Plattform (eigene Übergänge).
	var mit := {}
	for m in RegEx.create_from_string("#tisch\\.wechselt (\\.[a-z-]+)").search_all(css):
		mit[m.get_string(1)] = true
	var ohne := {}
	for m in RegEx.create_from_string("#tisch\\[data-seite=\"dunkel\"\\] (\\.[a-z-]+)").search_all(css):
		var t := m.get_string(1)
		if not (mit.has(t) or t.begins_with(".himmel") or t.begins_with(".pf") or t == ".richtung"):
			ohne[t] = true
	check(mit.size() >= 10 and ohne.is_empty(), "Tag/Nacht-Regeln aller Bauteile wechseln beim Flip mit (ohne Übergang: %s)" % str(ohne.keys()))
	check(tisch.contains("const rest = t.wechselRest();") and tisch.contains("Object.assign({}, view, { side: e.side })") and tisch.contains("if (!laeuft) {"),
		"zwei Flips nacheinander: die Regie wartet den Wechsel ab, Zwischenstand mit der Seite des Flips, Dämmerung startet nicht neu")
	check(tisch.contains("this._themaTimer = setTimeout(") and tisch.contains("WECHSEL_MS / 2)"), "Browserleiste (theme-color) wechselt mit der Schrift auf halbem Weg")


# Prüfung 06.10.2026, kleinere Befunde am Tag: Farbwahl ohne dunklen Schleier, Grün in Druckfarbe, Sonnenstrahlen wie in der App,
# getrennte Mitspieler lesbar, Sternchen der Mau-Blase sichtbar, leiser Hinweis deckend.
func pruefe_tag_details(css: String, tisch: String) -> void:
	var karten := read_web("karten.js")
	var schleier := RegEx.create_from_string("\\n\\.farbwahl \\.schleier \\{[^}]*background: rgba\\((\\d+),").search(css)
	check(schleier != null and int(schleier.get_string(1)) > 200 and css.contains("#tisch[data-seite=\"dunkel\"] .farbwahl .schleier { background: rgba(5,6,15,.6); }"),
		"Farbwahl: am Tag heller Schleier (Tisch bleibt hell wie in der App), nachts abgedunkelt")
	var druck := css_block(css, ".farbwahl .feld[data-farbe=\"gelb\"]")
	var schwach: Array = []
	for f in UiPalette.LIGHT_COLORS:
		var hex := RegEx.create_from_string(f + ": \\{ name: '[^']+', hex: '(#[0-9A-Fa-f]{6})'").search(karten)
		if hex == null:
			schwach.append(f + ": keine Farbe in karten.js")
			continue
		var schrift := UiPalette.INK if druck.contains("[data-farbe=\"%s\"]" % f) else Color(UiPalette.CREAM)
		var k := kontrast(schrift, Color(hex.get_string(1)))
		if k < 4.5:
			schwach.append("%s: %.2f" % [f, k])
	check(schwach.is_empty() and druck.contains("color: var(--ink)") and tisch.contains("f === 'gelb' || f === 'gruen' || f === 'pink'"),
		"Farbwahl am Tag: Schrift auf jedem Farbfeld mindestens 4,5:1 (zu schwach: %s)" % str(schwach))
	var strahlen := css_block(css, ".himmel .tag::before {")
	var alpha := 0.0
	for m in RegEx.create_from_string("rgba\\(255,\\d+,\\d+,(\\.\\d+)\\)").search_all(strahlen):
		alpha = maxf(alpha, float(m.get_string(1)))
	var weit := false
	for m in RegEx.create_from_string("rgba\\(0,0,0,(\\.\\d+)\\) (\\d+)%").search_all(strahlen):
		if float(m.get_string(1)) >= 0.08 and int(m.get_string(2)) >= 70:
			weit = true
	check(alpha >= 0.4 and weit and tisch.contains("<i class=\"strahlen\"></i>"),
		"Sonnenstrahlen kräftig wie in der App (bis %.2f Gold, reichen bis in die Ecke, zwei Längen)" % alpha)
	var weg := RegEx.create_from_string("\\.gg \\.marke\\.weg \\{ background: (#[0-9A-Fa-f]{6}); color: (#[0-9A-Fa-f]{6});").search(css)
	check(not css.contains(".gg.weg { opacity") and css.contains(".gg.weg .name { color: var(--t-muted); }") and weg != null
		and kontrast(Color(weg.get_string(1)), Color(weg.get_string(2))) >= 4.5,
		"getrennte Mitspieler: Name in Nebentext-Farbe, Marke voll deckend (keine Deckkraft auf der ganzen Gruppe)")
	check(css_block(css, ".mau-blase .stern {").contains("color: var(--ink)") and css.contains("#tisch[data-seite=\"dunkel\"] .mau-blase .stern { color: #7CF5FF;"),
		"Mau-Blase: Sternchen am Tag in Druckfarbe, nachts Neon")
	var leise := css_block(css, "body.tag .toast.leise {")
	var leise_nacht := css_block(css, "\n.toast.leise {")
	check(leise.contains("background: rgba(33,27,44,.95)") and leise.contains("color: var(--cream)") and leise_nacht.contains("color: var(--ink)")
			and tisch.contains("this.app.themaFarbe") and read_web("app.js").contains("classList.toggle('tag'"),
		"leiser Hinweis: am Tag deckend in Druckfarbe (verschmilzt nicht mit dem Papier), nachts hell")
	# Restbefunde 06.10.2026: Aktionsknöpfe am Tag kräftig, Automat am Tag aus Papier (Neon nur nachts), Plattform-Schatten als
	# eigene Ebene (kein Weichzeichner je Bild beim Flip), nach der Mitte des Flips keine verspätete Schrift
	check(css.contains(".knopf.klein { opacity: 1; }") and css.contains("#tisch:not([data-seite=\"dunkel\"]) .knopf.klein.warn { background: #C4172A; color: #fff; }")
			and kontrast(Color("#FFFFFF"), Color("#C4172A")) >= 4.5, "Aktionsknöpfe am Tag voll deckend, „Anzweifeln“ mit kräftigem Rot")
	check(css_block(css, ".automat .fenster {").contains("background: var(--cream)") and css_block(css, ".automat .walze b {").contains("color: var(--ink)")
			and css.contains("#tisch[data-seite=\"dunkel\"] .automat .fenster { border-color: var(--pink); background: #0A0D20;")
			and tisch.contains("<span class=\"frage\" data-t>Los!</span>"), "Glücksspiel-Automat: Tag Papier mit Druckfarbe, Nacht Neon")
	check(tisch.contains("class=\"pf pf-sch\"") and css.contains(".richtung .pf-sch { opacity: .3; transition: opacity var(--wd) var(--wg); will-change: opacity; }")
			and css.contains(".pf-sch .pf-schatten { fill: #0E0B14; transition: none; }"), "Plattform-Schatten: eigene Ebene, beim Flip nur Deckkraft (kein Weichzeichner je Bild)")
	check(tisch.contains("r.classList.add('halb')") and css.contains("#tisch.wechselt.halb { --tr: none; }") and tisch.contains("if (!alt || !nurLayout) this.setzeSeite("),
		"Flip: ab der Mitte stehen Änderungen (z. B. wer dran ist) sofort in den Farben der neuen Seite; Layout-Aufrufe wechseln die Seite nicht")


# Beta 1.6.15: „Bei deinem Zug: Ton“ (zug_ton, je Gerät, ab Werk an), Doppeltipp-Schutz am Stapel (pen, Regie), versionierte Bilder und
# Töne, vorgeladene Gesichter, Puls ohne animierten Schatten, kein backdrop-filter, Tempo-Messung
func pruefe_1615(css: String, tisch: String, app: String, seite: String) -> void:
	var karten := read_web("karten.js")
	var ton := read_web("ton.js")
	check(app.contains("zug_vibration: true, zug_ton: true") and app.contains("Speicher.get('zug_ton', true) !== false")
			and app.contains("if (this.einstellungen.zug_ton !== false) M.Ton.spiele('dran');") and seite.contains("data-set=\"zug_ton\" data-wert=\"true\"")
			and seite.contains("data-set=\"zug_ton\" data-wert=\"false\"") and tisch.contains("if (this.app.zugTon) this.app.zugTon(); else M.Ton.spiele('dran');")
			and tisch.contains("if (t.app.zugTon) t.app.zugTon(); else M.Ton.spiele('dran');"),
		"„Bei deinem Zug: Ton“: Einstellung im Menü, localStorage, beide Dran-Töne des Tisches hören darauf")
	check(app.contains("this.tisch.regie.leer)) this._sendeAkt(this.ziehAkt(v));") and app.contains("{ a: 'draw', pen: true }"),
		"Ziehen: nicht während der Tischregie, Tipp auf eine offene Strafe trägt pen (wie TableView.draw_action)")
	check(karten.contains("function setzeVersion(v) { verQ = v ? '?v='") and karten.contains("src=\"cards/' + key + '.webp' + verQ")
			and karten.contains("function gesichterSeite(seite)") and ton.contains("fetch('sfx/' + datei + verQ)") and app.contains("_version(v) {")
			and app.contains("M.Karten.vorladen(M.Karten.gesichterSeite(m.view.side))") and NetServer.versioned("/cards/hell_rot_1.webp", "v=1.6.15"),
		"Kartenbilder und Töne mit ?v=<Version> (vom Gastgeber immutable), Gesichter der Seite vorgeladen")
	check(not css.contains("backdrop-filter:") and css.contains("@keyframes mauPuls { 0%,100% { opacity: 0; } 50% { opacity: 1; } }")
			and css.contains("@keyframes dranPuls { 0%,100% { opacity: 0; } 50% { opacity: 1; } }") and css.contains(".gg.dran .ava::after { animation: dranPuls"),
		"style.css: Puls über die Deckkraft eines Scheins (kein animierter box-shadow), kein backdrop-filter")
	check(app.contains("observe({ type: 'longtask' })") and app.contains("] Tempo: Antwort ") and tisch.contains("rueck >= 2 ? 0.15 : rueck ? 0.35 : 1"),
		"Tempo-Messung (Antwortzeit, lange Aufgaben, Rückstau) und schnelleres Aufholen der Tischregie")


# Beta 1.1.1: großer Modus (grosser_modus, Standard aus) und „Bei deinem Zug: Vibration“ (zug_vibration, Standard an seit 1.2.1), je Gerät
func pruefe_111(css: String, tisch: String, autotest: String, app: String, seite: String) -> void:
	var hand := read_web("hand.js")
	check(app.contains("grosser_modus: false, zug_vibration: true") and app.contains("Speicher.get('grosser_modus', false)")
			and app.contains("Speicher.get('zug_vibration', true) !== false") and app.contains("params.get('gross')")
			and seite.contains("data-set=\"grosser_modus\"") and seite.contains("data-set=\"zug_vibration\"") and seite.contains("class=\"schrift-wahl gross-wahl\"")
			and seite.contains("id=\"menue-gross-tipp\""),
		"Großer Modus und Zug-Vibration: Einstellungen im Menü und auf der Startseite, localStorage, ?gross=1")
	check(tisch.contains("setzeGross(an) {") and tisch.contains("_geometrieGross() {") and tisch.contains("this.handF = an ? 1.3 : 1")
			and hand.contains("_zu(cx, cy)") and hand.contains("this.t.handF") and css.contains("#tisch.gross #hand { transform: scale(1.3)")
			and css.contains("#tisch.gross .gg.sprung") and css.contains("#tisch.gross .himmel .sterne") and css.contains("body.reduziert #tisch.gross .gg"),
		"Großer Modus: riesiger Stapel und Ablage, Hand ×1,3, rollende Spielerliste, ruhiger Grund, reduzierte Effekte")
	check(tisch.contains("const blaseLinks = this.gross ||") and tisch.contains("if (this.gross) return { x: g.px - this.g.liste.w / 2 - 60")
			and tisch.contains("w: t.g.sw }") and tisch.contains("w: t.g.aw,") and not tisch.contains("w: 118 }"),
		"Großer Modus: Blasen, Einsatz und Flüge docken an Liste, Stapel und Ablage an")
	# Beta 1.1.3 (Nutzerbefund S10): Liste breit wie in der App (big_layout.gd 0,365), Stapel und Ablage nebeneinander mit Abstand
	check(tisch.contains("Math.min(620, W * 0.365)") and tisch.contains("spalt = Math.max(mitte ? FARBE_SPALT : 0, 30 + 54 * gk)") and tisch.contains("_listeZeilen(nl)")
			and css.contains("width: var(--lw, 440px); height: var(--zh0)") and css.contains("calc(48px * var(--fs)), calc(var(--zh0) * .5)"),
		"Großer Modus im Browser: breite Liste mit großen Namen, Ablage überdeckt den Stapel nicht")
	# Beta 1.2.1: Stapel enden über der Hinweisleiste, in schmalen Fenstern Farbe zwischen Stapel und Ablage; Lobby hochkant ohne Abschneiden
	check(tisch.contains("const kwHoch = Math.min(360, (leisteOben - 12 - 18) / VH)") and tisch.contains("setz(this.leiste, mx, leisteY)")
			and tisch.contains("this.root.classList.toggle('farbe-mitte', mitte)") and tisch.contains("this.root.classList.remove('farbe-mitte')")
			and css.contains("#tisch.gross.farbe-mitte .farbanzeige {"),
		"Großer Modus: Stapel nutzen die Höhe, Hinweis liegt nicht auf den Stapelecken, Farbe im Spalt bei schmalem Fenster")
	check(css.contains(".lobby-inhalt { flex-direction: column; align-items: stretch; }") and css.contains("@media (orientation: portrait) and (max-width: 440px)")
			and css.contains(".lobby-liste { list-style: none; margin: 0; padding: 0; flex: 1 1 auto; min-width: 0;"),
		"Lobby hochkant: Spielerzeilen passen in die Breite")
	check(tisch.contains("this.app.zugVibration()") and app.contains("zugVibration() {") and app.contains("!this.einstellungen.zug_vibration || !navigator.vibrate")
			and autotest.contains("Großer Modus: Spieler am Zug steht nicht oben"),
		"Bei deinem Zug: eigene Vibrations-Einstellung; Selbsttest prüft die Liste im großen Modus")


# Beta 1.1.3: Hausregel draw_play "any" (nach dem Ziehen jede passende Karte), Strafplakette als eigene Ebene, Fenster nachts
func pruefe_113(css: String, tisch: String, mock: String, autotest: String, app: String) -> void:
	check(mock.contains("draw_play:") and mock.contains("REGELN.draw_play !== 'any' && id !== this.gezogen") and app.contains("beliebigNachZiehen(v)")
			and app.contains("v.rules.draw_play === 'any'"),
		"draw_play „any“: Mock lässt nach dem Ziehen jede passende Karte zu, Hinweise im Client passen dazu")
	check(autotest.contains("Nach dem Ziehen fehlt „Behalten“") and autotest.contains("this.haus.beliebig++") and autotest.contains("draw_play \"drawn\")"),
		"autotest.js prüft die Phase drawn (Behalten, nur gezogene bzw. jede passende Karte)")
	check(tisch.contains("this.offenEl = el('div', 'offen')") and tisch.contains("b.appendChild(this.offenEl)") and not tisch.contains("<div class=\"offen\">")
			and css.contains(".buehne > .offen {") and css.contains("z-index: 45; pointer-events: none") and css.contains("#tisch.gross .buehne > .offen"),
		"Strafplakette liegt als eigene Ebene über Ablage, Seitenstapel und Farbe (auch im großen Modus)")
	check(tisch.contains("document.body.dataset.seite = seite") and css.contains("body[data-screen=\"tisch\"][data-seite=\"dunkel\"] .modal-karte"),
		"Fenster (Menü, Regeln, So geht's, Hilfe) folgen am Tisch Tag/Nacht")


func run() -> void:
	var t0 := Time.get_ticks_msec()
	web_dir = ProjectSettings.globalize_path("res://").path_join("../webclient").simplify_path()
	var autotest := read_web("autotest.js")
	var tisch := read_web("tisch.js")
	var app := read_web("app.js")
	check(autotest != "" and tisch != "" and app != "", "webclient/ lesbar (%s)" % web_dir)

	# ---------- 1. Was der Client kennt ----------
	var phasen := js_list(autotest, "PHASEN")
	var ereignisse := js_list(autotest, "EREIGNISSE")
	var hint_typen := js_types(autotest, "HINT_FELDER")
	var sicht_typen := js_types(autotest, "SICHT_FELDER")
	var spieler_typen := js_types(autotest, "SPIELER_FELDER")
	var glueck_hints := js_types(autotest, "HINT_GLUECK")
	var glueck_sicht := js_types(autotest, "SICHT_GLUECK")
	var discard_typen := js_types(autotest, "DISCARD_FELDER")
	check(sicht_typen.get("discard_log") == "array" and discard_typen.get("f") == "string" and discard_typen.get("s") == "number"
			and discard_typen.get("c") == "string" and discard_typen.get("h") == "boolean",
		"Ablage durchsehen: discard_log und Eintragsform in autotest.js (%s)" % str(discard_typen))
	check(phasen.size() >= 6 and ereignisse.size() >= 20 and hint_typen.size() >= 10 and sicht_typen.size() >= 15 and spieler_typen.size() >= 8,
		"Listen in autotest.js gefunden (%d/%d/%d/%d/%d)" % [phasen.size(), ereignisse.size(), hint_typen.size(), sicht_typen.size(), spieler_typen.size()])
	check(glueck_hints.get("can_stake") == "array" and glueck_hints.get("can_press") == "boolean" and glueck_hints.get("can_stop") == "boolean"
			and glueck_sicht.get("gamble") == "object",
		"Glücksspiel-Felder in autotest.js (%s, %s)" % [str(glueck_hints), str(glueck_sicht)])
	check(phasen.has("gamble"), "Phase „gamble“ ist dem Client bekannt")
	var effekte := {}
	for m in RegEx.create_from_string("case '([a-z_]+)'").search_all(tisch):
		effekte[m.get_string(1)] = true
	# Ereignisse mit sichtbarem Effekt am Tisch (Rest gleicht die Sicht ab)
	for e in ["deal", "play", "draw", "skip", "skip_all", "reverse", "color", "flip", "pending", "challenge", "mau", "catch", "penalty",
			"shuffle", "round_over", "game_over", "finish", "pass", "choose_color",
			"swap_hands", "gamble_start", "stake", "gamble_roll", "stake_back", "stake_discard", "discard_color", "discard_pick", "flip_surprise"]:
		check(effekte.has(e), "tisch.js spielt Ereignis „%s“ ab" % e)
	var aktionen := {}
	for src in [app, tisch]:
		for m in RegEx.create_from_string("a: '([a-z_]+)'").search_all(src):
			aktionen[m.get_string(1)] = true
		for m in RegEx.create_from_string("data-a=\"([a-z_]+)\"").search_all(src):
			aktionen[m.get_string(1)] = true
	aktionen.erase("wunsch")     # nur im Client: öffnet die Farbwahl, schickt dann {a:"color"}
	aktionen.erase("ablegen")    # nur im Client: Knopf „Ablegen (n)“, schickt dann {a:"discard_pick"}
	for a in ["play", "draw", "keep", "challenge", "accept", "color", "mau", "catch", "next_round", "stake", "press", "stop", "discard_pick"]:
		check(aktionen.has(a), "Client sendet Aktion „%s“" % a)
	# Nachrichten des Gastgebers (NetHostSession, HostTable), die der Client auswertet
	var nachrichten := {}
	for m in RegEx.create_from_string("case '([a-z_]+)'").search_all(app):
		nachrichten[m.get_string(1)] = true
	for t in ["welcome", "reject", "lobby", "start", "state", "err", "notice", "pong", "bye"]:
		check(nachrichten.has(t), "app.js wertet Nachricht „%s“ aus" % t)
	# Mau für alle (AGENTS.md Nr. 21): Ton und Blase kommen aus den Ereignissen (jedes Gerät), nicht aus dem eigenen Knopf;
	# kein synthetischer Mau-Ton mehr (Nr. 20).
	var ton := read_web("ton.js")
	check(tisch.contains("mauTon(e.seat, 'mau')") and tisch.contains("mauBlase(e.seat, 'mau'"), "Ereignis „mau“ → Ton und Blase beim Rufenden")
	check(tisch.contains("mauTon(e.seat, 'mau_mau')") and tisch.contains("mauBlase(e.seat, 'mau_mau'"), "Ereignis „finish“ → „Mau-Mau!“ (Ton und große Blase)")
	var mau_knopf := app.substr(app.find("    mau() {"), 700)
	check(app.find("    mau() {") >= 0 and not mau_knopf.contains("Ton.spiele") and not mau_knopf.contains("mauTon("), "Mau-Knopf spielt selbst keinen Ton (kein doppelter Ton)")
	check(ton != "" and not ton.contains("mau(t)") and ton.contains("STUFEN_SPIEL") and ton.contains("stufeSpiel = 'normal'"), "ton.js: kein synthetischer Mau-Ton, Spieltöne standardmäßig normal")
	var blasen := js_list(tisch, "BLASEN")
	check(blasen.size() >= 4, "mindestens 4 Varianten der Mau-Blase (%s)" % ", ".join(PackedStringArray(blasen)))
	var css := read_web("style.css")
	for b in blasen:
		check(css.contains(".mau-blase.v-%s .koerper" % b), "style.css animiert die Blasen-Variante „%s“" % b)
	check(css.contains("prefers-reduced-motion") and css.contains(".mau-blase.v-schlicht"), "Mau-Blase: schlichte Variante bei reduzierten Effekten")
	check(css.contains("#tisch[data-seite=\"dunkel\"] .mau-blase"), "Mau-Blase: nachts Neon")

	# Hausregeln im Client: Kartenhilfe und Regeltexte, Mock, Glücksspiel-Automat, persönliche Einstellung „Spielbare Karten hervorheben“
	var karten := read_web("karten.js")
	var mock := read_web("mock.js")
	var seite := read_web("index.html")
	for k in ["tausch", "gluecksspiel", "ablegen", "ablegen_joker"]:
		check(karten.contains("case '%s'" % k), "Kartenhilfe (karten.js) kennt „%s“" % k)
	for k in ["swap_cards", "swap_direction", "gamble_cards", "discard_color"]:
		check(karten.contains(k), "Regeltexte (karten.js) kennen die Option „%s“" % k)
	for k in ["_gluecksspiel", "_ablegen_joker", "_tausch", "'gamble'", "swap_hands", "gamble_start", "gamble_roll", "stake_back", "stake_discard",
			"discard_color", "can_stake", "can_press", "can_stop", "case 'stake'", "case 'press'", "case 'stop'", "'stop')", "'empty')"]:
		check(mock.contains(k), "mock.js kennt „%s“" % k)
	# 0.1.3: vier Tauschrichtungen, kein Anzweifeln in den Regeltexten, Auswahl beim Mitablegen, Glücksspiel mit Aufhören
	for k in ["counter", "against", "gegen den Uhrzeigersinn", "gegen die aktuelle Spielrichtung"]:
		check(karten.contains(k), "Regeltexte (karten.js): Tauschrichtung „%s“" % k)
	check(not karten.contains("anzweifeln") and not karten.contains("Bluffen"), "Regeltexte (karten.js) ohne Anzweifeln")
	check(karten.contains("weiter riskieren oder aufhören"), "Regeltexte (karten.js): Glücksspiel nennt das Aufhören")
	check(tisch.contains("data-a=\"ablegen\">' + M.t('Ablegen (%d)'") and app.contains("'Tippe auf eine Karte der Farbe, die du mit ablegen willst.'") and not app.contains("'Welche Farbe legst du mit ab?'") and app.contains("'Mit welcher Farbe geht es weiter?'")
			and app.contains("a: 'discard_pick', cards") and css.contains(".hk.kandidat"),
		"Farbe mit ablegen: Auswahl in der Hand, Knopf „Ablegen (n)“, Ablegefarbe beim Joker per Tipp, danach das Farbrad der Spielfarbe")
	for k in ["case 'discard_pick'", "can_pick", "pick_color", "e: 'discard_pick'"]:
		check(mock.contains(k), "mock.js kennt „%s“" % k)
	check(autotest.contains("data-a=\"ablegen\"") and autotest.contains("abgewaehlt"), "autotest.js wählt beim Mitablegen (manchmal ab)")
	check(NetProtocol.clean_action({"a": "discard_pick", "cards": [3, 5], "color": "rot"}).get("cards", []) == [3, 5],
		"NetProtocol lässt {a:\"discard_pick\", cards:[…]} samt Kartenliste durch")
	# Glücksspiel aufhören (AGENTS.md Nr. 26): Knopf „Aufhören“ nur mit hints.can_stop, stake_discard mit reason "stop" animiert
	check(tisch.contains("'aufhoeren'") and tisch.contains("h.can_stop") and tisch.contains("Noch eine Karte setzen – oder aufhören?")
			and tisch.contains("e.reason === 'stop'") and app.contains("aufhoeren()") and css.contains(".automat .aufhoeren"),
		"Glücksspiel: Knopf „Aufhören“ (can_stop → {a:\"stop\"}) und stake_discard mit reason „stop“")
	check(seite.contains("data-set=\"hervorheben\"") and app.contains("Speicher.get('hervorheben', true)") and app.contains("'Die Karte passt nicht.'"),
		"Einstellung „Spielbare Karten hervorheben“ (je Gerät, Standard an, sonst Hinweis „Die Karte passt nicht.“)")
	var app_tisch := FileAccess.get_file_as_string("res://scripts/ui/table_view.gd")
	check(tisch.contains("hinweisLokal(h)") and tisch.contains("this.hinweisText(t)") and tisch.contains("'Du bist dran – nichts passt'") and app_tisch.contains("\"Du bist dran – nichts passt\""),
		"Ohne Hervorheben verrät der Hinweis „nichts passt“ nicht (Browser wie App)")
	check(css.contains(".automat .kuppel") and css.contains(".einsatz .zahl") and css.contains("#tisch[data-seite=\"dunkel\"] .automat"),
		"style.css: Glücksspiel-Automat und Einsatzstapel (Tag und Nacht)")
	pruefe_tag_nacht(css, tisch)
	pruefe_014(css, tisch, karten, mock, autotest, app, seite)
	pruefe_102(css, karten, app, seite)
	pruefe_online(app, seite)
	pruefe_111(css, tisch, autotest, app, seite)
	pruefe_1615(css, tisch, app, seite)
	pruefe_113(css, tisch, mock, autotest, app)
	pruefe_i18n(seite)
	pruefe_spass(tisch, app, seite)
	pruefe_necken(tisch, app, seite)
	pruefe_natur(app, seite)
	# Pegel der Spieltöne relativ zum Mau-Ton (normal) wie in der App (AppSound.TON_DB gegen MAU_DB), auf 0,5 dB genau
	var stufen := RegEx.create_from_string("STUFEN_SPIEL = \\{ aus: 0, leise: ([0-9.]+), normal: ([0-9.]+) \\}").search(ton)
	var pegel := []
	if stufen != null:
		for i in 2:
			var stufe: String = ["leise", "normal"][i]
			var web_db := 20.0 * log(float(stufen.get_string(i + 1))) / log(10.0)
			var app_db := float(AppSound.TON_DB[stufe]) - float(AppSound.MAU_DB["normal"])
			if absf(web_db - app_db) < 0.5:
				pegel.append(stufe)
	check(ton.contains("SPIEL_TOENE") and pegel.size() == 2, "ton.js: Spieltöne aus sfx/ mit den Pegeln der App (stimmen: %s)" % str(pegel))
	var fehlend: Array = []
	for key in CardDB.all_keys(true):
		if not FileAccess.file_exists(web_dir.path_join("cards/%s.webp" % key)):
			fehlend.append(key)
	check(CardDB.all_keys(true).size() == 128 and fehlend.is_empty(), "webclient/cards/ hat alle %d Gesichter (fehlend: %s)" % [CardDB.all_keys(true).size(), str(fehlend)])

	# ---------- 2. Bot-Partien gegen die Sicht des Clients ----------
	var rng := RandomNumberGenerator.new()
	rng.seed = 2602
	var seen_events := {}
	var seen_phases := {}
	var seen_hints := {}
	var view_checks := 0
	var bad := {}
	var max_bytes := 0
	var max_log := 0
	# 40 Partien wie bisher, danach Partien mit allen drei Hausregeln, bis jedes neue Ereignis vorkam (höchstens 80)
	var haus_events := ["swap_hands", "gamble_start", "stake", "gamble_roll", "stake_back", "stake_discard", "discard_color", "discard_pick"]
	var haus_games := 0
	for gi in 120:
		var haus := gi >= 40
		if haus and (haus_games >= 80 or (haus_games >= 12 and haus_events.all(func(e): return seen_events.has(e)) and seen_hints.has("stake_discard.stop"))):
			break
		if haus:
			haus_games += 1
		var cfg := (RulesFixture.random_config(rng, true, true, true) if haus else RulesFixture.random_config(rng)) if gi > 0 else RuleConfig.new()
		var n := rng.randi_range(2, 6)
		var pl := RulesFixture.players(n)
		pl[0]["host"] = true
		var g := MauGame.create(cfg, pl, rng.randi())
		var events := g.start_round()
		var steps := 0
		while steps < 1500:
			for s in n:
				var v := g.view_for(s)
				view_checks += 1
				var fe := g.events_for(s, events)
				for e in fe:
					seen_events[str(e.get("e", ""))] = true
				if s == 0:
					max_bytes = maxi(max_bytes, NetProtocol.encode({"t": "state", "events": fe, "view": v}).to_utf8_buffer().size())
				seen_phases[str(v.phase)] = true
				for k in sicht_typen:
					if js_type(v.get(k)) != sicht_typen[k]:
						bad["Sicht.%s: %s statt %s" % [k, js_type(v.get(k)), sicht_typen[k]]] = true
				var h: Dictionary = v.hints
				for k in hint_typen:
					if js_type(h.get(k)) != hint_typen[k]:
						bad["hints.%s: %s statt %s" % [k, js_type(h.get(k)), hint_typen[k]]] = true
					elif hint_typen[k] == "boolean" and bool(h[k]):
						seen_hints[k] = true
				# Glücksspiel-Felder: genau mit gamble_cards = on (der Client rechnet sonst mit Standardwerten)
				var glueck := str((v.rules as Dictionary).get("gamble_cards", "off")) == "on"
				for k in glueck_sicht:
					if glueck != v.has(k) or (glueck and js_type(v.get(k)) != glueck_sicht[k]):
						bad["Sicht.%s bei gamble_cards=%s: %s" % [k, glueck, js_type(v.get(k))]] = true
				for k in glueck_hints:
					if glueck != h.has(k) or (glueck and js_type(h.get(k)) != glueck_hints[k]):
						bad["hints.%s bei gamble_cards=%s: %s" % [k, glueck, js_type(h.get(k))]] = true
				if glueck and v.get("gamble") is Dictionary and not (v.gamble as Dictionary).is_empty():
					var gv: Dictionary = v.gamble
					if js_type(gv.get("seat")) != "number" or js_type(gv.get("stake")) != "number" or js_type(gv.get("last")) != "number" \
							or not str(gv.get("need")) in ["stake", "press"] or gv.has("q") or str(v.phase) != "gamble":
						bad["view.gamble passt nicht zum Client: " + str(gv)] = true
					if (h.get("can_stake", []) as Array).size() > 0:
						seen_hints["can_stake"] = true
					if bool(h.get("can_press", false)):
						seen_hints["can_press"] = true
					if bool(h.get("can_stop", false)):
						seen_hints["can_stop"] = true
						if s != int(gv.seat) or str(gv.need) != "stake" or int(gv.stake) < 1:
							bad["hints.can_stop ohne eigenen Einsatz bei need = stake: " + str(gv)] = true
				elif glueck and bool(h.get("can_stop", false)):
					bad["hints.can_stop ohne Glücksspiel"] = true
				# Farbe mit ablegen (0.1.3): discard_pick {seat, color} für alle, ohne Kandidatenzahl; can_pick/pick_color nur für den Wählenden
				var ablegen := str((v.rules as Dictionary).get("discard_color", "off")) == "on"
				if ablegen != v.has("discard_pick") or ablegen != h.has("can_pick"):
					bad["discard_pick/can_pick bei discard_color=%s" % ablegen] = true
				if ablegen and v.get("discard_pick") is Dictionary:
					var dp: Dictionary = v.discard_pick
					var cp: Array = h.get("can_pick", []) if h.get("can_pick") is Array else []
					if dp.is_empty() != (str(v.phase) != "discard_pick") or (not dp.is_empty() and (dp.keys().size() != 2 or js_type(dp.get("seat")) != "number" or js_type(dp.get("color")) != "string")):
						bad["view.discard_pick passt nicht zum Client: %s in Phase %s" % [str(dp), v.phase]] = true
					if not cp.is_empty():
						seen_hints["can_pick"] = true
						if dp.is_empty() or int(dp.seat) != s:
							bad["hints.can_pick bei fremder Auswahl"] = true
					if bool(h.get("pick_color", false)):
						seen_hints["pick_color"] = true
				# Ablage durchsehen (1.0.1): discard_log für alle gleich, Einträge {f, s, c, h}, letzter = oberste Karte, Einsätze ohne Gesicht
				if v.get("discard_log") is Array and v.get("top") is Dictionary:
					var dl: Array = v.discard_log
					if dl.is_empty() or str((dl[dl.size() - 1] as Dictionary).get("f", "")) != str(v.top.get("face", "")):
						bad["discard_log: letzter Eintrag ≠ top"] = true
					for de in dl:
						for k in discard_typen:
							if js_type((de as Dictionary).get(k)) != discard_typen[k]:
								bad["discard_log[].%s: %s statt %s" % [k, js_type((de as Dictionary).get(k)), discard_typen[k]]] = true
						if bool((de as Dictionary).get("h", false)):
							seen_hints["discard_log.h"] = true
							if str(de.get("f", "")) != "":
								bad["discard_log: verdeckter Einsatz mit Gesicht"] = true
						if int((de as Dictionary).get("s", -1)) < -1 or int(de.get("s", -1)) >= n:
							bad["discard_log: Platz außerhalb"] = true
					if s > 0 and str(dl) != str(g.view_for(0).get("discard_log")):
						bad["discard_log nicht für alle gleich"] = true
					max_log = maxi(max_log, dl.size())
				for e in fe:
					if str(e.get("e", "")) == "flip_surprise" and (js_type(e.get("seat")) != "number" or js_type(e.get("face")) != "string"):
						bad["flip_surprise ohne seat/face: " + str(e)] = true
					if str(e.get("e", "")) == "stake_discard":
						if not str(e.get("reason", "")) in ["stop", "empty"]:
							bad["stake_discard.reason " + str(e.get("reason"))] = true
						seen_hints["stake_discard." + str(e.get("reason", ""))] = true
				for p in v.players:
					for k in spieler_typen:
						if js_type(p.get(k)) != spieler_typen[k]:
							bad["players[].%s: %s" % [k, js_type(p.get(k))]] = true
				for c in v.hand:
					if js_type(c.get("id")) != "number" or js_type(c.get("face")) != "string":
						bad["hand[] ohne id/face"] = true
				if not (v.pending as Dictionary).is_empty() and not str(v.pending.get("kind", "")) in ["plus1", "plus5", "wuenscher_plus2", "farbjagd"]:
					bad["pending.kind " + str(v.pending.get("kind"))] = true
				if bool(h.need_color) and str(v.phase) != "color":
					bad["need_color außerhalb der Phase color"] = true
				for id in h.wild:
					if not (h.playable as Array).has(id):
						bad["hints.wild nicht in playable"] = true
				if str(v.phase) in ["round_over", "game_over"] and (v.result.get("ranking", []) as Array).size() != n:
					bad["result.ranking unvollständig"] = true
			var ph := g.phase()
			if ph == "round_over" or ph == "game_over":
				break
			# nächster Handelnder: wer etwas tun kann (Zug, Farbwahl, Anzweifeln, Erwischen)
			events = []
			for s in n:
				var a := MauBot.choose(g.view_for(s), rng.randi(), rng.randi_range(0, 2))
				if a.is_empty():
					continue
				var r := g.apply(s, a)
				if r.ok:
					events = r.events
					break
			steps += 1
		check(g.phase() in ["round_over", "game_over"], "Partie %d endet (Phase %s nach %d Schritten)" % [gi, g.phase(), steps])
	for k in bad:
		check(false, "Sicht passt nicht zum Client: " + str(k))
	check(bad.is_empty(), "%d Sichten passen Feld für Feld zum Client" % view_checks)
	check(max_log >= 5 and seen_hints.has("discard_log.h"), "discard_log wächst (bis %d Karten) und zeigt verdeckte Einsätze ohne Gesicht" % max_log)
	# Browser: Ablage durchsehen (Seitenstapel, Leger, Wunschfarbe, Zähler; springt bei Änderung zurück) und Einstellung „Schriftgröße“
	check(tisch.contains("v.discard_log") and tisch.contains("'seitenstapel'") and tisch.contains("this.durchsehen(1)") and tisch.contains("this.durchsehen(-1)")
			and tisch.contains("this.durchsehen(0)") and tisch.contains("'Startkarte'") and tisch.contains("M.t('%d von %d', n, L)") and tisch.contains("M.t('Wunsch: %s'")
			and mock.contains("discard_log:") and autotest.contains("durchsehenTest()"),
		"Browser: Ablage durchsehen nach dem Protokoll (Tipp Ablage/Seitenstapel/daneben, Leger, Wunschfarbe, Zähler)")
	check(seite.contains("data-set=\"schrift\"") and seite.contains("data-schrift=\"sehr_gross\"") and app.contains("Speicher.get('schrift', 'normal')")
			and css.contains("html[data-schrift=\"gross\"] { --fs: 1.15; }") and css.contains("html[data-schrift=\"sehr_gross\"] { --fs: 1.3; }")
			and css.contains(".gg .name { font: 700 calc(27px * var(--fs))") and css.contains(".hinweis { font: 700 calc(26px * var(--fs))"),
		"Browser: größere Grundschrift und Einstellung „Schriftgröße“ (Normal/Groß/Sehr groß, je Gerät)")
	for ph in seen_phases:
		check(phasen.has(ph), "Phase „%s“ ist dem Client bekannt" % ph)
	for e in seen_events:
		check(ereignisse.has(e), "Ereignis „%s“ ist dem Client bekannt" % e)
	for e in haus_events:
		check(seen_events.has(e), "Ereignis „%s“ kam in %d Partien mit Hausregeln vor" % [e, haus_games])
	# can_challenge/can_accept nicht mehr: "bluff" wird beim Laden zu "free" (0.1.3), die Knöpfe bleiben nur für alte Gastgeber
	for k in ["can_draw", "can_keep", "can_mau", "can_next_round", "can_stake", "can_press", "can_stop", "can_pick", "pick_color"]:
		check(seen_hints.has(k), "hints.%s kam in den Partien vor" % k)
	check(seen_hints.has("stake_discard.stop"), "stake_discard mit reason „stop“ (Aufhören) kam in den Partien vor")
	print("Sichten: %d, Phasen: %s, Ereignisse: %d Arten, Partien mit Hausregeln: %d, größte state-Nachricht: %d Byte" % [view_checks, str(seen_phases.keys()), seen_events.size(), haus_games, max_bytes])
	check(max_bytes < 60000, "state-Nachricht bleibt unter 60 KB (%d)" % max_bytes)

	# Jede Aktion des Clients kennt das Regelwerk (keine „Unbekannte Aktion.“) und übersteht NetProtocol.clean_action
	var g2 := MauGame.create(RuleConfig.new(), RulesFixture.players(3), 7)
	g2.start_round()
	for a in aktionen:
		var act := {"a": a, "card": 0, "color": "rot", "target": 1}
		check(not NetProtocol.clean_action(act).is_empty(), "NetProtocol lässt Aktion „%s“ durch" % a)
		var r := g2.apply(1, NetProtocol.clean_action(act))
		check(str(r.reason) != "Unbekannte Aktion.", "Regelwerk kennt Aktion „%s“" % a)

	# Dazuholen und Entfernen mitten in der Partie (Beta 1.4.2): Ereignisse seats / leave_cards / draw reason "join", Warteliste, Grund "left"
	for e in ["seats", "leave_cards"]:
		check(effekte.has(e) and ereignisse.has(e), "Ereignis „%s“ (Plätze ändern): tisch.js spielt es ab, autotest.js kennt es" % e)
	check(tisch.contains("e.reason !== 'join'") and tisch.contains("dataset.seat = n") and css.contains(".gg.abgang") and css.contains(".gg.neu"),
		"Ereignis „draw“ mit reason „join“ ohne Zieh-Abzeichen, Plätze rücken (seats) mit Ein- und Ausblenden")
	check(app.contains("l.waiting") and app.contains("p.waiting") and seite.contains("id=\"ende-hinweis\"") and app.contains("res.reason === 'left'")
			and mock.contains("fuegeEin") and mock.contains("entferne") and mock.contains("sitz=dazu|weg|raus|warte"),
		"Browser: Warteliste (lobby.waiting), Hinweis nach dem Herausnehmen, Rundenende-Grund „left“, Schein-Gastgeber kann Plätze ändern")
	var g3 := MauGame.create(RuleConfig.new(), RulesFixture.players(4), 11)
	g3.start_round()
	var j := g3.insert_player(1, {"name": "Zoe", "kind": "human"})
	var jev: Array = j.events if j.ok else []
	check(bool(j.ok) and jev.size() >= 1 and str(jev[0].e) == "seats" and jev[0].map is Array and (jev[0].map as Array).size() == 4
			and int(jev[0].join) == 1 and int(jev[0].leave) == -1 and str(jev[0].name) == "Zoe",
		"MauGame.insert_player: Ereignis seats {map, join, leave, name} wie im Client erwartet")
	var jd := jev.filter(func(x): return str(x.e) == "draw")
	check(jd.size() == 1 and str(jd[0].get("reason", "")) == "join" and int(jd[0].count) >= 1 and int(jd[0].seat) == 1, "insert_player: draw mit reason „join“ für den neuen Platz")
	var jv := g3.view_for(2)
	check(int(jv.seat) == 2 and (jv.players as Array).size() == 5 and (jv.players as Array).all(func(p): return js_type(p.get("seat")) == "number"),
		"Sicht nach dem Dazuholen: view.seat und Spielerliste in der neuen Nummerierung")
	var lv := g3.remove_player(1)
	var lev: Array = lv.events if lv.ok else []
	var kinds := lev.map(func(x): return str(x.e))
	check(bool(lv.ok) and kinds.has("leave_cards") and kinds.has("seats") and kinds.find("leave_cards") < kinds.find("seats"),
		"MauGame.remove_player: leave_cards (alte Nummern) vor seats (%s)" % ",".join(PackedStringArray(kinds)))
	for e in lev:
		if str(e.e) == "leave_cards":
			check(js_type(e.get("seat")) == "number" and js_type(e.get("count")) == "number" and not e.has("cards"), "leave_cards trägt nur Platz und Anzahl")

	# ---------- 3. Auslieferung der Dateien ----------
	await serve_check()
	print("Dauer: %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	print("RESULT: %d ok" % ok if fails == 0 else "%d ok, %d FAIL" % [ok, fails])
	quit(0 if fails == 0 else 1)


func add_dir(z: ZIPPacker, base: String, rel: String) -> int:
	var n := 0
	var dir := base.path_join(rel) if rel != "" else base
	for f in DirAccess.get_files_at(dir):
		z.start_file(rel.path_join(f) if rel != "" else f)
		z.write_file(FileAccess.get_file_as_bytes(dir.path_join(f)))
		z.close_file()
		n += 1
	for d in DirAccess.get_directories_at(dir):
		n += add_dir(z, base, rel.path_join(d) if rel != "" else d)
	return n


func serve_check() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://web_contract"))
	var zip_path := "user://web_contract/web.zip"
	var z := ZIPPacker.new()
	z.open(zip_path)
	var count := add_dir(z, web_dir, "")
	z.close()
	check(count > 100, "Zip aus webclient/ (%d Dateien)" % count)
	var server := NetServer.new()
	server.threaded = false
	server.auto_poll = false
	server.web_zip_path = zip_path
	root.add_child(server)
	if server.start(PORT, PORT, "127.0.0.1") != OK:
		check(false, "NetServer startet auf Port %d" % PORT)
		server.queue_free()
		return
	var index := await http_get(server, "/")
	check(int(index.status) == 200 and str(index.type).contains("text/html"), "/ liefert index.html (%s %s)" % [index.status, index.type])
	var html := (index.body as PackedByteArray).get_string_from_utf8()
	var srcs: Array = []
	for m in RegEx.create_from_string("<script src=\"([^\"]+)\"").search_all(html):
		srcs.append(m.get_string(1))
	check(srcs.size() >= 6, "index.html bindet die Skripte ein (%d)" % srcs.size())
	for s in ["natur.js", "natur_tag.js", "natur_nacht.js", "natur_figuren.js"]:
		check(srcs.has(s), "ausgeliefertes index.html bindet %s ein (Natur-Überraschungen)" % s)
	srcs.append_array(["mock.js", "autotest.js", "style.css"])
	for s in srcs:
		var r := await http_get(server, "/" + s)
		var want := "css" if s.ends_with(".css") else "javascript"
		check(int(r.status) == 200 and str(r.type).contains(want), "/%s (%s %s)" % [s, r.status, r.type])
	var fonts := DirAccess.get_files_at(web_dir.path_join("fonts"))
	var woff := ""
	for f in fonts:
		if f.ends_with(".woff2"):
			woff = f
			break
	for pair in [["sfx/mau.m4a", "audio/mp4"], ["sfx/mau.ogg", "audio/ogg"], ["sfx/mau_mau.m4a", "audio/mp4"], ["sfx/mau_mau.ogg", "audio/ogg"],
			["cards/hell_rot_7.webp", "image/webp"], ["cards/rueckseite.webp", "image/webp"], ["bilder/katze.webp", "image/webp"], ["bilder/logo.webp", "image/webp"],
			["bilder/reaktionen/daumen.svg", "image/svg+xml"], ["bilder/reaktionen/schreck.svg", "image/svg+xml"], ["bilder/reaktionen/baeh.svg", "image/svg+xml"],
			["bilder/reaktionen/heulen.svg", "image/svg+xml"], ["bilder/reaktionen/facepalm.svg", "image/svg+xml"],
			["bilder/reaktionen/denken.svg", "image/svg+xml"], ["bilder/reaktionen/schlafen.svg", "image/svg+xml"], ["bilder/reaktionen/kuss.svg", "image/svg+xml"],
			["fonts/" + woff, "font/woff2"], ["wach.mp4", "video/mp4"]]:
		var r := await http_get(server, "/" + str(pair[0]))
		check(int(r.status) == 200 and str(r.type).contains(pair[1]) and (r.body as PackedByteArray).size() > 500,
			"/%s → %s (%s %s, %d Byte)" % [pair[0], pair[1], r.status, r.type, (r.body as PackedByteArray).size()])
	await sfx_index_check(server)
	server.stop()
	server.queue_free()


# sfx/index.json (AGENTS.md 20): Liste der Tondateien, die der Browser-Client statt seiner Synth-Klänge nutzt, {"name": "datei", …}
# (ton.js: String(liste[name])). Pflicht sind die Aufnahmen des Nutzers „mau“ (Mau!) und „mau_mau“ (Mau-Mau!). Jede genannte Datei
# liegt in webclient/sfx/ und wird mit passendem MIME-Typ ausgeliefert.
func sfx_index_check(server: NetServer) -> void:
	var local := FileAccess.get_file_as_string(web_dir.path_join("sfx/index.json"))
	check(local != "", "webclient/sfx/index.json vorhanden")
	var r := await http_get(server, "/sfx/index.json")
	check(int(r.status) == 200 and str(r.type).contains("json"), "/sfx/index.json ausgeliefert (%s %s)" % [r.status, r.type])
	var parsed: Variant = JSON.parse_string(local)
	check(parsed is Dictionary, "sfx/index.json ist gültiges JSON-Objekt")
	if not parsed is Dictionary:
		return
	var liste: Dictionary = parsed
	# Mau-Aufnahmen und die Spieltöne der App (AppSound.NAMES): Der Browser spielt dieselben Dateien, eigener Schalter, Standard aus
	for pflicht in AppSound.NAMES:
		check(liste.has(pflicht), "sfx/index.json nennt „%s“ (%s)" % [pflicht, str(liste.keys())])
		if liste.has(pflicht):
			var d := str(liste[pflicht])
			check(d.ends_with(".m4a"), "sfx/index.json: „%s“ als m4a (iPhone-Safari spielt kein ogg): %s" % [pflicht, d])
			check(FileAccess.file_exists(web_dir.path_join("sfx").path_join(d.get_basename() + ".ogg")), "sfx/%s.ogg als Rückfall vorhanden" % d.get_basename())
	# Schnurren beim Aussetzen (Beta 1.3.4): Spielton über die Ton-Einstellung; Sternenschauer nachts, Konfetti tags, beide bei „Effekte reduziert“ aus
	check(liste.has("schnurren") and str(liste.get("schnurren", "")).ends_with(".m4a"), "sfx/index.json nennt „schnurren“ als m4a")
	check(FileAccess.file_exists(web_dir.path_join("sfx/schnurren.ogg")), "sfx/schnurren.ogg als Rückfall vorhanden")
	var ton_js := read_web("ton.js")
	var tisch_js := read_web("tisch.js")
	var css_text := read_web("style.css")
	check(ton_js.contains("'sieg', 'schnurren']"), "ton.js: „schnurren“ gehört zu den Spieltönen (Ton-Einstellung)")
	check(ton_js.contains("const JUBEL = ['jubel_1', 'jubel_2']") and ton_js.contains("if (name === 'sieg')") and ton_js.contains("Math.random()"), "ton.js: „sieg“ wählt zufällig jubel_1 oder jubel_2")
	check(not liste.has("sieg") and liste.has("jubel_1") and liste.has("jubel_2"), "sfx/index.json: Jubel statt Sieg-Ton")
	check(tisch_js.contains("case 'skip':\n          M.Ton.spiele('schnurren')") and tisch_js.contains("case 'skip_all':\n          M.Ton.spiele('schnurren')"),
		"tisch.js: Schnurren bei skip und skip_all")
	check(tisch_js.contains("_regenTeilchen(") and tisch_js.contains("dataset.seite === 'dunkel'") and tisch_js.contains("'stern' : 'konfetti'") and tisch_js.contains("DUR = 5, TAPER = 5"),
		"tisch.js: Partie-Ende nachts Sternenschauer, tagsüber Konfetti")
	check(css_text.contains("body.reduziert .stern") and css_text.contains("@keyframes regenFall") and css_text.contains("body:not([data-seite=\"dunkel\"]) #lobby"),
		"style.css: Sternenschauer (bei reduzierten Effekten aus) und helle Lobby am Tag")
	for name in liste:
		var datei: Variant = liste[name]
		check(datei is String and str(datei) != "" and not str(datei).contains("/") and not str(datei).contains(".."),
			"sfx/index.json: „%s“ → schlichter Dateiname (%s)" % [name, str(datei)])
		if not datei is String or str(datei) == "":
			continue
		check(FileAccess.file_exists(web_dir.path_join("sfx").path_join(str(datei))), "sfx/%s (für „%s“) liegt in webclient/sfx/" % [datei, name])
		var want := "audio/mp4" if str(datei).ends_with(".m4a") else ("audio/ogg" if str(datei).ends_with(".ogg") else "audio/")
		var f := await http_get(server, "/sfx/" + str(datei))
		check(int(f.status) == 200 and str(f.type).contains(want) and (f.body as PackedByteArray).size() > 500,
			"/sfx/%s → %s (%s %s, %d Byte)" % [datei, want, f.status, f.type, (f.body as PackedByteArray).size()])


# Einfache HTTP/1.1-Abfrage (Connection: close) gegen den Server im selben Prozess
func http_get(server: NetServer, path: String) -> Dictionary:
	var peer := StreamPeerTCP.new()
	peer.connect_to_host("127.0.0.1", PORT)
	var sent := false
	var buf := PackedByteArray()
	var end := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < end:
		server.poll()
		peer.poll()
		var st := peer.get_status()
		if st == StreamPeerTCP.STATUS_CONNECTED:
			if not sent:
				peer.put_data(("GET %s HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nConnection: close\r\n\r\n" % [path, PORT]).to_utf8_buffer())
				sent = true
			var n := peer.get_available_bytes()
			if n > 0:
				var got := peer.get_partial_data(n)
				if int(got[0]) == OK:
					buf.append_array(got[1])
			# fertig, sobald Kopf und Content-Length vollständig da sind (falls der Server die Verbindung offen hält)
			var t := buf.get_string_from_ascii()
			var he := t.find("\r\n\r\n")
			if he >= 0:
				var cl := RegEx.create_from_string("(?i)content-length:\\s*(\\d+)").search(t.substr(0, he))
				if cl != null and buf.size() >= he + 4 + int(cl.get_string(1)):
					break
		elif st == StreamPeerTCP.STATUS_NONE or st == StreamPeerTCP.STATUS_ERROR:
			if sent:
				break
		await process_frame
	peer.disconnect_from_host()
	var text := buf.get_string_from_ascii()
	var head_end := text.find("\r\n\r\n")
	if head_end < 0:
		return {"status": 0, "type": "", "body": PackedByteArray()}
	var head := text.substr(0, head_end)
	var status := int(head.get_slice(" ", 1))
	var ctype := ""
	for line in head.split("\r\n"):
		if line.to_lower().begins_with("content-type:"):
			ctype = line.substr(13).strip_edges()
	return {"status": status, "type": ctype, "body": buf.slice(head_end + 4)}


# Englische Fassung (Beta 1.2.2): i18n.js, Wörterbücher i18n_en.js (nur Browser) und i18n_po.js (aus game/i18n/*.po erzeugt),
# Reihenfolge der Skripte; jeder Text in M.t('…')/M.t("…") und in data-t muss im englischen Wörterbuch stehen (streng).
func pruefe_i18n(seite: String) -> void:
	var i18n := read_web("i18n.js")
	check(i18n.contains("M.I18n = I18n") and i18n.contains("render(lt)") and i18n.contains("msgText(m, ersatz)"), "i18n.js: M.I18n mit render und msgText")
	var a := seite.find("i18n_po.js")
	var b := seite.find("i18n_en.js")
	var c := seite.find("src=\"i18n.js\"")
	var d := seite.find("karten.js")
	check(a >= 0 and a < b and b < c and c < d, "index.html lädt i18n_po.js, i18n_en.js, i18n.js vor den übrigen Skripten")
	check(seite.contains("data-set=\"sprache\" data-wert=\"auto\"") and seite.contains("data-wert=\"en\""), "index.html: Umschalter „Sprache“ in den Einstellungen")
	var en := _dict_js(read_web("i18n_en.js"), "window.MMF_I18N_EN = ")
	var po := _dict_js(read_web("i18n_po.js"), "window.MMF_I18N_PO = ")
	check(not en.is_empty() and not po.is_empty(), "Wörterbücher lesbar (i18n_en.js %d, i18n_po.js %d Einträge)" % [en.size(), po.size()])
	# i18n_po.js aktuell? Jeder übersetzte Eintrag der .po-Dateien muss gleich drinstehen (tools/build.ps1 -Target Web erneuert).
	var stale := 0
	for path in I18n.FILES:
		var text := FileAccess.get_file_as_string(path)
		for e in _po_entries(text):
			if str(e[0]) != "" and str(e[1]) != "" and str(po.get(e[0], "")) != str(e[1]):
				stale += 1
				if stale <= 3:
					print("i18n_po.js veraltet: " + str(e[0]).left(80))
	check(stale == 0, "i18n_po.js passt zu game/i18n/*.po (%d abweichend; tools/build.ps1 -Target Web)" % stale)
	var clash := 0
	for k in en:
		if po.has(k) and str(po[k]) != str(en[k]):
			clash += 1
			print("i18n_en.js und .po übersetzen verschieden: " + str(k).left(80))
	check(clash == 0, "keine widersprüchlichen Übersetzungen zwischen i18n_en.js und .po (%d)" % clash)
	var used := {}
	for name in ["app.js", "tisch.js", "hand.js", "karten.js", "netz.js", "ton.js", "spass.js", "necken.js", "natur.js", "natur_tag.js", "natur_nacht.js", "natur_figuren.js"]:
		var src := read_web(name)
		# M.t('…') und die Kurzform tr('…') (karten.js)
		for m in RegEx.create_from_string(r"\b(?:M\.t|tr)\(\s*'((?:[^'\\]|\\.)*)'").search_all(src):
			used[m.get_string(1).replace(r"\'", "'")] = name
		for m in RegEx.create_from_string(r'\b(?:M\.t|tr)\(\s*"((?:[^"\\]|\\.)*)"').search_all(src):
			used[m.get_string(1).replace(r'\"', '"')] = name
		# data-t in HTML-Texten der Skripte (Tisch: Rückseiten, Glücksspiel …)
		for m in RegEx.create_from_string("data-t(?:-title|-aria|-ph)?=\"([^\"]+)\"").search_all(src):
			used[m.get_string(1)] = name
		for m in RegEx.create_from_string("data-t>([^<]+)<").search_all(src):
			used[m.get_string(1)] = name
	for m in RegEx.create_from_string("data-t(?:-title|-aria|-ph)?=\"([^\"]+)\"").search_all(seite):
		used[m.get_string(1)] = "index.html"
	for m in RegEx.create_from_string("data-t>([^<]+)<").search_all(seite):
		used[m.get_string(1)] = "index.html"
	var missing: Array = []
	for k in used:
		var key := str(k).replace("&amp;", "&")
		if key in ["Mau!", "Mau-Mau!", "Mau-Mau Flip", "Deutsch", "English"] or en.has(key) or po.has(key):
			continue
		missing.append("%s (%s)" % [key, used[k]])
	for m in missing.slice(0, 20):
		print("ohne Übersetzung: " + str(m))
	check(missing.is_empty(), "jeder Text in M.t(…)/data-t steht im englischen Wörterbuch (%d fehlen, %d geprüft)" % [missing.size(), used.size()])


# „window.NAME = {JSON};“ → Dictionary
func _dict_js(src: String, head: String) -> Dictionary:
	var i := src.find(head)
	if i < 0:
		return {}
	var body := src.substr(i + head.length()).strip_edges()
	if body.ends_with(";"):
		body = body.left(body.length() - 1)
	var d: Variant = JSON.parse_string(body)
	return d if d is Dictionary else {}


func _po_entries(text: String) -> Array:
	var out: Array = []
	var id := ""
	var s := ""
	var field := ""
	var have := false
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("msgid "):
			if have:
				out.append([id, s])
			id = _po_unq(line.substr(6))
			s = ""
			field = "id"
			have = true
		elif line.begins_with("msgstr "):
			s = _po_unq(line.substr(7))
			field = "str"
		elif line.begins_with("\""):
			if field == "id":
				id += _po_unq(line)
			else:
				s += _po_unq(line)
	if have:
		out.append([id, s])
	return out


func _po_unq(q: String) -> String:
	var t := q.strip_edges()
	if t.length() >= 2 and t.begins_with("\"") and t.ends_with("\""):
		t = t.substr(1, t.length() - 2)
	return t.replace(r"\n", "\n").replace(r'\"', '"').replace(r"\\", "\\")


# Online-Spiel (docs/online/ENTWURF.md, Abschnitt 4): Lite über den Vermittler (?r=CODE). Die Verhaltensprüfung läuft in Chrome headless
# (webclient/test/netz_online.html); hier nur der Vertrag der Quelltexte.
func pruefe_online(app: String, seite: String) -> void:
	var netz := read_web("netz.js")
	check(netz.contains("online: bool") and netz.contains("ONLINE_PING = 10000") and netz.contains("ONLINE_STILL = 25000") and netz.contains("ONLINE_HOST_WEG = 10000")
			and netz.contains("this._text('ping')"),
		"netz.js: Online-Herzschlag Text ping alle 10 s, 25 s Stille, 10 s Wartezeit bei Gastgeber weg")
	check(netz.contains("4404: 'kein_raum'") and netz.contains("4409: 'voll'") and netz.contains("1001: 'raum_ende'") and netz.contains("ev.code === 4503")
			and netz.contains("'host_weg'"),
		"netz.js: Schließcodes 4404/4409/1001 endgültig, 4503 = Gastgeber kurz weg")
	check(netz.contains("'/ws?role=guest&room='") and netz.contains("'/info?room='") and netz.contains("intent://join?r=") and netz.contains("'&v='")
			and netz.contains("releases/latest"),
		"netz.js: Online-Adressen (wss://<Ursprung>/ws?role=guest&room=, /info?room=, App-Link r/v, GitHub-Releases)")
	check(app.contains("params.get('r')") and app.contains("M.Netz.Online.code(roh)") and app.contains("'token:' + (this.raum || '-')")
			and app.contains("if (this.online) { this._onlineStart(); return; }") and app.contains("const online = this.online && !params.get('mock')"),
		"app.js: ?r=CODE erkannt, Token je Raumcode, /info online nicht als Gastgeber-Info gedeutet")
	check(app.contains("M.Netz.Online.appIntent(location, this.raum)") and app.contains("apk.href = M.Netz.Online.GITHUB_RELEASES") and seite.contains("id=\"apk-knopf\""),
		"app.js: online „In der App spielen“ mit Raum, APK-Knopf zeigt auf GitHub-Releases")
	check(app.contains("s === 'host_weg'") and app.contains("_raumEnde(") and seite.contains("id=\"verbinde-weg-titel\"") and seite.contains("id=\"verbinde-weg\""),
		"app.js/index.html: Hinweise „Gastgeber kurz weg“ und „Raum nicht gefunden/voll/geschlossen“")
	# Beta 1.3.3: 4012 (Gastgeber wieder da) → sofort neu anmelden; Hinweise wie in der App
	check(netz.contains("ev.code === 4012") and seite.contains(">Verbindung zum Gastgeber unterbrochen – warte …<")
			and seite.contains(">Gastgeber kurz weg – warte …<"),
		"netz.js/index.html: 4012 sofort neu, Hinweise „Verbindung zum Gastgeber unterbrochen – warte …“ / „Gastgeber kurz weg – warte …“")
	var t := read_web("test/netz_online.html")
	check(t.contains("4503") and t.contains("4404") and t.contains("data-ok") and t.contains("O.code("), "webclient/test/netz_online.html: Chrome-Test des Online-Modus vorhanden")
	# Beta 1.3.3, App-Wechsel: verdeckt → {t:"away"}, sichtbar → {t:"back"} und Prüfung (3 s), Gastgeber in einer anderen App deutlich,
	# Spieler in einer anderen App in Liste und Lobby markiert
	var tisch := read_web("tisch.js")
	check(netz.contains("weg() { this.imHintergrund = true; this._roh({ t: 'away' }); }") and netz.contains("if (war) this._roh({ t: 'back' });")
			and netz.contains("if (this.imHintergrund) this._roh({ t: 'away' });") and netz.contains("WECK_PRUEFUNG = 3000"),
		"netz.js: away beim Verdecken, back + Prüfung beim Zurückkommen, away nach Neuanmeldung im Hintergrund")
	check(app.contains("else this.wegGehen();") and app.contains("addEventListener('pagehide', () => this.wegGehen())")
			and app.contains("this.wecken(true)") and app.contains("this.verbindung.zurueck()"),
		"app.js: visibilitychange/pagehide → away, sichtbar/pageshow → back")
	check(seite.contains("id=\"host-app\"") and app.contains("M.t('%s (Gastgeber) ist kurz in einer anderen App – warte …', name)")
			and app.contains("p.host && p.away") and app.contains("p.id === m.host_id && p.away"),
		"app.js/index.html: Hinweis „<Name> (Gastgeber) ist kurz in einer anderen App – warte …“ (Tisch und Lobby)")
	check(tisch.contains("else if (p.away) marken +=") and tisch.contains("M.t('kurz in einer anderen App')") and app.contains("p.away ? '<span class=\"marke weg app\">'"),
		"tisch.js/app.js: Marke „kurz in einer anderen App“ am Platz, in der großen Liste und in der Lobby")
	check(t.contains("weg()") and t.contains("zurueck()") and t.contains("'away'") and t.contains("'back'"), "netz_online.html: Chrome-Test des App-Wechsels")


# Beta 1.4.4: freche Sprüche (webclient/spass.js) – gleiche Sprüche und Stufen wie die App (FunTexts), Einhängepunkte, Einstellung
func pruefe_spass(tisch: String, app: String, seite: String) -> void:
	var spass := read_web("spass.js")
	check(spass != "" and spass.contains("M.Spass = S;"), "spass.js vorhanden")
	var a := seite.find("spass.js")
	check(a >= 0 and a < seite.find("tisch.js") and a > seite.find("i18n.js"), "index.html lädt spass.js nach i18n.js und vor tisch.js")
	var fehlt: Array = []
	for occ in FunTexts.LINES:
		check(spass.contains("    %s: [" % occ), "Anlass im Browser: " + str(occ))
		for e in FunTexts.LINES[occ]:
			var de := str(e[0])
			var q := "[\"%s\", \"%s\"]" % [de, e[1]]
			if not spass.contains(q):
				fehlt.append(de)
	check(fehlt.is_empty(), "jeder Spruch mit gleicher Stufe auch in spass.js (%d fehlen: %s)" % [fehlt.size(), str(fehlt.slice(0, 3))])
	var alias_js := "const ALIAS = { "
	var al: Array = []
	for k in FunTexts.ALIAS:
		al.append("%s: '%s'" % [k, FunTexts.ALIAS[k]])
	check(spass.contains(alias_js + ", ".join(al) + " };"), "Anlass-Aliase gleich (farbjagd_du, autsch_du → pech_du)")
	check(spass.contains("TIP_CHANCE = 0.1") and spass.contains("GLUECK_STAKE = 3") and spass.contains("GLUECK_DISCARD = 4") and spass.contains("GLUECK_FINISH_CHANCE = 0.5")
			and FunTexts.TIP_CHANCE == 0.1 and FunTexts.GLUECK_STAKE == 3 and FunTexts.GLUECK_DISCARD == 4 and FunTexts.GLUECK_FINISH_CHANCE == 0.5,
		"Tipp-/Glück-Größen gleich")
	check(spass.contains("case 'stake_discard'") and spass.contains("case 'discard_color'") and spass.contains("case 'finish'") and spass.contains("this._reihe('glueck', '')")
			and spass.contains("seat === ich ? 'autsch_du' : 'autsch'") and spass.contains("this.anlass === 'tipp'") and spass.contains("occ = 'tipp'"),
		"Glück-Auslöser, Pech auf dich und falscher Tipp im Browser wie in der App")
	# Häufigkeit (Beta 1.4.5): gleiche Tabellen und Grenzen wie FunTexts.FREQ_*
	for tab in [["FREQ_TURN", FunTexts.FREQ_TURN], ["FREQ_COOLDOWN", FunTexts.FREQ_COOLDOWN], ["FREQ_RARE", FunTexts.FREQ_RARE]]:
		var parts: Array = []
		for k in FunTexts.FREQS:
			var fv := float(tab[1][k])
			parts.append("%s: %s" % [k, str(int(fv)) if is_equal_approx(fv, roundf(fv)) else str(fv)])
		var js_tab := "const %s = { %s };" % [tab[0], ", ".join(parts)]
		# 1.0 steht im Browser als 1 (und 1.0 in GDScript als „1.0“)
		check(spass.contains(js_tab), "Häufigkeitstabelle gleich: " + js_tab)
	var js_freqs := "const FREQS = [" + ", ".join(FunTexts.FREQS.map(func(s: String) -> String: return "'%s'" % s)) + "], FREQ_DEFAULT = '" + FunTexts.FREQ_DEFAULT + "';"
	check(spass.contains(js_freqs), "Häufigkeitsstufen und Standard gleich: " + js_freqs)
	check(spass.contains("RARE_CAP = %s, IMMER_MIN_SHOW = %s;" % [str(FunTexts.RARE_CAP), str(FunTexts.IMMER_MIN_SHOW)]), "RARE_CAP und IMMER_MIN_SHOW gleich")
	check(spass.contains("setzeHaeufigkeit(h)") and spass.contains("this.haeufigkeit === 'immer' ? Infinity : now + SHOW_TIME")
			and spass.contains("this._wartetPassend(mein, now)") and spass.contains("this._tuete"), "Browser: Häufigkeit, stehender Spruch bei immer, Tüte ohne Wiederholung")
	for c in [["SHOW_TIME = ", FunTexts.SHOW_TIME], ["GAP = ", FunTexts.GAP],
			["SLOW_OTHER = ", FunTexts.SLOW_OTHER], ["MANY = ", FunTexts.MANY], ["JAGD_MANY = ", FunTexts.JAGD_MANY]]:
		var v := float(c[1])
		var txt := str(int(v)) if is_equal_approx(v, roundf(v)) else str(v)
		check(spass.contains(str(c[0]) + txt + ",") or spass.contains(str(c[0]) + txt + ";"), "gleiche Größe wie FunTexts: %s%s" % [c[0], txt])
	var po := _dict_js(read_web("i18n_po.js"), "window.MMF_I18N_PO = ")
	var ohne: Array = []
	for de in FunTexts.all_lines() + ["Sprüche", "Nett", "Frech", "Häufigkeit", "Selten", "Normal", "Oft", "Immer", "Immer: jeder Zug bekommt einen Spruch, der bleibt stehen."]:
		if not po.has(de):
			ohne.append(de)
	check(ohne.is_empty(), "Sprüche im englischen Wörterbuch des Browsers (i18n_po.js, aus en_fun.po; %d fehlen)" % ohne.size())
	check(tisch.contains("this.hinweis.textContent = this._hinweisMitSpass(v, h);") and tisch.contains("M.Spass.hinweis(v, h, v.seat, std, false)")
			and tisch.contains("M.Spass.pointe()") and app.contains("M.Spass.beobachte(m.events || [], this.view, m.view.seat)"),
		"Einhängepunkte: Hinweisleiste (tisch.js), Ereignisse vor der neuen Sicht (app.js)")
	check(app.contains("sprueche: 'frech'") and app.contains("Speicher.get('sprueche', 'frech')") and app.contains("k === 'sprueche'")
			and seite.contains("data-set=\"sprueche\" data-wert=\"aus\"") and seite.contains("data-set=\"sprueche\" data-wert=\"nett\"")
			and seite.contains("data-set=\"sprueche\" data-wert=\"frech\""),
		"Einstellung Sprüche im Lite-Menü: Aus/Nett/Frech, ab Werk frech, je Gerät gespeichert")
	var freq_ok := app.contains("sprueche_oft: 'oft'") and app.contains("Speicher.get('sprueche_oft', 'oft')") and app.contains("k === 'sprueche_oft'") \
		and app.contains("M.Spass.setzeHaeufigkeit(e.sprueche_oft)") and app.contains("$('#zeile-sprueche-oft').hidden = e.sprueche === 'aus'") \
		and seite.contains("id=\"zeile-sprueche-oft\"")
	for fq in FunTexts.FREQS:
		freq_ok = freq_ok and seite.contains("data-set=\"sprueche_oft\" data-wert=\"%s\"" % fq)
	check(freq_ok, "Einstellung Häufigkeit im Lite-Menü: Selten/Normal/Oft/Immer, ab Werk oft, nur bei eingeschalteten Sprüchen sichtbar")
	check(spass.contains("ersetzbar(v, h || {}, ich)") and spass.contains("t.indexOf('Mau') >= 0") and spass.contains("h.need_color")
			and spass.contains("v.pending && Object.keys(v.pending).length"), "Browser: nie bei Mau-Pflicht, Farbwahl, Strafe")
	# Beta 1.4.6: Anlass „nichts passt“ – gleicher Hinweistext, gleiche Bedingungen, ohne Hervorheben nie
	check(spass.contains("const NICHTS_PASST = \"%s\";" % FunTexts.NOTHING_FITS_TEXT) and FunTexts.NOTHING_FITS_TEXT == "Du bist dran – nichts passt, zieh eine Karte.",
		"Browser: gleicher Standardhinweis „nichts passt“ wie die App")
	check(spass.contains("function nichtsPasst(v, h, ich)") and spass.contains("return (h.text || '') === NICHTS_PASST;") and spass.contains("v.discard_pick && Object.keys(v.discard_pick).length")
			and spass.contains("this._ersetzbar = this.stufe !== 'aus' && !gesperrt && (this._nichts || ersetzbar(v, h || {}, ich));")
			and spass.contains("this._zeige(this._waehle('nichts_passt', ''), 'nichts_passt', v.turn, now)") and spass.contains("(this.anlass === 'nichts_passt') !== this._nichts")
			and spass.contains("if (this._nichts && q.occ !== 'nichts_passt') return false;"),
		"Browser: Anlass nichts_passt ersetzt nur den reinen Hinweis (nie Strafe, Auswahl, Erwischen; Häufigkeit wie der Zug)")
	check(tisch.contains("M.Spass.nichtsOk = !this.app.hervorheben || this.app.hervorheben();") and spass.contains("this.nichtsOk && this.stufe !== 'aus'"),
		"Browser: ohne „Spielbare Karten hervorheben“ kein Nichts-passt-Spruch")



# Mau-Mau Flip (Beta 1.6.3, Easter Eggs Teil 2 „Necken“, docs/module/eastereggs2.md): Gleichlauf webclient/necken.js ↔ TeaseRules und
# NetProtocol (Arten, Reaktionen, Zeiten, Eimer, Phasen, Gründe), Einhängepunkte in app.js/tisch.js/ton.js/index.html, die 8 Töne als
# .ogg und .m4a in sfx/index.json, Einstellung „necken“ und der Chrome-Test webclient/test/lite_necken.html.
func pruefe_necken(tisch: String, app: String, seite: String) -> void:
	var nk := read_web("necken.js")
	check(nk != "" and nk.contains("M.Necken = N;"), "necken.js vorhanden")
	var a := seite.find("src=\"necken.js\"")
	check(a > seite.find("spass.js") and a < seite.find("tisch.js"), "index.html lädt necken.js zwischen spass.js und tisch.js")
	var liste := func(name: String, werte: Array) -> String:
		return "const %s = [%s];" % [name, ", ".join(PackedStringArray(werte.map(func(s): return "'%s'" % s)))]
	for p in [["FX_KINDS", TeaseRules.FX_KINDS], ["FX_REACTS", TeaseRules.FX_REACTS], ["WAKE_KINDS", TeaseRules.WAKE_KINDS],
			["TURN_PHASES", TeaseRules.TURN_PHASES], ["REACT_PHASES", TeaseRules.REACT_PHASES], ["REFUSALS", TeaseRules.REFUSALS]]:
		var zeile: String = liste.call(p[0], p[1])
		check(nk.contains(zeile), "necken.js wie TeaseRules: " + zeile)
	for zeile in ["const FX_SLOW_MS = %d;" % TeaseRules.FX_SLOW_MS,
			"const WAKE_BUSY_MS = { snore: %d, alarm: %d };" % [TeaseRules.WAKE_BUSY_MS["snore"], TeaseRules.WAKE_BUSY_MS["alarm"]],
			"const BALL_BUCKET = %d, BALL_REFILL_MS = %d, BALL_GAP_MS = %d;" % [TeaseRules.BALL_BUCKET, TeaseRules.BALL_REFILL_MS, TeaseRules.BALL_GAP_MS],
			"const REACT_BUCKET = %d, REACT_REFILL_MS = %d;" % [TeaseRules.REACT_BUCKET, TeaseRules.REACT_REFILL_MS],
			"const TABLE_BUCKET = %d, TABLE_REFILL_MS = %d;" % [TeaseRules.TABLE_BUCKET, TeaseRules.TABLE_REFILL_MS],
			"const MAX_PLAYERS = %d;" % NetProtocol.MAX_PLAYERS]:
		check(nk.contains(zeile), "necken.js wie TeaseRules/NetProtocol: " + zeile)
	for g in ["kind", "mode", "sender", "off", "self", "target", "phase", "early", "once", "late", "busy", "rate"]:
		check(nk.contains("return '%s'" % g) or nk.contains("? '' : '%s'" % g), "necken.js kennt den Grund „%s“" % g)
	check(nk.contains("{ t: 'fx', k: 'react', r: req.r } : { t: 'fx', k: req.k, to: req.to }") and nk.contains("{ t: 'fx_pref', off: !!this.aus }"),
		"necken.js schickt fx {k, to|r} und fx_pref {off} wie NetProtocol.make_fx_request")
	for c in ["case 'fx':", "case 'fx_no':", "case 'fx_offs':"]:
		check(app.contains(c), "app.js wertet „%s“ aus" % c)
	check(app.contains("if (this.screen === 'tisch' && M.Necken) M.Necken.fx(m);") and app.contains("if (M.Necken) M.Necken.welcome();")
			and app.contains("if (M.Necken) M.Necken.sicht(m.events || [], m.view);") and app.contains("default: break;"),
		"app.js: fx nur am Tisch, fx_pref nach welcome, Spiegel mit jeder Sicht, unbekannte Typen übergangen")
	check(app.contains("Speicher.get('necken', true) !== false") and app.contains("k === 'necken' && M.Necken") and seite.contains("data-set=\"necken\" data-wert=\"true\"")
			and seite.contains("data-set=\"necken\" data-wert=\"false\""), "Einstellung „necken“ im Lite-Menü (je Gerät, ab Werk an)")
	check(tisch.contains("M.Necken.tippGegner(+g.dataset.seat, e.target)") and tisch.contains("M.Necken.tippEigen()") and tisch.contains("if (M.Necken) M.Necken.layout();")
			and tisch.find("if (k) this.app.aktion({ a: 'catch'") < tisch.find("M.Necken.tippGegner("), "tisch.js: Erwischt geht vor, Kopf-Tipp → Necken-Menü, Reaktionsknopf nach jedem Abgleich")
	# Beta 1.6.5 (Nutzer 15.10.2026): Reaktionen als Fluent-Emoji-Bilder, dieselben Dateien wie die App (game/assets/ui/reaktionen/),
	# samt Lizenz; Reihenfolge der Knöpfe Lachen, Klatschen, Daumen hoch, Schreck; das Schrift-Emoji nur als Rückfall
	check(nk.contains("const REAKT_REIHE = ['lachen', 'klatschen', 'daumen', 'schreck', 'baeh', 'heulen', 'facepalm', 'denken', 'schlafen', 'kuss'];") and nk.contains("'bilder/reaktionen/' + r + '.svg'")
			and nk.contains("img.addEventListener('error', () => img.remove());"), "necken.js: Reaktionsknöpfe in fester Reihenfolge mit Bildern, Emoji als Rückfall")
	check(FileAccess.file_exists(web_dir.path_join("bilder/reaktionen/LIZENZ.md")), "webclient/bilder/reaktionen/LIZENZ.md (Fluent Emoji, MIT)")
	for r in ["lachen", "klatschen", "daumen", "schreck", "baeh", "heulen", "facepalm", "denken", "schlafen", "kuss"]:
		var web_svg := FileAccess.get_file_as_bytes(web_dir.path_join("bilder/reaktionen/%s.svg" % r))
		var app_svg := FileAccess.get_file_as_bytes("res://assets/ui/reaktionen/%s.svg" % r)
		check(web_svg.size() > 1000 and web_svg == app_svg, "webclient/bilder/reaktionen/%s.svg gleich dem Bild der App" % r)
	# Beta 1.6.6 Furzkissen (docs/module/eastereggs2.md Abschnitt 12): Konstanten, Prüfzweig, Spiegel ohne Eimer, Bereinigung wie
	# NetProtocol (kissen/kissen_pop, fx_no.k), Bestätigung nur für den eigenen Platz, Ton beim Ziel normal und sonst leise
	check(nk.contains("const CUSHION = '%s', CUSHION_POP = '%s';" % [TeaseRules.CUSHION, TeaseRules.CUSHION_POP])
			and nk.contains("const CUSHION_BLOCK_MIN_MS = %d, CUSHION_BLOCK_MAX_MS = %d;" % [TeaseRules.CUSHION_BLOCK_MIN_MS, TeaseRules.CUSHION_BLOCK_MAX_MS])
			and nk.contains(liste.call("CUSHION_TRIGGERS", TeaseRules.CUSHION_TRIGGERS)), "necken.js: Kissen-Konstanten wie TeaseRules")
	var zweig := nk.find("if (k === CUSHION) {")
	check(zweig > nk.find("if (tgt.off) return 'off';") and zweig < nk.find("if (k === 'ball') {")
			and nk.find("if (this.cushionUntil[sender] !== undefined && now < this.cushionUntil[sender]) return 'rate';") < nk.find("if (this.cushions[to] !== undefined) return 'busy';"),
		"necken.js: Kissen-Prüfzweig wie TeaseRules.check (Phase, erst Sperre, dann Ziel)")
	var verb := nk.find("verbuche(msg, now) {")
	check(verb > 0 and nk.find("if (k === CUSHION) {", verb) < nk.find("this._take('table'", verb) and nk.contains("this.legeKissen(from, to, msg.reveal === true, now, ganz(msg.left) && msg.left >= 0 ? msg.left : CUSHION_BLOCK_MIN_MS)")
			and nk.contains("if (k === CUSHION_POP) { delete this.cushions[to]; return; }"), "necken.js: Spiegel wie TeaseRules.commit (Kissen ohne Eimer, Sperre left bzw. Mindestzeit, Pups räumt ab)")
	check(nk.contains("if (k === CUSHION_POP) return cleanKissenPop(m);") and nk.contains("if (m.reveal && from < 0) return null;")
			and nk.contains("if (typeof m.reveal !== 'boolean') return null;") and nk.contains("m && m.k === CUSHION ? CUSHION : ''"),
		"necken.js: Bereinigung wie NetProtocol.clean_fx/_clean_cushion_pop/clean_fx_no_kind")
	# Beta 1.6.8: Restdauer left der eigenen Kissen-Sperre (Bestätigung, fx_no rate) wie NetProtocol.clean_cushion_left/clean_fx_no_left
	check(nk.contains("if (typeof v !== 'number' || !isFinite(v) || v < 0) return -1;") and nk.contains("return Math.round(Math.min(v, CUSHION_BLOCK_MAX_MS));")
			and nk.contains("cleanFxNo(m) === 'rate' && cleanFxNoKind(m) === CUSHION ? cleanKissenRest(m) : -1")
			and nk.contains("R.cushionUntil[v.seat] = rest >= 0 ? now + rest :"),
		"necken.js: Kissen-Restdauer left wie NetProtocol (geklemmt, nur bei rate/kissen, Spiegel sperrt genau so lange)")
	check(nk.contains("if (req.k === CUSHION) m.reveal = req.reveal === true;") and nk.contains("if (f.k === CUSHION && f.from !== v.seat) return false;")
			and nk.contains("this._ton('furzkissen', ziel ? 1 : LEISE)"), "necken.js: Kissen-Wunsch mit reveal, Bestätigung nur vom eigenen Platz, Ton beim Ziel normal, sonst leise")
	var ton := read_web("ton.js")
	var toene := ["schnarchen", "wecker", "papier_wurf", "papier_plopp", "lachen", "schreck", "klatschen", "daumen", "furzkissen", "baeh", "heulen", "facepalm",
		"hmm", "kuss"]
	check(ton.contains(liste.call("NECK_TOENE", toene)) and ton.contains("function stoppe(name, ms)") and ton.contains("function spiele(name, pegel)"),
		"ton.js: Neck-Töne, spiele mit Pegel, stoppe mit Rampe")
	check(nk.contains("const LEISE = 0.25;") and nk.contains("this._rt.length >= 2") and nk.contains("< 600"), "necken.js: leise −12 dB, Reaktionstöne höchstens 2 gleichzeitig, 600 ms je Name")
	var idx: Variant = JSON.parse_string(read_web("sfx/index.json"))
	for n in toene:
		var datei := str((idx as Dictionary).get(n, "")) if idx is Dictionary else ""
		check(datei == n + ".m4a" and FileAccess.file_exists(web_dir.path_join("sfx/%s.m4a" % n)) and FileAccess.file_exists(web_dir.path_join("sfx/%s.ogg" % n)),
			"sfx/index.json: „%s“ als m4a mit ogg-Rückfall" % n)
	var css := read_web("style.css")
	check(css.contains("body[data-screen=\"tisch\"] .necken-ebene") and css.contains("body[data-seite=\"dunkel\"] .necken-ebene") and css.contains("#tisch[data-seite=\"dunkel\"] { --nk-grund")
			and css.contains("body.reduziert .nk-zzz b") and css.contains("@media (prefers-reduced-motion: reduce) {\n  .nk-zzz b"), "style.css: Necken-Ebene nur am Tisch, Tag/Nacht, reduzierte Effekte")
	var t := read_web("test/lite_necken.html")
	check(t.contains("data-ok") and t.contains("Alter Gastgeber") and t.contains("fx_pref nach welcome"), "webclient/test/lite_necken.html: Chrome-Test des Neckens vorhanden")
	check(t.contains("Beta 1.6.6: Furzkissen") and t.contains("kissen_pop"), "webclient/test/lite_necken.html: Chrome-Test des Furzkissens vorhanden")
	check(FileAccess.get_file_as_bytes(web_dir.path_join("sfx/furzkissen.ogg")) == FileAccess.get_file_as_bytes("res://assets/sfx/furzkissen.ogg"), "webclient/sfx/furzkissen.ogg gleich dem Ton der App")
	# Beta 1.6.11: fünfte Reaktion „Bäää“ – derselbe Ton wie in der App, Dauer wie TeaseFx.REACT_LEN_MS (Deckel der Reaktionstöne)
	check(FileAccess.get_file_as_bytes(web_dir.path_join("sfx/baeh.ogg")) == FileAccess.get_file_as_bytes("res://assets/sfx/baeh.ogg"), "webclient/sfx/baeh.ogg gleich dem Ton der App")
	# (Quelltext statt TeaseFx: die Klasse lädt die Bilder, die beim Beenden als „still in use“ gemeldet würden)
	# Beta 1.6.13: sechste und siebte Reaktion „Heulen“ (😭) und „Facepalm“ (🤦) ebenso
	# Beta 1.6.15: dazu „Nachdenken“ (🤔, Ton hmm), „Schnarchen“ (😴, Ton schnarchen) und „Küsschen“ (😘, Ton kuss)
	var lm := RegEx.create_from_string('const REACT_LEN_MS := \\{"lachen": (\\d+), "schreck": (\\d+), "klatschen": (\\d+), "daumen": (\\d+), "baeh": (\\d+), "heulen": (\\d+), "facepalm": (\\d+),\\s*"denken": (\\d+), "schlafen": (\\d+), "kuss": (\\d+)\\}') \
		.search(FileAccess.get_file_as_string("res://scripts/ui/tease_fx.gd"))
	check(lm != null and nk.contains("const REAKT_MS = { lachen: %s, schreck: %s, klatschen: %s, daumen: %s, baeh: %s, heulen: %s, facepalm: %s, denken: %s, schlafen: %s, kuss: %s };" % [lm.get_string(1),
			lm.get_string(2), lm.get_string(3), lm.get_string(4), lm.get_string(5), lm.get_string(6), lm.get_string(7), lm.get_string(8), lm.get_string(9),
			lm.get_string(10)]) and nk.contains("baeh: ['😝', 'Bäää']")
			and nk.contains("heulen: ['😭', 'Heulen'], facepalm: ['🤦', 'Facepalm'], denken: ['🤔', 'Nachdenken'], schlafen: ['😴', 'Schnarchen'], kuss: ['😘', 'Küsschen']"),
		"necken.js: Tondauern und Rückfall-Emoji der Reaktionen wie die App")
	check(nk.contains("const REAKT_TON = { denken: 'hmm', schlafen: 'schnarchen' };") and nk.contains("this._ton(REAKT_TON[r] || r)")
			and FileAccess.get_file_as_string("res://scripts/ui/tease_fx.gd").contains('"denken": "hmm", "schlafen": "schnarchen", "kuss": "kuss"}'),
		"necken.js: Ton je Reaktion wie TeaseFx.SOUND_OF (😴 schnarchen, 🤔 hmm)")
	for r_new in ["heulen", "facepalm", "hmm", "kuss"]:
		check(FileAccess.get_file_as_bytes(web_dir.path_join("sfx/%s.ogg" % r_new)) == FileAccess.get_file_as_bytes("res://assets/sfx/%s.ogg" % r_new),
			"webclient/sfx/%s.ogg gleich dem Ton der App" % r_new)
	check(nk.contains("const REAKT_SPALTEN = %d;" % TeaseMenu.REACT_COLS) and nk.contains("reihe: [SP, Math.ceil(NR / SP)]") and nk.contains("zeile: [NR, 1]"),
		"necken.js: Leiste nach %d Knöpfen umgebrochen wie die App (TeaseMenu.REACT_COLS), eine Reihe nur in der Zeile „Du“" % TeaseMenu.REACT_COLS)


# Beta 1.6.12 „Natur-Überraschungen“ (docs/module/natur.md 8.3): Gleichlauf webclient/natur.js ↔ NatureTable.DATA, Ladereihenfolge in
# index.html, Vollständigkeit (jede id hat ein Tier in App und Lite), Haken in app.js/table_view.gd/fun_fx.gd, Verbote (kein Ton, keine
# Vibration, kein Netz, keine Adressen) in natur*.js und scripts/ui/nature_*.gd.
func pruefe_natur(app: String, seite: String) -> void:
	var nt_script := preload("res://scripts/ui/nature_table.gd")
	var fx_script := preload("res://scripts/ui/nature_fx.gd")
	var nj := read_web("natur.js")
	var a := nj.find("/*NATUR-DATEN*/")
	var b := nj.find("/*ENDE*/")
	check(a >= 0 and b > a and nj.contains("M.Natur = N;"), "natur.js vorhanden, Tabelle zwischen /*NATUR-DATEN*/ und /*ENDE*/")
	var web_data: Variant = JSON.parse_string(nj.substr(a + 15, b - a - 15)) if a >= 0 and b > a else null
	var app_data: Variant = JSON.parse_string(JSON.stringify(nt_script.DATA))
	check(web_data is Dictionary and _sj(web_data) == _sj(app_data), "natur.js: Tabelle gleich NatureTable.DATA")
	if web_data is Dictionary and app_data is Dictionary:
		if _sj(web_data.get("zeiten")) != _sj(app_data.get("zeiten")):
			print("erwartet zeiten: " + JSON.stringify(app_data["zeiten"]))
		var we: Array = web_data.get("ereignisse", [])
		var ae: Array = app_data.get("ereignisse", [])
		for i in maxi(we.size(), ae.size()):
			var x: Variant = we[i] if i < we.size() else null
			var y: Variant = ae[i] if i < ae.size() else null
			if _sj(x) != _sj(y):
				print("erwartet Zeile %d: %s" % [i, JSON.stringify(y)])
	# Ladereihenfolge: necken.js < natur.js < natur_tag.js < natur_nacht.js < tisch.js
	var pos: Array = []
	for s in ["necken.js", "natur.js", "natur_tag.js", "natur_nacht.js", "natur_figuren.js", "tisch.js"]:
		pos.append(seite.find("<script src=\"%s\"></script>" % s))
	var order_ok := not pos.has(-1)
	for i in pos.size() - 1:
		order_ok = order_ok and int(pos[i]) < int(pos[i + 1])
	check(order_ok, "index.html lädt natur.js, natur_tag.js, natur_nacht.js nach necken.js und vor tisch.js (%s)" % str(pos))
	# Vollständigkeit
	var tag := read_web("natur_tag.js")
	var nacht := read_web("natur_nacht.js")
	check(tag.contains("const N = M.Natur;") and nacht.contains("const N = M.Natur;"), "natur_tag.js/natur_nacht.js melden ihre Arten bei M.Natur an")
	# Natur-Figuren (1.6.21): gleiche Daten in App und Lite, dort meldet eine Schleife alle Schlüssel an
	var fig := read_web("natur_figuren.js")
	var fa := fig.find("/*FIGUREN-DATEN*/")
	var fb := fig.find("/*FIGUREN-ENDE*/")
	var fig_web: Variant = JSON.parse_string(fig.substr(fa + 17, fb - fa - 17)) if fa >= 0 and fb > fa else null
	var fig_app: Dictionary = preload("res://scripts/ui/nature_figures.gd").data()
	check(fig_web is Dictionary and _sj(fig_web) == _sj(fig_app), "natur_figuren.js: Daten gleich nature_figures_data.gd (node tools/natur/figuren.mjs)")
	check(fig.contains("Object.keys(DATEN).forEach(id => N.art(id,"), "natur_figuren.js meldet jede Figur an")
	var ids: Array = nt_script.ids()
	check(ids.size() == 58, "NatureTable: 58 Ereignisse (%d)" % ids.size())
	var ohne_app: Array = []
	var ohne_lite: Array = []
	for id in ids:
		var e: Dictionary = nt_script.entry(id)
		if not bool(e.get("bestand", false)):
			var n: Node = fx_script.make(id)
			if n == null:
				ohne_app.append(id)
			else:
				n.free()
		var reg := ["M.Natur.art('%s'" % id, "N.art('%s'" % id]
		if not (fig_web is Dictionary and (fig_web as Dictionary).has(id)) and not reg.any(func(r): return tag.contains(r) or nacht.contains(r)):
			ohne_lite.append(id)
	check(ohne_app.is_empty(), "jede Natur-id ohne Bestand hat ein Tier in der App (NatureFx.make; fehlend: %s)" % str(ohne_app))
	check(ohne_lite.is_empty(), "jede Natur-id hat eine Art im Lite (M.Natur.art; fehlend: %s)" % str(ohne_lite))
	# Haken
	check(app.contains("if (M.Natur) M.Natur.init(this);") and app.find("if (M.Natur) M.Natur.init(this);") > app.find("if (M.Necken) M.Necken.init(this);")
			and app.contains("if (M.Natur) M.Natur.sicht(m.events || [], m.view);")
			and app.find("if (M.Natur) M.Natur.sicht(") > app.find("if (M.Necken) M.Necken.sicht(m.events || [], m.view);"),
		"app.js: M.Natur.init nach M.Necken.init, M.Natur.sicht nach M.Necken.sicht")
	var tv := FileAccess.get_file_as_string("res://scripts/ui/table_view.gd")
	var haken := ["preload(\"res://scripts/ui/nature_fx.gd\")", "nature.mount(self, _bg, _world, _ring, hand_layer)", "nature.set_reduced(on)",
		"nature.set_big(on)", "nature.set_night(night)", "nature.on_layout()", "nature.on_view(v)", "nature.on_event(ev)", "nature.notice_press(",
		"if nature.tap(wp):"]
	var fehlt: Array = haken.filter(func(h): return not tv.contains(h))
	var mount_at := tv.find("nature.mount(")
	check(fehlt.is_empty() and mount_at >= 0 and mount_at < tv.find("fx = TableEffects.new()"),
		"table_view.gd: Haken der Natur-Überraschungen (fehlend: %s)" % str(fehlt))
	var ff := FileAccess.get_file_as_string("res://scripts/ui/fun_fx.gd")
	check(ff.contains("var sky_auto := true") and ff.contains("if not sky_auto:") and ff.contains("nature.call(\"make_room\")"),
		"fun_fx.gd: Himmel im Takt der Natur (sky_auto), Mau-Katze hat Vorrang (make_room)")
	# Verbote (Kommentare und SVG-Namensräume ausgenommen)
	var quellen := {"natur.js": nj, "natur_tag.js": tag, "natur_nacht.js": nacht, "natur_figuren.js": fig}
	for f in DirAccess.get_files_at("res://scripts/ui"):
		if f.begins_with("nature_") and f.ends_with(".gd"):
			quellen[f] = FileAccess.get_file_as_string("res://scripts/ui/" + f)
	check(quellen.size() >= 8, "Natur-Quellen gefunden (%s)" % ", ".join(PackedStringArray(quellen.keys())))
	var re_block := RegEx.create_from_string(r"/\*[\s\S]*?\*/")
	var re_zeile := RegEx.create_from_string(r"(^|\s)//[^\n]*")
	var re_gd := RegEx.create_from_string(r"(?m)^\s*#[^\n]*$")
	var verboten := ["M.Ton", "vibrate", "AppSound", "UiApp.vibrate", "send(", "fetch(", "WebSocket", "XMLHttpRequest", "sendBeacon", "http"]
	for name in quellen:
		var src := str(quellen[name])
		if str(name).ends_with(".js"):
			src = re_zeile.sub(re_block.sub(src, "", true), "", true)
		else:
			src = re_gd.sub(src, "", true)
		src = src.replace("http://www.w3.org/2000/svg", "").replace("http://www.w3.org/1999/xlink", "")
		var treffer: Array = verboten.filter(func(v): return src.contains(v))
		check(treffer.is_empty(), "%s: kein Ton, keine Vibration, kein Netz, keine Adresse (%s)" % [name, str(treffer)])
	check(FileAccess.file_exists(web_dir.path_join("test/lite_natur.html")) and read_web("test/lite_natur.html").contains("data-ok"),
		"webclient/test/lite_natur.html: Chrome-Test der Natur-Überraschungen vorhanden")


# JSON mit sortierten Schlüsseln (Vergleich unabhängig von der Reihenfolge der Felder)
func _sj(v: Variant) -> String:
	return JSON.stringify(v, "", true)
