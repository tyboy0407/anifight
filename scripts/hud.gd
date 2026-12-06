class_name FightHUD
extends CanvasLayer
## 對戰介面:雙方血條、勝場、倒數計時、中央訊息。全部用程式建立。

const ENERGY_PER_SEGMENT := 100
const ENERGY_SEGMENT_WIDTH := 96.0
const ENERGY_SEGMENT_GAP := 6.0
## 一側所有氣量格的總寬度上限;格數多的角色每格會變窄,不超出血條。
const ENERGY_ROW_WIDTH := 466.0
## 角色專屬計量條:畫在血條正下方,氣量格和名字往下讓出這麼多。
const METER_TOP := 60.0
const METER_HEIGHT := 9.0
const METER_WIDTH := 300.0
const METER_SPACE := 15.0
## 一顆一顆的計量(夏油傑的咒靈球):info 帶 "orbs" 時不畫長條,改成排一列球。
const ORB_SCALE := 2.0     # 球的圖放大幾倍(圖上直徑 16 像素)
const ORB_STEP := 36.0     # 相鄰兩顆球的間距
const ORB_ROW := 32.0      # 這一列的高度
const ORB_SPACE := 34.0    # 血條下面的東西往下讓多少

var _bars: Array[ProgressBar] = []
var _energy_bars: Array = [[], []]
var _meters: Array = [null, null]        # 角色專屬計量條(例如大蛇之力);沒有的那一側是 null
var _meter_labels: Array = [null, null]
var _meter_shift: Array[float] = [0.0, 0.0]  # 有計量條的那一側,氣量格與名字往下讓出的高度
var _orb_rows: Array = [null, null]      # 用球顯示計量的那一側:裝著整列球的節點
var _orbs: Array = [[], []]              # 每一側的球(AnimatedSprite2D),從畫面外側往中央排
var _orb_counts: Array[int] = [-1, -1]   # 上次顯示幾顆(用來判斷剛多一顆還是剛用掉)
var _orb_sheets: Dictionary = {}         # 圖檔資料夾 -> SpriteSheetLoader 載入的結果
var _root: Control
var _win_labels: Array[Label] = []
var _combo_labels: Array[Label] = []
var _combo_tweens: Array = [null, null]
var _mode_label: Label
var _notice_label: Label
var _hint_label: Label
var _names: Array[String] = ["", ""]
var _wins: Array[int] = [0, 0]
var _timer_label: Label
var _message_label: Label
var _message_token := 0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_root = root
	# 手機上讓整個介面避開瀏海與圓角
	get_viewport().size_changed.connect(func() -> void: GameState.fit_to_safe_area(_root))
	GameState.fit_to_safe_area(_root)

	_bars = [
		_make_bar(root, true, Color(0.95, 0.4, 0.35)),
		_make_bar(root, false, Color(0.35, 0.6, 0.95)),
	]
	_win_labels = [_make_win_label(root, true), _make_win_label(root, false)]

	for side in 2:
		var combo := _make_label(root, 34, HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
		combo.anchor_left = 0.0 if side == 0 else 0.5
		combo.anchor_right = 0.5 if side == 0 else 1.0
		combo.offset_left = 40
		combo.offset_right = -40
		combo.offset_top = 130
		combo.offset_bottom = 220
		combo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		combo.modulate.a = 0.0
		_combo_labels.append(combo)

	_mode_label = _make_label(root, 14, HORIZONTAL_ALIGNMENT_RIGHT)
	_mode_label.anchor_left = 0.5
	_mode_label.anchor_right = 1.0
	_mode_label.offset_left = 70
	_mode_label.offset_right = -40
	_mode_label.offset_top = 104
	_mode_label.offset_bottom = 124
	_mode_label.modulate = Color(1, 1, 1, 0.75)

	_timer_label = _make_label(root, 36, HORIZONTAL_ALIGNMENT_CENTER)
	_timer_label.anchor_left = 0.5
	_timer_label.anchor_right = 0.5
	_timer_label.offset_left = -50
	_timer_label.offset_right = 50
	_timer_label.offset_top = 18
	_timer_label.offset_bottom = 68

	_message_label = _make_label(root, 64, HORIZONTAL_ALIGNMENT_CENTER)
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message_label.visible = false

	_hint_label = _make_label(root, 14, HORIZONTAL_ALIGNMENT_CENTER)
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.anchor_right = 1.0
	# 貼著畫面底:場地有縱深之後,角色最外面可以站到離畫面底不遠的地方,提示再高就會蓋到腳
	_hint_label.offset_top = -44
	_hint_label.offset_bottom = -2
	_hint_label.modulate = Color(1, 1, 1, 0.75)


func set_health(player_index: int, current: int, maximum: int) -> void:
	_bars[player_index].max_value = maximum
	_bars[player_index].value = current


## 氣量以每格 100 分段顯示;滿格的段落會變亮。
func set_energy(player_index: int, current: int, maximum: int) -> void:
	@warning_ignore("integer_division")
	var segments := maximum / ENERGY_PER_SEGMENT  # 沒有氣格的角色是 0:不顯示氣量格
	if _energy_bars[player_index].size() != segments:
		# 氣量上限因角色而異,格數不同時重建這一側的氣量格
		for old: ProgressBar in _energy_bars[player_index]:
			old.queue_free()
		_energy_bars[player_index] = []
		for segment in segments:
			_energy_bars[player_index].append(_make_energy_segment(_root, player_index == 0, segment, segments))
	for segment in segments:
		var bar: ProgressBar = _energy_bars[player_index][segment]
		bar.value = clampi(current - segment * ENERGY_PER_SEGMENT, 0, ENERGY_PER_SEGMENT)
		bar.modulate = Color.WHITE if bar.value >= ENERGY_PER_SEGMENT else Color(1, 1, 1, 0.55)


## 角色專屬的計量條(例如大蛇之力),畫在血條正下方。info 是 {"name", "color"};
## 另外可以有 "segments"(分成幾層,層與層之間畫分隔線)、"text"(取代名稱顯示的文字)
## 和 "full_text"(滿的時候顯示的文字,沒有就是名稱後面加 MAX)。
## 帶 "orbs" 的話改用一顆顆球顯示(見 _set_orbs)。
## 第一次呼叫時才建立,並把這一側的氣量格、名字往下挪。滿了會變亮並閃爍。
func set_meter(player_index: int, info: Dictionary, ratio: float, full: bool) -> void:
	if info.is_empty():
		return
	if info.has("orbs") and _set_orbs(player_index, info, full):
		return
	if _meters[player_index] == null:
		_build_meter(player_index, info)
	var bar: ProgressBar = _meters[player_index]
	bar.value = clampf(ratio, 0.0, 1.0)
	var label: Label = _meter_labels[player_index]
	var text := str(info.get("text", info.name))
	label.text = str(info.get("full_text", "%s MAX" % text)) if full else text
	var glow := 1.25 + 0.35 * sin(Time.get_ticks_msec() / 90.0)
	bar.modulate = Color(glow, glow, glow) if full else Color(1, 1, 1, 0.8)
	label.modulate = Color(1, 1, 1, 1.0 if full else 0.7)


func _build_meter(player_index: int, info: Dictionary) -> void:
	var left := player_index == 0
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.max_value = 1.0
	bar.step = 0.0
	if left:
		bar.offset_left = 40
		bar.offset_right = 40 + METER_WIDTH
	else:
		bar.anchor_left = 1.0
		bar.anchor_right = 1.0
		bar.offset_left = -40 - METER_WIDTH
		bar.offset_right = -40
		bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	bar.offset_top = METER_TOP
	bar.offset_bottom = METER_TOP + METER_HEIGHT
	var fill := StyleBoxFlat.new()
	fill.bg_color = info.color
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.1, 0.1, 0.12, 0.85)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", background)
	_root.add_child(bar)
	_meters[player_index] = bar
	# 分成好幾層的計量條:層與層之間畫一道分隔線
	var segments: int = info.get("segments", 1)
	for index in range(1, segments):
		var divider := ColorRect.new()
		divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
		divider.color = Color(0.04, 0.04, 0.06)
		divider.size = Vector2(3, METER_HEIGHT)
		divider.position = Vector2(METER_WIDTH * index / segments - 1.5, 0)
		bar.add_child(divider)
	# 名稱寫在計量條內側的旁邊
	var label := _make_label(_root, 12, HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT)
	label.add_theme_color_override("font_color", (info.color as Color).lightened(0.45))
	label.add_theme_constant_override("outline_size", 4)
	if left:
		label.offset_left = 40 + METER_WIDTH + 8
		label.offset_right = 40 + METER_WIDTH + 150
	else:
		label.anchor_left = 1.0
		label.anchor_right = 1.0
		label.offset_left = -40 - METER_WIDTH - 150
		label.offset_right = -40 - METER_WIDTH - 8
	label.offset_top = METER_TOP - 5
	label.offset_bottom = METER_TOP + METER_HEIGHT + 5
	_meter_labels[player_index] = label
	_make_room(player_index, METER_SPACE)


