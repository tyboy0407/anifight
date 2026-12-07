class_name RankPanel
extends CanvasLayer
## 牌位賽打完之後蓋在對戰畫面上的結算:勝負、這一場加減幾分、現在的牌位與進度,以及接下來要做什麼。
## 鍵盤用 Enter(或 J)再來一場、Esc 換角色;也可以直接點按鈕。

signal next_requested
signal select_requested
signal menu_requested

const WIN_COLOR := Color(0.6, 0.95, 0.66)
const LOSE_COLOR := Color(1.0, 0.55, 0.55)

var _root: Control
var _bar: ProgressBar


func _init() -> void:
	layer = 20


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	get_viewport().size_changed.connect(func() -> void: GameState.fit_to_safe_area(_root))
	GameState.fit_to_safe_area(_root)


## summary 是 Ranked.apply_result 回傳的結算;note 是額外的一行說明(例如「中途認輸」),沒有就給空字串。
## lessons 是電腦這一場學到的東西(CpuBrain.end_match 回傳的幾句話),列在最下面。
func show_result(summary: Dictionary, note: String = "", lessons: Array[String] = []) -> void:
	for child in _root.get_children():
		child.queue_free()
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.03, 0.04, 0.08, 0.72)
	_root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.15, 0.23)
	style.border_color = (Ranked.tier_info(int(summary.after)).color as Color).darkened(0.1)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size.x = 560
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var won: bool = summary.won
	var title := _label("勝利" if won else "敗北", 44)
	title.add_theme_color_override("font_color", WIN_COLOR if won else LOSE_COLOR)
	box.add_child(title)
	if not note.is_empty():
		box.add_child(_label(note, 18, 0.75))

	var after: int = summary.after
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	row.add_child(RankBadge.new(after, 104.0))
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 6)
	side.custom_minimum_size.x = 300
	row.add_child(side)
	var rank := _label(Ranked.rank_name(after), 34)
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rank.add_theme_color_override("font_color", (Ranked.tier_info(after).color as Color).lightened(0.2))
	side.add_child(rank)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(300, 18)
	_bar.max_value = Ranked.STEP_POINTS
	side.add_child(_bar)
	var points := _label("%d 分(沒有上限)" % Ranked.points_of(after) if Ranked.at_top(after)
			else "%d / %d" % [Ranked.points_of(after), Ranked.STEP_POINTS], 18, 0.85)
	points.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	side.add_child(points)
	# 進度條從這一場之前的位置跑到現在的位置;換了一階就從頭(升)或從滿(降)跑過來
	var same_step := Ranked.step_of(int(summary.before)) == Ranked.step_of(after)
	var from := float(Ranked.points_of(int(summary.before))) if same_step else (0.0 if after > int(summary.before) else float(Ranked.STEP_POINTS))
	_bar.value = from
	create_tween().tween_property(_bar, "value", float(mini(Ranked.points_of(after), Ranked.STEP_POINTS)), 0.7).set_delay(0.25)

	var delta: int = summary.delta
	var change := "%+d 分" % delta
	if int(summary.bonus) > 0:
		change += "(含連勝加分 +%d)" % int(summary.bonus)
	var change_label := _label(change, 26)
	change_label.add_theme_color_override("font_color", WIN_COLOR if delta > 0 else (LOSE_COLOR if delta < 0 else Color(0.85, 0.85, 0.9)))
	box.add_child(change_label)
	for line: String in _events(summary):
		var event := _label(line, 20)
		event.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
		box.add_child(event)
	box.add_child(_label("戰績 %d 勝 %d 敗      最高 %s" % [int(summary.wins), int(summary.losses), Ranked.rank_name(int(summary.best))], 16, 0.65))
	if not lessons.is_empty():
		var learned := _label("對手從這一場學到:\n" + "\n".join(lessons), 15, 0.8)
		learned.add_theme_color_override("font_color", Color(0.62, 0.86, 1.0))
		box.add_child(learned)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	box.add_child(buttons)
	buttons.add_child(_button("再來一場", next_requested))
	buttons.add_child(_button("換角色", select_requested))
	buttons.add_child(_button("主選單", menu_requested))
	if not GameState.touch_enabled:
		box.add_child(_label("Enter 再來一場      Esc 換角色", 15, 0.55))


## 這一場發生的事:升降牌位、保護、連勝。
func _events(summary: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	var after: int = summary.after
	if int(summary.promoted) == 2:
		lines.append("晉升牌位:%s!" % Ranked.tier_info(after).name)
	elif int(summary.promoted) == 1:
		lines.append("升上 %s" % Ranked.rank_name(after))
	if int(summary.demoted) == 2:
		lines.append("掉回 %s…" % Ranked.rank_name(after))
	elif int(summary.demoted) == 1:
		lines.append("降到 %s" % Ranked.rank_name(after))
	if bool(summary.shielded):
		lines.append("牌位保護:這一場沒有掉牌位")
	if int(summary.shield) > 0:
		lines.append("牌位保護還有 %d 場" % int(summary.shield))
	if int(summary.streak) >= 2:
		lines.append("%d 連勝" % int(summary.streak))
	return lines


func _label(text: String, font_size: int, alpha: float = 1.0) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.modulate = Color(1, 1, 1, alpha)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, target: Signal) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(158, 58)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(func() -> void:
		Sfx.play("ui_confirm")
		target.emit())
	return button
