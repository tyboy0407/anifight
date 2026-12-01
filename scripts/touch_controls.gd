class_name TouchControls
extends CanvasLayer
## 對戰畫面的觸控按鈕。按鈕直接按下 / 放開對應玩家的輸入動作,
## 所以角色與電腦對手的程式都不用知道現在是鍵盤還是觸控。
##
## 左下:左、右兩個三角形方向鍵,下方是長方形的防禦鍵。
## 右下:大圓的普攻,周圍是招式一、招式二、大招(超必殺)、跳、衝刺。
## 衝刺鍵有三種作用:
##   點一下     立刻衝刺(倒地時是快速起身)
##   按住 1 秒  發動幽步
##   受擊時     變成脫出
## 上方:回選角。整場結束時在畫面中央顯示「再戰一場 / 回選角」。

signal rematch_requested
signal back_requested

const MARGIN := Vector2(24, 22)  # 離安全區邊緣的距離;瀏海與圓角由安全區處理
const IDLE_ALPHA := 0.45
const PRESSED_ALPHA := 0.95
const FILL_COLOR := Color(0.9, 0.92, 1.0, 0.28)
const BORDER_COLOR := Color(1, 1, 1, 0.8)
const TELEPORT_HOLD := 1.0        # 衝刺鍵按住多久變成幽步
const TELEPORT_RETRY := 0.12      # 幽步沒放出來(例如人在空中)時,按住期間多久再試一次
const PULSE_TIME := 0.05          # 由程式代按的動作要按住多久
const DASH_TEXT := "衝刺"
const TELEPORT_TEXT := "幽步"
const ESCAPE_TEXT := "脫出"
# 招式一變成強化版時,按鈕周圍淡淡的黑閃光芒
const GLOW_ALPHA := 0.5            # 光芒的平均不透明度(淡淡的)
const GLOW_PULSE := 0.18           # 明暗起伏的幅度
const GLOW_FLICKER := 0.09         # 閃電每隔多久換一次形狀
const GLOW_BOLTS := 6
const GLOW_DARK := Color(0.05, 0.02, 0.04)
const COOLDOWN_KEYS: Array[String] = ["skill", "skill2", "super"]
const COOLDOWN_GREY := Color(0.38, 0.38, 0.42)   # 冷卻中按鈕的顏色

## 按鈕配置。offset 是按鈕中心離「所在那一側的下方角落」的距離;size 是直徑或寬高。
const LAYOUT := [
	{"key": "left", "action": "left", "shape": "triangle_left", "side": "left", "offset": Vector2(86, 198), "size": Vector2(112, 140), "passby": true},
	{"key": "right", "action": "right", "shape": "triangle_right", "side": "left", "offset": Vector2(204, 198), "size": Vector2(112, 140), "passby": true},
	{"key": "down", "action": "down", "shape": "rect", "side": "left", "offset": Vector2(146, 62), "size": Vector2(180, 112), "text": "防禦", "passby": true},
	{"key": "attack", "action": "attack", "shape": "circle", "side": "right", "offset": Vector2(181, 105), "size": Vector2(156, 156), "text": "普攻", "font": 34},
	{"key": "skill", "action": "skill", "shape": "circle", "side": "right", "offset": Vector2(368, 82), "size": Vector2(88, 88), "text": "招式一", "font": 20},
	{"key": "skill2", "action": "skill2", "shape": "circle", "side": "right", "offset": Vector2(319, 224), "size": Vector2(88, 88), "text": "招式二", "font": 20},
	{"key": "super", "action": "super", "shape": "circle", "side": "right", "offset": Vector2(156, 286), "size": Vector2(88, 88), "text": "大招", "font": 20},
	{"key": "jump", "action": "jump", "shape": "circle", "side": "right", "offset": Vector2(48, 186), "size": Vector2(92, 92), "text": "跳", "font": 24},
	# 衝刺鍵沒有固定的動作,由 _on_dash_pressed 決定要送出什麼
	{"key": "dash", "action": "", "shape": "circle", "side": "right", "offset": Vector2(49, 60), "size": Vector2(86, 86), "text": DASH_TEXT, "font": 22},
]

