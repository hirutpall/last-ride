class_name Hud
extends CanvasLayer
## The player's HUD (top-left of the screen, phone held sideways).
##
## - Rage bar (0-100 with the number and a marker at the refusal line) and
##   token counter; both update by themselves when Meters change.
## - The big STOP / FORCE STOP button on the right (Milestone 4).
## - A message line at the top centre ("SHOP 1 AHEAD", refusals, ...).
## - The two-option shop wheel (Milestone 5).
## - The context button (CONFIRM at the counter, GET IN at the auto).
## - On-foot touch controls: left stick + camera drag (TouchControls).
## - Fight (Milestone 7): 60 s timer top centre, YOU / DRIVER health bars,
##   ATTACK / BLOCK (hold) / DODGE buttons on the right, and the end screen.
## - Conversation bubble (Draft 2): the driver's line, two reply buttons
##   (green calm, red snappy, order shuffled), a 5 s countdown ring, then the
##   picked reply; plus a big rage-change flash next to the rage bar.
## The HUD only shows things and reports button presses; the rules live in
## RideController, ShopSequence, ConversationSystem and FightController.

## The STOP or FORCE STOP button was pressed (whichever is showing).
signal stop_button_pressed
## A shop wheel option was picked (ShopSequence.Option value).
signal shop_option_chosen(option: int)
## The context button (CONFIRM / GET IN) was pressed.
signal interact_pressed
## Fight buttons.
signal attack_pressed
signal dodge_pressed
signal block_changed(held: bool)
## PLAY AGAIN on the end screen.
signal restart_pressed
## A conversation reply button was pressed: 0 = left, 1 = right.
signal reply_chosen(side: int)

const SCREEN_MARGIN := Vector2(48, 32)  # keeps clear of phone notches / rounded corners
const BAR_SIZE := Vector2(520, 40)
const FONT_SIZE := 30
const STOP_BUTTON_SIZE := Vector2(260, 260)
const STOP_COLOR := Color(0.85, 0.1, 0.1)
const FORCE_STOP_COLOR := Color(0.45, 0.0, 0.3)
const WHEEL_BUTTON_SIZE := Vector2(560, 220)
const FOR_YOU_COLOR := Color(0.95, 0.8, 0.1)  # yellow = neutral (GDD assumption)
const WITH_DRIVER_COLOR := Color(0.2, 0.7, 0.3)  # green = lowers rage
const LOCKED_COLOR := Color(0.4, 0.4, 0.4)
const INTERACT_COLOR := Color(0.15, 0.5, 0.9)

const BAR_BACK_COLOR := Color(0.1, 0.1, 0.1, 0.8)
const RAGE_CALM_COLOR := Color(1.0, 0.6, 0.1)
const RAGE_ANGRY_COLOR := Color(0.9, 0.12, 0.08)
const MARKER_COLOR := Color.WHITE
const TOKEN_COLOR := Color(1.0, 0.85, 0.2)
const HEALTH_BAR_SIZE := Vector2(420, 30)
const PLAYER_HEALTH_COLOR := Color(0.25, 0.55, 1.0)
const DRIVER_HEALTH_COLOR := Color(0.85, 0.6, 0.2)
const ATTACK_COLOR := Color(0.85, 0.15, 0.1)
const BLOCK_COLOR := Color(0.25, 0.45, 0.85)
const DODGE_COLOR := Color(0.2, 0.65, 0.35)
const BUBBLE_SIZE := Vector2(980, 330)
const REPLY_BUTTON_SIZE := Vector2(400, 130)
const CALM_COLOR := Color(0.2, 0.7, 0.3)
const SNAPPY_COLOR := Color(0.85, 0.15, 0.1)
const PICKED_FADE := Color(0.35, 0.35, 0.35)

var _refusal_line: float
var _rage_fill: ColorRect
var _rage_value_label: Label
var _token_label: Label
var _fill_tween: Tween
var _stop_button: Button
var _message_label: Label
var _message_timer: Timer
var _message_duration: float
var _wheel: Control
var _wheel_title: Label
var _for_you_button: Button
var _with_driver_button: Button
var _interact_button: Button
var _fight_top: Control
var _timer_label: Label
var _player_health_fill: ColorRect
var _driver_health_fill: ColorRect
var _player_health: Meter
var _driver_health: Meter
var _fight_buttons: Control
var _end_screen: Control
var _end_title: Label
var _end_body: Label
var _bubble: Control
var _bubble_title: Label
var _bubble_line: Label
var _bubble_result: Label
var _reply_buttons: Array[Button] = []
var _reply_colors: Array[Color] = []
var _ring: CountdownRing
var _flash_label: Label
var _flash_tween: Tween
## Draft 14: the rage bar's glow ([d14_hud] rage_glow).
var _rage_glow: Panel
var _rage_glow_tween: Tween
## Draft 14: the STOP timer ([d14_hud] stop_timer).
var _stop_timer: StopTimer
var _stop_end := -1.0  # where the zone ends (m), while the button shows
var _stop_total := 0.0  # seconds left when it appeared (the full ring)
var _stop_last_second := -1
var stop_ticks := 0  # for tests
var stop_expires := 0
var _subtitle: Label
var _subtitle_timer: Timer

