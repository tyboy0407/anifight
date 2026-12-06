class_name GetoFighter
extends Fighter
## 以夏油傑為藍本的角色。手持三節棍「游雲」,用咒靈操術叫咒靈出來作戰。
##
## 氣量上限 5 格(在 geto.tscn 設定 max_energy = 500)。
## 咒靈顆數(血條下方的計量條):放招式除了耗氣還要用掉咒靈。開場 3 顆,每 20 秒多 1 顆,最多 5 顆;
##   整場對戰延續,換回合不會重置。
## 被動:氣越多普通攻擊越痛,滿 5 格時 +30%(中間照比例)。
## 普通攻擊(按四下):游雲揮兩下;第三下把對手打飛,再用游雲把人拉回身前;第四下一腳踢飛。
##   蜈蚣型(skill,1 格氣 + 1 顆):召喚蜈蚣咒靈(血量 500),會自己爬去定期啃咬對手,被打掉才消失;場上最多兩隻。
##   鯊魚型(skill2,2 格氣 + 1 顆):對手腳下出現一攤水,0.5 秒後鯊魚咒靈躍起撕咬;
##     咬中後附加【流血】(每秒扣當下血量的 0.5%)與【緩速】(移動速度 -30%)8 秒。
##   極之番「漩渦」(super,3 格氣 + 3 顆):身後凝聚咒靈的漩渦,1 秒後往前射出咒靈衝擊波,
##     持續傷害並附加【緩速】;放完自己進入【咒力滿盈】30 秒(每 20 秒自動回 1 格氣)。
##
## 縱深(場地有前後):
##   普通攻擊照一般的規則(同一條線才打得到);第三下拉回來的時候,連縱深也一起拉到自己這條線上。
##   蜈蚣有自己站的那條線:會慢慢爬向對手那條線,對齊了才咬;對手的拳腳、招式也要對得上牠那條線才打得到牠。
##   鯊魚的水出現在對手腳下那條線,之後不會跟著人:左右走開、往裡往外走開都躲得掉。
##   漩渦的衝擊波很粗,縱深上打得到 VORTEX_LANE 這麼遠(站在場地中間放,整個縱深都蓋得到)。

const FX_DIR := "res://assets/geto_fx"
const CURSE_COLOR := Color(0.72, 0.5, 1.0)
const STAFF_COLOR := Color(1.0, 0.42, 0.4, 0.8)
const WATER_COLOR := Color(0.5, 0.72, 1.0)
const CHEST := Vector2(0, -60)

# 咒靈顆數
const STOCK_MAX := 5
const STOCK_START := 3
const STOCK_INTERVAL := 20.0
# 被動:氣量到 POWER_ENERGY 時普通攻擊的傷害加成最大
const POWER_ENERGY := 500
const POWER_BONUS := 0.3
# 普通攻擊第三下:打飛、再拉回來
const FLING_AT := 0.10            # 出手後幾秒打出去
const FLING_DAMAGE := 50
const FLING_KNOCKBACK := Vector2(430, -430)
const FLING_OFFSET := Vector2(96, -62)
const FLING_SIZE := Vector2(156, 72)
const PULL_AT := 0.34             # 幾秒後往回拉
const PULL_DAMAGE := 20
const PULL_REACH := 540.0         # 對手被打飛到這個距離內才拉得回來
const PULL_TIME := 0.18           # 拉回來的人幾秒後落到身前
const PULL_TO := Vector2(88, -34) # 拉到身前的位置(相對自己的腳底)
const PULL_LANE := 60.0           # 被打飛的人和自己的縱深差在這之內才拉得回來
const THIRD_RECOVERY := 0.26
# 招式一:蜈蚣型咒靈
const CENTIPEDE_COST := 100
const CENTIPEDE_MAX := 2
const CENTIPEDE_HEALTH := 500
const CENTIPEDE_CAST := 0.46
const CENTIPEDE_RELEASE := 0.28
const CENTIPEDE_SPEED := 230.0
const CENTIPEDE_LANE_SPEED := 110.0  # 在縱深上爬向對手的速度(比人走得慢:往裡往外走開就甩得掉)
const CENTIPEDE_ALIGN := 16.0     # 和對手的縱深差在這之內才開咬(比打得到的範圍小,咬下去才不會老是差一點)
const CENTIPEDE_SCALE := 0.8      # 圖縮小一點,和角色的比例才對
const CENTIPEDE_HEAD := 100.0     # 頭在身體中心前方多遠
const CENTIPEDE_REACH := 92.0     # 頭離對手多近就開咬
const CENTIPEDE_FIRST := 1.0      # 出來之後多久才會咬第一口
const CENTIPEDE_INTERVAL := 2.2
const CENTIPEDE_WINDUP := 0.18
const CENTIPEDE_RECOVER := 0.32
const CENTIPEDE_DAMAGE := 28
const CENTIPEDE_BODY := Vector2(190, 84)   # 會被打到的範圍(比圖高一些,站著揮的拳腳才打得到)
const CENTIPEDE_BITE_SIZE := Vector2(96, 86)
const CENTIPEDE_SWEEP_DAMAGE := 200        # 被對手的招式(飛行道具、範圍技)掃到一次扣多少
const CENTIPEDE_SWEEP_GRACE := 0.5         # 被掃到之後這段時間內不會再被同一招掃到
# 招式二:鯊魚型咒靈
const SHARK_COST := 200
const SHARK_CAST := 0.42
const SHARK_RELEASE := 0.2
const SHARK_DELAY := 0.5          # 水出現之後多久咬下去
const SHARK_LEAP := 0.34          # 咬下去之前多久開始躍出水面(圖上躍起後 0.34 秒咬合)
const SHARK_DAMAGE := 120
const SHARK_SIZE := Vector2(120, 190)
const SHARK_LANE := 40.0          # 縱深上咬得到多遠(那攤水有一點前後的寬度)
const SHARK_LAUNCH := Vector2(40, -560)
const STATUS_TIME := 8.0
const BLEED_RATE := 0.005
const SLOW_SCALE := 0.7
# 超必殺:極之番「漩渦」
const VORTEX_COST := 300
const VORTEX_STOCK := 3
const VORTEX_CHARGE := 1.0
const VORTEX_FIRE := 0.9
const VORTEX_END := 0.25
const VORTEX_TICK := 0.12
const VORTEX_DAMAGE := 50
const VORTEX_FINAL := 90
const VORTEX_SIZE := Vector2(1300, 150)
const VORTEX_HEIGHT := -66.0
const VORTEX_LANE := 75.0         # 縱深上打得到多遠(衝擊波粗 150:上下各一半)
const VORTEX_GROW := 0.22         # 衝擊波幾秒內伸到最長
const VORTEX_SLOW := 6.0
const WAVE_ART := 424.0           # 衝擊波的圖從起點到最前端多長(點陣圖像素,見 tools/pixelfx_custom/anifight/curse-wave.js)
# 咒力滿盈
const OVERFLOW_TIME := 30.0
const OVERFLOW_REGEN := 5.0       # 每秒自動恢復的氣量(20 秒一格)