## 這一側原本排在血條下面的東西(氣量格、名字、模式說明)往下讓出 space 這麼高。
func _make_room(player_index: int, space: float) -> void:
	_meter_shift[player_index] = space
	var moved: Array[Control] = [_win_labels[player_index]]
	for segment: ProgressBar in _energy_bars[player_index]:
		moved.append(segment)
	if player_index == 1:
		moved.append(_mode_label)
	for control in moved:
		control.offset_top += space
		control.offset_bottom += space
	# 連段數原本就離得比較遠:只補上比一般計量條多讓出來的部分
	var extra := maxf(space - METER_SPACE, 0.0)
	_combo_labels[player_index].offset_top += extra
	_combo_labels[player_index].offset_bottom += extra


## 用一顆顆球顯示的計量。info.orbs 是 {"dir", "full", "empty"}(圖檔資料夾、有球與空位的動畫名稱),
## 另外有 "count"(現在幾顆)、"max"(最多幾顆)、"progress"(下一顆凝聚到哪裡,0 到 1)。
## 圖檔載不到時回傳 false,由呼叫的人改畫一般的長條。
func _set_orbs(player_index: int, info: Dictionary, full: bool) -> bool:
	var spec: Dictionary = info.orbs
	if not _orb_sheets.has(spec.dir):
		_orb_sheets[spec.dir] = SpriteSheetLoader.load_character(spec.dir)
	var sheet: Dictionary = _orb_sheets[spec.dir]
	if sheet.is_empty() or not sheet.frames.has_animation(spec.full):
		return false
	if _orb_rows[player_index] == null:
		_build_orbs(player_index, info, sheet)
	var count: int = info.get("count", 0)
	var progress: float = info.get("progress", 0.0)
	var before := _orb_counts[player_index]
	_orb_counts[player_index] = count
	var orbs: Array = _orbs[player_index]
	for index in orbs.size():
		var orb: AnimatedSprite2D = orbs[index]
		if index < count:
			orb.visible = true
			orb.scale = Vector2.ONE * ORB_SCALE
			orb.modulate = Color(1.2, 1.2, 1.2) if full else Color.WHITE
			if before >= 0 and index >= before:
				_orb_puff(player_index, orb.position, sheet, spec.full, true)   # 剛凝成一顆
		else:
			if index < before:
				_orb_puff(player_index, orb.position, sheet, spec.full, false)  # 剛用掉
			# 下一顆正在凝聚:在空位裡由小變大,還沒成形所以半透明
			orb.visible = index == count and progress > 0.02
			orb.scale = Vector2.ONE * ORB_SCALE * lerpf(0.3, 0.8, progress)
			orb.modulate = Color(1, 1, 1, lerpf(0.3, 0.65, progress))
	var label: Label = _meter_labels[player_index]
	var text := str(info.get("text", info.name))
	label.text = "%s MAX" % text if full else text
	label.modulate = Color(1, 1, 1, 1.0 if full else 0.8)
	return true


