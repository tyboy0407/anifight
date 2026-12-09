extends Node2D
## 對戰主場景:依選角結果載入雙方角色、回合流程、鏡頭跟隨。

const STAGE_LEFT := 0.0
const STAGE_RIGHT := 2400.0
## 地面從畫面上的哪裡開始(地平線):遠山、中景的底邊貼在這裡,地面的圖從這裡往下鋪。
## 角色站的範圍是 Fighter.LANE_TOP 到 Fighter.LANE_BOTTOM,在這條線下面一點。
const HORIZON_Y := 440.0
const CAMERA_Y := 324.0
const CAMERA_HALF_WIDTH := 576.0
## 角色離鏡頭中心的最大距離,確保雙方都留在畫面內。
const VIEW_HALF := 520.0
const SPAWN_GAP := 220.0
const ROUNDS_TO_WIN := 2
const ROUND_TIME := 150.0
const ROUND_END_DELAY := 2.2
const SHAKE_TIME := 0.28
const STAGE_DIR := "res://assets/stage/"
const STAGE_SCALE := 3.0         # 背景點陣圖的放大倍率,和角色一樣
const SCENERY_LEFT := -1500.0    # 景物從多左邊開始鋪(要蓋過鏡頭看得到的範圍)
const SCENERY_WIDTH := 5400.0
const FAR_PARALLAX := 0.25
const MID_PARALLAX := 0.6
const KO_SLOWMO_SCALE := 0.35  # 打倒對手時的慢動作速度
const KO_SLOWMO_TIME := 0.6    # 慢動作持續的實際秒數
const COMMON_HINT := "移動 W/A/S/D  攻擊 J  跳 K  重擊 L(1格)  挨打時脫出 H(2格)   |   F1 切換 P2 電腦/玩家   M 聲音開關   Esc 回選角"
const STORY_HINT := "移動 W/A/S/D  攻擊 J  跳 K  重擊 L(1格)  挨打時脫出 H(2格)   |   M 聲音開關   Esc 回故事"
const STORY_WIN_DELAY := 2.6    # 故事模式打贏後,過多久回到故事畫面
const RANKED_HINT := "移動 W/A/S/D  攻擊 J  跳 K  重擊 L(1格)  挨打時脫出 H(2格)   |   M 聲音開關   Esc 認輸"
const RANKED_RESULT_DELAY := 1.4  # 牌位賽打完,過多久跳出結算
const STORY_SKILL_MIN := 0.15     # 故事模式的電腦:戰術精準度的範圍(關卡沒有給 skill 的時候照反應速度算)
const STORY_SKILL_MAX := 0.55
# 破壁:用招式把對手打去撞地圖最邊緣的牆,累計這麼多次就把牆撞破,換到另一個場景並追擊(見 wall_break.gd)
const WALL_BREAK_HITS := 2
const INTRO_PAUSE := 0.25  # 開場演出:一位演完後停多久才換下一位(或開打)
## 每個場景的背景圖檔名開頭,以及地板線以下露出來的顏色。破壁一次就換下一個,兩個場景來回換。
const SCENES: Array[Dictionary] = [
	{"prefix": "", "ground": Color8(46, 42, 60)},
	{"prefix": "grove_", "ground": Color8(46, 41, 42)},
]
const NET_HINT := "移動 W/A/S/D  攻擊 J  跳 K  重擊 L(1格)  挨打時脫出 H(2格)   |   M 聲音開關   Esc 回選角"
# 連線對戰:雙方各自模擬,只互傳按鍵。每一格都要等雙方這一格的按鍵到齊才往前算,
# 所以兩邊算出來的每一格完全一樣;自己的按鍵延後 GameState.net_delay 格才生效,讓對方來得及收到。
const NET_CHECK_EVERY := 30     # 每隔幾格互相比對一次狀態,不一樣就是不同步
const NET_RESEND_LIMIT := 60    # 一個封包最多帶幾格按鍵(還沒被對方確認收到的都會重送)
const NET_RESEND_MS := 16      # 停著等對方時,每隔幾毫秒重送一次還沒被確認的按鍵
const NET_KEEP := 240           # 按鍵與比對紀錄保留多少格
const NET_STALL_NOTICE := 0.6   # 等對方的按鍵等超過這麼久,畫面上顯示「等待對手」
const NET_STALL_LIMIT := 12.0   # 等超過這麼久就當作斷線
const NET_LEAVE_DELAY := 2.5    # 斷線或不同步後,訊息顯示多久才回選角畫面
const NET_REMATCH := 1 << 13    # 按鍵裡多帶的一個位元:要求再戰一場(GameState.NET_ACTIONS 用掉前 13 個)
const PACKET_INPUT := 1
const NET_HEADER := 11          # 按鍵封包開頭固定的位元組數