enum Vortex { NONE, CHARGING, FIRING }


## 場上的一隻蜈蚣咒靈。
class Centipede:
	var node: Node2D
	var sprite: AnimatedSprite2D
	var bar: ColorRect
	var slot := 0            # 0:從本體這一側咬;1:繞到對手背後
	var ground := 0.0        # 牠所在的縱深(腳下地面的 y)
	var facing := 1
	var health := 0
	var cooldown := 0.0      # 還要多久才能再咬
	var biting := false
	var time := 0.0          # 這一口咬到第幾秒
	var fired := false
	var struck := false      # 對手這一次揮擊已經打過牠了
	var grace := 0.0         # 剛被招式掃到,暫時不會再被掃到


var _stock := STOCK_START
var _stock_clock := 0.0
var _stock_shown := -1           # 上次通知介面時的數值(有變才通知)

var _third_move: AttackData      # 第三下:只管時間,打飛與拉回由 _tick_third 自己算
var _fling_move: AttackData
var _pull_move: AttackData
var _kick_move: AttackData
var _fling_done := false
var _fling_hit := false
var _pull_done := false
var _pull_lane_time := 0.0       # 拉回來的途中:還要多久把人拉到自己這條縱深上

var _centipedes: Array[Centipede] = []
var _bite_move: AttackData

var _shark_move: AttackData
var _shark_pending := false
var _shark_leapt := false
var _shark_time := 0.0
var _shark_at := Vector2.ZERO    # 水的位置(在那條縱深的地面上)
var _shark_ground := 0.0         # 水所在的縱深
var _puddle: Node2D

var _vortex := Vortex.NONE
var _vortex_time := 0.0
var _vortex_tick := 0.0
var _vortex_dir := 1
var _vortex_origin := Vector2.ZERO
var _vortex_ground := 0.0        # 衝擊波所在的縱深(發射那一刻自己站的地方)
var _vortex_node: Node2D          # 身後的漩渦
var _wave_node: Node2D            # 射出去的衝擊波
var _wave_sprite: AnimatedSprite2D
var _wave_scale := 3.0            # 圖原本的顯示倍率
var _vortex_move: AttackData
var _vortex_final_move: AttackData

var _overflow_time := 0.0
var _regen_bank := 0.0
var _status_label: Label


func _ready() -> void:
	super()
	_preload_sheet(FX_DIR)
	_status_label = Label.new()
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", CURSE_COLOR.lightened(0.3))
	_status_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_status_label.add_theme_constant_override("outline_size", 5)
	_status_label.size = Vector2(240, 20)
	_status_label.position = Vector2(-120, -BODY_SIZE.y - 66)
	add_child(_status_label)