## On-foot stick and camera drag. The player and follow camera read this.
var touch_controls: TouchControls


func _ready() -> void:
	layer = 1
	_refusal_line = Config.value("rage", "refusal_line")
	_message_duration = Config.value("ui", "message_duration")

	var root := Control.new()
	root.name = "HudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE  # never block touches
	add_child(root)

	# Touch controls first, so every button below is drawn on top of them.
	touch_controls = TouchControls.new()
	touch_controls.name = "TouchControls"
	touch_controls.visible = false
	root.add_child(touch_controls)

	_build_rage_bar(root)
	_build_token_counter(root)
	_build_stop_button(root)
	_build_message_line(root)
	_build_shop_wheel(root)
	_build_interact_button(root)
	_build_conversation_bubble(root)
	_build_rage_flash(root)
	_build_subtitle(root)
	_build_fight_top(root)
	_build_fight_buttons(root)
	_build_end_screen(root)  # last, so it covers everything

	Meters.rage.changed.connect(_on_rage_changed)
	Meters.tokens.changed.connect(_on_tokens_changed)
	_show_rage(false)
	_show_tokens()


var _rage_tube: D42Tube


func _build_rage_bar(root: Control) -> void:
	var title := _make_label("RAGE", Color.WHITE)
	title.position = SCREEN_MARGIN
	root.add_child(title)

	if _d14("rage_glow"):  # Draft 14: a glow round the bar and its frame
		_rage_glow = _make_glow(SCREEN_MARGIN + Vector2(0, 44), BAR_SIZE)
		root.add_child(_rage_glow)

	var back := ColorRect.new()
	back.name = "RageBar"
	back.color = BAR_BACK_COLOR
	back.position = SCREEN_MARGIN + Vector2(0, 44)
	back.size = BAR_SIZE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(back)

	_rage_fill = ColorRect.new()
	_rage_fill.size = Vector2(0, BAR_SIZE.y)
	_rage_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(_rage_fill)
	_rage_tube = D42Tube.put(back, "d42_rage", func() -> float: return _rage_fill.size.x / BAR_SIZE.x)      # Draft 42: a glass tube with yellow fire
	if _rage_tube:
		back.color = Color(0, 0, 0, 0)
		_rage_fill.self_modulate.a = 0.0

	# White line at the refusal line (70): at or past it the driver refuses STOP.
	var marker_x := BAR_SIZE.x * Meters.rage.ratio_of(_refusal_line)
	var marker := ColorRect.new()
	marker.color = MARKER_COLOR
	marker.position = Vector2(marker_x - 2, -8)
	marker.size = Vector2(4, BAR_SIZE.y + 16)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(marker)

	var marker_label := _make_label("%d" % int(_refusal_line), MARKER_COLOR, 22)
	marker_label.position = Vector2(marker_x - 14, BAR_SIZE.y + 6)
	back.add_child(marker_label)

	_rage_value_label = _make_label("", Color.WHITE)
	_rage_value_label.size = BAR_SIZE
	_rage_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rage_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	back.add_child(_rage_value_label)


func _build_token_counter(root: Control) -> void:
	_token_label = _make_label("", TOKEN_COLOR)
	_token_label.position = SCREEN_MARGIN + Vector2(0, 44 + BAR_SIZE.y + 44)
	root.add_child(_token_label)


func _build_stop_button(root: Control) -> void:
	_stop_button = Button.new()
	_stop_button.name = "StopButton"
	# Right edge, vertically centred: easy to reach with a thumb.
	_stop_button.anchor_left = 1.0
	_stop_button.anchor_right = 1.0
	_stop_button.anchor_top = 0.5
	_stop_button.anchor_bottom = 0.5
	_stop_button.offset_left = -SCREEN_MARGIN.x - STOP_BUTTON_SIZE.x
	_stop_button.offset_right = -SCREEN_MARGIN.x
	_stop_button.offset_top = -STOP_BUTTON_SIZE.y / 2.0
	_stop_button.offset_bottom = STOP_BUTTON_SIZE.y / 2.0
	# No keyboard focus, so Space is handled once by the game, not the button.
	_stop_button.focus_mode = Control.FOCUS_NONE
	_stop_button.add_theme_font_size_override("font_size", 48)
	_stop_button.pressed.connect(func() -> void: stop_button_pressed.emit())
	_stop_button.visible = false
	root.add_child(_stop_button)
	if _d14("stop_timer"):  # Draft 14: the ring and seconds left
		_stop_timer = StopTimer.new()
		_stop_timer.name = "StopTimer"
		_stop_timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stop_timer.set_anchors_preset(Control.PRESET_FULL_RECT)
		_stop_button.add_child(_stop_timer)