var _fighters: Array[Fighter] = []
var _wins: Array[int] = [0, 0]
var _round_number := 0
var _time_left := ROUND_TIME
var _round_active := false
var _match_over := false
var _sky: TextureRect
var _scenery: Array[Dictionary] = []  # 跟著鏡頭移動的景物層:{sprite, parallax, name, on_floor}
var _scene_index := 0               # 現在在哪一個場景(SCENES 的第幾個);整場對戰保留,新的一場回到第一個
var _wall_hits: Array[int] = [0, 0] # 每位玩家用招式把對手打去撞牆的次數;整場累計,破壁後歸零
var _break := WallBreak.new()
var _wall_break_hits := WALL_BREAK_HITS  # 撞牆幾次會破壁;獨立成變數是為了測試時可以調低
var _break_pending: Array = []      # 這一格有人撞破了牆:[攻擊方的編號, 哪一邊的牆],下一次推進時開始演出
var _intro_turn := -1               # 開場演出輪到哪位玩家(0 / 1);-1 是沒有在演
var _intro_pause := 0.0             # 這一位演完了,還要停多久才換下一位
var _intro_skip := false            # 單機:玩家按了鍵或點了畫面,跳過剩下的開場演出
var _flash: ColorRect               # 破壁換場景時蓋住整個畫面的白色
var _shake_time := 0.0
var _shake_strength := 0.0
var _cpu: CpuController
var _freezer: Fighter               # 正在讓全場暫停的角色(成振宇的升級系統);沒有人暫停就是 null
var _freeze_ending := false         # 暫停剛結束:這一格還停著,下一格才恢復(確定卡牌的那一下按鍵才不會變成出招)
var _touch: TouchControls  # 只有觸控模式才會建立
# 連線對戰(_net 是 null 就是單機)
var _net: NetSession
var _net_tick := 0                  # 下一格要模擬第幾格
var _net_inputs: Array = [{}, {}]   # 每位玩家:格數 -> 那一格的按鍵
var _net_sampled := -1              # 自己的按鍵已經決定到第幾格
var _net_received := -1             # 對方的按鍵已經連續收到第幾格
var _net_peer_ack := -1             # 對方說他已經連續收到我的按鍵到第幾格
var _net_checks: Dictionary = {}       # 格數 -> 自己算出來的狀態摘要
var _net_peer_checks: Dictionary = {}  # 格數 -> 對方算出來的
var _net_stall_since := 0           # 從什麼時候開始等對方的按鍵(毫秒,真實時間);0 代表沒有在等
var _net_sent_at := 0               # 上一次送出按鍵的時間(毫秒)
var _net_rematch := false           # 自己按了「再戰一場」,等下一次取樣時送出去
var _net_ended := false             # 斷線或不同步:這場不再繼續
var _net_end_reason := ""
var _net_label_clock := 0.0
var _round_end_ticks := 0           # 連線對戰:回合結束後還要再過幾格才開始下一回合
var _story: Dictionary = {}         # 故事模式這一場的設定(GameState.story_fight);空的就是一般對戰
var _rounds_to_win := ROUNDS_TO_WIN
var _leaving := false               # 已經在換場景了
var _story_won := false             # 故事模式:這一場打贏了,正要回故事畫面
var _ranked: Dictionary = {}        # 牌位模式這一場的設定(GameState.ranked_fight);空的就是不在牌位賽裡
var _ranked_done := false           # 牌位賽:這一場的勝負已經算進牌位了
var _rank_panel: RankPanel

@onready var _camera: Camera2D = $Camera2D
@onready var _hud: FightHUD = $HUD


func _enter_tree() -> void:
	GameState.setup_input()


func _ready() -> void:
	Sfx.warm_up()
	Sfx.play_music("battle")
	_story = GameState.story_fight
	if not _story.is_empty():
		_rounds_to_win = int(_story.get("rounds", 1))
	elif not GameState.net_active():
		_ranked = GameState.ranked_fight
	_build_backdrop()
	_setup_wall_break()
	_spawn_fighters()
	_cpu = CpuController.new()
	_cpu.name = "Cpu"
	_cpu.fighter = _fighters[1]
	add_child(_cpu)
	if GameState.net_active():
		_setup_net()
	elif not _story.is_empty():
		# 故事模式:對手一定是電腦,強度照這一關的設定
		var cpu_setup: Dictionary = _story.get("cpu", {})
		_cpu.think_scale = float(cpu_setup.get("think", 1.0))
		_cpu.idle_chance = float(cpu_setup.get("idle", 0.0))
		# 關卡沒有指定 skill:照反應速度決定,反應慢的關卡戰術也比較粗(前面的關卡不會突然變難)
		_cpu.skill = float(cpu_setup.get("skill", clampf(0.75 - 0.3 * _cpu.think_scale, STORY_SKILL_MIN, STORY_SKILL_MAX)))
		_cpu.set_enabled(true)
		_hud.set_p2_mode("故事模式")
	elif not _ranked.is_empty():
		# 牌位賽:對手一定是電腦,強度照現在的牌位;先記下這一場進行中(沒打完就離開算一敗)
		var cpu_level: Dictionary = _ranked.get("cpu", {})
		_cpu.think_scale = float(cpu_level.get("think", 1.0))
		_cpu.idle_chance = float(cpu_level.get("idle", 0.0))
		_cpu.skill = float(cpu_level.get("skill", 0.6))
		_cpu.style = str(cpu_level.get("style", "balanced"))
		_cpu.learn = bool(cpu_level.get("learn", false))
		_cpu.set_enabled(true)
		# 右上角顯示對手的暱稱與牌位(配對到的「對手」);沒有就顯示自己現在的牌位
		var foe_profile: Dictionary = _ranked.get("foe", {})
		if foe_profile.is_empty():
			_hud.set_p2_mode("牌位賽  %s" % Ranked.rank_name(int(_ranked.get("rating", 0))))
		else:
			_hud.set_p2_mode("%s  %s" % [str(foe_profile.get("name", "")), Ranked.rank_name(int(foe_profile.get("rating", 0)))])
		Ranked.begin_match([GameState.selection[1], GameState.forms[1]])
	else:
		_set_cpu_enabled(GameState.cpu_enabled)
	_hud.set_names(GameState.character(0).name, GameState.character(1).name)
	if GameState.touch_enabled:
		_setup_touch()
	elif not _story.is_empty():
		_hud.set_hint("%s\n%s" % [STORY_HINT, _story_skill_hint()])
	elif _net != null:
		_hud.set_hint("%s\n%s" % [NET_HINT, _skill_hint(GameState.local_player(), 0)])
	elif not _ranked.is_empty():
		_hud.set_hint("%s\n%s" % [RANKED_HINT, _skill_hint(0)])
	else:
		_hud.set_hint("%s\n%s      %s" % [COMMON_HINT, _skill_hint(0), _skill_hint(1)])
	_start_match()
	_show_story_tip()


