class_name RulesText
extends RefCounted
# Deutsche Texte zum Regelwerk (docs/BETA1_PLAN.md Abschnitt 4): Namen von Farben und Karten, Kartenhilfe je Gesicht passend zur
# aktiven RuleConfig (Geste „halten und nach unten auf ?“) und die Regelübersicht in kurzen Absätzen. Begriffe nach
# Regelbericht Abschnitt 3 (keine Marken des Vorbilds).

const COLOR_NAMES := {"rot": "Rot", "gelb": "Gelb", "gruen": "Grün", "blau": "Blau",
	"pink": "Pink", "tuerkis": "Türkis", "orange": "Orange", "lila": "Lila"}
const KIND_NAMES := {"plus1": "+1", "plus5": "+5", "aussetzen": "Aussetzen", "alle_aussetzen": "Alle aussetzen",
	"richtungswechsel": "Richtungswechsel", "flip": "Flip", "wuenscher": "Wünscher", "wuenscher_plus2": "Wünscher +2",
	"farbjagd": "Farbjagd", "tausch": "Kartentausch", "gluecksspiel": "Glücksspiel", "ablegen": "Farbe ablegen",
	"ablegen_joker": "Ablegen-Joker"}
# Mit unbestimmtem Artikel im Akkusativ („lege … oder eine 7“).
const KIND_WITH_ARTICLE := {"plus1": "eine +1", "plus5": "eine +5", "aussetzen": "ein Aussetzen",
	"alle_aussetzen": "ein Alle aussetzen", "richtungswechsel": "einen Richtungswechsel", "flip": "einen Flip",
	"wuenscher": "einen Wünscher", "wuenscher_plus2": "einen Wünscher +2", "farbjagd": "eine Farbjagd",
	"tausch": "einen Kartentausch", "gluecksspiel": "ein Glücksspiel", "ablegen": "eine Ablegen-Karte",
	"ablegen_joker": "einen Ablegen-Joker"}
const SIDE_NAMES := {"hell": "helle Seite", "dunkel": "dunkle Seite"}

# Deutsch (Protokoll, Bausteine, Tests). Für die Anzeige: tr_color / tr_kind / tr_side.
static func color_name(color: String) -> String:
	return str(COLOR_NAMES.get(color, color))


static func kind_name(kind: String) -> String:
	return str(KIND_NAMES.get(kind, kind))


static func side_name(side: String) -> String:
	return str(SIDE_NAMES.get(side, side))


# In der Sprache des Geräts (Beta 1.2.2)
static func tr_color(color: String) -> String:
	return _t(color_name(color))


static func tr_kind(kind: String) -> String:
	return _t(kind_name(kind))


static func tr_side(side: String) -> String:
	return _t(side_name(side))


# Kurzer Name eines Gesichts, z. B. „Rot 7“, „Gelb +1“, „Lila Alle aussetzen“, „Wünscher +2“, „Grün ablegen“ (Gerätesprache).
static func face_title(key: String) -> String:
	var f := CardDB.parse_key(key)
	if f.is_empty():
		return key
	var kind := str(f.kind)
	if str(f.color) == "":
		return tr_kind(kind)
	if kind == "zahl":
		return "%s %d" % [tr_color(str(f.color)), int(f.value)]
	if kind == CardDB.DISCARD:
		return _t("%s ablegen") % tr_color(str(f.color))
	return "%s %s" % [tr_color(str(f.color)), tr_kind(kind)]


# Wie man auf eine Karte mit diesem Gesicht antwortet („eine 7“, „ein Aussetzen“).
static func match_phrase(key: String) -> String:
	var f := CardDB.parse_key(key)
	if f.is_empty():
		return ""
	if str(f.kind) == "zahl":
		return "eine %d" % int(f.value)
	return str(KIND_WITH_ARTICLE.get(str(f.kind), kind_name(str(f.kind))))


# match_phrase als Baustein (I18n.part): „eine %d“ mit Zahl, sonst der feste Ausdruck als msgid
static func match_part(key: String) -> Variant:
	var f := CardDB.parse_key(key)
	if f.is_empty():
		return ""
	if str(f.kind) == "zahl":
		return I18n.part("eine %d", [int(f.value)])
	return str(KIND_WITH_ARTICLE.get(str(f.kind), kind_name(str(f.kind))))


