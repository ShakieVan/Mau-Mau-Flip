class_name IngameSettings
extends Control
# Persönliche Einstellungen im Spiel (Beta 1.1.2, ☰ → „Einstellungen“): Überlagerung über dem Tisch, die Partie läuft weiter.
# Dieselben Zeilen wie im Einstellungsbildschirm (SettingsScreen.personal: Ton, Schrift, großer Modus, Hervorheben, Vibration,
# Effekte, Tempo der Computergegner nur mit Computergegnern). Jede Änderung landet sofort in App.settings und wirkt live am Tisch.
# Tags Papierkarte, nachts dunkle Karte mit heller Schrift (folgt dem Tisch live, auch beim Flip; 1.1.3). Schließen per Knopf, Tipp daneben oder Zurück-Taste
# (TableScreen.on_back). Keine Karten (Regel 15).

signal closed

var _card: PanelContainer
var _scroll: ScrollContainer
var night := false


static func open(parent: Node, tempo := false) -> IngameSettings:
	var o := IngameSettings.new()
	o.theme = UiTheme.get_theme()
	parent.add_child(o)
	o._build(tempo)
	TableView.follow_night(o, o.set_night)
	return o


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	name = "EinstellungenImSpiel"


func _build(tempo: bool) -> void:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 90)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 24)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(m)
	_card = ScreenKit.card(26.0)
	m.add_child(_card)
	var v := ScreenKit.vbox(12)
	_card.add_child(v)
	var head := ScreenKit.hbox(12)
	v.add_child(head)
	head.add_child(ScreenKit.heading("Einstellungen", UiFonts.size("dialog")))
	head.add_child(ScreenKit.spacer())
	var close_btn := ScreenKit.button("Schließen", "PrimaryButton", "kreuz")
	close_btn.name = "Schliessen"
	close_btn.pressed.connect(close)
	head.add_child(close_btn)
	var scroll := ScreenKit.scroller()
	scroll.name = "Inhalt"
	_scroll = scroll
	v.add_child(scroll)
	var cols := ScreenKit.FitColumns.new()   # große Schrift: Spalten untereinander, sonst ragt das Fenster aus dem Bild
	cols.name = "Spalten"
	cols.outer = 2.0 * 90.0 + 2.0 * 26.0 + 24.0
	scroll.add_child(cols)
	var left := ScreenKit.vbox(16)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	var right := ScreenKit.vbox(16)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	var section := func(_p: Control, title: String) -> VBoxContainer:
		var sec := ScreenKit.vbox(12)
		sec.name = "Abschnitt"
		sec.add_child(ScreenKit.heading(title, UiFonts.size("zwischen")))
		(left if title == "Ton" else right).add_child(sec)
		return sec
	SettingsScreen.personal(cols, section, tempo)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)



# Schriftgröße umgestellt (UiFonts.rescale_tree): Zeilen wachsen, Spalten rutschen evtl. untereinander – die Schriftauswahl bleibt im Blick
func on_font_scale() -> void:
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var pick := find_child("Schrift", true, false) as Control
	if pick != null:
		_scroll.ensure_control_visible(pick)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.1, 0.55))


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		if not _card.get_global_rect().has_point(get_global_transform() * mb.position):
			close()
		accept_event()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()


# Tag/Nacht des Tisches (TableView.follow_night): nachts dunkle Karte mit heller Schrift und hellen Bedienelementen
func set_night(on: bool) -> void:
	night = on
	if _card != null:
		ScreenKit.set_card_night(_card, on)