## 觸控模式:加上螢幕按鈕,隱藏鍵盤操作提示。
func _setup_touch() -> void:
	_touch = TouchControls.new()
	_touch.fighter = _fighters[GameState.local_player()]
	if _net != null:
		_touch.player_id = 0  # 連線時按鈕按的是「這台裝置上的人」的動作,再照格數交給角色
	add_child(_touch)
	_touch.rematch_requested.connect(_on_rematch_requested)
	_touch.back_requested.connect(_back_to_select)
	if not _story.is_empty():
		_touch.set_labels("回故事", "再挑戰")
	elif not _ranked.is_empty():
		_touch.set_labels("認輸", "再來一場")
	_hud.set_hint("")
	OrientationNotice.attach_if_touch(self)


func _on_rematch_requested() -> void:
	if not _match_over or _story_won:
		return
	if not _ranked.is_empty():
		if _rank_panel != null:
			_ranked_next()
		return
	if _net != null:
		_net_rematch = true  # 跟著按鍵一起送出去,雙方在同一格重新開始
	else:
		_start_match()


func _back_to_select() -> void:
	if _leaving:
		return
	if not _ranked.is_empty():
		# 牌位賽:還沒打完就離開算認輸,先看結算;結算出來之後才是回選角
		if not _ranked_done:
			_ranked_forfeit()
		elif _rank_panel != null:
			_ranked_leave(GameState.SELECT_SCENE)
		return
	_cpu.set_enabled(false)
	if not _story.is_empty():
		# 故事模式:沒打贏就離開,算沒過關
		_story_finish("lose")
		return
	if _net != null and not _net_ended:
		_net.send_message({"t": "to_select"})  # 對方也一起回選角畫面,房間還在
	get_tree().change_scene_to_file(GameState.SELECT_SCENE)


func _process(delta: float) -> void:
	_tick_shake(delta)
	if _net != null:
		# 倒數由模擬那邊照格數算(見 _sim_tick);這裡只更新右上角的連線狀態
		_net_label_clock -= delta
		if _net_label_clock <= 0.0:
			_net_label_clock = 0.5
			_hud.set_p2_mode("連線對戰  %s" % _net.describe())
		return
	if not _round_active or _break.active() or _freezer != null:
		return  # 破壁與追擊的演出、全場暫停期間,倒數先停著
	_time_left -= delta
	_hud.set_time(_time_left)
	if _time_left <= 0.0:
		_on_time_up()


## 畫面震動:鏡頭的位置每個物理影格都會重設,所以震動加在 offset 上。
func _on_screen_shake(strength: float) -> void:
	if strength >= _shake_strength * _shake_time / SHAKE_TIME:
		_shake_strength = strength
		_shake_time = SHAKE_TIME


func _tick_shake(delta: float) -> void:
	if _shake_time <= 0.0:
		return
	_shake_time = maxf(_shake_time - delta, 0.0)
	var amount := _shake_strength * _shake_time / SHAKE_TIME
	_camera.offset = Vector2(randf_range(-amount, amount), randf_range(-amount, amount))


func _physics_process(delta: float) -> void:
	if _net != null:
		_net_frame(delta)
	elif not _tick_freeze(delta):
		_tick_break(delta)
		_tick_intro(delta)
	if _break.camera_locked():
		return  # 牆剛被撞破:鏡頭停在原地,看著兩個人飛出畫面
	var mid := (_fighters[0].global_position.x + _fighters[1].global_position.x) / 2.0
	var cam_x := clampf(mid, STAGE_LEFT + CAMERA_HALF_WIDTH, STAGE_RIGHT - CAMERA_HALF_WIDTH)
	_camera.global_position = Vector2(cam_x, CAMERA_Y)
	_update_scenery(cam_x)
	for fighter in _fighters:
		fighter.arena_min_x = cam_x - VIEW_HALF
		fighter.arena_max_x = cam_x + VIEW_HALF
		if not fighter.is_scripted():  # 演出中的人會飛到畫面外
			fighter.global_position.x = clampf(fighter.global_position.x, fighter.arena_min_x, fighter.arena_max_x)


func _unhandled_input(event: InputEvent) -> void:
	if _intro_turn >= 0 and _net == null and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		_intro_skip = true  # 開場演出中點畫面:跳過
	if _match_over and event.is_action_pressed("ui_accept"):
		_on_rematch_requested()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F1 and _net == null and _story.is_empty() and _ranked.is_empty():
			_set_cpu_enabled(not _cpu.enabled)
		elif event.physical_keycode == KEY_ESCAPE:
			_back_to_select()


## 依選角結果建立雙方角色。
func _spawn_fighters() -> void:
	for i in 2:
		var scene: PackedScene = load(GameState.character(i).scene)
		var fighter: Fighter = scene.instantiate()
		fighter.name = "Fighter%d" % (i + 1)
		fighter.player_id = i + 1
		fighter.body_color = GameState.PLAYER_COLORS[i]
		add_child(fighter)
		if not _story.is_empty():
			fighter.apply_story(_story.setups[i])
		elif i == 1 and not GameState.ranked_fight.is_empty() and not GameState.net_active():
			# 牌位賽:高牌位的電腦生命與傷害有加成(玩家這一邊永遠是原本的數值)
			fighter.apply_story(GameState.ranked_fight.get("foe_setup", {}))
		# 角色中心能到的最左與最右,就是地圖最邊緣的牆
		fighter.stage_min_x = STAGE_LEFT + CAMERA_HALF_WIDTH - VIEW_HALF
		fighter.stage_max_x = STAGE_RIGHT - CAMERA_HALF_WIDTH + VIEW_HALF
		fighter.wall_slammed.connect(_on_wall_slammed.bind(i))
		_fighters.append(fighter)
	_fighters[0].opponent = _fighters[1]
	_fighters[1].opponent = _fighters[0]
	for i in 2:
		_fighters[i].health_changed.connect(_on_health_changed.bind(i))
		_fighters[i].energy_changed.connect(_on_energy_changed.bind(i))
		_fighters[i].meter_changed.connect(_on_meter_changed.bind(i))
		_fighters[i].defeated.connect(_on_defeated)
		_fighters[i].screen_shake.connect(_on_screen_shake)
		# 角色回報的是「自己被連段」,所以顯示在對手(攻擊方)那一側。
		_fighters[i].combo_changed.connect(_on_combo_changed.bind(1 - i))