# Kartenhilfe: kurze Sätze zu genau diesem Gesicht unter den aktiven Regeln (erster Eintrag = Wirkung), in der Gerätesprache.
static func card_help(key: String, config: RuleConfig = null) -> Array[String]:
	var cfg := config if config != null else RuleConfig.new()
	var f := CardDB.parse_key(key)
	var out: Array[String] = []
	if f.is_empty():
		out.append(_t("Unbekannte Karte."))
		return out
	var side := str(f.side)
	var other := CardDB.other_side(side)
	var color := tr_color(str(f.color))
	var kind := str(f.kind)
	var title := tr_kind(kind)
	match kind:
		"zahl":
			out.append(_t("Zahlenkarte ohne Sonderwirkung."))
			out.append(_t("Passt auf %s und auf jede %d.") % [color, int(f.value)])
		"plus1", "plus5":
			var n := int(CardDB.DRAW_AMOUNT[kind])
			out.append((_t("Der Nächste zieht %d Karte und %s.") if n == 1 else _t("Der Nächste zieht %d Karten und %s.")) % [n, cfg.penalty_tail()])
			out.append(_t("Passt auf %s und auf jede %s.") % [color, title])
			if cfg.stacking == "same":
				out.append(_t("%s darf gestapelt werden: Wer sie abbekommt, kann eine %s drauflegen; die Summe wandert weiter.") % [title, title])
			else:
				out.append(_t("Nicht stapelbar: Wer sie abbekommt, zieht sofort und %s.") % cfg.penalty_tail())
			out.append(_t("Auch als letzte Karte: Der Nächste zieht trotzdem."))
			if cfg.counter_round == "on":
				out.append(_t("Kontern: Hat der Nächste keine Karten mehr, zieht er und spielt weiter."))
		"aussetzen":
			out.append(_t("Der Nächste wird übersprungen."))
			out.append(_t("Passt auf %s und auf jedes Aussetzen.") % color)
			out.append(_t("Zu zweit bist du gleich noch einmal dran."))
			if cfg.counter_round == "on":
				out.append(_t("Kontern: Hat der Nächste keine Karten mehr, ist er damit fertig – er wird ja übersprungen. Zu zweit setzt er nur aus und wartet weiter, denn du bist noch einmal dran. Als deine letzte Karte zu zweit setzt der andere nicht aus: Er darf noch kontern."))
		"alle_aussetzen":
			out.append(_t("Alle anderen setzen aus: Du bist sofort noch einmal dran und legst oder ziehst ganz normal."))
			out.append(_t("Passt auf %s und auf jedes Alle aussetzen.") % color)
			if cfg.round_end == "last" and cfg.counter_round != "on":
				out.append(_t("Bist du damit fertig, macht der Nächste weiter."))
			if cfg.counter_round == "on":
				out.append(_t("Kontern: Wer keine Karten mehr hat, setzt nur aus und wartet weiter, denn du bist noch einmal dran. Ist es deine letzte Karte, sind die anderen ohne Karten damit fertig, und der Nächste ist dran, damit er kontern kann."))
		"richtungswechsel":
			out.append(_t("Die Spielrichtung dreht sich um."))
			out.append(_t("Passt auf %s und auf jeden Richtungswechsel.") % color)
			if cfg.two_player_reverse_skips:
				out.append(_t("Zu zweit wirkt er wie Aussetzen: Du bist gleich noch einmal dran."))
			else:
				out.append(_t("Zu zweit hat er keine Wirkung."))
			if cfg.counter_round == "on":
				out.append(_t("Kontern: Kommt der Zug dadurch wieder zu jemandem ohne Karten oder ist seitdem schon eine ganze Runde gespielt, ist er fertig. Als deine letzte Karte zu zweit ist der andere trotzdem dran: Er darf noch kontern."))
				if cfg.two_player_reverse_skips:
					out.append(_t("Kontern zu zweit: Hat der andere keine Karten mehr, setzt er nur aus und wartet weiter, denn du bist noch einmal dran."))
		"flip":
			if cfg.flip_mode == "card":
				out.append(_t("Wendet Nachziehstapel, alle Hände und sich selbst. Danach gilt die %s.") % tr_side(other))
			else:
				out.append(_t("Wendet alles: Ablage, Nachziehstapel und alle Hände. Danach gilt die %s.") % tr_side(other))
			out.append(_t("Passt auf %s und auf jeden Flip – ein Flip ist kein Joker.") % color)
			if cfg.flip_mode == "card":
				out.append(_t("Oben liegt dann die andere Seite dieses Flips; die übrige Ablage bleibt zur Seite gelegt. Eine Wunschfarbe verfällt."))
			else:
				out.append(_t("Oben liegt dann die bisher unterste Ablagekarte mit ihrer anderen Seite. Eine Wunschfarbe verfällt."))
			if cfg.flip_surprise == "on":
				out.append(_t("Flip-Überraschung: Die Karte, die danach oben liegt, wirkt, als hättest du sie gelegt. Bei Jokern wählst du zuerst die Farbe."))
				if cfg.swap_cards == "on":
					out.append(_t("Kartentausch oben: Alle geben ihre ganze Hand weiter."))
				if cfg.gamble_cards == "on":
					out.append(_t("Glücksspiel oben: Du wählst die Farbe und spielst Glücksspiel."))
				if cfg.discard_color == "on":
					out.append(_t("Ablegen-Karte oben: Du legst Karten ihrer Farbe mit ab, beim Ablegen-Joker wählst du Ablegefarbe und Spielfarbe. Zurücknehmen geht hier nicht."))
				out.append(_t("Ein Flip oben wirkt nicht (keine Kette); beim Wünscher wählst du nur die Farbe."))
			else:
				out.append(_t("Liegt danach eine Aktionskarte oben, wirkt sie nicht. Liegt ein Joker oben, wählst du die Farbe."))
			if cfg.flip_last_card == "execute" and cfg.counter_round == "on":
				out.append(_t("Als letzte Karte wird der Flip noch ausgeführt und wirkt ganz normal; fertig bist du erst, wenn dich keiner kontert."))
			elif cfg.flip_last_card == "execute":
				out.append(_t("Als letzte Karte wird der Flip noch ausgeführt; gewertet wird die neue Seite."))
			else:
				out.append(_t("Als letzte Karte wird der Flip nicht mehr ausgeführt."))
		"wuenscher":
			out.append(_t("Passt immer. Du wünschst dir eine Farbe, auch die bisherige."))
			out.append(_t("Du darfst ihn auch legen, wenn du andere passende Karten hast."))
		"wuenscher_plus2", "farbjagd":
			if kind == "wuenscher_plus2":
				out.append(_t("Passt immer. Du wünschst eine Farbe, der Nächste zieht 2 Karten und %s.") % cfg.penalty_tail())
			else:
				out.append(_t("Passt immer. Du wünschst eine Farbe; der Nächste zieht, bis er eine Karte dieser Farbe hat, behält alle gezogenen Karten und %s.") % cfg.penalty_tail())
				if cfg.jagd_wild_stops:
					out.append(_t("Ein gezogener Joker beendet die Jagd."))
				else:
					out.append(_t("Ein gezogener Joker beendet die Jagd nicht."))
			out.append_array(_restriction_lines(kind, cfg))
			if cfg.stacking == "same":
				if kind == "wuenscher_plus2":
					out.append(_t("Wünscher +2 darf gestapelt werden: Wer ihn abbekommt, kann einen Wünscher +2 drauflegen; die Summe wandert weiter."))
				else:
					out.append(_t("Farbjagd darf weitergegeben werden: Das letzte Opfer zieht bis zur zuletzt gewünschten Farbe."))
			out.append(_t("Auch als letzte Karte: Der Nächste zieht trotzdem."))
			if cfg.counter_round == "on":
				out.append(_t("Kontern: Hat der Nächste keine Karten mehr, zieht er und spielt weiter."))
		"tausch":
			out.append_array(_swap_lines(color, cfg))
		"gluecksspiel":
			out.append_array(_gamble_lines(cfg))
		"ablegen", "ablegen_joker":
			out.append_array(_discard_lines(kind, color, cfg))
	out.append(_points_line(kind, CardDB.points(f), cfg))
	return out


