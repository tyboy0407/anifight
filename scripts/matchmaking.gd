extends Control
## 牌位模式的配對畫面:選好角色(或在結算按了「再來一場」)之後、開打之前,演一段像線上配對的過場。
## 對手在進來之前就決定好了(GameState.selection / forms / ranked_fight,見 select.gd 的 _start_ranked
## 與 main.gd 的 _ranked_next),這裡只負責演出,分三段:
##   尋找對手(SEARCH):雷達轉、對手那一格快速輪播角色頭像,越轉越慢。可以按「取消」(或 Esc)回選角。
##   配對成功(FOUND):頭像停在真正的對手上,亮出他的暱稱、牌位與打法。從這裡起不能取消。
##   VS:雙方從兩側滑進來,中間砸下「VS」,接著進對戰。點一下畫面或按確認鍵可以直接開打。
## 「這一場進行中」是對戰場景開始時才記的(Ranked.begin_match),所以在這裡取消不算輸。

enum Phase { SEARCH, FOUND, VS, LEAVING }

const SEARCH_TIME_MIN := 1.6   # 尋找對手演多久:每次在這兩個數字之間隨機
const SEARCH_TIME_MAX := 2.4
const FOUND_TIME := 0.5        # 配對成功停多久
const VS_TIME := 1.6           # VS 畫面停多久(含最後轉黑的時間)
const FADE_TIME := 0.2         # VS 的最後這麼久畫面轉黑
const VS_SLAM_DELAY := 0.16    # 進 VS 之後多久「VS」砸下來
const SPIN_FAST := 0.065       # 輪播:一開始多久換一張頭像(不要比 Sfx.MIN_INTERVAL 短,不然滴答聲會漏)
const SPIN_SLOW := 0.22        # 快停下來時多久換一張
const SPIN_DROP := 22.0        # 每換一張,頭像從上面掉下來這麼多像素
const ART_SIZE := Vector2(240, 288)   # 立繪:80x96 的圖放大三倍
const ART_BORDER := 2
const CARD_MARGIN := 12
const RADAR_SIZE := 190.0
const CENTER_MIN := 250.0      # 兩張卡片中間那一欄的寬度範圍(看畫面多寬)
const CENTER_MAX := 380.0
const ROW_GAP := 30
const SIDE_MARGIN := 20.0      # 整排離畫面(安全區)兩側至少留多少
const CANCEL_SIZE := Vector2(210, 62)
const STREAKS := 5             # 背景每一側有幾道斜的光帶
const BACKGROUND := Color(0.1, 0.11, 0.17)
const GOLD := Color(1.0, 0.86, 0.5)
const SPIN_TINT := Color(0.34, 0.39, 0.62)  # 輪播中的頭像壓暗,停下來才亮

var _phase := Phase.SEARCH
var _clock := 0.0            # 目前這一段演了多久
var _time := 0.0             # 進畫面到現在(背景與雷達的動畫用)
var _search_time := 2.0      # 這一次要找多久
var _rating := 0             # 自己的積分
var _foe: Dictionary = {}    # 對手的暱稱、積分、打法(Ranked.foe_profile)
var _accent := Color.WHITE   # 自己牌位的顏色
var _faces: Array[Dictionary] = []   # 輪播用的頭像:{texture, color};不含真正的對手
var _face_at := -1
var _spin_wait := 0.0
var _spin_tween: Tween
var _clash := 0.0            # 背景兩側的顏色有多濃:VS 時拉到 1
var _cards: Array[Dictionary] = []   # 雙方卡片上的各個部分(見 _build_card)
var _safe: Control
var _stage: Control          # 所有內容的外框;畫面震動時整個一起晃
var _row: HBoxContainer
var _center: Control
var _status_label: Label
var _dots_label: Label
var _dots_spacer: Control
var _sub_label: Label
var _search_box: VBoxContainer
var _radar: Radar
var _cancel_button: Button
var _vs_label: Label
var _flash: ColorRect        # 蓋住整個畫面的白光
var _shade: ColorRect        # 最後轉黑用