func _build_moves() -> void:
	super()
	# 游雲比拳腳長:前兩下的判定往前多伸一截
	_third_move = AttackData.make(0, PULL_AT, 0.0, THIRD_RECOVERY, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, false, 140.0)
	_kick_move = AttackData.make(80, 0.12, 0.16, 0.30, Vector2(72, -58), Vector2(124, 98), Vector2(560, -520), 0.0, true, 70.0)
	_ground_moves = [
		_staff(45, 0.07, 0.18, 0.32),
		_staff(55, 0.08, 0.20, 0.36),
		_third_move,
		_kick_move,
	]
	_air_move = AttackData.make(60, 0.05, 0.20, 0.10, Vector2(62, -40), Vector2(116, 70), Vector2(260, 0), 0.30, false, 0.0)
	_air_move.color = STAFF_COLOR
	_fling_move = AttackData.make(FLING_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, FLING_KNOCKBACK, 0.0, true, 0.0)
	_pull_move = AttackData.make(PULL_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.3, false, 0.0)
	_bite_move = AttackData.make(CENTIPEDE_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(90, 0), 0.24, false, 0.0)
	_bite_move.builds_energy = false
	_shark_move = AttackData.make(SHARK_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, SHARK_LAUNCH, 0.0, true, 0.0)
	_shark_move.builds_energy = false
	_vortex_move = AttackData.make(VORTEX_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(110, 0), 0.30, false, 0.0)
	_vortex_move.builds_energy = false
	_vortex_move.ignores_combo_limit = true
	_vortex_final_move = AttackData.make(VORTEX_FINAL, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(760, -560), 0.0, true, 0.0)
	_vortex_final_move.builds_energy = false
	_vortex_final_move.ignores_combo_limit = true


func _staff(damage: int, startup: float, recovery: float, hitstun: float) -> AttackData:
	var move := AttackData.make(damage, startup, 0.10, recovery, Vector2(84, -62), Vector2(132, 58), Vector2(170, 0), hitstun, false, 130.0)
	move.color = STAFF_COLOR
	return move


## 拿著游雲:揮擊畫成刀光那種長弧線(第四下是用腳踢的,畫成一般的弧線)。
func _slash_effect() -> String:
	return "swish" if _move == _kick_move else "slash"


## 一場新的對戰:咒靈顆數回到開場的 3 顆(之後整場延續,換回合不重置)。
func new_match() -> void:
	_stock = STOCK_START
	_stock_clock = 0.0
	_emit_stock()


func reset(spawn_position: Vector2, spawn_facing: int) -> void:
	_dismiss_centipedes(false)
	_clear_shark()
	_clear_vortex()
	_overflow_time = 0.0
	_regen_bank = 0.0
	_pull_lane_time = 0.0
	super(spawn_position, spawn_facing)
	_stock_shown = -1
	_emit_stock()


func _exit_tree() -> void:
	_dismiss_centipedes(false)
	_clear_shark()
	_clear_vortex()


func _physics_process(delta: float) -> void:
	super(delta)
	_tick_pull_lane(delta)
	_tick_stock(delta)
	_tick_centipedes(delta)
	_tick_shark(delta)
	_tick_vortex(delta)
	_tick_overflow(delta)
	_update_status()


# ---------- 咒靈顆數 ----------

func stock() -> int:
	return _stock


func meter_info() -> Dictionary:
	# 介面上是一排咒靈球("orbs");圖沒載到時才退回分成五段的長條
	return {
		"name": "咒靈", "color": CURSE_COLOR, "segments": STOCK_MAX, "text": "咒靈 %d" % _stock,
		"orbs": {"dir": FX_DIR, "full": "orb", "empty": "orb_empty"},
		"count": _stock, "max": STOCK_MAX, "progress": _stock_clock / STOCK_INTERVAL,
	}


## 回合進行中每 20 秒多一顆;計量條上看得到下一顆累積到哪裡。
func _tick_stock(delta: float) -> void:
	if _stock < STOCK_MAX and input_enabled and state != State.KO:
		_stock_clock += delta
		if _stock_clock >= STOCK_INTERVAL:
			_stock_clock -= STOCK_INTERVAL
			_stock += 1
	if _stock >= STOCK_MAX:
		_stock_clock = 0.0
	_emit_stock()


func _use_stock(amount: int) -> void:
	_stock = maxi(_stock - amount, 0)
	_emit_stock()


func _emit_stock() -> void:
	var ratio := (_stock + _stock_clock / STOCK_INTERVAL) / STOCK_MAX
	var shown := int(ratio * 400.0) + _stock * 1000
	if shown == _stock_shown:
		return
	_stock_shown = shown
	meter_changed.emit(ratio, _stock >= STOCK_MAX)


# ---------- 被動:氣越多普通攻擊越痛 ----------

func normal_power() -> float:
	return 1.0 + POWER_BONUS * clampf(float(energy) / POWER_ENERGY, 0.0, 1.0)


func _is_normal_attack(move: AttackData) -> bool:
	return move == _air_move or move == _fling_move or move == _pull_move or _ground_moves.has(move)


func _effective_move(move: AttackData) -> AttackData:
	var power := normal_power()
	if power <= 1.0 or not _is_normal_attack(move):
		return move
	var copy: AttackData = move.duplicate()
	copy.damage = int(round(move.damage * power))
	return copy


# ---------- 招式的出手條件 ----------

func _try_character_actions() -> bool:
	if _super_pressed() and energy < super_cost():
		# 漩渦放不出來(氣或咒靈不夠):把這一下按鍵丟掉,不留到之後
		_buffer.erase("super")
		return false
	if _skill2_pressed():
		if _stock >= 1 and not _shark_pending and _spend_energy(SHARK_COST):
			_use_stock(1)
			_start_shark()
			return true
		# 放不出來:把這一下按鍵丟掉,不留到之後
		_buffer.erase("skill2")
		return false
	if _skill1_pressed():
		if _stock >= 1 and _centipedes.size() < CENTIPEDE_MAX and _spend_energy(CENTIPEDE_COST):
			_use_stock(1)
			_start_centipede()
			return true
	return false