# Kartenhilfe zum Glücksspiel-Joker (Ende nach round_end, Mau-Hinweis, Stapelstrafe).
static func _gamble_lines(cfg: RuleConfig) -> Array[String]:
	var out: Array[String] = []
	out.append(_t("Joker: passt immer. Du wünschst eine Farbe; sie gilt nach dem Glücksspiel."))
	out.append(_t("Dann spielst du um dein Glück: Leg eine beliebige Karte deiner Hand verdeckt auf deinen Einsatz und drück den Glücksspielknopf. Das geht reihum weiter."))
	out.append(_t("Für jedes Glücksspiel wird geheim eine Trefferquote zwischen 1:1 und 1:%d ausgelost.") % cfg.gamble_max_q())
	out.append(_t("Treffer: Der Knopf zeigt 1 bis 10. So viele Karten ziehst du, nimmst deinen ganzen Einsatz zurück, und dein Zug ist vorbei."))
	var counter := cfg.counter_round == "on"
	if counter:
		out.append(_t("Zeigt er 0 und deine Hand ist leer, kommt der Einsatz unter den Ablagestapel; fertig bist du erst, wenn dich keiner kontert."))
	elif cfg.round_end == "first":
		out.append(_t("Zeigt er 0 und deine Hand ist leer, kommt der Einsatz unter den Ablagestapel: Du bist fertig und gewinnst die Runde."))
	else:
		out.append(_t("Zeigt er 0 und deine Hand ist leer, kommt der Einsatz unter den Ablagestapel und du bist fertig."))
	out.append(_t("Nach einer 0 darfst du auch aufhören: Dein ganzer Einsatz kommt unter den Ablagestapel, und dein Zug ist vorbei. Noch eine Karte riskieren oder aufhören?"))
	out.append(_t("Die Einsatzkarten liegen verdeckt und wirken nicht, auch kein Flip."))
	if cfg.mau_call != "off":
		out.append(_t("Bleibt dir nach dem Setzen nur noch 1 Karte, ruf „Mau!“ – wie beim Legen."))
	if cfg.stacking == "same":
		out.append(_t("Liegt eine Ziehstrafe auf dir, passt das Glücksspiel nicht (wie jeder andere Joker)."))
	if counter:
		out.append(_t("Als letzte Karte gibt es kein Glücksspiel; fertig bist du erst, wenn dich keiner kontert."))
		out.append(_t("Kontern: Mit leerer Hand bist du erst fertig, wenn dich bis zu deinem nächsten Zug keiner kontert."))
	else:
		out.append(_t("Als letzte Karte bist du einfach fertig; dann gibt es kein Glücksspiel."))
	if cfg.gamble_cards != "on":
		out.append(_t("Gehört zur Hausregel Glücksspiel (gerade nicht im Spiel)."))
	return out