## 某位玩家的招式按鍵提示。keys_of 是用哪一組按鍵(0 = P1 那組,1 = P2 那組);
## 不指定就是自己那組。連線對戰時兩邊的人都用 P1 那組按鍵。
func _skill_hint(player_index: int, keys_of: int = -1) -> String:
	var info := GameState.character(player_index)
	var skills: Array = info.skills
	var first_set := (player_index if keys_of < 0 else keys_of) == 0
	var keys: Array = ["U", "I", "O"] if first_set else ["Num4", "Num5", "Num6"]
	var hint := "%s %s:%s %s  %s %s  %s %s" % [
		"你" if keys_of >= 0 else "P%d" % (player_index + 1),
		info.name, keys[0], skills[0], keys[1], skills[1], keys[2], skills[2]]
	if info.has("swap"):
		hint += "  %s %s" % ["Y" if first_set else "Num7", info.swap]
	return hint


## 故事模式的招式按鍵提示:只列出已經領悟的招式。
func _story_skill_hint() -> String:
	var info := GameState.character(0)
	var skills: Array = info.skills
	var keys := {"skill": "U", "skill2": "I", "super": "O"}
	var parts: PackedStringArray = [info.name + ":"]
	var index := 0
	for key: String in keys:
		if _fighters[0].action_available(key):
			parts.append("%s %s" % [keys[key], skills[index]])
		index += 1
	if info.has("swap") and _fighters[0].action_available("swap"):
		parts.append("Y %s" % info.swap)
	if parts.size() == 1:
		parts.append("現在沒有招式可以用,先用普攻和重擊(L)戰鬥")
	return "  ".join(parts)


## 故事模式:開場在畫面上方顯示這一關的提示,幾秒後消失。
func _show_story_tip() -> void:
	var tip := str(_story.get("tip", ""))
	if tip.is_empty():
		return
	_hud.set_notice(tip)
	await get_tree().create_timer(6.0).timeout
	if is_inside_tree() and not _leaving:
		_hud.set_notice("")


## 故事模式:這一場結束,帶著結果回到故事畫面。
func _story_finish(result: String) -> void:
	if _leaving:
		return
	_leaving = true
	GameState.story_result = result
	get_tree().change_scene_to_file(GameState.STORY_SCENE)


## 切換 P2 由電腦或玩家操作。
func _set_cpu_enabled(value: bool) -> void:
	GameState.cpu_enabled = value
	_cpu.set_enabled(value)
	_hud.set_p2_mode("電腦操作" if value else "玩家操作")


# ---------- 回合流程 ----------

func _start_match() -> void:
	_match_over = false
	if _touch != null:
		_touch.set_match_over(false)
	_wins = [0, 0]
	_round_number = 0
	_wall_hits = [0, 0]
	_set_scene(0)
	_hud.set_wins(0, 0)
	for fighter in _fighters:
		fighter.new_match()
	_start_round()


func _start_round() -> void:
	_break_pending.clear()
	_break.cancel()
	_round_number += 1
	_place_fighters()
	# 故事模式「撐過去」的關卡:計時器就是要撐的秒數
	_time_left = _survive_time() if _survive_time() > 0.0 else ROUND_TIME
	_hud.set_time(_time_left)
	if _round_number == 1 and GameState.intros_enabled:
		_begin_intros()  # 每場的第一回合:雙方先輪流演開場,演完才開打
	else:
		_begin_fight()


## 把雙方擺回開場的位置與狀態。
func _place_fighters() -> void:
	var center := (STAGE_LEFT + STAGE_RIGHT) / 2.0
	_fighters[0].reset(Vector2(center - SPAWN_GAP, Fighter.LANE_MID), 1)
	_fighters[1].reset(Vector2(center + SPAWN_GAP, Fighter.LANE_MID), -1)


## 這一回合正式開打:雙方可以動了,倒數開始。
func _begin_fight() -> void:
	for fighter in _fighters:
		fighter.input_enabled = true
	_round_active = true
	_hud.show_message("ROUND %d" % _round_number, 1.2)
	Sfx.play("round_start")


# ---------- 開場演出 ----------

## 每場對戰的第一回合:開打前雙方輪流演一段自己的開場(先 1P 再 2P,內容見各角色的 _intro_step),
## 演完才出現 ROUND 1。演出期間雙方都不能動、倒數還沒開始。
## 單機可以按攻擊、跳躍、招式鍵或點畫面跳過;連線對戰照格數演完,雙方才會在同一格開打。
func _begin_intros() -> void:
	for fighter in _fighters:
		fighter.input_enabled = false
	_round_active = false
	_intro_skip = false
	_intro_pause = 0.0
	_intro_turn = 0
	_hud.show_message("")  # 上一場的勝負訊息不要留著
	if _net == null and _story.is_empty():
		_hud.set_notice("點畫面可以跳過開場" if GameState.touch_enabled else "按攻擊鍵可以跳過開場")
	_fighters[0].intro_begin()


