class_name TouchControls
extends CanvasLayer
## 對戰畫面的觸控按鈕。按鈕直接按下 / 放開對應玩家的輸入動作,
## 所以角色與電腦對手的程式都不用知道現在是鍵盤還是觸控。
##
## 左下:圓形的搖桿,上下左右(含斜向)走動。場地有縱深:往上推是往裡走,往下推是往外走。
## 右下:大圓的普攻,周圍是招式一、招式二、大招(超必殺)、跳。
##       挨打、可以脫出的時候,右下角會多出一顆「脫出」。倒地時按跳或普攻可以快一點起身。
##       會換武器的角色(成振宇)在跳的下方多一顆「切換」,上面寫著現在拿的武器;挨打時讓位給「脫出」。
## 上方:回選角。整場結束時在畫面中央顯示「再戰一場 / 回選角」。

signal rematch_requested
signal back_requested

const MARGIN := Vector2(24, 22)  # 離安全區邊緣的距離;瀏海與圓角由安全區處理
const IDLE_ALPHA := 0.45
const PRESSED_ALPHA := 0.95
const FILL_COLOR := Color(0.9, 0.92, 1.0, 0.28)
const BORDER_COLOR := Color(1, 1, 1, 0.8)
const ESCAPE_TEXT := "脫出"
# 搖桿:底座的中心離左下角多遠、底座與握把的大小
const STICK_OFFSET := Vector2(150, 150)
const STICK_RADIUS := 92.0        # 底座的半徑
const STICK_KNOB := 38.0          # 握把的半徑
const STICK_TRAVEL := 60.0        # 握把最多離中心多遠
const STICK_CATCH := 190.0        # 手指落在離中心這麼近以內,就算按在搖桿上
const STICK_DEAD := 20.0          # 推不到這麼遠不算有方向
const STICK_AXIS := 0.38          # 方向的分量超過這個比例才算那一軸有推(大約 22 度以內只算單一方向)
const STICK_ACTIONS: Array[String] = ["left", "right", "up", "down"]
# 招式一變成強化版時,按鈕周圍淡淡的黑閃光芒
const GLOW_ALPHA := 0.5            # 光芒的平均不透明度(淡淡的)
const GLOW_PULSE := 0.18           # 明暗起伏的幅度
const GLOW_FLICKER := 0.09         # 閃電每隔多久換一次形狀
const GLOW_BOLTS := 6
const GLOW_DARK := Color(0.05, 0.02, 0.04)
const COOLDOWN_KEYS: Array[String] = ["skill", "skill2", "super", "swap"]
const COOLDOWN_GREY := Color(0.38, 0.38, 0.42)   # 冷卻中按鈕的顏色

## 按鈕配置。offset 是按鈕中心離「所在那一側的下方角落」的距離;size 是直徑或寬高。
const LAYOUT := [
	{"key": "attack", "action": "attack", "shape": "circle", "side": "right", "offset": Vector2(181, 105), "size": Vector2(156, 156), "text": "普攻", "font": 34},
	{"key": "skill", "action": "skill", "shape": "circle", "side": "right", "offset": Vector2(368, 82), "size": Vector2(88, 88), "text": "招式一", "font": 20},
	{"key": "skill2", "action": "skill2", "shape": "circle", "side": "right", "offset": Vector2(319, 224), "size": Vector2(88, 88), "text": "招式二", "font": 20},
	{"key": "super", "action": "super", "shape": "circle", "side": "right", "offset": Vector2(156, 286), "size": Vector2(88, 88), "text": "大招", "font": 20},
	{"key": "jump", "action": "jump", "shape": "circle", "side": "right", "offset": Vector2(48, 186), "size": Vector2(92, 92), "text": "跳", "font": 24},
	# 脫出:平常藏著,挨打、可以脫出的時候才出現
	{"key": "escape", "action": "escape", "shape": "circle", "side": "right", "offset": Vector2(49, 60), "size": Vector2(86, 86), "text": ESCAPE_TEXT, "font": 22},
	# 切換武器:只有會換武器的角色才有,和脫出同一個位置(跳的下方)
	{"key": "swap", "action": "swap", "shape": "circle", "side": "right", "offset": Vector2(49, 60), "size": Vector2(86, 86), "text": "切換", "font": 17},
]

## 要操作的玩家編號
var player_id: int = 1
## 被操作的角色。用來判斷是否正在受擊、招式的冷卻。
var fighter: Fighter

var _buttons: Array[Dictionary] = []  # {key, node, side, offset}
var _escape_button: TouchScreenButton
var _escape_label: Label
var _swap_button: TouchScreenButton
var _swap_label: Label
var _stick: Node2D            # 搖桿的底座(位置就是中心)
var _stick_knob: Node2D
var _stick_finger := -1       # 按在搖桿上的是第幾根手指;-1 = 沒有
var _stick_held: Dictionary = {}  # 搖桿現在按著的方向動作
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
	_build_stick()
	for spec: Dictionary in LAYOUT:
		_add_button(spec)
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
	_release_stick()