func _build_message_line(root: Control) -> void:
	_message_label = _make_label("", Color.WHITE, 40)
	_message_label.anchor_left = 0.0
	_message_label.anchor_right = 1.0
	_message_label.offset_top = 260.0
	_message_label.offset_bottom = 320.0
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_message_label)

	_message_timer = Timer.new()
	_message_timer.one_shot = true
	_message_timer.timeout.connect(func() -> void: _message_label.text = "")
	add_child(_message_timer)


## Shows STOP, FORCE STOP or nothing (values of RideController.Prompt).
func set_prompt(prompt: RideController.Prompt) -> void:
	if _stop_timer:
		_stop_prompt_changed(prompt != RideController.Prompt.NONE)
	match prompt:
		RideController.Prompt.STOP:
			_stop_button.text = "STOP"
			_style_stop_button(STOP_COLOR)
			_stop_button.visible = true
		RideController.Prompt.FORCE_STOP:
			_stop_button.text = "FORCE\nSTOP"
			_style_stop_button(FORCE_STOP_COLOR)
			_stop_button.visible = true
		_:
			_stop_button.visible = false


## Shows a message at the top centre. duration <= 0 uses the data-file value;
## INF keeps it until the next message.
func show_message(text: String, duration: float = 0.0) -> void:
	_message_label.text = text
	_message_timer.stop()
	if duration <= 0.0:
		duration = _message_duration
	if duration != INF:
		_message_timer.start(duration)


func _style_stop_button(color: Color) -> void:
	_style_button(_stop_button, color, int(STOP_BUTTON_SIZE.x / 2.0))  # round button


func _build_shop_wheel(root: Control) -> void:
	# Two big halves side by side in the middle of the screen.
	_wheel = Control.new()
	_wheel.name = "ShopWheel"
	_wheel.set_anchors_preset(Control.PRESET_CENTER)
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.visible = false
	root.add_child(_wheel)

	var gap := 30.0
	_wheel_title = _make_label("", Color.WHITE, 40)
	_wheel_title.position = Vector2(-WHEEL_BUTTON_SIZE.x - gap, -WHEEL_BUTTON_SIZE.y / 2.0 - 70)
	_wheel_title.size = Vector2(WHEEL_BUTTON_SIZE.x * 2.0 + gap * 2.0, 60)
	_wheel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wheel.add_child(_wheel_title)

	_for_you_button = _make_wheel_button(_d16s("dont_pay_text", "Buy Cigarettes\nFOR YOU") + "\n[1]", _d16s("dont_pay_color", FOR_YOU_COLOR),
			Vector2(-WHEEL_BUTTON_SIZE.x - gap / 2.0, -WHEEL_BUTTON_SIZE.y / 2.0))
	_for_you_button.pressed.connect(
			func() -> void: shop_option_chosen.emit(ShopSequence.Option.FOR_YOU))
	_with_driver_button = _make_wheel_button("", _d16s("pay_color", WITH_DRIVER_COLOR),
			Vector2(gap / 2.0, -WHEEL_BUTTON_SIZE.y / 2.0))
	_with_driver_button.pressed.connect(
			func() -> void: shop_option_chosen.emit(ShopSequence.Option.WITH_DRIVER))


func _make_wheel_button(text: String, color: Color, pos: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = WHEEL_BUTTON_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 36)
	button.add_theme_color_override("font_color", Color.BLACK)
	button.add_theme_color_override("font_hover_color", Color.BLACK)
	button.add_theme_color_override("font_pressed_color", Color.BLACK)
	button.add_theme_color_override("font_disabled_color", Color(0.15, 0.15, 0.15))
	_style_button(button, color, 24)
	_wheel.add_child(button)
	return button