## 每一格推進一次開場演出(單機在 _physics_process,連線對戰在 _sim_tick)。
func _tick_intro(delta: float) -> void:
	if _intro_turn < 0:
		return
	if _net == null and not _intro_skip:
		for action: String in ["attack", "jump", "skill", "skill2", "super", "special"]:
			if Input.is_action_just_pressed(GameState.action(1, action)):
				_intro_skip = true
	var fighter := _fighters[_intro_turn]
	if _intro_skip:
		for each in _fighters:
			each.intro_end(true)
		_end_intros()
		return
	if _intro_pause > 0.0:
		_intro_pause -= delta
		if _intro_pause > 0.0:
			return
		_intro_turn += 1
		if _intro_turn >= _fighters.size():
			_end_intros()
		else:
			_fighters[_intro_turn].intro_begin()
		return
	if fighter.intro_tick(delta):
		fighter.intro_end()
		_intro_pause = INTRO_PAUSE


## 開場演完(或被跳過):演出期間各種計時照樣在跑,所以把雙方重新擺回這一場剛開始的狀態,再正式開打。
func _end_intros() -> void:
	_intro_turn = -1
	_intro_skip = false
	_intro_pause = 0.0
	if _net == null and _story.is_empty():
		_hud.set_notice("")
	for fighter in _fighters:
		fighter.new_match()
	_place_fighters()
	_begin_fight()


func _on_health_changed(current: int, maximum: int, player_index: int) -> void:
	_hud.set_health(player_index, current, maximum)


func _on_energy_changed(current: int, maximum: int, player_index: int) -> void:
	_hud.set_energy(player_index, current, maximum)


func _on_meter_changed(ratio: float, full: bool, player_index: int) -> void:
	_hud.set_meter(player_index, _fighters[player_index].meter_info(), ratio, full)


func _on_combo_changed(hits: int, damage: int, attacker_index: int) -> void:
	_hud.set_combo(attacker_index, hits, damage)


