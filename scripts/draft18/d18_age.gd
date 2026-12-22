class_name D18Age
extends CanvasLayer
## Draft 18 M5: the age question at the first launch ([d18_age] in
## data/draft4.cfg), kept in user://age.cfg. Under 18: gore is off and the
## GORE page is locked (GoreSettings.locked()). Asked once.

signal answered

const PATH := "user://age.cfg"

## Tests point this at another file.
static var file := PATH
static var _known := ""  # "adult", "minor", "" = not read yet, "-" = not asked


static func enabled() -> bool:
	return Config.has_value("d18_age", "enabled") and bool(Config.value("d18_age", "enabled"))


static func answer() -> String:
	if _known == "":
		var cf := ConfigFile.new()
		_known = str(cf.get_value("player", "age", "-")) if cf.load(file) == OK else "-"
	return _known


static func wanted() -> bool:
	return enabled() and answer() == "-"


static func minor() -> bool:
	return enabled() and answer() == "minor"


static func save(who: String) -> void:
	_known = who
	var cf := ConfigFile.new()
	cf.set_value("player", "age", who)
	cf.save(file)


func _ready() -> void:
	layer = 125
	process_mode = Node.PROCESS_MODE_ALWAYS
	var back := ColorRect.new()
	back.color = Color(0.05, 0.05, 0.07)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 40)
	add_child(v)
	for item: Array in [["title", 72, Color(1, 0.82, 0.2)], ["text", 34, Color.WHITE]]:
		var l := Label.new()
		l.text = str(Config.value("d18_age", item[0]))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", item[1])
		l.add_theme_color_override("font_color", item[2])
		v.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 60)
	v.add_child(row)
	for item: Array in [["minor", "under_text"], ["adult", "adult_text"]]:
		var b := Button.new()
		b.name = item[0]
		b.text = str(Config.value("d18_age", item[1]))
		b.custom_minimum_size = Vector2(460, 150)
		b.add_theme_font_size_override("font_size", 44)
		b.pressed.connect(func() -> void:
			save(item[0])
			answered.emit()
			queue_free())
		row.add_child(b)