func _ready() -> void:
	GameState.setup_input()
	Sfx.warm_up()
	if GameState.ranked_fight.is_empty():
		_match_on_the_spot()
	_rating = int(GameState.ranked_fight.get("rating", 0))
	_foe = GameState.ranked_fight.get("foe", {})
	_accent = Ranked.tier_info(_rating).color
	_search_time = randf_range(SEARCH_TIME_MIN, SEARCH_TIME_MAX)
	_collect_faces()
	_build_ui()
	get_viewport().size_changed.connect(_fit)
	_fit()
	_spin()
	# 進場:內容淡入
	_stage.modulate.a = 0.0
	create_tween().tween_property(_stage, "modulate:a", 1.0, 0.18)


## 直接執行這個場景(在編輯器裡按 F6)時沒有人先配好對手:當場配一位,才看得到畫面。
func _match_on_the_spot() -> void:
	GameState.ranked = true
	var state := Ranked.load_state()
	var foe := Ranked.pick_foe(state.last_foe)
	GameState.selection[1] = int(foe[0])
	GameState.forms[1] = int(foe[1])
	GameState.ranked_fight = Ranked.fight_setup(int(state.rating))


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	queue_redraw()
	if _radar.is_visible_in_tree():
		_radar.time = _time
		_radar.queue_redraw()
	match _phase:
		Phase.SEARCH:
			_dots_label.text = ".".repeat(1 + int(_clock / 0.28) % 3)
			_sub_label.text = "已等待 %d 秒" % int(_clock)
			_spin_wait -= delta
			if _spin_wait <= 0.0:
				_spin()
			if _clock >= _search_time:
				_enter_found()
		Phase.FOUND:
			if _clock >= FOUND_TIME:
				_enter_vs()
		Phase.VS:
			if _clock >= VS_TIME:
				_go_fight()


func _input(event: InputEvent) -> void:
	match _phase:
		Phase.SEARCH:
			if event is InputEventKey and event.pressed and not event.echo \
					and event.physical_keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
				get_viewport().set_input_as_handled()
				_cancel()
		Phase.VS:
			if _wants_skip(event):
				get_viewport().set_input_as_handled()
				_go_fight()