func _build_interact_button(root: Control) -> void:
	_interact_button = Button.new()
	_interact_button.name = "InteractButton"
	# Right side, below where STOP sits; thumb reach on a phone.
	_interact_button.anchor_left = 1.0
	_interact_button.anchor_right = 1.0
	_interact_button.anchor_top = 1.0
	_interact_button.anchor_bottom = 1.0
	_interact_button.offset_left = -SCREEN_MARGIN.x - 320.0
	_interact_button.offset_right = -SCREEN_MARGIN.x
	_interact_button.offset_top = -SCREEN_MARGIN.y - 160.0
	_interact_button.offset_bottom = -SCREEN_MARGIN.y
	_interact_button.focus_mode = Control.FOCUS_NONE
	_interact_button.add_theme_font_size_override("font_size", 44)
	_style_button(_interact_button, INTERACT_COLOR, 24)
	_interact_button.pressed.connect(func() -> void: interact_pressed.emit())
	_interact_button.visible = false
	root.add_child(_interact_button)


## Shows the two-option wheel. The driver option is greyed out (locked)
## when the player can't afford it.
func show_shop_wheel(shop_number: int, driver_option_unlocked: bool, cost: int) -> void:
	_wheel_title.text = D18Stops.word("wheel_titles", shop_number - 1, _d16s("wheel_title", "SHOP %d: what do you buy?") % shop_number)
	_with_driver_button.disabled = not driver_option_unlocked
	if driver_option_unlocked:
		_with_driver_button.text = _d16s("pay_text", "Buy Cigarettes for\nYou and Auto Driver") + "\n(-%d tokens)  [2]" % cost
	else:
		_with_driver_button.text = _d16s("pay_text", "Buy Cigarettes for\nYou and Auto Driver") + "\nLOCKED: need %d tokens" % cost
	_style_button(_with_driver_button,
			_d16s("pay_color", WITH_DRIVER_COLOR) if driver_option_unlocked else LOCKED_COLOR, 24)
	_wheel.visible = true


func hide_shop_wheel() -> void:
	_wheel.visible = false


## Shows the context button with this text ("CONFIRM", "GET IN");
## an empty text hides it.
func set_interact(text: String) -> void:
	_interact_button.visible = text != ""
	if text != "":
		_interact_button.text = text + "  [E]"


## Shows or hides the on-foot stick and camera drag.
func set_on_foot_controls(on: bool) -> void:
	touch_controls.visible = on


# --- Conversations ---------------------------------------------------------

func _build_conversation_bubble(root: Control) -> void:
	# Upper middle of the screen, above the auto; the camera doesn't change.
	_bubble = Panel.new()
	_bubble.name = "ConversationBubble"
	_bubble.anchor_left = 0.5
	_bubble.anchor_right = 0.5
	_bubble.offset_left = -BUBBLE_SIZE.x / 2.0
	_bubble.offset_right = BUBBLE_SIZE.x / 2.0
	_bubble.offset_top = 330.0
	_bubble.offset_bottom = 330.0 + BUBBLE_SIZE.y
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.92)
	style.set_corner_radius_all(36)
	style.border_color = Color.BLACK
	style.set_border_width_all(6)
	_bubble.add_theme_stylebox_override("panel", style)
	_bubble.visible = false
	root.add_child(_bubble)

	_bubble_title = _make_label("", Color(0.25, 0.25, 0.25), 26)
	_bubble_title.remove_theme_constant_override("outline_size")
	_bubble_title.position = Vector2(40, 18)
	_bubble.add_child(_bubble_title)

	_bubble_line = _make_label("", Color.BLACK, 48)
	_bubble_line.remove_theme_constant_override("outline_size")
	_bubble_line.position = Vector2(40, 52)
	_bubble_line.size = Vector2(BUBBLE_SIZE.x - 220, 100)
	_bubble.add_child(_bubble_line)

	_ring = CountdownRing.new()
	_ring.position = Vector2(BUBBLE_SIZE.x - 150, 20)
	_ring.size = Vector2(110, 110)
	_bubble.add_child(_ring)

	var gap := 40.0
	var y := BUBBLE_SIZE.y - REPLY_BUTTON_SIZE.y - 40.0
	for side in 2:
		var button := Button.new()
		button.position = Vector2(BUBBLE_SIZE.x / 2.0 - REPLY_BUTTON_SIZE.x - gap / 2.0, y) \
				if side == 0 else Vector2(BUBBLE_SIZE.x / 2.0 + gap / 2.0, y)
		button.size = REPLY_BUTTON_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 44)
		button.pressed.connect(func() -> void: reply_chosen.emit(side))
		_bubble.add_child(button)
		_reply_buttons.append(button)
		_reply_colors.append(Color.WHITE)

	# Replaces the buttons once a reply is picked.
	_bubble_result = _make_label("", Color.BLACK, 40)
	_bubble_result.remove_theme_constant_override("outline_size")
	_bubble_result.position = Vector2(40, y + 20)
	_bubble_result.size = Vector2(BUBBLE_SIZE.x - 80, 90)
	_bubble_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble.add_child(_bubble_result)


