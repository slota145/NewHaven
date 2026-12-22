class_name BenchmarkScreen
extends ColorRect
## The performance test in the main menu: what it does, a button to start it and the last report, laid out
## to fit one screenshot.

signal back_pressed
signal start_pressed

## The report to show (lines; those with tabs are the table).
var report := ""


func _ready() -> void:
	color = Color(0.1, 0.17, 0.22, 1.0)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	var margin := UiStyle.margin(column, 20)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	start.pressed.connect(start_pressed.emit)
	top.add_child(start)
	var back := UiStyle.button("Wróć", Vector2(120, 52))
	back.pressed.connect(back_pressed.emit)
	top.add_child(back)
	if report == "":
		var about := UiStyle.label("Gra zbuduje coraz większe wioski i zmierzy, jak płynnie działają. Trwa to kilka minut. "
			+ "Nie wychodź wtedy z gry i nie wygaszaj ekranu. Twoje zapisy pozostaną nietknięte. "
			+ "Na końcu zobaczysz tabelę, którą możesz sfotografować albo skopiować.", 22)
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
			table.add_theme_constant_override("h_separation", 14)
			table.add_theme_constant_override("v_separation", 12)
			column.add_child(table)
		for cell: String in cells:
			var l := UiStyle.label(cell, 16 if head else 22)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if head:
				l.autowrap_mode = TextServer.AUTOWRAP_WORD
				l.custom_minimum_size = Vector2(84, 0)
				l.add_theme_color_override("font_color", UiStyle.GOLD)
			table.add_child(l)