func _process(delta: float) -> void:
	_update_escape_button()
	_update_swap_button()
	_update_skill_glow(delta)
	_update_cooldowns()


# ---------- 搖桿 ----------

func _build_stick() -> void:
	_stick = Node2D.new()
	_stick.modulate.a = IDLE_ALPHA
	add_child(_stick)
	var base := PackedVector2Array()
	var knob := PackedVector2Array()
	for i in 48:
		base.append(Vector2.from_angle(TAU * i / 48.0) * STICK_RADIUS)
		knob.append(Vector2.from_angle(TAU * i / 48.0) * STICK_KNOB)
	_add_outline_shape(_stick, base)
	# 四個方向的小箭頭,讓人一眼看出可以上下左右推
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var arrow := Polygon2D.new()
		var tip := direction * (STICK_RADIUS - 12.0)
		var side := direction.orthogonal() * 9.0
		arrow.polygon = PackedVector2Array([tip, tip - direction * 13.0 + side, tip - direction * 13.0 - side])
		arrow.color = Color(BORDER_COLOR, 0.55)
		_stick.add_child(arrow)
	_stick_knob = Node2D.new()
	_stick.add_child(_stick_knob)
	_add_outline_shape(_stick_knob, knob)


## 手指按在搖桿上、拖動、放開。搖桿只認第一根按上來的手指,其他手指照常按右邊的按鈕。
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _stick_finger < 0 and touch.position.distance_to(_stick.position) <= STICK_CATCH:
				_stick_finger = touch.index
				_push_stick(touch.position)
		elif touch.index == _stick_finger:
			_release_stick()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _stick_finger:
			_push_stick(drag.position)


## 手指在 at(畫面座標):握把跟過去,並依方向按住上下左右(八個方向)。
func _push_stick(at: Vector2) -> void:
	var offset := at - _stick.position
	_stick_knob.position = offset.limit_length(STICK_TRAVEL)
	_stick.modulate.a = PRESSED_ALPHA
	var want: Dictionary = {}
	if offset.length() >= STICK_DEAD:
		var direction := offset.normalized()
		if direction.x <= -STICK_AXIS:
			want["left"] = true
		elif direction.x >= STICK_AXIS:
			want["right"] = true
		if direction.y <= -STICK_AXIS:
			want["up"] = true
		elif direction.y >= STICK_AXIS:
			want["down"] = true
	for action_name in STICK_ACTIONS:
		var action := GameState.action(player_id, action_name)
		if want.has(action_name) and not _stick_held.has(action_name):
			_stick_held[action_name] = true
			Input.action_press(action)
		elif not want.has(action_name) and _stick_held.has(action_name):
			_stick_held.erase(action_name)
			Input.action_release(action)


func _release_stick() -> void:
	_stick_finger = -1
	for action_name: String in _stick_held.keys():
		Input.action_release(GameState.action(player_id, action_name))
	_stick_held.clear()
	if _stick != null:
		_stick_knob.position = Vector2.ZERO
		_stick.modulate.a = IDLE_ALPHA


func set_match_over(is_over: bool) -> void:
	_match_over_box.visible = is_over
	_menu_button.visible = not is_over


## 換掉按鈕上的字(故事模式用):離開對戰的按鈕、打完後「再打一次」的按鈕。
func set_labels(back_text: String, rematch_text: String) -> void:
	_menu_button.text = back_text
	_back_button.text = back_text
	_rematch_button.text = rematch_text


# ---------- 脫出鍵 ----------

## 只有挨打、可以脫出的時候才出現;氣不夠脫出時顯示得暗一點。
func _update_escape_button() -> void:
	var usable := fighter != null and fighter.can_escape()
	_escape_button.visible = usable
	if usable:
		var affordable := fighter.energy >= fighter.escape_cost()
		_escape_label.modulate = Color(1.0, 0.75, 0.35) if affordable else Color(0.6, 0.6, 0.6)


## 切換武器的按鈕:角色有武器可以換才出現,上面寫著現在拿的是哪一把;「脫出」出現的時候先讓位。
func _update_swap_button() -> void:
	var info: Dictionary = fighter.swap_info() if fighter != null else {}
	_swap_button.visible = not info.is_empty() and not _escape_button.visible
	if _swap_button.visible:
		_swap_label.text = str(info.get("text", "切換"))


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
	if spec.key == "escape":
		_escape_button = button
		_escape_label = label
		button.visible = false
	elif spec.key == "swap":
		_swap_button = button
		_swap_label = label
		button.visible = false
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


## 半透明填色加白色外框的多邊形(按鈕與搖桿共用)。
func _add_outline_shape(button: Node2D, points: PackedVector2Array) -> void:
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
	_release_stick()  # 畫面大小變了:搖桿換位置,手指要重新按
	_stick.position = Vector2(area.x + MARGIN.x + STICK_OFFSET.x, view.y - area.w - MARGIN.y - STICK_OFFSET.y)