func _build_orbs(player_index: int, info: Dictionary, sheet: Dictionary) -> void:
	var left := player_index == 0
	var side := 1.0 if left else -1.0
	# 一個沒有大小的節點釘在血條外側的下方,球都用它的座標排
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.anchor_left = 0.0 if left else 1.0
	row.anchor_right = row.anchor_left
	row.offset_left = 40.0 * side
	row.offset_right = row.offset_left
	row.offset_top = METER_TOP
	row.offset_bottom = METER_TOP
	_root.add_child(row)
	_orb_rows[player_index] = row
	var spec: Dictionary = info.orbs
	var maximum: int = info.get("max", 1)
	for index in maximum:
		var at := Vector2(side * (index + 0.5) * ORB_STEP, ORB_ROW / 2.0)
		if sheet.frames.has_animation(spec.get("empty", "")):
			var socket := _orb_sprite(sheet, spec.empty)
			socket.position = at
			row.add_child(socket)
		var orb := _orb_sprite(sheet, spec.full)
		orb.position = at
		# 每顆球的紋路錯開,不要整排一起轉
		orb.frame = (index * 5) % sheet.frames.get_frame_count(spec.full)
		row.add_child(orb)
		_orbs[player_index].append(orb)
	# 顆數寫在最後一顆球的旁邊
	var label := _make_label(_root, 14, HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT)
	label.add_theme_color_override("font_color", (info.color as Color).lightened(0.45))
	label.add_theme_constant_override("outline_size", 4)
	var near := 40.0 + maximum * ORB_STEP + 6.0
	if left:
		label.offset_left = near
		label.offset_right = near + 150
	else:
		label.anchor_left = 1.0
		label.anchor_right = 1.0
		label.offset_left = -near - 150
		label.offset_right = -near
	label.offset_top = METER_TOP + ORB_ROW / 2.0 - 11
	label.offset_bottom = METER_TOP + ORB_ROW / 2.0 + 11
	_meter_labels[player_index] = label
	_make_room(player_index, ORB_SPACE)