## 要操作的玩家編號
var player_id: int = 1
## 被操作的角色。用來判斷是否正在受擊、幽步是否已經放出。
var fighter: Fighter

var _buttons: Array[Dictionary] = []  # {key, node, side, offset}
var _dash_button: TouchScreenButton
var _dash_label: Label
var _dash_held := false
var _dash_time := 0.0
var _teleport_timer := 0.0
var _teleport_done := false
var _pulses: Dictionary = {}  # 代按中的動作 -> 剩餘秒數
var _skill_button: TouchScreenButton
var _skill_radius := 0.0
var _skill2_button: TouchScreenButton
var _skill2_radius := 0.0
var _cooldown_parts: Dictionary = {}  # 招式鍵 -> {node 按鈕, label 原本的字, count 倒數的數字}
var _skill_glow: Node2D
var _glow_bolts: Array[Line2D] = []
var _glow_time := 0.0
var _glow_flicker := 0.0
var _menu_root: Control
var _menu_button: Button
var _match_over_box: VBoxContainer
var _rematch_button: Button
var _back_button: Button


func _ready() -> void:
	layer = 5
	for spec: Dictionary in LAYOUT:
		_add_button(spec)
	_dash_button.pressed.connect(_on_dash_pressed)
	_dash_button.released.connect(_on_dash_released)
	_build_skill_glow()
	_build_menu()
	# 故事模式裡還沒領悟的招式:不顯示按鈕
	if fighter != null:
		for entry in _buttons:
			if entry.key in ["skill", "skill2", "super"]:
				(entry.node as TouchScreenButton).visible = fighter.action_available(entry.key)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _exit_tree() -> void:
	_on_dash_released()
	for action_name: String in _pulses.keys():
		Input.action_release(action_name)
	_pulses.clear()


func _process(delta: float) -> void:
	for action_name: String in _pulses.keys():
		_pulses[action_name] -= delta
		if _pulses[action_name] <= 0.0:
			Input.action_release(action_name)
			_pulses.erase(action_name)

	if _dash_held:
		_dash_time += delta
		if _is_teleporting():
			_teleport_done = true  # 每次按住只發動一次幽步
		elif _dash_time >= TELEPORT_HOLD and not _teleport_done:
			# 按住滿一秒:發動幽步。當下放不出來(例如人在空中)就每隔一小段時間再試。
			_teleport_timer -= delta
			if _teleport_timer <= 0.0:
				_teleport_timer = TELEPORT_RETRY
				_pulse("teleport")
	_update_dash_label()
	_update_skill_glow(delta)
	_update_cooldowns()


func set_match_over(is_over: bool) -> void:
	_match_over_box.visible = is_over
	_menu_button.visible = not is_over


## 換掉按鈕上的字(故事模式用):離開對戰的按鈕、打完後「再打一次」的按鈕。
func set_labels(back_text: String, rematch_text: String) -> void:
	_menu_button.text = back_text
	_back_button.text = back_text
	_rematch_button.text = rematch_text


# ---------- 衝刺鍵 ----------

func _is_hit() -> bool:
	return fighter != null and fighter.can_escape()


func _is_teleporting() -> bool:
	return fighter != null and fighter.state == Fighter.State.TELEPORT


func _on_dash_pressed() -> void:
	if _is_hit():
		_pulse("escape")
		return
	_dash_held = true
	_dash_time = 0.0
	_teleport_timer = 0.0
	_teleport_done = false
	Input.action_press(GameState.action(player_id, "dash"))


func _on_dash_released() -> void:
	if _dash_held:
		_dash_held = false
		Input.action_release(GameState.action(player_id, "dash"))