## 超必殺要 3 格氣加 3 顆咒靈;咒靈不夠或正在放就放不出來。
func super_cost() -> int:
	return VORTEX_COST if _stock >= VORTEX_STOCK and _vortex == Vortex.NONE else max_energy + 1


## 當替身、要放招式一或招式二:至少要有一顆咒靈才放得出來。
func prepare_copy(_skill: int) -> void:
	_stock = maxi(_stock, 1)


# ---------- 普通攻擊 ----------

func _start_attack(move: AttackData, combo_step: int) -> void:
	super(move, combo_step)
	if move == _third_move:
		_fling_done = false
		_fling_hit = false
		_pull_done = false


func _tick_attack(delta: float) -> void:
	if _move == _third_move:
		_tick_third()
	super(delta)


## 第三下:先一棍把人打飛,過一會兒游雲整個甩出去纏住對手,把人拉回身前。
func _tick_third() -> void:
	if not _fling_done and _state_time >= FLING_AT:
		_fling_done = true
		# 判定的位置是照自己這條線算的;對手的縱深差在打得到的範圍內,高低就和站在同一條線上一樣
		var center := Vector2(global_position.x + FLING_OFFSET.x * facing, ground_y - height() + FLING_OFFSET.y)
		_spawn_effect("slash", global_position, _bright(Color(STAFF_COLOR, 1.0), 1.3), 1.2, facing < 0, 0.0, true)
		if _rect_hits_opponent(center, FLING_SIZE):
			_fling_hit = _land(_effective_move(_fling_move))
			if not _hit_targets.has(opponent):
				_hit_targets.append(opponent)  # 打到了:可以取消接大招
	if not _pull_done and _state_time >= PULL_AT:
		_pull_done = true
		if _fling_hit:
			_pull_back()


func _pull_back() -> void:
	var foe := opponent
	if foe == null or foe.state != State.LAUNCHED or foe.is_invulnerable():
		return
	var ahead := (foe.global_position.x - global_position.x) * facing
	if ahead < 0.0 or ahead > PULL_REACH or not lane_hits(foe, PULL_LANE):
		return
	# 游雲伸直成一條線纏上去
	var hand := global_position + Vector2(facing * 34.0, -70.0)
	var chest := foe.global_position + CHEST
	var rope := _spawn_rect(Vector2(hand.distance_to(chest), 6.0), Color(STAFF_COLOR, 0.95), (hand + chest) / 2.0, 2)
	rope.rotation = (chest - hand).angle()
	var tween := rope.create_tween()
	tween.tween_property(rope, "modulate:a", 0.0, PULL_TIME)
	tween.tween_callback(rope.queue_free)
	Sfx.play("swing")
	foe.take_hit(_effective_move(_pull_move), self)
	if foe.state != State.LAUNCHED:
		return
	# 算好速度,讓人剛好在第四下踢出去的時候落到腳前。高低照他自己腳下的地面算;
	# 縱深另外拉(見 _tick_pull_lane):同樣的時間內把人拉到自己這條線上,第四下才踢得到
	var target := Vector2(clampf(global_position.x + facing * PULL_TO.x, arena_min_x, arena_max_x), foe.ground_y + PULL_TO.y)
	foe.velocity = (target - foe.global_position) / PULL_TIME - Vector2(0, GRAVITY * PULL_TIME * 0.5)
	_pull_lane_time = PULL_TIME


## 游雲拉人的途中:把他的縱深也拉過來(離地的高度不變)。他落地、脫出、被別的東西打走就不拉了。
func _tick_pull_lane(delta: float) -> void:
	if _pull_lane_time <= 0.0:
		return
	var foe := opponent
	if foe == null or foe.state != State.LAUNCHED or foe.is_invulnerable() or state == State.KO:
		_pull_lane_time = 0.0
		return
	foe.lane_toward(ground_y, absf(foe.ground_y - ground_y) * minf(delta / _pull_lane_time, 1.0))
	_pull_lane_time -= delta


# ---------- 招式一:蜈蚣型咒靈 ----------

func _start_centipede() -> void:
	_face_opponent()
	_callout("咒靈操術", CURSE_COLOR, "powerup")
	_start_cast(CENTIPEDE_CAST, CENTIPEDE_RELEASE, _summon_centipede)