func _orb_sprite(sheet: Dictionary, animation: String) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = sheet.frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * ORB_SCALE
	sprite.play(animation)
	return sprite


## 球數變動時的一下:多一顆是一圈往外散開的殘影,用掉一顆是球縮成一點消失。
func _orb_puff(player_index: int, at: Vector2, sheet: Dictionary, animation: String, gained: bool) -> void:
	var ghost := _orb_sprite(sheet, animation)
	ghost.position = at
	ghost.modulate.a = 0.85
	(_orb_rows[player_index] as Control).add_child(ghost)
	var tween := create_tween().set_parallel()
	tween.tween_property(ghost, "scale", Vector2.ONE * ORB_SCALE * (1.9 if gained else 0.15), 0.32).set_ease(Tween.EASE_OUT)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.32)
	tween.chain().tween_callback(ghost.queue_free)


## 顯示攻擊方的連段數與累計傷害。兩段以上才顯示;連段結束後淡出。
func set_combo(attacker_index: int, hits: int, damage: int) -> void:
	var label := _combo_labels[attacker_index]
	var tween: Tween = _combo_tweens[attacker_index]
	if hits >= 2:
		if tween != null:
			tween.kill()
			_combo_tweens[attacker_index] = null
		label.text = "%d HITS\n%d DMG" % [hits, damage]
		label.modulate.a = 1.0
	elif hits == 0 and label.modulate.a > 0.0 and tween == null:
		tween = create_tween()
		tween.tween_interval(0.6)
		tween.tween_property(label, "modulate:a", 0.0, 0.4)
		tween.tween_callback(func() -> void: _combo_tweens[attacker_index] = null)
		_combo_tweens[attacker_index] = tween