## 代替玩家按一下某個動作。
func _pulse(action_name: String) -> void:
	var action := GameState.action(player_id, action_name)
	if not _pulses.has(action):
		Input.action_press(action)
	_pulses[action] = PULSE_TIME


func _update_dash_label() -> void:
	var text := DASH_TEXT
	var color := Color.WHITE
	if _is_hit():
		text = ESCAPE_TEXT
		# 氣不夠脫出時顯示得暗一點
		var affordable := fighter.energy >= fighter.escape_cost()
		color = Color(1.0, 0.75, 0.35) if affordable else Color(0.6, 0.6, 0.6)
	elif _dash_held:
		# 按住時逐漸變色,提示快要變成幽步
		var progress := clampf(_dash_time / TELEPORT_HOLD, 0.0, 1.0)
		color = Color.WHITE.lerp(Color(0.45, 0.9, 1.0), progress)
		if progress >= 1.0 and not _teleport_done:
			text = TELEPORT_TEXT
	_dash_label.text = text
	_dash_label.modulate = color


# ---------- 招式一的黑閃光芒 ----------

## 光芒放在按鈕後面、和按鈕同一個位置(不當按鈕的子節點,才不會跟著按鈕的透明度變化)。
func _build_skill_glow() -> void:
	_skill_glow = Node2D.new()
	_skill_glow.visible = false
	add_child(_skill_glow)
	move_child(_skill_glow, 0)
	# 兩圈光暈:內圈紅、外圈黑
	_skill_glow.add_child(_make_ring(_skill_radius + 7.0, 9.0, Color(Fighter.BLACK_FLASH_COLOR, 0.75)))
	_skill_glow.add_child(_make_ring(_skill_radius + 14.0, 4.0, Color(GLOW_DARK, 0.8)))
	# 從按鈕邊緣往外竄的閃電,黑紅交錯
	for i in GLOW_BOLTS:
		var bolt := Line2D.new()
		bolt.width = 3.0
		bolt.default_color = GLOW_DARK if i % 2 == 0 else Fighter.BLACK_FLASH_COLOR
		bolt.joint_mode = Line2D.LINE_JOINT_ROUND
		_skill_glow.add_child(bolt)
		_glow_bolts.append(bolt)


func _make_ring(radius: float, width: float, color: Color) -> Line2D:
	var ring := Line2D.new()
	var points := PackedVector2Array()
	for i in 48:
		points.append(Vector2.from_angle(TAU * i / 48.0) * radius)
	ring.points = points
	ring.closed = true
	ring.width = width
	ring.default_color = color
	ring.joint_mode = Line2D.LINE_JOINT_ROUND
	return ring


func _update_skill_glow(delta: float) -> void:
	var on_second := fighter != null and fighter.skill2_empowered() and _skill2_button != null
	var glowing := on_second or (fighter != null and fighter.skill1_empowered())
	_skill_glow.visible = glowing
	if not glowing:
		return
	# 光芒是照招式一的按鈕大小做的:移到招式二時跟著放大
	_skill_glow.position = (_skill2_button if on_second else _skill_button).position
	_skill_glow.scale = Vector2.ONE * (_skill2_radius / _skill_radius if on_second else 1.0)
	_glow_time += delta
	_skill_glow.modulate.a = GLOW_ALPHA + GLOW_PULSE * sin(_glow_time * 7.0)
	_glow_flicker -= delta
	if _glow_flicker > 0.0:
		return
	_glow_flicker = GLOW_FLICKER
	for bolt in _glow_bolts:
		# 每道閃電:從按鈕邊緣出發,往外折三段
		var angle := randf() * TAU
		var points := PackedVector2Array()
		for step in 4:
			var reach := _skill_radius + 3.0 + step * randf_range(6.0, 10.0)
			points.append(Vector2.from_angle(angle + randf_range(-0.16, 0.16) * step) * reach)
		bolt.points = points