## VS 的時候:點一下畫面、按 Enter 或任一位玩家的攻擊鍵,就不等了。
func _wants_skip(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch:
		return event.pressed
	if event.is_action_pressed("ui_accept"):
		return true
	for player_id in [1, 2]:
		if event.is_action_pressed(GameState.action(player_id, "attack")):
			return true
	return false


# ---------- 三段演出 ----------

## 輪播換下一張頭像;越接近找到對手換得越慢。
func _spin() -> void:
	var progress := clampf(_clock / _search_time, 0.0, 1.0)
	var interval := lerpf(SPIN_FAST, SPIN_SLOW, pow(progress, 2.2))
	_spin_wait = interval
	if _faces.is_empty():
		return
	_face_at = (_face_at + 1) % _faces.size()
	var face: Dictionary = _faces[_face_at]
	_show_face(face.texture, face.color)
	var picture: TextureRect = _cards[1].picture
	picture.modulate = SPIN_TINT
	picture.position.y = -SPIN_DROP
	if _spin_tween != null:
		_spin_tween.kill()
	_spin_tween = create_tween()
	_spin_tween.tween_property(picture, "position:y", 0.0, minf(interval * 0.7, 0.09)).set_ease(Tween.EASE_OUT)
	Sfx.play("ui_move")


## 找到了:頭像停在真正的對手上,亮出他的資料;取消按鈕收掉。
func _enter_found() -> void:
	_phase = Phase.FOUND
	_clock = 0.0
	Sfx.play("ui_confirm")
	_cancel_button.disabled = true
	create_tween().tween_property(_cancel_button, "modulate:a", 0.0, 0.15)

	var parts: Dictionary = _cards[1]
	var character_index := GameState.selection[1]
	var info := GameState.form_info(character_index, GameState.forms[1])
	if _spin_tween != null:
		_spin_tween.kill()
	_show_face(_portrait_texture(info), _series_color(character_index))
	var picture: TextureRect = parts.picture
	picture.position.y = 0.0
	picture.modulate = Color.WHITE
	(parts.mystery as Label).visible = false
	_fit_text(parts.tag, str(_foe.get("name", "對手")), 22)
	_fit_text(parts.name, str(info.name), 28)
	for key: String in ["rank", "extra"]:
		create_tween().tween_property(parts[key], "modulate:a", 1.0, 0.2)
	(parts.style as StyleBoxFlat).border_color = GameState.PLAYER_COLORS[1].lightened(0.25)
	# 白光一閃,卡片彈一下
	var flash: ColorRect = parts.flash
	flash.color.a = 0.9
	create_tween().tween_property(flash, "color:a", 0.0, 0.32)
	_punch(parts.card, 1.12, 0.3)

	_status_label.text = "配對成功!"
	_status_label.add_theme_color_override("font_color", GOLD)
	_dots_label.visible = false
	_dots_spacer.visible = false
	_sub_label.text = ""
	_punch(_status_label, 1.3, 0.28)
	_radar.color = GOLD
	create_tween().tween_property(_radar, "locked", 1.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## VS:白光一閃,雙方從兩側滑進來,中間砸下「VS」。
func _enter_vs() -> void:
	_phase = Phase.VS
	_clock = 0.0
	Sfx.play("ui_start")
	_search_box.visible = false
	_sub_label.text = "點一下畫面直接開始" if GameState.touch_enabled else "J / Enter 直接開始"
	_flash.color.a = 0.55
	create_tween().tween_property(_flash, "color:a", 0.0, 0.3)
	create_tween().tween_property(self, "_clash", 1.0, 0.3)
	var from := get_viewport().get_visible_rect().size.x * 0.75
	for side in 2:
		var card: Control = _cards[side].card
		card.scale = Vector2.ONE
		card.position.x = -from if side == 0 else from
		create_tween().tween_property(card, "position:x", 0.0, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_vs_label.visible = true
	_vs_label.modulate.a = 0.0
	_vs_label.pivot_offset = _vs_label.size / 2.0
	_vs_label.scale = Vector2.ONE * 3.4
	var slam := create_tween()
	slam.tween_interval(VS_SLAM_DELAY)
	slam.tween_property(_vs_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slam.parallel().tween_property(_vs_label, "modulate:a", 1.0, 0.08)
	slam.parallel().tween_callback(_on_slam).set_delay(0.1)
	# 最後轉黑,接對戰場景
	create_tween().tween_property(_shade, "color:a", 1.0, FADE_TIME).set_delay(VS_TIME - FADE_TIME)


## 「VS」砸到定位的那一下:重擊聲,整個畫面晃一晃。
func _on_slam() -> void:
	Sfx.play("hit_heavy")
	var shake := create_tween()
	var steps := 6
	for step in steps:
		var strength := 11.0 * (1.0 - float(step) / steps)
		shake.tween_property(_stage, "position", Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength, 0.035)
	shake.tween_property(_stage, "position", Vector2.ZERO, 0.035)


func _go_fight() -> void:
	if _phase == Phase.LEAVING:
		return
	_phase = Phase.LEAVING
	get_tree().change_scene_to_file(GameState.FIGHT_SCENE)


## 還在找的時候取消:回選角畫面(還是牌位模式),這一場當作沒配過。
func _cancel() -> void:
	if _phase != Phase.SEARCH:
		return
	_phase = Phase.LEAVING
	Sfx.play("ui_move")
	GameState.ranked_fight = {}
	get_tree().change_scene_to_file(GameState.SELECT_SCENE)


## 放大一下再彈回原本的大小。
func _punch(control: Control, from_scale: float, time: float) -> void:
	control.pivot_offset = control.size / 2.0
	control.scale = Vector2.ONE * from_scale
	create_tween().tween_property(control, "scale", Vector2.ONE, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 把對手那一格換成這張頭像,底色跟著角色的系列換。
func _show_face(texture: Texture2D, color: Color) -> void:
	var parts: Dictionary = _cards[1]
	(parts.picture as TextureRect).texture = texture
	_tint_art(parts.art_style, color)


# ---------- 背景 ----------

## 背景:左半是自己的顏色、右半是對手的顏色,中間斜斜切開;幾道光帶從中間往兩側飄。VS 時顏色變濃。
func _draw() -> void:
	var view := size
	draw_rect(Rect2(Vector2.ZERO, view), BACKGROUND)
	var middle := view.x / 2.0
	var lean := view.y * 0.16
	var tint := 0.07 + 0.12 * _clash
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(middle + lean, 0), Vector2(middle - lean, view.y), Vector2(0, view.y)]),
			Color(GameState.PLAYER_COLORS[0], tint))
	draw_colored_polygon(PackedVector2Array([Vector2(middle + lean, 0), Vector2(view.x, 0), view, Vector2(middle - lean, view.y)]),
			Color(GameState.PLAYER_COLORS[1], tint))
	var reach := middle + lean + 80.0
	for index in STREAKS:
		var travel := fposmod(_time * 52.0 + index * reach / STREAKS, reach)
		var width := 46.0 + 22.0 * (index % 3)
		var alpha := (0.03 + 0.05 * _clash) * sin(PI * travel / reach)
		for side in 2:
			var x := middle - travel - width if side == 0 else middle + travel
			draw_colored_polygon(PackedVector2Array([Vector2(x + lean, 0), Vector2(x + lean + width, 0),
					Vector2(x - lean + width, view.y), Vector2(x - lean, view.y)]), Color(GameState.PLAYER_COLORS[side].lightened(0.4), alpha))
	draw_line(Vector2(middle + lean, 0), Vector2(middle - lean, view.y), Color(1, 1, 1, 0.08 + 0.42 * _clash), 2.0 + 3.0 * _clash, true)


# ---------- 介面 ----------

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe = _full_rect(Control.new())
	add_child(_safe)
	_stage = _full_rect(Control.new())
	_safe.add_child(_stage)
	var column := VBoxContainer.new()
	_full_rect(column)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	_stage.add_child(column)

	# 最上面:狀態(「尋找對手中」後面的點點會動;前面墊一塊一樣寬的空白,字才不會跟著晃)
	var status_row := HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_theme_constant_override("separation", 2)
	column.add_child(status_row)
	_dots_spacer = Control.new()
	_dots_spacer.custom_minimum_size.x = 44
	_dots_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_child(_dots_spacer)
	_status_label = _label("尋找對手中", 38)
	_status_label.add_theme_color_override("font_color", _accent.lightened(0.45))
	_outline(_status_label, 8)
	status_row.add_child(_status_label)
	_dots_label = _label(".", 38)
	_dots_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dots_label.custom_minimum_size.x = 44
	_dots_label.add_theme_color_override("font_color", _accent.lightened(0.45))
	_outline(_dots_label, 8)
	status_row.add_child(_dots_label)
	_sub_label = _label("已等待 0 秒", 18)
	_sub_label.add_theme_color_override("font_color", Color(0.78, 0.8, 0.86))
	_outline(_sub_label, 6)
	_sub_label.custom_minimum_size.y = _sub_label.get_theme_font("font").get_height(18)
	column.add_child(_sub_label)

	# 中間一排:自己、雷達與取消按鈕(之後換成 VS)、對手
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", ROW_GAP)
	column.add_child(_row)
	_cards.append(_build_card(0))
	_row.add_child(_cards[0].slot)
	_center = Control.new()
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center.custom_minimum_size = Vector2(CENTER_MIN, RADAR_SIZE + CANCEL_SIZE.y + 60.0)
	_row.add_child(_center)
	_cards.append(_build_card(1))
	_row.add_child(_cards[1].slot)
	_fill_player_card()
	_fill_foe_card()
	for parts in _cards:
		_fit_slot(parts.slot, parts.card)
	_build_center()

	_flash = _full_rect(ColorRect.new())
	_flash.color = Color(1, 1, 1, 0)
	add_child(_flash)
	_shade = _full_rect(ColorRect.new())
	_shade.color = Color(0, 0, 0, 0)
	add_child(_shade)
	OrientationNotice.attach_if_touch(self)


## 中間那一欄:雷達、取消按鈕;同一個位置疊著先藏起來的「VS」。
func _build_center() -> void:
	_search_box = VBoxContainer.new()
	_full_rect(_search_box)
	_search_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_search_box.add_theme_constant_override("separation", 22)
	_center.add_child(_search_box)
	_radar = Radar.new()
	_radar.color = _accent
	_radar.custom_minimum_size = Vector2(RADAR_SIZE, RADAR_SIZE)
	_radar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_search_box.add_child(_radar)
	_cancel_button = Button.new()
	_cancel_button.text = "取消"
	_cancel_button.focus_mode = Control.FOCUS_NONE
	_cancel_button.custom_minimum_size = CANCEL_SIZE
	_cancel_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cancel_button.add_theme_font_size_override("font_size", 26)
	var base := Color(0.3, 0.32, 0.42)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = base.lightened(0.12) if state == "hover" else (base.darkened(0.15) if state == "pressed" else base)
		style.set_corner_radius_all(10)
		style.set_border_width_all(2)
		style.border_color = Color(1, 1, 1, 0.18)
		_cancel_button.add_theme_stylebox_override(state, style)
	_cancel_button.pressed.connect(_cancel)
	_search_box.add_child(_cancel_button)
	if not GameState.touch_enabled:
		var hint := _label("Esc 取消", 15)
		hint.modulate = Color(1, 1, 1, 0.55)
		_search_box.add_child(hint)

	_vs_label = _label("VS", 148)
	_full_rect(_vs_label)
	_vs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vs_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.78))
	_vs_label.add_theme_color_override("font_outline_color", Color(0.42, 0.1, 0.16))
	_vs_label.add_theme_constant_override("outline_size", 16)
	_vs_label.rotation = deg_to_rad(-7.0)
	_vs_label.visible = false
	_center.add_child(_vs_label)