func _build_rage_flash(root: Control) -> void:
	# Big "+15" / "-3" just right of the rage bar.
	_flash_label = _make_label("", Color.WHITE, 64)
	_flash_label.position = SCREEN_MARGIN + Vector2(BAR_SIZE.x + 30, 20)
	_flash_label.modulate.a = 0.0
	root.add_child(_flash_label)


## Opens the bubble. `left_text` / `right_text` are the reply words; the
## calm one is green and the snappy one red.
func show_conversation(number: int, line: String, left_text: String, right_text: String,
		calm_on_left: bool) -> void:
	_bubble_title.text = "AUTO DRIVER  (talk %d)" % number
	_bubble_line.text = "“%s”" % line
	_fit_text(_bubble_line, _bubble_line.text, 48, 34, 30)  # (long lines wrap, smaller)
	var texts := [left_text, right_text]
	for side in 2:
		var calm := (side == 0) == calm_on_left
		_reply_colors[side] = CALM_COLOR if calm else SNAPPY_COLOR
		_reply_buttons[side].text = "%s  [%d]" % [texts[side], side + 1]
		_fit_text(_reply_buttons[side], _reply_buttons[side].text, 44, 30, 14)
		_reply_buttons[side].disabled = false
		_reply_buttons[side].visible = true
		_style_button(_reply_buttons[side], _reply_colors[side], 24)
	_bubble_result.text = ""
	_bubble.visible = true


func set_conversation_time(seconds_left: float, total: float) -> void:
	_ring.set_time(seconds_left, total)


## Shows which reply was used (also after a timeout) and flashes the rage change.
func show_conversation_result(left_was_picked: bool, reply_text: String, rage_change: float,
		timed_out: bool) -> void:
	_ring.set_time(0.0, 1.0)
	var color := _reply_colors[0 if left_was_picked else 1]
	for button in _reply_buttons:
		button.disabled = true
		button.visible = false
	_bubble_result.text = "%sYou: “%s”%s" % [
			"TIME'S UP! Random pick:  " if timed_out else "", reply_text,
			"" if _d14("rage_glow") else "   (rage %+d)" % roundi(rage_change)]
	_fit_text(_bubble_result, _bubble_result.text, 40, 30, 40)
	_bubble_result.add_theme_color_override("font_color", color.darkened(0.2))
	if not _d14("rage_glow"):  # Draft 14: the bar glows instead (_on_rage_changed)
		flash_rage_change(rage_change)