# Kartenhilfe zu „Farbe ablegen“ (farbige Karte bzw. Ablegen-Joker).
static func _discard_lines(kind: String, color: String, cfg: RuleConfig) -> Array[String]:
	var out: Array[String] = []
	if kind == "ablegen":
		out.append(_t("Danach wählst du, welche deiner Karten in %s du mit ablegst (alle, einige oder keine); sie kommen unter diese Karte, die oben bleibt.") % color)
		out.append(_t("Passt auf %s und auf jede andere Ablegen-Karte.") % color)
	else:
		out.append(_t("Joker: passt immer. Tippe auf eine Karte der Farbe, die du mit ablegen willst (alle Karten dieser Farbe werden gewählt), wähle ab, was du behalten willst, und zum Schluss die Farbe, mit der es weitergeht (auch eine andere)."))
		out.append(_t("Die mitabgelegten Karten kommen unter den Joker."))
	out.append(_t("Joker auf deiner Hand bleiben dort. Mitabgelegte Aktionskarten wirken nicht."))
	var first := cfg.round_end == "first"
	if cfg.counter_round == "on":
		if cfg.mau_call != "off":
			out.append(_t("Bleibt dir danach 1 Karte, ruf „Mau!“ (auch schon vorher erlaubt); bleibt keine, wartest du, ob dich jemand kontert."))
		else:
			out.append(_t("Bleibt dir danach keine Karte, wartest du, ob dich jemand kontert."))
	elif cfg.mau_call != "off":
		if first:
			out.append(_t("Bleibt dir danach 1 Karte, ruf „Mau!“ (auch schon vorher erlaubt); bleibt keine, gewinnst du die Runde."))
		else:
			out.append(_t("Bleibt dir danach 1 Karte, ruf „Mau!“ (auch schon vorher erlaubt); bleibt keine, bist du fertig."))
	elif first:
		out.append(_t("Bleibt dir danach keine Karte, gewinnst du die Runde."))
	else:
		out.append(_t("Bleibt dir danach keine Karte, bist du fertig."))
	if cfg.counter_round == "on":
		out.append(_t("Kontern: Mit leerer Hand bist du erst fertig, wenn dich bis zu deinem nächsten Zug keiner kontert."))
	if cfg.discard_color != "on":
		out.append(_t("Gehört zur Hausregel Farbe ablegen (gerade nicht im Spiel)."))
	return out


# Kartenhilfe zum Kartentausch (Richtung nach swap_direction, letzte Karte nach round_end, Mau-Hinweis).
static func _swap_lines(color: String, cfg: RuleConfig) -> Array[String]:
	var out: Array[String] = []
	out.append(_t("Alle geben gleichzeitig ihre ganze Hand an den Nächsten weiter, %s. Danach ist ganz normal der Nächste in Spielrichtung dran.") % cfg.swap_direction_text())
	if cfg.swap_direction == "play" or cfg.swap_direction == "against":
		out.append(_t("Nach einem Richtungswechsel wandern die Hände also andersherum."))
	out.append(_t("Passt auf %s und auf jeden Kartentausch.") % color)
	out.append(_t("Zu zweit tauscht ihr einfach eure Hände."))
	if cfg.counter_round == "on":
		out.append(_t("Auch als letzte Karte tauschst du mit: Du bekommst eine Hand, deine leere Hand wandert zum Nächsten – der hat dann keine Karten mehr und wartet aufs Kontern."))
		out.append(_t("Kontern: Wer keine Karten mehr hat, tauscht mit und spielt weiter; wer dabei die leere Hand bekommt, hat nun selbst keine Karten mehr."))
	elif cfg.round_end == "first":
		out.append(_t("Auch als letzte Karte: Du bist fertig und gewinnst die Runde; getauscht wird dann nicht mehr."))
	else:
		out.append(_t("Auch als letzte Karte: Du bist fertig, die anderen tauschen trotzdem untereinander."))
	if cfg.mau_call != "off":
		out.append(_t("Wer durch den Tausch nur noch 1 Karte hat, muss nicht „Mau!“ rufen."))
	if cfg.swap_cards != "on":
		out.append(_t("Gehört zur Hausregel Kartentausch (gerade nicht im Spiel)."))
	return out


static func _restriction_lines(kind: String, cfg: RuleConfig) -> Array[String]:
	var out: Array[String] = []
	var cond := _t("du keine Karte in der aktuellen Farbe und keinen anderen Joker hast") if cfg.wild_counts_for_bluff \
		else _t("du keine Karte in der aktuellen Farbe hast")
	match cfg.wild_restriction:
		"bluff":
			out.append(_t("Eigentlich nur erlaubt, wenn %s. Bluffen ist möglich.") % cond)
			if kind == "wuenscher_plus2":
				if cfg.stacking == "same":
					out.append(_t("Der Nächste darf anzweifeln: Hast du geblufft, ziehst du die Strafe; warst du ehrlich, zieht er 2 mehr und %s.") % cfg.penalty_tail())
				else:
					out.append(_t("Der Nächste darf anzweifeln: Hast du geblufft, ziehst du 2; warst du ehrlich, zieht er 4 und %s.") % cfg.penalty_tail())
			else:
				out.append(_t("Der Nächste darf anzweifeln: Hast du geblufft, ziehst du bis zur Farbe; warst du ehrlich, zieht er bis zur Farbe, dann 2 weitere, und %s.") % cfg.penalty_tail())
			out.append(_t("Die gewünschte Farbe bleibt in jedem Fall."))
		"enforce":
			out.append(_t("Nur legbar, wenn %s – die App achtet darauf.") % cond)
		"free":
			out.append(_t("Darf jederzeit gelegt werden."))
	return out


static func _points_line(_kind: String, pts: int, cfg: RuleConfig) -> String:
	if cfg.effective_scoring() == "points500":
		return (_t("Zählt %d Punkt bei der Wertung.") if pts == 1 else _t("Zählt %d Punkte bei der Wertung.")) % pts
	return (_t("Wert: %d Punkt.") if pts == 1 else _t("Wert: %d Punkte.")) % pts



