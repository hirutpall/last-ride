class_name D6ExecuteButton
extends TouchButton
## Draft 6: the EXECUTE button. Shows only while an execution window is open
## (D5Execution.can_execute); pressing it calls press(). R does the same.
## Size, colour and place: [d6_execute] button_size, button_color,
## button_offset.

var execution: D5Execution


func watch(e: D5Execution) -> void:
	execution = e
	var size_: float = Config.value("d6_execute", "button_size")
	setup("EXECUTE", size_, Config.value("d6_execute", "button_color"))
	var at: Vector2 = Config.value("d6_execute", "button_offset")
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = at.x
	offset_top = at.y
	offset_right = at.x + size_
	offset_bottom = at.y + size_
	pressed.connect(func() -> void: execution.press())
	visible = false


func _process(_delta: float) -> void:
	if execution:
		visible = execution.can_execute()