## 打倒對手的那一刻短暫放慢時間,讓最後一擊看得清楚。
func _slow_motion() -> void:
	Engine.time_scale = KO_SLOWMO_SCALE
	# 計時不受慢動作影響;場景中途被換掉也照樣恢復原速
	get_tree().create_timer(KO_SLOWMO_TIME, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# ---------- 連線對戰 ----------

func _setup_net() -> void:
	_net = NetSession.get_session()
	_net.take_packets()  # 上一場留下來的封包不要
	_cpu.set_enabled(false)
	GameState.rng.seed = GameState.net_seed
	for player in 2:
		# 角色不再自己每一格跑,改由 _sim_tick 在雙方按鍵到齊時一起推進
		_fighters[player].set_physics_process(false)
		_fighters[player].pad_driven = true
	# 開場的前幾格還沒有人的按鍵會生效,直接當作沒按
	for tick in GameState.net_delay:
		_net_inputs[0][tick] = 0
		_net_inputs[1][tick] = 0
	_net_sampled = GameState.net_delay - 1
	_net_received = GameState.net_delay - 1
	_net_peer_ack = GameState.net_delay - 1
	_hud.set_p2_mode("連線對戰")


## 每個物理影格跑一次:收對方的資料、決定自己接下來那一格的按鍵並送出,雙方這一格的按鍵都到了才往前模擬一格。
func _net_frame(delta: float) -> void:
	_net_receive()
	if _net_ended:
		return
	var me := GameState.local_player()
	var target := _net_tick + GameState.net_delay
	var fresh := _net_sampled < target
	if fresh:
		_net_inputs[me][target] = _net_read_local()
		_net_sampled = target
	# 有新的按鍵就馬上送;停著等對方的時候也定時重送,掉了的封包才補得回來
	if fresh or Time.get_ticks_msec() - _net_sent_at >= NET_RESEND_MS:
		_net_sent_at = Time.get_ticks_msec()
		_net_send()
	if not _net_inputs[1 - me].has(_net_tick):
		# 對方這一格的按鍵還沒到:停在原地等
		if _net_stall_since == 0:
			_net_stall_since = Time.get_ticks_msec()
		var waited := (Time.get_ticks_msec() - _net_stall_since) / 1000.0
		if waited >= NET_STALL_LIMIT:
			_net_end("對手沒有回應")
		elif waited >= NET_STALL_NOTICE:
			_hud.set_notice("等待對手…")
		return
	if _net_stall_since != 0:
		_net_stall_since = 0
		_hud.set_notice("")
	var masks: Array[int] = [_net_inputs[0][_net_tick], _net_inputs[1][_net_tick]]
	for player in 2:
		_fighters[player].set_pad(masks[player])
	_sim_tick(delta, masks[0] | masks[1])
	for player in 2:
		_net_inputs[player].erase(_net_tick - NET_KEEP)


## 模擬一格:雙方角色各跑一格,再處理倒數、回合交替與再戰一場。兩邊的遊戲在同一格做同樣的事。
func _sim_tick(delta: float, pressed: int) -> void:
	if _tick_freeze(delta):
		# 全場暫停:這一格誰都不動、倒數不走,只有正在選卡牌的人的按鍵有用
		if _net_tick % NET_CHECK_EVERY == 0:
			_net_check()
		_net_tick += 1
		return
	for fighter in _fighters:
		fighter._physics_process(delta)
	_tick_break(delta)
	_tick_intro(delta)
	if _round_active:
		if not _break.active():  # 演出期間倒數先停著
			_time_left -= delta
			_hud.set_time(_time_left)
			if _time_left <= 0.0:
				_on_time_up()
	elif _round_end_ticks > 0:
		_round_end_ticks -= 1
		if _round_end_ticks == 0:
			_start_round()
	elif _match_over and pressed & NET_REMATCH != 0:
		_start_match()
	if _net_tick % NET_CHECK_EVERY == 0:
		_net_check()
	_net_tick += 1


## 全場暫停(成振宇的升級系統):有角色把 world_freeze 設成 true 的期間,雙方都停在原地
## (招式、飛行道具、召喚物都是角色自己推進的,所以一起停)、倒數不走,每一格只呼叫那個角色的 freeze_tick()。
## 回傳這一格是不是暫停中。單機時直接把角色的物理影格關掉;連線對戰本來就是 _sim_tick 在推進,不叫它就是停。
func _tick_freeze(delta: float) -> bool:
	if _freezer == null:
		for fighter in _fighters:
			if fighter.world_freeze:
				_freezer = fighter
				break
		if _freezer == null:
			return false
		_freeze_ending = false
		for fighter in _fighters:
			fighter.freeze_visual(true)
			if _net == null:
				fighter.set_physics_process(false)
	if _freeze_ending or not is_instance_valid(_freezer):
		for fighter in _fighters:
			fighter.freeze_visual(false)
			if _net == null:
				fighter.set_physics_process(true)
		_freezer = null
		return false
	if _freezer.world_freeze:
		_freezer.freeze_tick(delta)
	_freeze_ending = not _freezer.world_freeze
	return true


## 這台裝置上的人現在按著哪些鍵(每個動作一個位元,順序見 GameState.NET_ACTIONS)。
func _net_read_local() -> int:
	var mask := 0
	for index in GameState.NET_ACTIONS.size():
		var action_name := GameState.action(0, GameState.NET_ACTIONS[index])
		# 點一下就放開、短到兩格之間的按鍵也要算
		if Input.is_action_pressed(action_name) or Input.is_action_just_pressed(action_name):
			mask |= 1 << index
	if _net_rematch:
		_net_rematch = false
		mask |= NET_REMATCH
	return mask


## 把自己還沒被對方確認收到的按鍵都送出去(每個影格送一次,所以掉了的封包會自己補上),
## 順便告訴對方「你的按鍵我已經連續收到第幾格」。
## 封包:[種類][這一場的編號][我收到你的第幾格 u32][從第幾格開始 u32][幾格 u8][每一格的按鍵 u16 …]
## 帶這一場的編號,是為了丟掉上一場晚到的封包(每一場的格數都從 0 算起,混進來會被當成這一場的按鍵)。
func _net_send() -> void:
	var me := GameState.local_player()
	var start := maxi(_net_peer_ack + 1, _net_sampled - NET_RESEND_LIMIT + 1)
	var count := maxi(_net_sampled - start + 1, 0)
	var packet := PackedByteArray()
	packet.resize(NET_HEADER + count * 2)
	packet[0] = PACKET_INPUT
	packet[1] = GameState.net_seed & 0xFF
	packet.encode_u32(2, _net_received)
	packet.encode_u32(6, start)
	packet[10] = count
	for offset in count:
		packet.encode_u16(NET_HEADER + offset * 2, _net_inputs[me].get(start + offset, 0))
	_net.send_packet(packet)


func _net_receive() -> void:
	var other := 1 - GameState.local_player()
	for packet in _net.take_packets():
		if packet.size() < NET_HEADER or packet[0] != PACKET_INPUT or packet[1] != GameState.net_seed & 0xFF \
				or packet.size() < NET_HEADER + packet[10] * 2:
			continue
		_net_peer_ack = maxi(_net_peer_ack, packet.decode_u32(2))
		var start := packet.decode_u32(6)
		for offset in packet[10]:
			var tick := start + offset
			if tick > _net_received and not _net_inputs[other].has(tick):
				_net_inputs[other][tick] = packet.decode_u16(NET_HEADER + offset * 2)
		while _net_inputs[other].has(_net_received + 1):
			_net_received += 1
	var messages := _net.take_messages()
	for index in messages.size():
		var message: Dictionary = messages[index]
		if message.has("sys"):
			if str(message.sys) in ["left", "closed", "error"]:
				_net_end("對手已離線")
		elif str(message.get("t", "")) == "chk":
			_net_peer_checks[int(message.get("k", -1))] = int(message.get("h", 0))
			_net_compare(int(message.get("k", -1)))
		elif str(message.get("t", "")) == "to_select" and not _net_ended:
			# 對方按了回選角:一起回去,房間還在。後面還沒看的訊息留給選角畫面
			_net.put_back(messages.slice(index + 1))
			_net_ended = true
			get_tree().change_scene_to_file(GameState.SELECT_SCENE)
			return


## 把這一格雙方的狀態濃縮成一個數字,和對方算的比對。
func _net_check() -> void:
	var parts: Array = [_net_tick, roundi(_time_left * 60.0), _wins[0], _wins[1], _round_number,
			_wall_hits[0], _wall_hits[1], _scene_index, int(_break.phase), _intro_turn]
	for fighter in _fighters:
		parts.append_array([roundi(fighter.global_position.x * 16.0), roundi(fighter.global_position.y * 16.0),
				roundi(fighter.ground_y * 16.0), fighter.health, fighter.energy, int(fighter.state), fighter.facing])
	var digest := hash(parts)
	_net_checks[_net_tick] = digest
	_net.send_message({"t": "chk", "k": _net_tick, "h": digest})
	_net_compare(_net_tick)
	_net_checks.erase(_net_tick - NET_KEEP * 4)
	_net_peer_checks.erase(_net_tick - NET_KEEP * 4)


func _net_compare(tick: int) -> void:
	if not _net_checks.has(tick) or not _net_peer_checks.has(tick) or _net_ended:
		return
	if _net_checks[tick] != _net_peer_checks[tick]:
		push_warning("連線對戰不同步:第 %d 格" % tick)
		_net_end("雙方的畫面不同步")


## 這場連線對戰打不下去了(對方離線、太久沒回應、不同步):顯示原因,過一會兒回到主選單。
func _net_end(reason: String) -> void:
	if _net_ended:
		return
	_net_ended = true
	_net_end_reason = reason
	print("連線對戰中止(第 %d 格):%s" % [_net_tick, reason])
	_round_active = false
	for fighter in _fighters:
		fighter.input_enabled = false
	_hud.set_notice("")
	_hud.show_message("%s\n即將回到主選單" % reason)
	if _touch != null:
		_touch.set_match_over(false)
	await get_tree().create_timer(NET_LEAVE_DELAY, true, false, true).timeout
	_net.leave()
	GameState.set_net_role(0)
	GameState.menu_notice = reason
	if is_inside_tree():
		get_tree().change_scene_to_file(GameState.MENU_SCENE)


func _on_defeated(loser: Fighter) -> void:
	# 連線對戰不放慢:慢動作會改變每一格經過的時間,兩邊結束慢動作的時機又不可能剛好一樣,會不同步
	if _net == null:
		_slow_motion()
	_end_round(1 - _fighters.find(loser), "K.O.")


func _on_time_up() -> void:
	var diff := _fighters[0].health - _fighters[1].health
	var winner := -1
	if diff > 0:
		winner = 0
	elif diff < 0:
		winner = 1
	# 打倒對手的音效由角色自己播;時間到沒有人倒下,另外播提示音
	if _round_active:
		Sfx.play("time_up")
	if _survive_time() > 0.0:
		_end_round(0, "撐過去了!")  # 故事模式「撐過去」的關卡:時間到還站著就是贏,不比血量
		return
	_end_round(winner, "TIME UP")


## 故事模式:這一關是「撐過幾秒就過關」的話回傳秒數(關卡的 survive),不是就回傳 0。
func _survive_time() -> float:
	return float(_story.get("survive", 0.0))


## winner 為 -1 代表平手,雙方都不計勝場。
func _end_round(winner: int, headline: String) -> void:
	if not _round_active:
		return
	_round_active = false
	for fighter in _fighters:
		fighter.input_enabled = false
	if winner >= 0:
		_wins[winner] += 1
	_hud.set_wins(_wins[0], _wins[1])

	if winner >= 0 and _wins[winner] >= _rounds_to_win:
		_match_over = true
		Sfx.play("victory")
		if not _story.is_empty():
			_story_match_over(winner == 0, headline)
			return
		if not _ranked.is_empty():
			_ranked_match_over(winner == 0, headline)
			return
		var result_text := "%s\nP%d %s 獲勝" % [headline, winner + 1, GameState.character(winner).name]
		if _touch != null:
			_touch.set_match_over(true)
		else:
			result_text += "\nEnter 再戰一場   Esc 回選角"
		_hud.show_message(result_text)
		return

	var result := "DRAW" if winner < 0 else "P%d WIN" % (winner + 1)
	_hud.show_message("%s\n%s" % [headline, result])
	if _net != null:
		# 連線對戰照格數等,雙方才會在同一格開始下一回合(見 _sim_tick)
		_round_end_ticks = roundi(ROUND_END_DELAY * Engine.physics_ticks_per_second)
		return
	await get_tree().create_timer(ROUND_END_DELAY).timeout
	if is_inside_tree():
		_start_round()


## 故事模式的一場打完:贏了過一會兒自動回到故事畫面;輸了可以再挑戰或回去。
func _story_match_over(won: bool, headline: String) -> void:
	if won:
		_story_won = true
		_hud.show_message("%s\n勝利!" % headline)
		await get_tree().create_timer(STORY_WIN_DELAY, true, false, true).timeout
		if is_inside_tree():
			_story_finish("win")
		return
	if _touch != null:
		_touch.set_match_over(true)
		_hud.show_message("%s\n敗北…" % headline)
	else:
		_hud.show_message("%s\n敗北…\nEnter 再挑戰   Esc 回故事" % headline)


# ---------- 牌位賽 ----------

## 牌位賽的一場打完:把勝負算進牌位,過一會兒跳出結算。
func _ranked_match_over(won: bool, headline: String) -> void:
	_ranked_done = true
	var summary := Ranked.record(won)
	var lessons := _ranked_learn(won)
	_hud.show_message("%s\n%s" % [headline, "勝利!" if won else "敗北…"])
	await get_tree().create_timer(RANKED_RESULT_DELAY, true, false, true).timeout
	if is_inside_tree() and not _leaving:
		_hud.show_message("", 0.01)
		_show_rank_panel(summary, "", lessons)


## 牌位賽還沒打完就要離開:當場算一敗。
func _ranked_forfeit() -> void:
	_ranked_done = true
	_match_over = true
	_round_active = false
	_cpu.set_enabled(false)
	for fighter in _fighters:
		fighter.input_enabled = false
	var summary := Ranked.record(false)
	_show_rank_panel(summary, "中途認輸", _ranked_learn(false))


## 牌位賽打完:讓電腦把這一場學到的東西存起來(對你有效的打法、你的習慣、整體實力的增減)。
## 回傳給結算畫面看的幾句話。
func _ranked_learn(player_won: bool) -> Array[String]:
	_cpu.finish_round()
	return CpuBrain.end_match(player_won)


func _show_rank_panel(summary: Dictionary, note: String, lessons: Array[String] = []) -> void:
	if _rank_panel != null:
		return
	_rank_panel = RankPanel.new()
	add_child(_rank_panel)
	_rank_panel.next_requested.connect(_ranked_next)
	_rank_panel.select_requested.connect(_ranked_leave.bind(GameState.SELECT_SCENE))
	_rank_panel.menu_requested.connect(_ranked_leave.bind(GameState.MENU_SCENE))
	_rank_panel.show_result(summary, note, lessons)
	if _touch != null:
		_touch.visible = false  # 結算面板上有自己的按鈕


## 同一個角色再打一場:重新配一位對手,強度照最新的牌位;先到配對畫面演一段「尋找對手」再開打。
func _ranked_next() -> void:
	if _leaving:
		return
	_leaving = true
	var state := Ranked.load_state()
	var foe := Ranked.pick_foe(state.last_foe)
	GameState.selection[1] = int(foe[0])
	GameState.forms[1] = int(foe[1])
	GameState.ranked_fight = Ranked.fight_setup(int(state.rating))
	get_tree().change_scene_to_file(GameState.MATCH_SCENE)


func _ranked_leave(scene: String) -> void:
	if _leaving:
		return
	_leaving = true
	GameState.ranked_fight = {}
	get_tree().change_scene_to_file(scene)


# ---------- 破壁與追擊 ----------

func _setup_wall_break() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2  # 蓋住對戰畫面,但在血條與按鈕底下
	add_child(layer)
	_hud.layer = 3
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_flash)
	_break.stage_left = STAGE_LEFT
	_break.stage_right = STAGE_RIGHT
	_break.on_swap = func() -> void: _set_scene((_scene_index + 1) % SCENES.size())
	_break.on_flash = func(amount: float) -> void: _flash.color.a = amount
	_break.on_done = _on_break_done