## Designer change 2026-12-20 (longer conversation lines): text longer than
## `limit` characters wraps onto two lines in a smaller font, so it stays inside
## the bubble or button; short text keeps the old big font.
func _fit_text(c: Control, text: String, big: int, small: int, limit: int) -> void:
	var long := text.length() > limit
	c.add_theme_font_size_override("font_size", small if long else big)
	if c is Label:
		(c as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
	elif c is Button:
		(c as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
		c.size = REPLY_BUTTON_SIZE


## The driver answers the reply: his line in the bubble changes to `text`
## (nothing happens if it is empty). Designer change 2026-12-20.
func show_conversation_answer(text: String) -> void:
	if text != "":
		_bubble_line.text = "“%s”" % text
		_fit_text(_bubble_line, _bubble_line.text, 48, 34, 30)


func hide_conversation() -> void:
	_bubble.visible = false


## Big "+15" (red) or "-3" (green) next to the rage bar that fades away.
func flash_rage_change(amount: float) -> void:
	_flash_label.text = "%+d" % roundi(amount)
	_flash_label.add_theme_color_override("font_color", SNAPPY_COLOR if amount > 0.0 else CALM_COLOR)
	if _flash_tween:
		_flash_tween.kill()
	_flash_label.modulate.a = 1.0
	_flash_tween = create_tween()
	_flash_tween.tween_interval(1.2)
	_flash_tween.tween_property(_flash_label, "modulate:a", 0.0, 0.6)


# --- Snap subtitle -----------------------------------------------------------

func _build_subtitle(root: Control) -> void:
	# Film-style subtitle, lower middle of the screen.
	_subtitle = _make_label("", Color(1.0, 0.9, 0.2), 64)
	_subtitle.anchor_left = 0.0
	_subtitle.anchor_right = 1.0
	_subtitle.anchor_top = 1.0
	_subtitle.anchor_bottom = 1.0
	_subtitle.offset_top = -330.0
	_subtitle.offset_bottom = -240.0
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_constant_override("outline_size", 14)
	root.add_child(_subtitle)
	_subtitle_timer = Timer.new()
	_subtitle_timer.one_shot = true
	_subtitle_timer.timeout.connect(func() -> void: _subtitle.text = "")
	add_child(_subtitle_timer)


## Shows what the driver says (the snap line) for `seconds`.
func show_subtitle(text: String, seconds: float) -> void:
	_subtitle.text = "DRIVER:  “%s”" % text
	_subtitle_timer.start(seconds)


# --- Fight -----------------------------------------------------------------

func _build_fight_top(root: Control) -> void:
	# Timer and both health bars, top centre.
	_fight_top = Control.new()
	_fight_top.name = "FightTop"
	_fight_top.anchor_left = 0.5
	_fight_top.anchor_right = 0.5
	_fight_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fight_top.visible = false
	root.add_child(_fight_top)

	_timer_label = _make_label("1:00", Color.WHITE, 64)
	_timer_label.position = Vector2(-150, SCREEN_MARGIN.y - 10)
	_timer_label.size = Vector2(300, 80)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fight_top.add_child(_timer_label)

	var bars_y := SCREEN_MARGIN.y + 110
	var you := _make_label("YOU", PLAYER_HEALTH_COLOR, 26)
	you.position = Vector2(-HEALTH_BAR_SIZE.x - 20, bars_y - 36)
	_fight_top.add_child(you)
	_player_health_fill = _make_bar(Vector2(-HEALTH_BAR_SIZE.x - 20, bars_y), PLAYER_HEALTH_COLOR)

	var him := _make_label("DRIVER", DRIVER_HEALTH_COLOR, 26)
	him.position = Vector2(20, bars_y - 36)
	_fight_top.add_child(him)
	_driver_health_fill = _make_bar(Vector2(20, bars_y), DRIVER_HEALTH_COLOR)


func _make_bar(pos: Vector2, color: Color) -> ColorRect:
	var back := ColorRect.new()
	back.color = BAR_BACK_COLOR
	back.position = pos
	back.size = HEALTH_BAR_SIZE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fight_top.add_child(back)
	var fill := ColorRect.new()
	fill.color = color
	fill.size = HEALTH_BAR_SIZE
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	return fill


func _build_fight_buttons(root: Control) -> void:
	# Bottom-right cluster: big ATTACK, BLOCK to its left, DODGE above it.
	_fight_buttons = Control.new()
	_fight_buttons.name = "FightButtons"
	_fight_buttons.anchor_left = 1.0
	_fight_buttons.anchor_right = 1.0
	_fight_buttons.anchor_top = 1.0
	_fight_buttons.anchor_bottom = 1.0
	_fight_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fight_buttons.visible = false
	root.add_child(_fight_buttons)

	var attack := _make_touch_button("ATTACK\n[F]", 240.0, ATTACK_COLOR,
			Vector2(-SCREEN_MARGIN.x - 240, -SCREEN_MARGIN.y - 240))
	attack.pressed.connect(func() -> void: attack_pressed.emit())
	var block := _make_touch_button("BLOCK\n[Q]", 170.0, BLOCK_COLOR,
			Vector2(-SCREEN_MARGIN.x - 240 - 190, -SCREEN_MARGIN.y - 170))
	block.pressed.connect(func() -> void: block_changed.emit(true))
	block.released.connect(func() -> void: block_changed.emit(false))
	var dodge := _make_touch_button("DODGE\n[Space]", 170.0, DODGE_COLOR,
			Vector2(-SCREEN_MARGIN.x - 205, -SCREEN_MARGIN.y - 240 - 190))
	dodge.pressed.connect(func() -> void: dodge_pressed.emit())


func _make_touch_button(text: String, diameter: float, color: Color, pos: Vector2) -> TouchButton:
	var button := TouchButton.new()
	button.setup(text, diameter, color)
	button.position = pos
	_fight_buttons.add_child(button)
	return button


func _build_end_screen(root: Control) -> void:
	_end_screen = ColorRect.new()
	_end_screen.name = "EndScreen"
	(_end_screen as ColorRect).color = Color(0, 0, 0, 0.75)
	_end_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_screen.mouse_filter = Control.MOUSE_FILTER_STOP  # blocks the game behind it
	_end_screen.visible = false
	root.add_child(_end_screen)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 30)
	_end_screen.add_child(box)

	_end_title = _make_label("", Color.WHITE, 72)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_end_title)
	_end_body = _make_label("", Color(0.9, 0.9, 0.9), 36)
	_end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_end_body)

	var again := Button.new()
	again.text = "PLAY AGAIN"
	again.custom_minimum_size = Vector2(420, 120)
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again.focus_mode = Control.FOCUS_NONE
	again.add_theme_font_size_override("font_size", 44)
	_style_button(again, INTERACT_COLOR, 24)
	again.pressed.connect(func() -> void: restart_pressed.emit())
	box.add_child(again)


