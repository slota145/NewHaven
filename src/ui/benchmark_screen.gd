class_name BenchmarkScreen
extends ColorRect
## The performance test in the main menu: what it does, a button to start it and the last report, laid out
## to fit one screenshot.

signal back_pressed
## region: on a big region of this size (m); 0 = the usual test.
signal start_pressed(region: int)
## The sea battle instead.
signal battle_pressed

## The report to show (lines; those with tabs are the table).
var report := ""


func _ready() -> void:
	color = Color(0.05, 0.09, 0.12, 0.6)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	UiTheme.board(self, column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	column.add_child(top)
	var title := UiStyle.label("Test wydajności", 32)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if report != "":
		var copy := UiStyle.button("Kopiuj wynik", Vector2(170, 52))
		copy.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(report)
			copy.text = "Skopiowano")
		top.add_child(copy)
	var start := UiStyle.button("Zacznij test" if report == "" else "Powtórz test", Vector2(170, 52))
	start.pressed.connect(start_pressed.emit.bind(0))
	top.add_child(start)
	for size: int in [512, 1024]:
		var far := UiStyle.button("Mapa %d m" % size, Vector2(132, 52))
		far.pressed.connect(start_pressed.emit.bind(size))
		top.add_child(far)
	var sea := UiStyle.button("Bitwa", Vector2(120, 52))
	sea.pressed.connect(battle_pressed.emit)
	top.add_child(sea)
	var back := UiStyle.button("Wróć", Vector2(120, 52))
	back.pressed.connect(back_pressed.emit)
	top.add_child(back)
	if report == "":
		var about := UiStyle.label("Gra zbuduje coraz większe wioski, z portem, warsztatami i zwierzętami, także w deszczu, i zmierzy, jak płynnie działają. Trwa to kilka minut. "
			+ "Nie wychodź wtedy z gry i nie wygaszaj ekranu. Twoje zapisy pozostaną nietknięte. "
			+ "Na końcu zobaczysz tabelę, którą możesz sfotografować albo skopiować. "
			+ "„Mapa 512 m” i „Mapa 1024 m” to krótsze testy na wielkich krainach: widok z wysoka i lot kamery nad lasami. "
			+ "„Bitwa” mierzy morze: od samotnego brygu po pięć naszych okrętów na sześć Kruków, z dymem, pożarami i biegającą załogą.", 22)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(about)
		return
	var table: GridContainer = null
	for line: String in report.split("\n"):
		if not line.contains("\t"):
			var l := UiStyle.label(line, 18)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if line.begins_with("Płynnie"):
				l.add_theme_color_override("font_color", UiStyle.GOLD)
			column.add_child(l)
			continue
		var cells := line.split("\t")
		var head := table == null
		if head:
			table = GridContainer.new()
			table.columns = cells.size()
			table.add_theme_constant_override("h_separation", 10)
			table.add_theme_constant_override("v_separation", 12)
			column.add_child(table)
		for cell: String in cells:
			var l := UiStyle.label(cell, 16 if head else 22)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if head:
				l.autowrap_mode = TextServer.AUTOWRAP_WORD
				l.custom_minimum_size = Vector2(66, 0)
				l.add_theme_color_override("font_color", UiStyle.GOLD)
			table.add_child(l)