## 有人被招式打飛去撞地圖邊緣的牆:算在打他的人頭上,滿兩次就把牆撞破。
func _on_wall_slammed(source: Fighter, side: int, victim_index: int) -> void:
	var attacker_index := 1 - victim_index
	# 「必定破牆」的招式(自來也的超大玉螺旋丸):不看累積的次數
	var forced := _fighters[victim_index].wall_forced
	_fighters[victim_index].wall_forced = false
	if not _round_active or _break.active() or source != _fighters[attacker_index]:
		return
	if not forced:
		_wall_hits[attacker_index] += 1
		if _wall_hits[attacker_index] < _wall_break_hits:
			return
	# 追擊的人自己正在挨打或倒地的話,這一次先不破;次數留著,下一次撞牆再破
	if _fighters[attacker_index].state in [Fighter.State.KO, Fighter.State.HITSTUN, Fighter.State.LAUNCHED, Fighter.State.DOWN,
			Fighter.State.GETUP, Fighter.State.STUNNED]:
		return
	_break_pending = [attacker_index, side]


## 每一格推進一次演出(單機在 _physics_process,連線對戰在 _sim_tick,雙方在同一格做同樣的事)。
func _tick_break(delta: float) -> void:
	if not _break_pending.is_empty():
		var attacker: Fighter = _fighters[_break_pending[0]]
		var victim: Fighter = _fighters[1 - int(_break_pending[0])]
		var side: int = _break_pending[1]
		_break_pending.clear()
		if _round_active and victim.state == Fighter.State.LAUNCHED and attacker.state != Fighter.State.KO:
			_wall_hits[_fighters.find(attacker)] = 0
			_break.start(attacker, victim, side)
	_break.tick(delta)