## Shows or hides the fight HUD (timer, health bars, fight buttons).
## The token counter is a ride thing, so it hides during the fight.
func show_fight_hud(on: bool, player_health: Meter = null, driver_health: Meter = null) -> void:
	_fight_top.visible = on
	_fight_buttons.visible = on
	_token_label.visible = not on
	if player_health and player_health != _player_health:
		_player_health = player_health
		_player_health.changed.connect(_on_health_changed)
	if driver_health and driver_health != _driver_health:
		_driver_health = driver_health
		_driver_health.changed.connect(_on_health_changed)
	_on_health_changed(0.0, 0.0)


## Fight buttons only (the timer and bars stay up while the police arrive).
func set_fight_buttons(on: bool) -> void:
	_fight_buttons.visible = on


func set_fight_timer(seconds_left: float) -> void:
	var whole := ceili(maxf(seconds_left, 0.0))
	_timer_label.text = "%d:%02d" % [whole / 60, whole % 60]
	_timer_label.add_theme_color_override("font_color",
			Color(1, 0.3, 0.3) if seconds_left <= 10.0 else Color.WHITE)


func show_end_screen(title: String, body: String) -> void:
	_end_title.text = title
	_end_body.text = body
	set_on_foot_controls(false)
	set_fight_buttons(false)
	_message_label.text = ""
	_end_screen.visible = true


func _on_health_changed(_new_value: float, _old_value: float) -> void:
	if _player_health:
		_player_health_fill.size.x = HEALTH_BAR_SIZE.x * _player_health.ratio()
	if _driver_health:
		_driver_health_fill.size.x = HEALTH_BAR_SIZE.x * _driver_health.ratio()


func _style_button(button: Button, color: Color, corner_radius: int) -> void:
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color.darkened(0.3) if state_name == "pressed" else color
		box.set_corner_radius_all(corner_radius)
		box.border_color = Color.WHITE
		box.set_border_width_all(6)
		button.add_theme_stylebox_override(state_name, box)


func _on_rage_changed(new_value: float, old_value: float) -> void:
	_show_rage(true)
	if _rage_glow and not is_equal_approx(new_value, old_value):
		_flash_rage_glow(new_value - old_value)


func _on_tokens_changed(_new_value: float, _old_value: float) -> void:
	_show_tokens()


func _show_rage(animate: bool) -> void:
	var rage := Meters.rage
	_rage_value_label.text = "%d / %d" % [roundi(rage.value), roundi(rage.max_value)]
	_rage_fill.color = RAGE_ANGRY_COLOR if rage.value >= _refusal_line else RAGE_CALM_COLOR

	if _rage_tube:
		_rage_tube.low = 1.0 if rage.value >= _refusal_line else 0.0
	var target_width := BAR_SIZE.x * rage.ratio()
	if _fill_tween:
		_fill_tween.kill()
	if animate:
		_fill_tween = create_tween()
		_fill_tween.tween_property(_rage_fill, "size:x", target_width, 0.25)
	else:
		_rage_fill.size.x = target_width


func _show_tokens() -> void:
	var tokens := Meters.tokens
	_token_label.text = "TOKENS  %d / %d" % [roundi(tokens.value), roundi(tokens.max_value)]


func _make_label(text: String, color: Color, font_size: int = FONT_SIZE) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	return label


# --- Draft 14: HUD polish ([d14_hud]) -----------------------------------------

func _d14(key: String) -> bool:
	return Config.has_value("d14_hud", key) and bool(Config.value("d14_hud", key))


## A soft glow frame round a bar at `at` (size `bar`), invisible until flashed.
static func _make_glow(at: Vector2, bar: Vector2) -> Panel:
	var glow := Panel.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.position = at - Vector2(4, 4)
	glow.size = bar + Vector2(8, 8)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.35)
	box.border_color = Color.WHITE
	box.set_border_width_all(4)
	box.set_corner_radius_all(6)
	box.shadow_color = Color(1, 1, 1, 0.9)
	box.shadow_size = 18
	glow.add_theme_stylebox_override("panel", box)
	glow.modulate.a = 0.0
	return glow


## Flashes `glow` in `color`, at `strength` (0..1), fading over `time` s.
static func flash_glow(glow: Control, color: Color, strength: float, time: float, old: Tween) -> Tween:
	if old and old.is_valid():
		old.kill()
	var box := glow.get_theme_stylebox("panel") as StyleBoxFlat
	if box:
		box.bg_color = Color(color.r, color.g, color.b, 0.35)
		box.border_color = color
		box.shadow_color = Color(color.r, color.g, color.b, 0.9)
	glow.modulate.a = clampf(strength, 0.0, 1.0)
	var t := glow.create_tween()
	t.tween_property(glow, "modulate:a", 0.0, time).set_ease(Tween.EASE_IN)
	return t