# ---------- 建立按鈕 ----------

func _add_button(spec: Dictionary) -> void:
	var button := TouchScreenButton.new()
	var button_size: Vector2 = spec.size
	var shape_kind: String = spec.shape
	if shape_kind == "circle":
		var circle := CircleShape2D.new()
		circle.radius = button_size.x / 2.0
		button.shape = circle
	else:
		# 三角形的判定範圍用整個長方形,比圖形本身大,比較好按
		var rect := RectangleShape2D.new()
		rect.size = button_size
		button.shape = rect
	var action_name: String = spec.action
	if not action_name.is_empty():
		button.action = GameState.action(player_id, action_name)
	button.passby_press = spec.get("passby", false)
	button.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	add_child(button)

	match shape_kind:
		"circle":
			var points := PackedVector2Array()
			for i in 48:
				points.append(Vector2.from_angle(TAU * i / 48.0) * (button_size.x / 2.0))
			_add_outline_shape(button, points)
		"rect":
			button.add_child(_make_panel(button_size, 14))
		"triangle_left":
			_add_triangle(button, -1.0)
		"triangle_right":
			_add_triangle(button, 1.0)

	var label: Label = null
	if spec.has("text"):
		label = Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.text = spec.text
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", spec.get("font", 26))
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 6)
		label.size = button_size
		label.position = -button_size / 2.0
		button.add_child(label)

	button.modulate.a = IDLE_ALPHA
	button.pressed.connect(func() -> void: button.modulate.a = PRESSED_ALPHA)
	button.released.connect(func() -> void: button.modulate.a = IDLE_ALPHA)
	_buttons.append({"key": spec.key, "node": button, "side": spec.side, "offset": spec.offset})
	if spec.key == "dash":
		_dash_button = button
		_dash_label = label
	elif spec.key == "skill":
		_skill_button = button
		_skill_radius = button_size.x / 2.0
	elif spec.key == "skill2":
		_skill2_button = button
		_skill2_radius = button_size.x / 2.0
	if spec.key in COOLDOWN_KEYS:
		_add_cooldown_count(spec.key, button, label, button_size)


## 招式鍵上的冷卻倒數:一個大大的數字,平常藏著。
func _add_cooldown_count(key: String, button: TouchScreenButton, label: Label, button_size: Vector2) -> void:
	var count := Label.new()
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count.add_theme_font_size_override("font_size", 38)
	count.add_theme_color_override("font_outline_color", Color.BLACK)
	count.add_theme_constant_override("outline_size", 8)
	count.size = button_size
	count.position = -button_size / 2.0
	count.visible = false
	button.add_child(count)
	_cooldown_parts[key] = {"node": button, "label": label, "count": count}


## 冷卻中的招式鍵:整顆反灰,圈內顯示還剩幾秒。
func _update_cooldowns() -> void:
	for key: String in _cooldown_parts:
		var parts: Dictionary = _cooldown_parts[key]
		var left := fighter.skill_cooldown(key) if fighter != null else 0.0
		var cooling := left > 0.0
		var node: TouchScreenButton = parts.node
		var count: Label = parts.count
		node.modulate = Color(COOLDOWN_GREY, node.modulate.a) if cooling else Color(1, 1, 1, node.modulate.a)
		count.visible = cooling
		if parts.label != null:
			(parts.label as Label).visible = not cooling
		if cooling:
			# 字不跟著按鈕變灰,倒數才看得清楚
			count.modulate = Color(1.0 / COOLDOWN_GREY.r, 1.0 / COOLDOWN_GREY.g, 1.0 / COOLDOWN_GREY.b, 1.0 / maxf(node.modulate.a, 0.2))
			count.text = str(ceili(left))