func _summon_centipede() -> void:
	if _centipedes.size() >= CENTIPEDE_MAX:
		return
	var centipede := Centipede.new()
	for other in _centipedes:
		if other.slot == 0:
			centipede.slot = 1
	centipede.facing = facing
	centipede.health = CENTIPEDE_HEALTH
	centipede.cooldown = CENTIPEDE_FIRST
	centipede.node = Node2D.new()
	centipede.node.z_index = 1
	get_parent().add_child(centipede.node)
	# 從自己身前、自己站的這條線上冒出來
	centipede.ground = ground_y
	centipede.node.global_position = Vector2(clampf(global_position.x + facing * 90.0, arena_min_x, arena_max_x), centipede.ground)
	centipede.sprite = _sheet_sprite(FX_DIR, "centipede")
	if centipede.sprite != null:
		centipede.sprite.scale *= CENTIPEDE_SCALE
		centipede.node.add_child(centipede.sprite)
	else:
		var body := ColorRect.new()
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.color = Color(0.5, 0.18, 0.22)
		body.size = Vector2(CENTIPEDE_BODY.x, 22)
		body.position = Vector2(-CENTIPEDE_BODY.x / 2.0, -24)
		centipede.node.add_child(body)
	# 頭上一條小小的血條
	var back := ColorRect.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.color = Color(0.08, 0.06, 0.1, 0.85)
	back.size = Vector2(64, 6)
	back.position = Vector2(-32, -70)
	centipede.node.add_child(back)
	centipede.bar = ColorRect.new()
	centipede.bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centipede.bar.color = CURSE_COLOR
	centipede.bar.size = Vector2(60, 2)
	centipede.bar.position = Vector2(2, 2)
	back.add_child(centipede.bar)
	_centipedes.append(centipede)
	_curse_puff(centipede.node.global_position + Vector2(0, -24))


func centipede_count() -> int:
	return _centipedes.size()


## 咒靈冒出來、被打散時的一團紫色咒力。
func _curse_puff(at: Vector2) -> void:
	_spawn_effect("blast", at, _bright(CURSE_COLOR, 1.3), 0.45)


## 蜈蚣要爬到哪裡:第一隻從本體這一側靠近,第二隻繞到對手背後。
func _centipede_target(centipede: Centipede) -> float:
	var foe_x := opponent.global_position.x
	var side := signf(foe_x - global_position.x)
	if side == 0.0:
		side = float(facing)
	var from := -side if centipede.slot == 0 else side
	var x := foe_x + from * (CENTIPEDE_HEAD + 44.0)
	if x < arena_min_x + 8.0 or x > arena_max_x - 8.0:
		x = foe_x - from * (CENTIPEDE_HEAD + 84.0)  # 對手貼著場邊:改到另一邊,離遠一點才不會疊在一起
	return clampf(x, arena_min_x, arena_max_x)


func _tick_centipedes(delta: float) -> void:
	if _centipedes.is_empty():
		return
	if state == State.KO or opponent == null:
		_dismiss_centipedes(true)
		return
	_check_centipede_swings()
	var foe := opponent
	for centipede: Centipede in _centipedes.duplicate():
		if not _centipedes.has(centipede) or not is_instance_valid(centipede.node):
			continue
		centipede.cooldown = maxf(centipede.cooldown - delta, 0.0)
		centipede.grace = maxf(centipede.grace - delta, 0.0)
		var at := centipede.node.global_position
		if centipede.biting:
			centipede.time += delta
			if not centipede.fired and centipede.time >= CENTIPEDE_WINDUP:
				centipede.fired = true
				_centipede_bite(centipede)
			if centipede.time >= CENTIPEDE_WINDUP + CENTIPEDE_RECOVER:
				centipede.biting = false
				centipede.cooldown = CENTIPEDE_INTERVAL
				_centipede_play(centipede, "centipede")
		else:
			var target := _centipede_target(centipede)
			var gap := target - at.x
			if absf(foe.global_position.x - at.x) > 1.0:
				centipede.facing = int(signf(foe.global_position.x - at.x))
			if absf(gap) > 6.0:
				at.x += signf(gap) * minf(CENTIPEDE_SPEED * delta, absf(gap))
			# 縱深上也往對手那條線爬(爬得比人走得慢)
			centipede.ground = move_toward(centipede.ground, clampf(foe.ground_y, LANE_TOP, LANE_BOTTOM), CENTIPEDE_LANE_SPEED * delta)
			var head := at.x + centipede.facing * CENTIPEDE_HEAD
			if centipede.cooldown <= 0.0 and input_enabled and not foe.is_invulnerable() \
					and absf(foe.global_position.x - head) <= CENTIPEDE_REACH and foe.height() <= 80.0 \
					and absf(foe.ground_y - centipede.ground) <= CENTIPEDE_ALIGN:
				centipede.biting = true
				centipede.time = 0.0
				centipede.fired = false
				_centipede_play(centipede, "centipede_bite")
		at.y = centipede.ground
		centipede.node.global_position = at
		# 比對手靠外面(靠近鏡頭)就畫在他前面,靠裡面就畫在他後面
		centipede.node.z_index = foe.z_index + (1 if centipede.ground >= foe.ground_y - 0.5 else -1)
		if centipede.sprite != null:
			centipede.sprite.flip_h = centipede.facing < 0


func _centipede_play(centipede: Centipede, animation: String) -> void:
	if centipede.sprite != null and centipede.sprite.sprite_frames.has_animation(animation):
		centipede.sprite.play(animation)


## 咬一口:只咬得到牠那條線上的人。挨打的方向照蜈蚣的位置算,所以出手的那一刻先把自己「借放」到牠那裡。
func _centipede_bite(centipede: Centipede) -> void:
	var from := Vector2(centipede.node.global_position.x, centipede.ground)
	var center := from + Vector2(centipede.facing * (CENTIPEDE_HEAD + 8.0), -44.0)
	Sfx.play("rika_claw")
	if not _rect_hits_opponent(center, CENTIPEDE_BITE_SIZE, centipede.ground):
		return
	var own_position := global_position
	var own_facing := facing
	global_position = from
	facing = centipede.facing
	opponent.take_hit(_bite_move, self)
	global_position = own_position
	facing = own_facing