# Regelübersicht: kurze Absätze {title, text}, passend zu den aktiven Regeln (Gerätesprache).
static func overview(config: RuleConfig = null) -> Array[Dictionary]:
	var cfg := config if config != null else RuleConfig.new()
	var out: Array[Dictionary] = []
	var goal := _t("Wer zuerst alle Karten los ist, gewinnt die Runde.") if cfg.round_end == "first" \
		else _t("Gespielt wird bis zum Letzten: Wer fertig ist, scheidet aus, die anderen spielen um die Plätze weiter.")
	var swap_on := cfg.swap_cards == "on"
	var gamble_on := cfg.gamble_cards == "on"
	var discard_on := cfg.discard_color == "on"
	if cfg.effective_scoring() == "points500":
		var fifty := tr_kind("wuenscher_plus2")
		if gamble_on and discard_on:
			fifty = _t("%s, %s und %s") % [tr_kind("wuenscher_plus2"), tr_kind("gluecksspiel"), tr_kind("ablegen_joker")]
		elif gamble_on:
			fifty = _t("%s und %s") % [tr_kind("wuenscher_plus2"), tr_kind("gluecksspiel")]
		elif discard_on:
			fifty = _t("%s und %s") % [tr_kind("wuenscher_plus2"), tr_kind("ablegen_joker")]
		var swap_s := (", " + tr_kind("tausch")) if swap_on else ""
		var disc_s := (" " + (_t("und %s") % tr_kind("ablegen"))) if discard_on else ""
		goal += " " + _t("Der Sieger bekommt die Punkte aller übrigen Handkarten (Zahlen nach Wert, +1 10, +5, Aussetzen, Richtungswechsel%s und Flip 20, Alle aussetzen%s 30, Wünscher 40, %s 50, Farbjagd 60). Wer zuerst %d Punkte hat, gewinnt die Partie.") % [swap_s, disc_s, fifty, cfg.target]
	out.append({"title": _t("Ziel"), "text": goal})
	var cards := _t("112 Karten mit einer hellen und einer dunklen Seite, Zahlen 1 bis 9.")
	if cfg.has_extra_cards():
		var extras: Array[String] = []
		if swap_on:
			extras.append(_t("vier Kartentausch-Karten (eine je Farbe)"))
		if gamble_on:
			extras.append(_t("zwei Glücksspiel-Joker"))
		if discard_on:
			extras.append(_t("vier Ablegen-Karten (eine je Farbe) und zwei Ablegen-Joker"))
		var list := extras[0]
		if extras.size() == 2:
			list = _t("%s sowie %s") % [extras[0], extras[1]]
		elif extras.size() == 3:
			list = _t("%s, %s sowie %s") % [extras[0], extras[1], extras[2]]
		cards = _t("%d Karten mit einer hellen und einer dunklen Seite, Zahlen 1 bis 9, dazu je Seite %s.") % [cfg.card_count(), list]
	var colors := _t("Hell: Rot, Gelb, Grün, Blau. Dunkel: Pink, Türkis, Orange, Lila. Alle Karten liegen gleich herum: Du spielst die aktive Seite, die anderen sehen deine Rückseiten.") if cfg.backs_visible \
		else _t("Hell: Rot, Gelb, Grün, Blau. Dunkel: Pink, Türkis, Orange, Lila. Alle Karten liegen gleich herum: Du spielst die aktive Seite, die anderen sehen deine Rückseiten nicht (verdeckt).")
	out.append({"title": _t("Karten"), "text": cards + " " + colors})
	out.append({"title": _t("Start"), "text": _t("Jeder bekommt %d Karten. Die Runde beginnt auf der hellen Seite. Ist die erste Ablagekarte keine Zahl, bleibt sie liegen und die nächste wird aufgedeckt. Der Geber wechselt jede Runde im Uhrzeigersinn; es beginnt der Spieler links von ihm.") % cfg.hand_size})
	var draw := _t("Passt nichts, ziehst du eine Karte.") if cfg.draw_rule == "one" else _t("Passt nichts, ziehst du so lange, bis eine Karte passt.")
	match cfg.drawn_card:
		"may":
			draw += " " + _t("Passt sie, darfst du sie sofort legen.")
		"must":
			draw += " " + _t("Passt sie, musst du sie sofort legen.")
		"may_not":
			draw += " " + _t("Gelegt wird sie frühestens im nächsten Zug.")
	var voluntary := _t("Du darfst auch freiwillig ziehen; danach ist dein Zug vorbei.") if cfg.drawn_card == "may_not" \
		else _t("Du darfst auch freiwillig ziehen; dann darfst du nur die gezogene Karte legen.")
	if cfg.draw_play == "any" and cfg.draw_rule == "one":
		voluntary = _t("Du darfst auch freiwillig ziehen. Hausregel: Danach darfst du eine andere passende Karte legen oder alles behalten; passt nichts, ist dein Zug vorbei.") if cfg.drawn_card == "may_not" \
			else _t("Du darfst auch freiwillig ziehen. Hausregel: Danach darfst du jede passende Karte legen oder alles behalten; passt nichts, ist dein Zug vorbei.")
	out.append({"title": _t("Spielzug"), "text": _t("Lege eine Karte, die in Farbe, Zahl oder Symbol zur obersten Ablagekarte passt. Joker passen immer.") + " " + draw + " " + voluntary})
	out.append({"title": _t("Helle Seite"), "text": _t("+1: Der Nächste zieht 1 und %s. Aussetzen: Der Nächste wird übersprungen. Richtungswechsel: Die Richtung dreht sich. Wünscher: Farbe wünschen. Wünscher +2: Farbe wünschen, der Nächste zieht 2 und %s.") % [cfg.penalty_tail(), cfg.penalty_tail()]})
	out.append({"title": _t("Dunkle Seite"), "text": _t("+5: Der Nächste zieht 5 und %s. Alle aussetzen: Du bist sofort noch einmal dran. Richtungswechsel und Wünscher wie hell. Farbjagd: Farbe wünschen, der Nächste zieht, bis er diese Farbe hat, und %s.") % [cfg.penalty_tail(), cfg.penalty_tail()]})
	var flip_top := _t("eine Aktionskarte oben wirkt nicht; liegt ein Joker oben, wählt der Flip-Spieler die Farbe.") if cfg.flip_surprise != "on" \
		else _t("liegt ein Joker oben, wählt der Flip-Spieler die Farbe. Flip-Überraschung (Hausregel): Die Karte, die nach dem Flip oben liegt, wirkt, als hätte der Flip-Spieler sie gelegt – Aktionskarten auf den Nächsten, Kartentausch, Glücksspiel und Farbe mit ablegen wie beim eigenen Legen (ohne Zurücknehmen); Stapeln gilt wie sonst. Ein Flip oben wirkt nicht, es gibt keine Kette.")
	var flip_turn := _t("Der Flip wendet Ablage, Nachziehstapel und alle Hände. Oben liegt dann die bisher unterste Ablagekarte mit ihrer anderen Seite.") if cfg.flip_mode != "card" \
		else _t("Der Flip wendet Nachziehstapel und alle Hände, von der Ablage aber nur sich selbst (Hausregel): Oben liegt seine andere Seite, die übrige Ablage bleibt zur Seite gelegt.")
	out.append({"title": _t("Flip"), "text": flip_turn + " " + _t("Eine Wunschfarbe verfällt,") + " " + flip_top})
	if swap_on:
		var last := _t("Als letzte Karte bist du fertig und gewinnst; getauscht wird dann nicht mehr.") if cfg.round_end == "first" \
			else _t("Als letzte Karte bist du fertig; die anderen tauschen trotzdem untereinander.")
		if cfg.counter_round == "on":
			last = _t("Als letzte Karte tauschst du mit: Du bekommst eine Hand, deine leere wandert weiter, und wer sie bekommt, wartet aufs Kontern. Wer schon auf das Kontern wartet, tauscht ebenso mit.")
		var swap_text := _t("Hausregel: Wer einen Kartentausch legt, lässt alle Spieler gleichzeitig ihre ganze Hand an den Nächsten weitergeben, %s. Danach ist der Nächste in Spielrichtung dran; zu zweit tauscht ihr einfach eure Hände. Der Kartentausch passt auf seine Farbe und auf jeden anderen Kartentausch.") % cfg.swap_direction_text()
		if cfg.mau_call != "off":
			swap_text += " " + _t("Wer so auf 1 Karte kommt, muss nicht „Mau!“ rufen.")
		out.append({"title": _t("Kartentausch"), "text": swap_text + " " + last})
	if gamble_on:
		var done := _t("bist fertig und gewinnst die Runde") if cfg.round_end == "first" else _t("bist fertig")
		if cfg.counter_round == "on":
			done = _t("wartest, ob dich jemand kontert")
		var gamble_text := _t("Hausregel: Der Glücksspiel-Joker passt immer; du wünschst eine Farbe, die nach dem Glücksspiel gilt. Dann legst du reihum eine beliebige Karte verdeckt auf deinen Einsatz und drückst den Glücksspielknopf. Je Glücksspiel wird geheim eine Trefferquote zwischen 1:1 und 1:%d ausgelost. Bei einem Treffer zeigt der Knopf 1 bis 10: So viele Karten ziehst du, nimmst den ganzen Einsatz zurück, und dein Zug ist vorbei. Zeigt er 0, geht es weiter; ist deine Hand dann leer, kommt der Einsatz unter den Ablagestapel und du %s. Nach einer 0 darfst du statt weiterzusetzen auch aufhören: Der ganze Einsatz kommt unter den Ablagestapel, dein Zug ist vorbei. Die Einsatzkarten wirken nicht.") % [cfg.gamble_max_q(), done]
		if cfg.mau_call != "off":
			gamble_text += " " + _t("Bleibt nach dem Setzen 1 Karte, gilt „Mau!“ wie beim Legen.")
		out.append({"title": _t("Glücksspiel"), "text": gamble_text})
	if discard_on:
		var disc_text := _t("Hausregel: Wer eine Ablegen-Karte legt, wählt danach, welche eigenen Karten derselben Farbe er mit ablegt (alle, einige oder keine). Beim Ablegen-Joker tippst du auf eine Karte der Farbe, die du mit ablegen willst (alle Karten dieser Farbe werden gewählt), und wählst zum Schluss getrennt die Farbe, mit der es weitergeht. Die Karten kommen unter die Ablegen-Karte, die oben bleibt. Joker bleiben auf der Hand, mitabgelegte Aktionskarten wirken nicht. Die farbige Ablegen-Karte passt auf ihre Farbe und auf jede andere Ablegen-Karte, der Ablegen-Joker immer.")
		if cfg.mau_call != "off":
			disc_text += " " + _t("Bleibt dir 1 Karte, ruf „Mau!“.")
		var disc_end := _t("Bleibt keine Karte, bist du fertig.") if cfg.counter_round != "on" \
			else _t("Bleibt keine Karte, wartest du, ob dich jemand kontert.")
		out.append({"title": _t("Farbe ablegen"), "text": disc_text + " " + disc_end})
	# Besondere Karten der ausgeschalteten Hausregeln kurz vorstellen (eingeschaltete haben oben einen eigenen Absatz).
	var more: Array[String] = []
	if not swap_on:
		more.append(_t("Kartentausch (eine je Farbe): Alle geben ihre ganze Hand an den Nächsten weiter."))
	if not gamble_on:
		more.append(_t("Glücksspiel-Joker (zwei je Seite): Du setzt reihum Karten verdeckt und drückst den Glücksspielknopf. Bei 0 setzt du weiter oder hörst auf (der Einsatz kommt unter die Ablage); ist die Hand leer, bist du fertig. Bei einem Treffer ziehst du 1 bis 10 Karten und nimmst den Einsatz zurück."))
	if not discard_on:
		more.append(_t("Farbe ablegen (eine je Farbe, dazu zwei Joker je Seite): Du legst Karten dieser Farbe mit ab, welche, wählst du."))
	if not more.is_empty():
		out.append({"title": _t("Weitere besondere Karten"), "text": _t("Diese Karten kommen nur mit ihrer Hausregel ins Spiel (einschalten unter „Anpassen“ → „Hausregeln mit Zusatzkarten“):") + " " + " ".join(more)})
	var stack := _t("Ziehkarten werden nicht gestapelt: Wer sie abbekommt, zieht und %s.") % cfg.penalty_tail() if cfg.stacking == "off" \
		else _t("Wer eine Ziehkarte abbekommt, darf die gleiche drauflegen (+1 auf +1, +5 auf +5, Wünscher +2 auf Wünscher +2, Farbjagd auf Farbjagd). Die Summe wandert weiter; bei der Farbjagd zieht das letzte Opfer bis zur Farbe. Wer am Ende zieht, %s.") % cfg.penalty_tail()
	out.append({"title": _t("Ziehkarten"), "text": stack + " " + _t("Ist die letzte Karte eine Ziehkarte, zieht der Nächste trotzdem.")})
	var cond := _t("keine Karte in der aktuellen Farbe und keinen anderen Joker hat") if cfg.wild_counts_for_bluff else _t("keine Karte in der aktuellen Farbe hat")
	var wild := ""
	match cfg.wild_restriction:
		"bluff":
			wild = _t("Wünscher +2 und Farbjagd darf nur legen, wer %s. Der Betroffene darf anzweifeln und sieht dann die Hand. Bluff erwischt: Der Leger zieht die Strafe selbst, der Herausforderer ist normal dran. Leger war ehrlich: Der Herausforderer zieht 2 Karten mehr und %s. Die Wunschfarbe bleibt.") % [cond, cfg.penalty_tail()]
		"enforce":
			wild = _t("Wünscher +2 und Farbjagd darf nur legen, wer %s. Die App lässt nichts anderes zu.") % cond
		"free":
			wild = _t("Wünscher +2 und Farbjagd dürfen immer gelegt werden.")
	out.append({"title": _t("Joker"), "text": wild})
	var mau := ""
	var mau_first := _t("Wer mit 2 Karten dran ist, ruft „Mau!“ – vor oder nach dem Legen, bis der nächste Zug beginnt.")
	match cfg.mau_call:
		"catch":
			mau = mau_first + " " + (_t("Wer es vergisst und erwischt wird, zieht %d Karte.") if cfg.mau_penalty == 1 else _t("Wer es vergisst und erwischt wird, zieht %d Karten.")) % cfg.mau_penalty
		"auto":
			mau = mau_first + " " + (_t("Sonst zieht er automatisch %d Karte.") if cfg.mau_penalty == 1 else _t("Sonst zieht er automatisch %d Karten.")) % cfg.mau_penalty
		"reminder":
			mau = _t("„Mau!“ rufen ist freiwillig; die App erinnert nur daran.")
		"off":
			mau = _t("In diesen Regeln wird nicht „Mau!“ gerufen.")
	out.append({"title": "Mau!", "text": mau})
	if cfg.counter_round == "on":
		out.append({"title": _t("Kontern"), "text": _t("Hausregel: Wer keine Karten mehr hat, ist noch nicht fertig, sondern bleibt mit 0 Karten in der Runde. Bekommt er Karten, bevor der Zug wieder bei ihm ankommt – durch eine Ziehkarte, eine Strafe, einen Kartentausch oder eine Flip-Überraschung –, spielt er ganz normal weiter. Kommt der Zug wieder bei ihm an oder wird er übersprungen und der Zug geht weiter, ist er fertig. Bleibt der Zug beim Überspringen beim Leger (zu zweit, Alle aussetzen), setzt er nur aus und wartet weiter. Ein Richtungswechsel kann das abkürzen oder verlängern. Das gilt für jede letzte Karte, auch beim Glücksspiel und beim Farbe-Ablegen. Nach der letzten Karte ist immer noch mindestens ein anderer Spieler dran, auch wenn die Karte jemanden aussetzen lässt.")})
	var special := _t("Ist der Nachziehstapel leer, wird die Ablage außer der obersten Karte gemischt. Sind beide leer, entfällt das Ziehen. Wiederholt sich bei fast leeren Stapeln dieselbe Lage zum dritten Mal, endet die Runde; vorn liegt, wer die wenigsten Karten hat.")
	if cfg.two_player_reverse_skips:
		special += " " + _t("Zu zweit wirkt der Richtungswechsel wie Aussetzen.")
	special += " " + (_t("Ein Flip als letzte Karte wird noch ausgeführt, gewertet wird die neue Seite.") if cfg.flip_last_card == "execute" else _t("Ein Flip als letzte Karte wird nicht mehr ausgeführt."))
	out.append({"title": _t("Sonderfälle"), "text": special})
	return out