## 一方的卡片,由上到下:稱呼(你 / 對手的暱稱)、立繪、角色名字、牌位、最下面一行小字。
## 卡片放在一個固定大小的空位(slot)裡,才能自己左右滑動、放大縮小而不被排版拉回去。
## 回傳卡片上之後會用到的各個部分。
func _build_card(side: int) -> Dictionary:
	var color := GameState.PLAYER_COLORS[side]
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.15, 0.23, 0.96)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(CARD_MARGIN)
	style.set_border_width_all(3)
	style.border_color = Color(color, 0.7)
	card.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)

	var tag := _label("", 22)
	tag.add_theme_color_override("font_color", color.lightened(0.3))
	box.add_child(tag)
	_fit_text(tag, "", 22)

	# 立繪:襯一塊系列顏色的底。圖放在一個不排版的框裡,輪播時才能上下動
	var art := PanelContainer.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.custom_minimum_size = ART_SIZE + Vector2.ONE * ART_BORDER * 2.0
	var art_style := StyleBoxFlat.new()
	art_style.set_corner_radius_all(10)
	art_style.set_border_width_all(ART_BORDER)
	art.add_theme_stylebox_override("panel", art_style)
	box.add_child(art)
	var window := Control.new()
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.clip_contents = true
	art.add_child(window)
	var picture := TextureRect.new()
	_full_rect(picture)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	window.add_child(picture)
	# 對手還沒揭曉時蓋在頭像上的問號(自己那一邊用不到,一直藏著)
	var mystery := _label("?", 190)
	_full_rect(mystery)
	mystery.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mystery.add_theme_color_override("font_color", Color(1, 1, 1, 0.42))
	mystery.visible = false
	window.add_child(mystery)
	var flash := _full_rect(ColorRect.new()) as ColorRect
	flash.color = Color(1, 1, 1, 0)
	window.add_child(flash)

	var name_label := _label("", 28)
	box.add_child(name_label)
	_fit_text(name_label, "", 28)
	var rank := HBoxContainer.new()
	rank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank.alignment = BoxContainer.ALIGNMENT_CENTER
	rank.add_theme_constant_override("separation", 8)
	rank.custom_minimum_size.y = 40
	box.add_child(rank)
	var extra := _label("", 17)
	extra.custom_minimum_size.y = extra.get_theme_font("font").get_height(17)
	box.add_child(extra)

	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.add_child(card)
	# 卡片要進了場景樹才量得出大小(邊框與內距那時才算進去),空位跟著它
	card.minimum_size_changed.connect(_fit_slot.bind(slot, card))
	return {"slot": slot, "card": card, "style": style, "tag": tag, "art_style": art_style, "picture": picture, "mystery": mystery,
			"flash": flash, "name": name_label, "rank": rank, "extra": extra}