## 蜈蚣會被打到的範圍。frame_ground 是「拿來比的那條線」:高低是比離各自地面的高度,
## 所以把牠當成站在那條線上來算(和 Fighter._rect_hits_opponent 比人的方式一樣)。
func _centipede_rect(centipede: Centipede, frame_ground: float) -> Rect2:
	var x := centipede.node.global_position.x
	return Rect2(x - CENTIPEDE_BODY.x / 2.0, frame_ground - CENTIPEDE_BODY.y, CENTIPEDE_BODY.x, CENTIPEDE_BODY.y)


## 對手的普通攻擊掃到蜈蚣:要和牠在同一條線上(縱深差在 LANE_REACH 以內)才打得到;同一下揮擊只算一次。
func _check_centipede_swings() -> void:
	var foe := opponent
	var swing := foe.swing_rect()
	if not swing.has_area():
		for centipede in _centipedes:
			centipede.struck = false
		return
	# 他的攻擊框已經照「我」的縱深上下移過了(見 Fighter._check_hits):先還原成在他自己那條線上的高度
	swing.position.y -= foe._hit_shape.position.y - foe._hit_base_y
	for centipede: Centipede in _centipedes.duplicate():
		if centipede.struck or absf(foe.ground_y - centipede.ground) > LANE_REACH:
			continue
		if swing.intersects(_centipede_rect(centipede, foe.ground_y)):
			centipede.struck = true
			_hurt_centipede(centipede, foe.swing_damage())


## 對手的招式(飛行道具、範圍技)掃過場上:碰到的蜈蚣扣一大截血。連續判定的招式短時間內只算一次。
## 招式所在的縱深(from_ground)和蜈蚣那條線差太多就掃不到;沒給縱深的當作就在牠那條線上。
func swept_by(center: Vector2, rect_size: Vector2, from_ground: float = NAN, lane_reach: float = LANE_REACH) -> void:
	if _centipedes.is_empty():
		return
	var area := Rect2(center - rect_size / 2.0, rect_size)
	for centipede: Centipede in _centipedes.duplicate():
		var frame := centipede.ground if is_nan(from_ground) else from_ground
		if centipede.grace > 0.0 or absf(centipede.ground - frame) > lane_reach:
			continue
		if area.intersects(_centipede_rect(centipede, frame)):
			centipede.grace = CENTIPEDE_SWEEP_GRACE
			_hurt_centipede(centipede, CENTIPEDE_SWEEP_DAMAGE)


func _hurt_centipede(centipede: Centipede, damage: int) -> void:
	centipede.health -= maxi(damage, 1)
	_spawn_effect("spark", centipede.node.global_position + Vector2(0, -28), SPARK_COLOR, 1.0)
	if centipede.health <= 0:
		_remove_centipede(centipede, true)
		return
	Sfx.play("hit_light")
	centipede.bar.size.x = 60.0 * centipede.health / CENTIPEDE_HEALTH


func _remove_centipede(centipede: Centipede, announce: bool) -> void:
	_centipedes.erase(centipede)
	if is_instance_valid(centipede.node):
		if announce and is_inside_tree():
			_curse_puff(centipede.node.global_position + Vector2(0, -24))
			Sfx.play("down")
		centipede.node.queue_free()


func _dismiss_centipedes(announce: bool) -> void:
	for centipede: Centipede in _centipedes.duplicate():
		_remove_centipede(centipede, announce)


# ---------- 招式二:鯊魚型咒靈 ----------

func _start_shark() -> void:
	_face_opponent()
	_shark_pending = true
	_shark_leapt = false
	_shark_time = -1.0  # 還沒放出來
	_callout("咒靈操術", WATER_COLOR, "powerup")
	_start_cast(SHARK_CAST, SHARK_RELEASE, _release_shark)


## 水出現在對手現在站的地方、他腳下那條線的地面上(對手之後左右走開、往裡往外走開就咬不到)。
func _release_shark() -> void:
	var x := opponent.global_position.x if opponent != null else global_position.x + facing * 200.0
	_shark_ground = opponent.ground_y if opponent != null else ground_y
	_shark_at = Vector2(clampf(x, arena_min_x, arena_max_x), _shark_ground)
	_shark_time = SHARK_DELAY
	_free_puddle()
	_puddle = _sheet_prop(FX_DIR, "puddle", Vector2(132, 14), Color(0.12, 0.18, 0.36, 0.9))
	_puddle.z_index = 0
	_puddle.global_position = _shark_at + Vector2(0, 2)
	Sfx.play("teleport")


