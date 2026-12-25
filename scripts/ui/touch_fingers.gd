class_name TouchFingers
extends Node
## Draft 27: which fingers really are on the screen (id -> [where it went down, where it is now]).
## A control only hears of a finger while it is shown and the game is not paused: when the controls
## were hidden (finisher, close-up) with the thumb on the stick, the stick was dead until he lifted
## the thumb and pressed again, and a finger lifted during a pause stayed "down" for ever.
## TouchControls and TouchButton ask here. Settings: none.

const MOUSE_ID := -100

static var down := {}
static var _me: TouchFingers


## Makes the one that listens (asked for by every stick and button).
static func watch(from: Node) -> void:
	if is_instance_valid(_me) or not from.is_inside_tree():
		return
	down.clear()
	_me = TouchFingers.new()
	_me.name = "TouchFingers"
	_me.process_mode = Node.PROCESS_MODE_ALWAYS
	from.get_tree().root.add_child.call_deferred(_me)


static func is_down(id: int) -> bool:
	return not is_instance_valid(_me) or not _me.is_inside_tree() or down.has(id)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_note(event.index, event.pressed, event.position)
	elif event is InputEventScreenDrag:
		if down.has(event.index):
			down[event.index][1] = event.position
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_note(MOUSE_ID, event.pressed, event.position)
		elif event is InputEventMouseMotion and down.has(MOUSE_ID):
			down[MOUSE_ID][1] = event.position


func _note(id: int, pressed: bool, at: Vector2) -> void:
	if pressed:
		down[id] = [at, at]
	else:
		down.erase(id)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		down.clear()  # (a call, another app: no "finger lifted" comes for these)