## 讓空位和卡片一樣大。
func _fit_slot(slot: Control, card: Control) -> void:
	var needed := card.get_combined_minimum_size()
	slot.custom_minimum_size = needed
	card.size = needed


## 左邊:自己。角色、牌位一開始就亮著;正在連勝的話最下面寫一行。
func _fill_player_card() -> void:
	var parts: Dictionary = _cards[0]
	var character_index := GameState.selection[0]
	var info := GameState.form_info(character_index, GameState.forms[0])
	_fit_text(parts.tag, "你", 22)
	(parts.picture as TextureRect).texture = _portrait_texture(info)
	_tint_art(parts.art_style, _series_color(character_index))
	_fit_text(parts.name, str(info.name), 28)
	_fill_rank(parts.rank, _rating)
	var streak := int(Ranked.load_state().streak)
	var extra: Label = parts.extra
	extra.text = "%d 連勝中" % streak if streak >= 2 else ""
	extra.add_theme_color_override("font_color", GOLD)


## 右邊:對手。牌位與打法先填好但藏著,配對成功才亮出來;在那之前名字是問號,頭像輪播。
func _fill_foe_card() -> void:
	var parts: Dictionary = _cards[1]
	_fit_text(parts.tag, "???", 22)
	_fit_text(parts.name, "? ? ?", 28)
	(parts.mystery as Label).visible = true
	_fill_rank(parts.rank, int(_foe.get("rating", _rating)))
	var extra: Label = parts.extra
	var style_name := str(_foe.get("style_name", ""))
	extra.text = "打法:%s" % style_name if not style_name.is_empty() else ""
	extra.modulate = Color(1, 1, 1, 0.85)
	for key: String in ["rank", "extra"]:
		(parts[key] as Control).modulate.a = 0.0