func _tick_shark(delta: float) -> void:
	if not _shark_pending:
		return
	if _shark_time < 0.0:
		# 還在結印:被打斷就沒了
		if state != State.CAST:
			_clear_shark()
		return
	_shark_time -= delta
	if not _shark_leapt and _shark_time <= SHARK_LEAP:
		_shark_leapt = true
		var shark := _spawn_sheet_effect(FX_DIR, "shark", _shark_at)
		if shark != null:
			shark.z_index = 2
		Sfx.play("rika_claw")
	if _shark_time > 0.0:
		return
	if _rect_hits_opponent(_shark_at + Vector2(0, -SHARK_SIZE.y / 2.0), SHARK_SIZE, _shark_ground, SHARK_LANE) and _land(_shark_move):
		opponent.bleed(STATUS_TIME, BLEED_RATE)
		opponent.slow(STATUS_TIME, SLOW_SCALE)
		screen_shake.emit(9.0)
	_shark_pending = false
	# 水留一下才退掉
	if is_instance_valid(_puddle):
		var puddle := _puddle
		var tween := puddle.create_tween()
		tween.tween_interval(0.45)
		tween.tween_property(puddle, "modulate:a", 0.0, 0.25)
		tween.tween_callback(puddle.queue_free)
	_puddle = null


func _free_puddle() -> void:
	if is_instance_valid(_puddle):
		_puddle.queue_free()
	_puddle = null


func _clear_shark() -> void:
	_shark_pending = false
	_free_puddle()


# ---------- 超必殺:極之番「漩渦」 ----------

func _start_super() -> void:
	_use_stock(VORTEX_STOCK)
	_face_opponent()
	_clear_vortex()
	_vortex = Vortex.CHARGING
	_vortex_time = VORTEX_CHARGE
	_vortex_dir = facing
	_callout("極之番「漩渦」", CURSE_COLOR, "cannon_charge")
	_vortex_node = _sheet_prop(FX_DIR, "vortex", Vector2(120, 120), Color(CURSE_COLOR, 0.8))
	_vortex_node.z_index = 0
	_place_vortex(0.0)
	# 節奏由 _tick_vortex 自己推進
	_start_cast(VORTEX_CHARGE + VORTEX_FIRE + VORTEX_END, INF, Callable())


## 漩渦在身後上方,蓄力時越轉越大。
func _place_vortex(grown: float) -> void:
	if not is_instance_valid(_vortex_node):
		return
	_vortex_node.global_position = global_position + Vector2(-_vortex_dir * 64.0, -150.0)
	_vortex_node.scale = Vector2.ONE * lerpf(0.3, 1.0, grown)


func _tick_vortex(delta: float) -> void:
	if _vortex == Vortex.NONE:
		return
	if state != State.CAST:
		_clear_vortex()  # 被打斷:漩渦散掉
		return
	_vortex_time -= delta
	if _vortex == Vortex.CHARGING:
		_place_vortex(1.0 - _vortex_time / VORTEX_CHARGE)
		if _vortex_time <= 0.0:
			_fire_vortex()
		return
	# 發射中:衝擊波往前伸,每隔一小段時間判定一次,最後一下擊飛
	var elapsed := VORTEX_FIRE - _vortex_time
	var length := VORTEX_SIZE.x * clampf(elapsed / VORTEX_GROW, 0.05, 1.0)
	_place_wave(length)
	_vortex_tick -= delta
	if _vortex_tick <= 0.0:
		_vortex_tick = VORTEX_TICK
		var center := _vortex_origin + Vector2(_vortex_dir * length / 2.0, 0.0)
		if _rect_hits_opponent(center, Vector2(length, VORTEX_SIZE.y), _vortex_ground, VORTEX_LANE):
			var last := _vortex_time <= VORTEX_TICK
			if _land(_vortex_final_move if last else _vortex_move):
				opponent.slow(VORTEX_SLOW, SLOW_SCALE)
	if _vortex_time <= 0.0:
		_end_vortex()


func _fire_vortex() -> void:
	_vortex = Vortex.FIRING
	_vortex_time = VORTEX_FIRE
	_vortex_tick = 0.0
	# 衝擊波留在發射那一刻自己站的那條線上
	_vortex_ground = ground_y
	_vortex_origin = Vector2(global_position.x + _vortex_dir * 46.0, _vortex_ground + VORTEX_HEIGHT)
	Sfx.play("cannon_fire")
	screen_shake.emit(10.0)
	_wave_node = Node2D.new()
	_wave_node.z_index = 1
	get_parent().add_child(_wave_node)
	_wave_node.global_position = _vortex_origin
	_wave_node.scale.x = _vortex_dir
	_wave_sprite = _sheet_sprite(FX_DIR, "wave")
	if _wave_sprite != null:
		# 圖的對齊點在洪流的起點;橫向拉到現在的長度,最前端的大口跟著往前推
		_wave_scale = _wave_sprite.scale.y
		_wave_node.add_child(_wave_sprite)
	else:
		# 沒有點陣圖:一條紫色的光束
		var beam := ColorRect.new()
		beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beam.color = Color(CURSE_COLOR, 0.85)
		beam.size = VORTEX_SIZE
		beam.position = Vector2(0, -VORTEX_SIZE.y / 2.0)
		_wave_node.add_child(beam)
	_place_wave(VORTEX_SIZE.x * 0.05)


## 衝擊波伸到 length 這麼長:整張圖橫向拉長,最前端張開的大口剛好在判定的盡頭。
func _place_wave(length: float) -> void:
	if not is_instance_valid(_wave_node) or _wave_sprite == null:
		return
	_wave_sprite.scale.x = length / WAVE_ART