func _make_panel(panel_size: Vector2, corner_radius: int) -> Panel:
	var face := Panel.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = FILL_COLOR
	style.border_color = BORDER_COLOR
	style.set_border_width_all(3)
	style.set_corner_radius_all(corner_radius)
	style.corner_detail = 16
	face.add_theme_stylebox_override("panel", style)
	face.size = panel_size
	face.position = -panel_size / 2.0
	return face


## 方向鍵的三角形。direction 為 -1 時尖端朝左,1 時朝右。
func _add_triangle(button: TouchScreenButton, direction: float) -> void:
	_add_outline_shape(button, PackedVector2Array([
		Vector2(34.0 * direction, 0.0),
		Vector2(-28.0 * direction, -56.0),
		Vector2(-28.0 * direction, 56.0),
	]))


## 半透明填色加白色外框的多邊形(圓形與三角形共用)。
func _add_outline_shape(button: TouchScreenButton, points: PackedVector2Array) -> void:
	var fill := Polygon2D.new()
	fill.polygon = points
	fill.color = FILL_COLOR
	button.add_child(fill)
	var outline := Line2D.new()
	outline.points = points
	outline.closed = true
	outline.width = 3.0
	outline.default_color = BORDER_COLOR
	outline.joint_mode = Line2D.LINE_JOINT_ROUND
	button.add_child(outline)


func _build_menu() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_menu_root = root

	# 計時器下方並排兩個小按鈕:回選角、音效開關
	_menu_button = _make_menu_button("回選角", 18, Vector2(96, 40))
	_menu_button.anchor_left = 0.5
	_menu_button.anchor_right = 0.5
	_menu_button.offset_left = -100
	_menu_button.offset_right = -4
	_menu_button.offset_top = 74
	_menu_button.offset_bottom = 114
	_menu_button.modulate.a = 0.75
	_menu_button.pressed.connect(func() -> void: back_requested.emit())
	root.add_child(_menu_button)

	var sound := _make_menu_button(Sfx.button_text(), 18, Vector2(96, 40))
	sound.anchor_left = 0.5
	sound.anchor_right = 0.5
	sound.offset_left = 4
	sound.offset_right = 100
	sound.offset_top = 74
	sound.offset_bottom = 114
	sound.modulate.a = 0.75
	Sfx.setup_button(sound)
	root.add_child(sound)

	_match_over_box = VBoxContainer.new()
	_match_over_box.add_theme_constant_override("separation", 16)
	_match_over_box.anchor_left = 0.5
	_match_over_box.anchor_right = 0.5
	_match_over_box.anchor_top = 0.5
	_match_over_box.anchor_bottom = 0.5
	_match_over_box.offset_left = -150
	_match_over_box.offset_right = 150
	_match_over_box.offset_top = 70
	_match_over_box.offset_bottom = 230
	_match_over_box.visible = false
	root.add_child(_match_over_box)
	_rematch_button = _make_menu_button("再戰一場", 28, Vector2(300, 72))
	_rematch_button.pressed.connect(func() -> void: rematch_requested.emit())
	_match_over_box.add_child(_rematch_button)
	_back_button = _make_menu_button("回選角", 28, Vector2(300, 72))
	_back_button.pressed.connect(func() -> void: back_requested.emit())
	_match_over_box.add_child(_back_button)


func _make_menu_button(text: String, font_size: int, minimum_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = minimum_size
	button.add_theme_font_size_override("font_size", font_size)
	button.pressed.connect(func() -> void: Sfx.play("ui_confirm"))
	return button


## 依目前畫面大小,把按鈕貼齊安全區的左下與右下角。
func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	var area := GameState.safe_area(get_viewport())  # 左, 上, 右, 下
	GameState.fit_to_safe_area(_menu_root)
	for entry in _buttons:
		var node: TouchScreenButton = entry.node
		var offset: Vector2 = entry.offset + MARGIN
		var x := area.x + offset.x if entry.side == "left" else view.x - area.z - offset.x
		node.position = Vector2(x, view.y - area.w - offset.y)
	_skill_glow.position = _skill_button.position