## 牌位那一列:徽章加上牌位的名字(例如「白銀 II」)。
func _fill_rank(row: HBoxContainer, rating: int) -> void:
	var badge := RankBadge.new(rating, 38.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var rank_label := _label(Ranked.rank_name(rating), 21)
	rank_label.add_theme_color_override("font_color", (Ranked.tier_info(rating).color as Color).lightened(0.2))
	row.add_child(rank_label)


## 畫面大小變了(或一開始):內容縮進安全區,中間那一欄看剩下多寬來決定寬度。
func _fit() -> void:
	GameState.fit_to_safe_area(_safe)
	var area := GameState.safe_area(get_viewport())
	var room := get_viewport().get_visible_rect().size.x - area.x - area.z - SIDE_MARGIN * 2.0
	var cards: float = (_cards[0].slot as Control).custom_minimum_size.x * 2.0
	_center.custom_minimum_size.x = clampf(room - cards - ROW_GAP * 2.0, CENTER_MIN, CENTER_MAX)


## 輪播要用的頭像:所有角色的所有型態,除了這一場真正的對手(他留到最後才出現);順序打亂。
func _collect_faces() -> void:
	for character_index in GameState.CHARACTERS.size():
		for form_index in GameState.form_count(character_index):
			if character_index == GameState.selection[1] and form_index == GameState.forms[1]:
				continue
			var texture := _portrait_texture(GameState.form_info(character_index, form_index))
			if texture != null:
				_faces.append({"texture": texture, "color": _series_color(character_index)})
	_faces.shuffle()


## 角色的立繪(sprites 資料夾裡的 portrait.png);沒有的話拿對戰用的待機第一格頂著。
func _portrait_texture(info: Dictionary) -> Texture2D:
	var folder := str(info.get("sprites", ""))
	var portrait_path := "%s/portrait.png" % folder
	if ResourceLoader.exists(portrait_path):
		return load(portrait_path)
	var loaded := SpriteSheetLoader.load_character(folder)
	if loaded.is_empty():
		return null
	var frames: SpriteFrames = loaded.frames
	return frames.get_frame_texture("idle", 0) if frames.has_animation("idle") else null


## 角色所屬系列的顏色。
func _series_color(character_index: int) -> Color:
	var id := str(GameState.CHARACTERS[character_index].get("series", ""))
	for entry: Dictionary in GameState.SERIES:
		if str(entry.id) == id:
			return entry.color
	return Color(0.55, 0.65, 1.0)


func _tint_art(art_style: StyleBoxFlat, color: Color) -> void:
	art_style.bg_color = color.darkened(0.72)
	art_style.border_color = color.darkened(0.3)


## 把文字放進標籤:太長就把字縮小到放得進立繪的寬度。高度固定,換文字時卡片不會跟著變高變矮。
func _fit_text(label: Label, text: String, font_size: int) -> void:
	var font := label.get_theme_font("font")
	var fitted := font_size
	while fitted > 14 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > ART_SIZE.x:
		fitted -= 1
	label.text = text
	label.add_theme_font_size_override("font_size", fitted)
	label.custom_minimum_size.y = font.get_height(font_size)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## 字的外面描一圈背景色:背景中間那條斜線從字後面穿過去時才看得清楚。
func _outline(label: Label, width: int) -> void:
	label.add_theme_color_override("font_outline_color", BACKGROUND)
	label.add_theme_constant_override("outline_size", width)


func _full_rect(control: Control) -> Control:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## 中間的雷達:同心圓、一圈一圈往外擴的波紋、繞著轉的掃描線,掃過的地方亮起幾個光點。
## 找到對手之後(locked 拉到 1)掃描線停下,換成一個勾。
class Radar extends Control:
	const BLIPS: Array[Vector2] = [Vector2(0.6, 0.55), Vector2(2.1, 0.8), Vector2(3.4, 0.4), Vector2(4.4, 0.72), Vector2(5.5, 0.3)]  # 光點:角度、離圓心多遠
	const SWEEP_SPEED := 4.2     # 掃描線每秒轉多少弧度
	const SWEEP_TAIL := 1.5      # 掃描線後面拖多長的殘影(弧度)
	const SWEEP_STEPS := 24

	var color := Color.WHITE
	var time := 0.0
	var locked := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var center := size / 2.0
		var radius := minf(size.x, size.y) / 2.0 - 4.0
		var found := clampf(locked, 0.0, 1.0)
		draw_circle(center, radius, Color(color, 0.07 + 0.1 * found))
		for ring in 3:
			var outer := ring == 2
			draw_arc(center, radius * (ring + 1) / 3.0, 0.0, TAU, 64, Color(color, 0.75 if outer else 0.26), 3.0 if outer else 1.5, true)
		draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), Color(color, 0.14), 1.0)
		draw_line(center - Vector2(0, radius), center + Vector2(0, radius), Color(color, 0.14), 1.0)
		for wave in 2:
			var spread := fposmod(time * 0.75 + wave * 0.5, 1.0)
			draw_arc(center, radius * spread, 0.0, TAU, 64, Color(color, (1.0 - spread) * 0.55 * (1.0 - found)), 2.5, true)
		if found > 0.0:
			# 勾:從圓心放大出來
			var tick := PackedVector2Array([Vector2(-0.4, 0.02), Vector2(-0.12, 0.3), Vector2(0.42, -0.28)])
			for index in tick.size():
				tick[index] = center + tick[index] * radius * locked
			draw_polyline(tick, Color(color.lightened(0.3), found), 12.0 * found, true)
			return
		var angle := time * SWEEP_SPEED
		var step := SWEEP_TAIL / SWEEP_STEPS
		for index in SWEEP_STEPS:
			var from := angle - index * step
			var fade := 1.0 - float(index) / SWEEP_STEPS
			draw_colored_polygon(PackedVector2Array([center, center + Vector2.from_angle(from) * radius,
					center + Vector2.from_angle(from - step) * radius]), Color(color, 0.4 * fade * fade))
		draw_line(center, center + Vector2.from_angle(angle) * radius, Color(color.lightened(0.5), 0.95), 2.5, true)
		for blip in BLIPS:
			# 掃描線剛掃過最亮,之後慢慢暗掉
			var behind := fposmod(angle - blip.x, TAU)
			var glow := maxf(1.0 - behind / (TAU * 0.7), 0.0)
			if glow > 0.0:
				draw_circle(center + Vector2.from_angle(blip.x) * radius * blip.y, 3.0 + 2.5 * glow, Color(color.lightened(0.55), glow))