## 放完:衝擊波散掉,自己進入咒力滿盈。
func _end_vortex() -> void:
	_fade_vortex_nodes()
	_vortex = Vortex.NONE
	_overflow_time = OVERFLOW_TIME
	_regen_bank = 0.0
	_cast_duration = _state_time + VORTEX_END
	_callout("咒力滿盈", CURSE_COLOR, "overflow")
	_power_burst(CURSE_COLOR)


func _fade_vortex_nodes() -> void:
	for node: Node2D in [_vortex_node, _wave_node]:
		if is_instance_valid(node):
			var tween := node.create_tween()
			tween.tween_property(node, "modulate:a", 0.0, 0.22)
			tween.tween_callback(node.queue_free)
	_vortex_node = null
	_wave_node = null
	_wave_sprite = null


func _clear_vortex() -> void:
	_vortex = Vortex.NONE
	for node: Node2D in [_vortex_node, _wave_node]:
		if is_instance_valid(node):
			node.queue_free()
	_vortex_node = null
	_wave_node = null
	_wave_sprite = null


# ---------- 咒力滿盈 ----------

func overflowing() -> bool:
	return _overflow_time > 0.0


func _tick_overflow(delta: float) -> void:
	if not overflowing():
		return
	_overflow_time = maxf(_overflow_time - delta, 0.0)
	if state == State.KO or energy_sealed():
		_regen_bank = 0.0
		return
	# 氣量是整數,不足 1 點的部分先存著
	_regen_bank += OVERFLOW_REGEN * delta
	var whole := int(_regen_bank)
	if whole > 0:
		_regen_bank -= whole
		_set_energy(energy + whole)


# ---------- 電腦操作 ----------

## 決定存氣的回合:咒靈還夠放漩渦的話,先不放招式,把 3 格氣和 3 顆咒靈留給超必殺。
func ai_saving_energy() -> bool:
	return ai_saves_this_round and _stock >= VORTEX_STOCK and not overflowing()


func _ai_save_chance() -> float:
	return 0.4


## 蜈蚣在哪裡都能叫:有氣、有咒靈、場上還沒滿才叫。
func ai_skill_range() -> float:
	if ai_saving_energy() or _stock < 1 or _centipedes.size() >= CENTIPEDE_MAX or energy < CENTIPEDE_COST:
		return 0.0
	return 900.0


## 蜈蚣是叫出來自己爬過去的、鯊魚的水直接出現在對手腳下:兩招都不用先對齊縱深。
func ai_skill_lane() -> float:
	return INF


func ai_skill2_lane() -> float:
	return INF


## 漩渦的衝擊波很粗,不用對得很準(留一點餘裕:蓄力的一秒裡對手還會走動)。
func ai_super_lane() -> float:
	return VORTEX_LANE - 15.0


## 鯊魚:水出現在對手腳下,距離不限;對手在半空或倒地時不放(咬不到)。
func ai_skill2_ready() -> bool:
	if _stock < 1 or _shark_pending or energy < SHARK_COST or opponent == null:
		return false
	return opponent.on_ground() and not opponent.is_invulnerable()


func ai_skill2_range() -> float:
	return 900.0


## 漩渦:氣和咒靈都夠、對手在前方衝擊波打得到的地方就放。
func ai_wants_super() -> bool:
	if energy < VORTEX_COST or _stock < VORTEX_STOCK or _vortex != Vortex.NONE or opponent == null:
		return false
	return absf(opponent.global_position.x - global_position.x) <= VORTEX_SIZE.x * 0.7 and opponent.height() <= 120.0


## 要蓄力一秒,期間被打就白費了。
func ai_super_is_safe() -> bool:
	return _ai_opponent_cannot_interrupt(380.0)


func ai_energy_reserve() -> int:
	return CENTIPEDE_COST if _stock >= 1 and _centipedes.size() < CENTIPEDE_MAX else 0


# ---------- 顯示 ----------

func _update_status() -> void:
	_status_label.text = "咒力滿盈 %d" % ceili(_overflow_time) if overflowing() else ""

# ---------- 開場演出 ----------

## 開場:三顆咒靈玉繞著身體打轉,最後收進手裡。
func intro_length() -> float:
	return 1.9


func _intro_step(time: float) -> void:
	var center := _intro_point(0.0, 66.0)
	if _intro_at(0.15):
		scripted_pose("cast")
		for index in 3:
			_intro_keep(_sheet_prop(FX_DIR, "orb", Vector2(20, 20), CURSE_COLOR))
		Sfx.play("shikigami")
	var radius := 64.0 * (1.0 - smoothstep(1.2, 1.5, time))
	for index in 3:
		var orb := _intro_node(index)
		if orb != null:
			var angle := time * 5.0 + index * TAU / 3.0
			orb.global_position = center + Vector2(cos(angle) * radius, sin(angle) * radius * 0.45)
			orb.z_index = 3 if sin(angle) > 0.0 else -1
	if _intro_at(0.5):
		_intro_line("來,盡情互相詛咒吧", CURSE_COLOR)
	if _intro_at(1.5):
		for index in 3:
			_intro_drop(index)
		_spawn_effect("flash", center, _bright(CURSE_COLOR), 1.1)
		scripted_pose("idle")