# „So geht's“ im Spielmenü (Beta 1.0.2): Bedienung und Gesten in kurzen Absätzen {title, text}, passend zu den aktiven Regeln.
static func controls(config: RuleConfig = null, tease := false) -> Array[Dictionary]:
	var cfg := config if config != null else RuleConfig.new()
	var out: Array[Dictionary] = []
	out.append({"title": _t("Karte ausspielen"), "text": _t("Tipp eine Karte an, sie hebt sich. Ein zweiter Tipp legt sie. Du kannst sie auch nach oben auf die Ablage ziehen oder schnippen. Passende Karten leuchten, wenn „Spielbare Karten hervorheben“ in den Einstellungen an ist.")})
	out.append({"title": _t("Ziehen"), "text": _t("Passt nichts, tipp auf den Nachziehstapel links von der Ablage. Er leuchtet, wenn du ziehen darfst.")})
	out.append({"title": _t("Hilfe zu einer Karte"), "text": _t("Halte eine Karte gedrückt, dann siehst du sie groß. Zieh sie nach unten auf das „?“: Dann steht da kurz, was sie kann.")})
	out.append({"title": _t("Sortieren"), "text": _t("Der Sortierknopf wechselt zwischen Farbe, Wert, Punkte und Eigene. Willst du selbst ordnen, halte eine Karte und schieb sie zur Seite.")})
	var backs := _t("Viele Karten? Wisch über deine Hand, sie dreht sich wie ein Karussell.")
	if cfg.peek_own_backs:
		backs += " " + _t("Halte den Rückseiten-Knopf, dann siehst du die Rückseiten deiner Karten.")
	if cfg.backs_visible:
		backs += " " + _t("Tipp auf die Karten eines Mitspielers, dann siehst du seine Rückseiten groß.")
	out.append({"title": _t("Hand und Rückseiten"), "text": backs})
	match cfg.mau_call:
		"catch":
			out.append({"title": _t("Mau rufen"), "text": _t("Hast du nur noch 2 Karten und bist dran, tipp auf „Mau!“ – vor oder nach dem Legen. Vergisst es jemand, erscheint über seinen Karten der rote Knopf „Erwischt!“: schnell antippen, bevor der Nächste legt oder zieht.")})
		"auto", "reminder":
			out.append({"title": _t("Mau rufen"), "text": _t("Hast du nur noch 2 Karten und bist dran, tipp auf „Mau!“ – vor oder nach dem Legen.")})
	out.append({"title": _t("Ablage durchsehen"), "text": _t("Tipp auf die Ablage: Die oberste Karte rutscht zur Seite, und du siehst, was darunter liegt und wer es gelegt hat. Tipp auf den Stapel daneben legt eine zurück, ein Tipp auf den Tisch alle.")})
	if cfg.gamble_cards == "on":
		out.append({"title": _t("Glücksspiel"), "text": _t("Nach dem Glücksspiel-Joker ziehst du eine Karte aus deiner Hand auf deinen Einsatz und drückst „Los!“. Bei 0 setzt du weiter oder tippst „Aufhören“.")})
	if cfg.discard_color == "on":
		out.append({"title": _t("Farbe ablegen"), "text": _t("Nach der Ablegen-Karte sind die passenden Karten schon ausgewählt. Tipp eine an, um sie zu behalten, und dann auf „Ablegen“.")})
	# Mau-Mau Flip (Beta 1.6.3, Easter Eggs Teil 2): nur, wenn am Tisch geneckt werden kann (Netz bzw. Übung, Necken an)
	if tease:
		out.append({"title": _t("Necken"), "text": _t("Tippe auf einen Mitspieler, um ihn zu necken. Die Knöpfe neben deinem Namen schicken eine Reaktion an alle.")})
	out.append({"title": _t("Spielmenü"), "text": _t("Der Zurück-Knopf oben links öffnet dieses Menü. Dort kannst du die Regeln ansehen oder die Partie verlassen.")})
	return out


# plain = true: deutsche Texte unabhängig von der Gerätesprache (für Gliederung/Filter, z. B. RulesScreen.special_cards)
static var plain := false


static func _t(text: String) -> String:
	return text if plain else I18n.t(text)