## The rage moved by `change` points: green glow for a drop, red for a rise,
## stronger for bigger changes. The meter itself is untouched.
func _flash_rage_glow(change: float) -> void:
	var full := maxf(float(Config.value("d14_hud", "rage_glow_full_at")), 0.01)
	var strength := maxf(float(Config.value("d14_hud", "rage_glow_min")), absf(change) / full)
	var color: Color = Config.value("d14_hud", "rage_up_color" if change > 0.0 else "rage_down_color")
	_rage_glow_tween = flash_glow(_rage_glow, color, strength, float(Config.value("d14_hud", "rage_glow_time")), _rage_glow_tween)


## Read by tests: the rage glow's strength now (0 = not showing).
func rage_glow_alpha() -> float:
	return _rage_glow.modulate.a if _rage_glow else 0.0


## Draft 14: the STOP button appeared (`showing`) or went away. If it went
## away because the auto drove out of the zone unused, stop_expire plays.
func _stop_prompt_changed(showing: bool) -> void:
	var main := get_parent()
	var ride: RideController = main.get("ride")
	var auto: Node = main.get("auto")
	if ride == null or auto == null:
		return
	if showing:
		if _stop_end < 0.0:  # a new zone (STOP -> FORCE STOP keeps the clock)
			_stop_end = ride.stop_zone_end()
			_stop_total = maxf(_seconds_to(_stop_end, auto), 0.1)
			_stop_last_second = -1
		return
	if _stop_end >= 0.0 and float(auto.get("distance")) >= _stop_end - 0.5:
		AudioCues.play("stop_expire")  # left the zone without stopping
		stop_expires += 1
	_stop_end = -1.0
	_stop_timer.set_time(0.0, 1.0)


func _seconds_to(end: float, auto: Node) -> float:
	return (end - float(auto.get("distance"))) / maxf(float(auto.get("current_speed")), 1.0)


func _process(_delta: float) -> void:
	if _stop_timer == null or _stop_end < 0.0 or not _stop_button.visible:
		return
	var auto: Node = get_parent().get("auto")
	var left := maxf(_seconds_to(_stop_end, auto), 0.0)
	_stop_timer.set_time(left, _stop_total)
	var second := ceili(left)
	if second != _stop_last_second:
		if _stop_last_second >= 0 and second < _stop_last_second:
			AudioCues.play("stop_tick_fast" if left <= float(Config.value("d14_hud", "stop_fast_from")) else "stop_tick")
			stop_ticks += 1
		_stop_last_second = second


## Read by tests: the seconds the STOP timer shows (-1 = not showing).
func stop_timer_seconds() -> int:
	return _stop_timer.seconds if _stop_timer and _stop_end >= 0.0 and _stop_button.visible else -1


## Draft 14: the ring round the STOP button (the share of the zone's time
## left) and the seconds left, under the word STOP.
class StopTimer extends Control:
	var share := 0.0
	var seconds := 0

	func set_time(left: float, total: float) -> void:
		share = clampf(left / maxf(total, 0.01), 0.0, 1.0)
		seconds = ceili(left)
		queue_redraw()

	func _draw() -> void:
		var mid := size * 0.5
		var w := float(Config.value("d14_hud", "stop_ring_width"))
		var r := minf(size.x, size.y) * 0.5 - w * 0.5 - 4.0
		var col: Color = Config.value("d14_hud", "stop_ring_color")
		draw_arc(mid, r, 0.0, TAU, 64, Color(0, 0, 0, 0.35), w, true)
		if share > 0.0:
			var fast := seconds <= int(Config.value("d14_hud", "stop_fast_from"))
			var c := Color(1.0, 0.85, 0.2, col.a) if fast else col
			draw_arc(mid, r, -PI / 2.0, -PI / 2.0 + TAU * share, 64, c, w, true)
		if seconds > 0:
			var font := get_theme_default_font()
			var text := "%d" % seconds
			var fs := 44
			var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string_outline(font, Vector2(mid.x - tw * 0.5, size.y * 0.86), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color.BLACK)
			draw_string(font, Vector2(mid.x - tw * 0.5, size.y * 0.86), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


## Draft 16 ([d16_shop]): a shop text or colour from the data file, or
## `old` (the earlier one) when the section is off.
static func _d16s(key: String, old: Variant) -> Variant:
	if Config.has_value("d16_shop", "enabled") and bool(Config.value("d16_shop", "enabled")):
		return Config.value("d16_shop", key)
	return old