func set_p2_mode(text: String) -> void:
	_mode_label.text = text


## 畫面中央偏上的一行小提示(例如連線對戰時的「等待對手」);空字串就是不顯示。
func set_notice(text: String) -> void:
	if _notice_label == null:
		_notice_label = _make_label(_root, 26, HORIZONTAL_ALIGNMENT_CENTER)
		_notice_label.anchor_right = 1.0
		_notice_label.offset_top = 150
		_notice_label.offset_bottom = 190
		_notice_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	_notice_label.text = text


func set_hint(text: String) -> void:
	_hint_label.text = text


func set_names(p1_name: String, p2_name: String) -> void:
	_names = [p1_name, p2_name]
	_refresh_win_labels()


func set_wins(p1_wins: int, p2_wins: int) -> void:
	_wins = [p1_wins, p2_wins]
	_refresh_win_labels()


func _refresh_win_labels() -> void:
	# 連線對戰時標出哪一邊是自己
	var tags := ["P1", "P2"]
	if GameState.net_active():
		tags[GameState.local_player()] = "你"
		tags[1 - GameState.local_player()] = "對手"
	_win_labels[0].text = "%s %s   勝 %d" % [tags[0], _names[0], _wins[0]]
	_win_labels[1].text = "勝 %d   %s %s" % [_wins[1], _names[1], tags[1]]


func set_time(seconds_left: float) -> void:
	_timer_label.text = str(ceili(maxf(seconds_left, 0.0)))


## duration 為 0 時訊息會一直顯示,直到下一次呼叫。
func show_message(text: String, duration: float = 0.0) -> void:
	_message_token += 1
	_message_label.text = text
	_message_label.visible = true
	if duration > 0.0:
		var token := _message_token
		await get_tree().create_timer(duration).timeout
		if token == _message_token:
			_message_label.visible = false


func _make_bar(root: Control, left: bool, fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.anchor_left = 0.0 if left else 0.5
	bar.anchor_right = 0.5 if left else 1.0
	bar.offset_left = 40 if left else 70
	bar.offset_right = -70 if left else -40
	bar.offset_top = 28
	bar.offset_bottom = 56
	# 兩邊血條都從外側往中央扣。
	bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN if left else ProgressBar.FILL_BEGIN_TO_END
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.1, 0.1, 0.12, 0.85)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", background)
	root.add_child(bar)
	return bar


## 氣量格從畫面外側往中央排列。
func _make_energy_segment(root: Control, left: bool, segment: int, segment_count: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.max_value = ENERGY_PER_SEGMENT
	var fitted := (ENERGY_ROW_WIDTH - ENERGY_SEGMENT_GAP * (segment_count - 1)) / segment_count
	var width := minf(ENERGY_SEGMENT_WIDTH, fitted)
	var start := 40.0 + segment * (width + ENERGY_SEGMENT_GAP)
	if left:
		bar.offset_left = start
		bar.offset_right = start + width
	else:
		bar.anchor_left = 1.0
		bar.anchor_right = 1.0
		bar.offset_left = -start - width
		bar.offset_right = -start
		bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	var shift := _meter_shift[0 if left else 1]
	bar.offset_top = 62 + shift
	bar.offset_bottom = 74 + shift
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.85, 0.25)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.1, 0.1, 0.12, 0.85)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", background)
	root.add_child(bar)
	return bar


func _make_win_label(root: Control, left: bool) -> Label:
	var label := _make_label(root, 18, HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT)
	label.anchor_left = 0.0 if left else 0.5
	label.anchor_right = 0.5 if left else 1.0
	label.offset_left = 40 if left else 70
	label.offset_right = -70 if left else -40
	label.offset_top = 78
	label.offset_bottom = 104
	return label


func _make_label(root: Control, font_size: int, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	root.add_child(label)
	return label