func _on_break_done() -> void:
	for fighter in _fighters:
		fighter.input_enabled = _round_active


## 換到第幾個場景:把每一層景物換成那個場景的圖。
func _set_scene(index: int) -> void:
	_scene_index = index
	var scene: Dictionary = SCENES[index]
	for layer: Dictionary in _scenery:
		var texture := _stage_texture(str(scene.prefix) + str(layer.name))
		if texture == null:
			continue
		var sprite: Sprite2D = layer.sprite
		sprite.texture = texture
		sprite.region_rect = Rect2(0, 0, SCENERY_WIDTH / STAGE_SCALE, texture.get_height())
		sprite.position.y = HORIZON_Y if layer.on_floor else HORIZON_Y - texture.get_height() * STAGE_SCALE
	if not _scenery.is_empty():
		$Ground.color = scene.ground


# ---------- 場景佈置 ----------

## 點陣背景(圖由 tools/make_stage.py 產生):夜空固定在畫面上,遠山、中景、地面
## 跟著鏡頭移動,越遠的移動得越慢。圖檔不在時維持場景原本的純色天空與地面。
func _build_backdrop() -> void:
	var sky_texture := _stage_texture("sky")
	if sky_texture != null:
		var layer := CanvasLayer.new()
		layer.layer = -10  # 畫在整個對戰場景後面,不受鏡頭與畫面震動影響
		add_child(layer)
		_sky = TextureRect.new()
		_sky.texture = sky_texture
		_sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_sky)
		$Sky.visible = false
	_add_scenery("far", FAR_PARALLAX, -6)
	_add_scenery("mid", MID_PARALLAX, -5)
	var ground := _add_scenery("ground", 1.0, -4)
	if ground != null:
		# 地面的圖從地平線往下鋪;更下面露出來的部分用圖案最底下的顏色接上
		ground.position.y = HORIZON_Y
		_scenery[-1].on_floor = true
		$Ground.color = SCENES[0].ground


func _stage_texture(layer_name: String) -> Texture2D:
	var path := "%s%s.png" % [STAGE_DIR, layer_name]
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## 加一層左右重複鋪滿整個場地的景物,底邊貼齊地板線。parallax 是跟著鏡頭移動的比例:
## 1 = 和角色一樣固定在場地上,越小越像在遠方。
func _add_scenery(layer_name: String, parallax: float, z: int) -> Sprite2D:
	var texture := _stage_texture(layer_name)
	if texture == null:
		return null
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.centered = false
	sprite.scale = Vector2.ONE * STAGE_SCALE
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, 0, SCENERY_WIDTH / STAGE_SCALE, texture.get_height())
	sprite.z_index = z
	sprite.position = Vector2(SCENERY_LEFT, HORIZON_Y - texture.get_height() * STAGE_SCALE)
	add_child(sprite)
	_scenery.append({"sprite": sprite, "parallax": parallax, "name": layer_name, "on_floor": false})
	return sprite


## 依鏡頭位置移動各層景物,做出遠近的層次。
func _update_scenery(camera_x: float) -> void:
	for layer: Dictionary in _scenery:
		var sprite: Sprite2D = layer.sprite
		var parallax: float = layer.parallax
		sprite.position.x = SCENERY_LEFT + (camera_x - (STAGE_LEFT + STAGE_RIGHT) / 2.0) * (1.0 - parallax)
