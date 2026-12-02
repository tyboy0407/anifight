class_name FrierenFighter
extends Fighter
## 以芙莉蓮為藍本的角色。魔力量龐大:氣量上限 10 格(在 frieren.tscn 設定 max_energy = 1000)。
## 沒有近身招式,普通攻擊和三招都是從法杖前的魔法陣放出去的魔法。
##
## 全自動防禦魔法(血條下方的一排魔法陣):開場 3 個,每 12 秒自動補 1 個,最多 8 個,整場對戰延續
##   (每回合開始至少有 3 個)。被打中時自動用掉一個,把那一下完全擋掉:不扣血、不硬直、動作不中斷。
##   自己防禦住的攻擊不會用到魔法陣。
##
##   普通攻擊(按兩下):在身前畫出小魔法陣,0.3 秒後射出 4 顆魔力彈;接著一道光束連續命中後把人擊飛。
##   連續光束魔法(skill,1 到 5 格):短暫蓄力後射出一道光束;按住不放就一道接一道射,每一道 1 格氣,最多 5 道。
##   魔力解放(上 + skill,不耗氣,冷卻 25 秒):恢復 5 格氣,進入魔力增幅:下一個招式(含大招)傷害 +30%。
##   古代精靈魔法・元素轟炸(下 + special,6 格):飄上半空,凝聚火、水、雷、風並在天上展開巨大的魔法陣;
##     3 秒後對地面轟炸 8 秒。轟炸擋不住,只能看地上的預告閃開。
##     凝聚的 3 秒可以被打斷(魔法陣擋不下的那一下),轟炸開始後到結束她都在半空中、無敵、不能做別的事。

const FX_DIR := "res://assets/frieren_fx"
const MANA_COLOR := Color(0.72, 0.86, 1.0)
const WARD_COLOR := Color(0.45, 0.72, 1.0)
const AMP_COLOR := Color(0.8, 0.72, 1.0)
const CHEST := Vector2(0, -60)
const CAST_POINT := Vector2(86, -76)    # 魔法陣立在哪裡(相對腳底,面向右的時候)
const BEAM_ART := 200.0                 # 光束的圖有多長(點陣圖像素,見 tools/import_pixelfx.py)

# 全自動防禦魔法
const WARD_MAX := 8
const WARD_START := 3
const WARD_INTERVAL := 12.0
# 普通攻擊第一下:魔力彈
const VOLLEY_AT := 0.30                 # 畫出魔法陣之後幾秒射出第一顆
const VOLLEY_GAP := 0.08
const VOLLEY_HEIGHTS: Array[float] = [-10.0, 8.0, -4.0, 12.0]  # 每一顆從魔法陣的哪個高度飛出去
const VOLLEY_DAMAGE := 20
const VOLLEY_SPEED := 1150.0
const VOLLEY_REACH := 520.0
const VOLLEY_FROM := 36.0               # 從身前多遠開始算判定(貼身的對手也打得到)
const BOLT_SIZE := Vector2(34, 26)
# 普通攻擊第二下:光束
const RAY_AT := 0.14
const RAY_TICK := 0.09
const RAY_TICKS := 3                    # 連續命中幾下,之後再一下擊飛
const RAY_DAMAGE := 24
const RAY_FINAL := 60
const RAY_LENGTH := 480.0
const RAY_HEIGHT := 44.0
# 招式一:連續光束魔法
const BEAM_COST := 100
const BEAM_CHARGE := 0.32               # 短暫蓄力
const BEAM_GAP := 0.34                  # 兩道光束之間隔多久
const BEAM_MAX := 5
const BEAM_DAMAGE := 90
const BEAM_LENGTH := 680.0
const BEAM_HEIGHT := 58.0
const BEAM_END := 0.3
# 招式二:魔力解放
const RELEASE_COOLDOWN := 25.0
const RELEASE_GAIN := 500
const RELEASE_COPY_GAIN := 200          # 被拷貝去用的時候,只替拷貝的人恢復這麼多
const RELEASE_CAST := 0.55
const RELEASE_AT := 0.3
const AMP_SCALE := 1.3
# 超必殺:古代精靈魔法・元素轟炸
const BOMB_COST := 600
const BOMB_CHARGE := 3.0
const BOMB_TIME := 8.0
const BOMB_END := 0.35
const HOVER_HEIGHT := 120.0
const HOVER_RISE := 0.6
const SKY_HEIGHT := 350.0               # 天上的魔法陣離地多高
const SKY_SCALE := 0.9                  # 魔法陣完全展開時的大小(相對原圖)
const STRIKE_GAP := 0.25                # 每隔多久落下一發
const STRIKE_DAMAGE := 95
const STRIKE_FALL := 0.12               # 圖從出現到打到地面要多久(見 element-strike.js)
const STRIKE_REACH := 300.0             # 從地面往上多高都算打到(跳起來躲不掉)
const STRIKE_SPREAD := 400.0            # 亂落的那幾發離對手最遠多遠
const STRIKE_MERCY := 0.7               # 打中一發之後,這麼久之內其他幾發打不到他(被轟到半空的人不會一路被追打到落地)
## 四種元素:火的範圍最大、落雷最窄但預告最短。順序就是輪流落下的順序。
const AI_POINT_BLANK := 170.0           # 電腦:對手比這個距離還近就算貼身
const AI_REST := 1.0                    # 電腦:打完一套普攻之後歇多久
const ELEMENTS: Array[Dictionary] = [
	{"id": "fire", "color": Color(1.0, 0.56, 0.24), "warn": 0.62, "width": 190.0, "sound": "fireball"},
	{"id": "water", "color": Color(0.36, 0.72, 1.0), "warn": 0.55, "width": 140.0, "sound": "teleport"},
	{"id": "thunder", "color": Color(1.0, 0.9, 0.35), "warn": 0.42, "width": 110.0, "sound": "thunder"},
	{"id": "wind", "color": Color(0.5, 0.95, 0.66), "warn": 0.55, "width": 160.0, "sound": "swing"},
]

enum Bomb { NONE, CHARGE, RAIN }


## 飛出去的一顆魔力彈。
class Bolt:
	var node: Node2D
	var velocity := Vector2.ZERO
	var left := 0.0          # 還能飛多遠
	var move: AttackData


## 元素轟炸的一發:先在地上預告,時間到了才落下。
class Strike:
	var x := 0.0
	var time := 0.0          # 還有多久打到地面
	var element := 0
	var mark: Node2D
	var falling := false     # 落下的圖放出來了沒


var _wards := WARD_START
var _ward_clock := 0.0
var _ward_shown := -1

var _volley_move: AttackData     # 只管時間;判定在魔力彈身上
var _bolt_move: AttackData
var _volley_fired := 0
var _bolts: Array[Bolt] = []
var _ray_move: AttackData        # 只管時間;判定在 _tick_ray
var _ray_hit: AttackData
var _ray_final_hit: AttackData
var _ray_count := 0
var _circle_node: Node2D

var _beaming := false
var _beam_time := 0.0
var _beam_count := 0
var _beam_amp := false
var _beam_hit: AttackData
var _beam_last_hit: AttackData
var _beam_hit_amp: AttackData
var _beam_last_hit_amp: AttackData

var _release_cooldown := 0.0
var _amp := false                # 魔力增幅:下一個招式傷害提高

var _bomb := Bomb.NONE
var _bomb_time := 0.0
var _bomb_amp := false
var _bomb_from := Vector2.ZERO   # 開始飄起來的位置(腳底)
var _strike_clock := 0.0
var _strike_index := 0
var _strike_mercy := 0.0
var _strikes: Array[Strike] = []
var _strike_hit: AttackData
var _strike_hit_amp: AttackData
var _sky_node: Node2D
var _motes: Array[ColorRect] = []

var _floor_y := 0.0
var _ai_rest := 0.0              # 電腦操作:打完一套普攻之後歇一下再出手
var _status_label: Label


func _ready() -> void:
	super()
	_preload_sheet(FX_DIR)
	_floor_y = global_position.y
	_status_label = Label.new()
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", AMP_COLOR.lightened(0.3))
	_status_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_status_label.add_theme_constant_override("outline_size", 5)
	_status_label.size = Vector2(240, 20)
	_status_label.position = Vector2(-120, -BODY_SIZE.y - 66)
	add_child(_status_label)


func _build_moves() -> void:
	super()
	_volley_move = AttackData.make(0, VOLLEY_AT + VOLLEY_GAP * (VOLLEY_HEIGHTS.size() - 1) + 0.02, 0.0, 0.38,
			Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, false, 0.0)
	_ray_move = AttackData.make(0, RAY_AT + RAY_TICK * RAY_TICKS + 0.03, 0.0, 0.62, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, false, 0.0)
	_ground_moves = [_volley_move, _ray_move]
	# 空中:法杖往下一揮
	_air_move = AttackData.make(55, 0.06, 0.20, 0.10, Vector2(50, -34), Vector2(92, 64), Vector2(240, 0), 0.30, false, 0.0)
	_bolt_move = AttackData.make(VOLLEY_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(70, 0), 0.32, false, 0.0)
	_ray_hit = AttackData.make(RAY_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(40, 0), 0.3, false, 0.0)
	_ray_final_hit = AttackData.make(RAY_FINAL, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(380, -400), 0.0, true, 0.0)
	# 硬直比兩道光束的間隔短一點:挨了一道的人來得及擋下一道(不是打中第一道就整串吃到底)
	_beam_hit = AttackData.make(BEAM_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(120, 0), BEAM_GAP - 0.06, false, 0.0)
	_beam_hit.builds_energy = false
	_beam_last_hit = AttackData.make(BEAM_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(620, -460), 0.0, true, 0.0)
	_beam_last_hit.builds_energy = false
	_beam_hit_amp = _boosted(_beam_hit)
	_beam_last_hit_amp = _boosted(_beam_last_hit)
	_strike_hit = AttackData.make(STRIKE_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(220, -540), 0.0, true, 0.0)
	_strike_hit.builds_energy = false
	_strike_hit.unblockable = true
	_strike_hit_amp = _boosted(_strike_hit)


## 魔力增幅版的招式:數值一樣,傷害提高。
func _boosted(move: AttackData) -> AttackData:
	var copy := move.duplicate() as AttackData
	copy.damage = int(round(move.damage * AMP_SCALE))
	return copy


## 一場新的對戰:防禦魔法陣回到開場的數量(之後整場延續,換回合不重置)。
func new_match() -> void:
	_wards = WARD_START
	_ward_clock = 0.0
	_ward_shown = -1
	_emit_wards()


func reset(spawn_position: Vector2, spawn_facing: int) -> void:
	_clear_moves()
	_release_cooldown = 0.0
	_amp = false
	_wards = maxi(_wards, WARD_START)  # 每回合開始至少有開場的數量
	_floor_y = spawn_position.y
	super(spawn_position, spawn_facing)
	_ward_shown = -1
	_emit_wards()


func _exit_tree() -> void:
	_clear_moves()


func _clear_moves() -> void:
	for bolt: Bolt in _bolts:
		if is_instance_valid(bolt.node):
			bolt.node.queue_free()
	_bolts.clear()
	_free_circle()
	_beaming = false
	_end_bomb(false)


func _physics_process(delta: float) -> void:
	super(delta)
	if is_on_floor():
		_floor_y = global_position.y
	if input_enabled:
		_release_cooldown = maxf(_release_cooldown - delta, 0.0)
	_ai_rest = AI_REST if state == State.ATTACK else maxf(_ai_rest - delta, 0.0)
	_tick_wards(delta)
	_tick_chain()
	_tick_bolts(delta)
	_tick_beams(delta)
	_tick_bomb(delta)
	_tick_circle()
	_update_status()


# ---------- 全自動防禦魔法 ----------

func wards() -> int:
	return _wards


func meter_info() -> Dictionary:
	if puppet_of != null:
		return {}
	return {
		"name": "防禦魔法", "color": WARD_COLOR, "segments": WARD_MAX, "text": "防禦魔法 %d" % _wards,
		"orbs": {"dir": FX_DIR, "full": "ward", "empty": "ward_empty"},
		"count": _wards, "max": WARD_MAX, "progress": _ward_clock / WARD_INTERVAL,
	}


func _tick_wards(delta: float) -> void:
	if puppet_of != null:
		return
	if _wards < WARD_MAX and input_enabled and state != State.KO:
		_ward_clock += delta
		if _ward_clock >= WARD_INTERVAL:
			_ward_clock -= WARD_INTERVAL
			_wards += 1
	if _wards >= WARD_MAX:
		_ward_clock = 0.0
	_emit_wards()


func _emit_wards() -> void:
	if puppet_of != null:
		return
	var ratio := (_wards + _ward_clock / WARD_INTERVAL) / WARD_MAX
	var shown := int(ratio * 400.0) + _wards * 1000
	if shown == _ward_shown:
		return
	_ward_shown = shown
	meter_changed.emit(ratio, _wards >= WARD_MAX)


## 這一下由防禦魔法擋掉了沒。自己防禦得住的攻擊不用魔法陣;本來就打不到她的時候也不用。
func _ward_blocks(attacker: Fighter, guardable: bool) -> bool:
	if puppet_of != null or _wards <= 0 or is_invulnerable():
		return false
	var side := int(signf(attacker.global_position.x - global_position.x)) if attacker != null else -facing
	if side == 0:
		side = -attacker.facing
	if guardable and state == State.GUARD and facing == side:
		return false
	_wards -= 1
	_emit_wards()
	Sfx.play("guard")
	var plate := _spawn_sheet_effect(FX_DIR, "ward_block", global_position)
	if plate != null:
		plate.scale.x *= side  # 圖是擋右邊來的攻擊
	else:
		_spawn_effect("guard", global_position, _bright(WARD_COLOR, 1.3), 1.0, side < 0)
	# 近身打上來的人像打在牆上一樣頓一下
	if attacker != null and attacker.state == State.ATTACK:
		attacker.hitstop(HITSTOP_GUARD)
	return true


func take_hit(move: AttackData, attacker: Fighter) -> void:
	if _ward_blocks(attacker, not move.unblockable):
		return
	super(move, attacker)


## 定身類的招式(例如無量空處)也算一次攻擊:有魔法陣就擋掉。轟炸中(無敵)完全不受影響。
func stun(duration: float, damage: int = 0, stun_damage_scale: float = 1.0) -> void:
	if _bomb == Bomb.RAIN:
		return
	if state not in [State.KO, State.TELEPORT, State.BURST, State.SCRIPTED] and _ward_blocks(opponent, false):
		return
	super(duration, damage, stun_damage_scale)


## 不造成傷害的打斷效果:還有魔法陣的時候無效(不會用掉魔法陣)。
func stagger(duration: float) -> void:
	if _bomb == Bomb.RAIN or (puppet_of == null and _wards > 0):
		return
	super(duration)


func blown_away(source: Fighter) -> void:
	if _bomb != Bomb.RAIN:
		super(source)


func is_invulnerable() -> bool:
	return _bomb == Bomb.RAIN or super()


func is_immovable() -> bool:
	return _bomb != Bomb.NONE or super()


# ---------- 招式的出手條件 ----------

func _try_character_actions() -> bool:
	if _super_pressed() and energy < super_cost():
		# 放不出來:把這一下按鍵丟掉,免得放開「下」之後被當成通用大招
		_buffer.erase("special")
		_buffer.erase("super")
		return false
	if _skill2_pressed():
		if _release_cooldown <= 0.0 or puppet_of != null:
			_start_release()
			return true
		# 冷卻中:把這一下按鍵丟掉,免得放開「上」之後被當成招式一
		_buffer.erase("skill")
		_buffer.erase("skill2")
		return false
	if _skill1_pressed():
		if not _beaming and _spend_energy(BEAM_COST):
			_start_beams()
			return true
	return false


func super_cost() -> int:
	return BOMB_COST if _bomb == Bomb.NONE else max_energy + 1


func skill_cooldown(key: String) -> float:
	return _release_cooldown if key == "skill2" else 0.0


## 魔力增幅中,招式一和大招的按鈕會亮起來。
func skill1_empowered() -> bool:
	return _amp


## 魔力彈與普攻的光束都算普通攻擊(把人打到牆上不計入破壁);元素轟炸也不算,免得轟到一半被拉去追擊。
func hit_is_normal(move: AttackData) -> bool:
	if move in [_bolt_move, _ray_hit, _ray_final_hit, _strike_hit, _strike_hit_amp]:
		return true
	return super(move)


## 用掉魔力增幅(有的話),回傳這一招有沒有被增幅。
func _take_amp() -> bool:
	var had := _amp
	_amp = false
	return had


# ---------- 魔法陣 ----------

func _cast_point() -> Vector2:
	return global_position + Vector2(facing * CAST_POINT.x, CAST_POINT.y)


## 在法杖前面畫出魔法陣(由小變大)。已經有了就不重畫。
func _show_circle() -> void:
	if is_instance_valid(_circle_node):
		return
	_circle_node = _sheet_prop(FX_DIR, "circle", Vector2(18, 100), Color(MANA_COLOR, 0.7))
	_circle_node.z_index = 2
	_circle_node.global_position = _cast_point()
	_circle_node.scale = Vector2.ONE * 0.2
	var tween := _circle_node.create_tween()
	tween.tween_property(_circle_node, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT)


## 魔法陣跟著人,用不到了就收掉(普通攻擊與連續光束魔法期間才有)。
func _tick_circle() -> void:
	if not is_instance_valid(_circle_node):
		return
	var needed := _beaming or (state == State.ATTACK and (_move == _volley_move or _move == _ray_move))
	if not needed:
		_free_circle()
		return
	_circle_node.global_position = _cast_point()


func _free_circle() -> void:
	if is_instance_valid(_circle_node):
		_circle_node.queue_free()
	_circle_node = null


## 從魔法陣射出去的一道光束的樣子(判定另外算):亮一下就淡掉。
func _flash_beam(animation: String, length: float, hold: float) -> void:
	var beam := _sheet_prop(FX_DIR, animation, Vector2(BEAM_ART * 3.0, 20), MANA_COLOR)
	beam.z_index = 2
	beam.global_position = _cast_point()
	beam.scale = Vector2(facing * length / (BEAM_ART * 3.0), 1.0)
	var tween := beam.create_tween()
	tween.tween_interval(hold)
	tween.tween_property(beam, "modulate:a", 0.0, 0.1)
	tween.tween_callback(beam.queue_free)


## 光束的判定:從身前一路到 length 那麼遠的一長條。
func _beam_reaches(length: float, height: float) -> bool:
	var from := VOLLEY_FROM
	var center := global_position + Vector2(facing * (from + (CAST_POINT.x + length - from) / 2.0), CAST_POINT.y)
	return _rect_hits_opponent(center, Vector2(CAST_POINT.x + length - from, height))


## 魔力彈、光束打中人的時候自己不跟著定格(那是近身打擊才有的手感;定格會讓後面幾顆魔力彈慢半拍)。
func hitstop(duration: float, shakes: bool = false) -> void:
	if not shakes and state == State.ATTACK and (_move == _volley_move or _move == _ray_move):
		return
	super(duration, shakes)


func _mark_hit() -> void:
	if opponent != null and not _hit_targets.has(opponent):
		_hit_targets.append(opponent)  # 打到了:可以取消接招式


# ---------- 普通攻擊 ----------

func _start_attack(move: AttackData, combo_step: int) -> void:
	super(move, combo_step)
	if move == _volley_move:
		_volley_fired = 0
		_show_circle()
	elif move == _ray_move:
		_ray_count = 0
		_show_circle()


func _tick_chain() -> void:
	if state != State.ATTACK:
		return
	if _move == _volley_move:
		_tick_volley()
	elif _move == _ray_move:
		_tick_ray()


## 第一下:魔法陣畫好之後,魔力彈一顆接一顆射出去。
func _tick_volley() -> void:
	while _volley_fired < VOLLEY_HEIGHTS.size() and _state_time >= VOLLEY_AT + VOLLEY_GAP * _volley_fired:
		var from := global_position + Vector2(facing * VOLLEY_FROM, CAST_POINT.y + VOLLEY_HEIGHTS[_volley_fired])
		_spawn_bolt(from, Vector2(facing, 0), _bolt_move)
		Sfx.play("kunai")
		_volley_fired += 1


func _spawn_bolt(from: Vector2, heading: Vector2, move: AttackData) -> void:
	var bolt := Bolt.new()
	bolt.node = _sheet_prop(FX_DIR, "bolt", Vector2(30, 14), MANA_COLOR)
	bolt.node.global_position = from
	bolt.node.scale.x = -1.0 if heading.x < 0.0 else 1.0  # 圖是朝右的
	bolt.velocity = heading * VOLLEY_SPEED
	bolt.left = VOLLEY_REACH
	bolt.move = move
	_bolts.append(bolt)


func bolt_count() -> int:
	return _bolts.size()


func _tick_bolts(delta: float) -> void:
	for bolt: Bolt in _bolts.duplicate():
		if not is_instance_valid(bolt.node):
			_bolts.erase(bolt)
			continue
		var step := bolt.velocity * delta
		bolt.node.global_position += step
		bolt.left -= step.length()
		var at := bolt.node.global_position
		# 魔力彈從身前飛到魔法陣才看得見(貼身的對手在這之前就會被打到)
		bolt.node.visible = absf(at.x - global_position.x) >= CAST_POINT.x - 12.0 or bolt.left < VOLLEY_REACH - 80.0
		if _rect_hits_opponent(at, BOLT_SIZE):
			if _land(bolt.move):
				_mark_hit()
			_spawn_effect("spark", at, _bright(MANA_COLOR, 1.3), 0.8)
			_remove_bolt(bolt, false)
		elif bolt.left <= 0.0 or at.x < stage_min_x - 80.0 or at.x > stage_max_x + 80.0:
			_remove_bolt(bolt, true)


func _remove_bolt(bolt: Bolt, fades: bool) -> void:
	_bolts.erase(bolt)
	if not is_instance_valid(bolt.node):
		return
	if fades and is_inside_tree():
		var node := bolt.node
		var tween := node.create_tween()
		tween.tween_property(node, "modulate:a", 0.0, 0.12)
		tween.tween_callback(node.queue_free)
	else:
		bolt.node.queue_free()


## 第二下:一道光束,連續命中幾下之後把人擊飛。
func _tick_ray() -> void:
	while _ray_count <= RAY_TICKS and _state_time >= RAY_AT + RAY_TICK * _ray_count:
		var last := _ray_count == RAY_TICKS
		if _ray_count == 0:
			_flash_beam("beam", RAY_LENGTH, RAY_TICK * RAY_TICKS + 0.06)
			Sfx.play("special")
		_ray_count += 1
		if _beam_reaches(RAY_LENGTH, RAY_HEIGHT) and _land(_ray_final_hit if last else _ray_hit):
			_mark_hit()


# ---------- 招式一:連續光束魔法 ----------

func beaming() -> bool:
	return _beaming


func _start_beams() -> void:
	_face_opponent()
	_beaming = true
	_beam_time = 0.0
	_beam_count = 0
	_beam_amp = _take_amp()
	_callout("連續光束魔法", MANA_COLOR, "cannon_charge")
	# 節奏由 _tick_beams 自己推進;射完才把施法的時間收掉
	_start_cast(60.0, INF, Callable(), "chant")
	_show_circle()


## 蓄力完射第一道;之後每隔一小段時間,還按著招式鍵、氣也還夠就再射一道(每一道 1 格),最多 5 道。
func _tick_beams(delta: float) -> void:
	if not _beaming:
		return
	if state != State.CAST:
		_beaming = false  # 被打斷
		return
	_beam_time += delta
	if _beam_time < BEAM_CHARGE + BEAM_GAP * _beam_count:
		return
	if _beam_count > 0:
		var more := _beam_count < BEAM_MAX and _held("skill") and _spend_energy(BEAM_COST)
		if not more:
			_beaming = false
			_cast_duration = _state_time + BEAM_END
			return
	_beam_count += 1
	_fire_beam(_beam_count >= BEAM_MAX)


func _fire_beam(last: bool) -> void:
	_cast_anim = "beam"
	_flash_beam("beam_big", BEAM_LENGTH, 0.14)
	Sfx.play("cannon_fire")
	screen_shake.emit(7.0 if _beam_amp else 5.0)
	if not _beam_reaches(BEAM_LENGTH, BEAM_HEIGHT):
		return
	var move := _beam_last_hit if last else _beam_hit
	if _beam_amp:
		move = _beam_last_hit_amp if last else _beam_hit_amp
	_land(move)


# ---------- 招式二:魔力解放 ----------

func amplified() -> bool:
	return _amp


func _start_release() -> void:
	_callout("魔力解放", AMP_COLOR, "powerup")
	_start_cast(RELEASE_CAST, RELEASE_AT, _release_mana, "release")


## 放出藏起來的魔力:恢復 5 格氣(氣閉中恢復不了),下一個招式傷害提高。被打斷的話不算放過,不進冷卻。
func _release_mana() -> void:
	_power_burst(AMP_COLOR, 1.1)
	screen_shake.emit(8.0)
	if puppet_of != null:
		puppet_of.add_energy(RELEASE_COPY_GAIN)  # 被拷貝去用:替拷貝的人恢復一些氣
		return
	_release_cooldown = RELEASE_COOLDOWN
	if not energy_sealed():
		_set_energy(energy + RELEASE_GAIN)
	_amp = true


# ---------- 超必殺:古代精靈魔法・元素轟炸 ----------

func bomb_charging() -> bool:
	return _bomb == Bomb.CHARGE


func bombing() -> bool:
	return _bomb == Bomb.RAIN


func _start_super() -> void:
	_face_opponent()
	_end_bomb(false)
	_bomb = Bomb.CHARGE
	_bomb_time = 0.0
	_bomb_amp = _take_amp()
	_bomb_from = Vector2(global_position.x, _floor_y)
	_strikes.clear()
	_strike_index = 0
	_strike_mercy = 0.0
	_callout("古代精靈魔法", MANA_COLOR, "cannon_charge")
	# 節奏由 _tick_bomb 自己推進;轟炸完才把施法的時間收掉
	_start_cast(60.0, INF, Callable(), "float")
	# 天上的魔法陣:一邊凝聚一邊展開
	_sky_node = _sheet_prop(FX_DIR, "sky", Vector2(700, 40), Color(MANA_COLOR, 0.5))
	_sky_node.z_index = -1
	_sky_node.global_position = Vector2(_bomb_from.x, _bomb_from.y - SKY_HEIGHT)
	_sky_node.scale = Vector2.ONE * 0.05
	# 四種元素的光繞著她轉
	for element in ELEMENTS:
		_motes.append(_spawn_rect(Vector2(22, 22), element.color, global_position + CHEST, 2))


func _tick_bomb(delta: float) -> void:
	if _bomb == Bomb.NONE:
		return
	if state != State.CAST:
		_end_bomb(false)  # 凝聚的時候被打下來
		return
	_bomb_time += delta
	# 人飄在半空(重力每一格都會把她往下拉一點,所以直接釘在位置上)
	var rise := 1.0
	if _bomb == Bomb.CHARGE:
		rise = clampf(_bomb_time / HOVER_RISE, 0.0, 1.0)
		rise = 1.0 - (1.0 - rise) * (1.0 - rise)
	global_position = Vector2(_bomb_from.x, _bomb_from.y - HOVER_HEIGHT * rise + 3.0 * sin(_bomb_time * 3.0))
	velocity = Vector2.ZERO
	if _bomb == Bomb.CHARGE:
		var gathered := clampf(_bomb_time / BOMB_CHARGE, 0.0, 1.0)
		if is_instance_valid(_sky_node):
			_sky_node.scale = Vector2.ONE * lerpf(0.05, SKY_SCALE, 1.0 - (1.0 - gathered) * (1.0 - gathered))
		_place_motes(gathered)
		if _bomb_time >= BOMB_CHARGE:
			_bomb = Bomb.RAIN
			_bomb_time = 0.0
			_strike_clock = 0.0
			_free_motes()
			_callout("元素轟炸", ELEMENTS[0].color, "kirin_charge")
			screen_shake.emit(14.0)
		return
	# 轟炸:每隔一小段時間在地上預告一發,預告的時間到了就落下
	if opponent == null or opponent.state == State.KO:
		_end_bomb(true)
		return
	_strike_clock -= delta
	while _strike_clock <= 0.0 and _bomb_time <= BOMB_TIME - 0.65:
		_strike_clock += STRIKE_GAP
		_add_strike()
	_tick_strikes(delta)
	if _bomb_time >= BOMB_TIME and _strikes.is_empty():
		_end_bomb(true)


## 凝聚中:四顆元素的光繞著她轉,越轉越快、越靠越近,最後往上收進天上的魔法陣。
func _place_motes(gathered: float) -> void:
	var center := global_position + CHEST
	var up := clampf((gathered - 0.8) / 0.2, 0.0, 1.0)
	for index in _motes.size():
		var mote := _motes[index]
		if not is_instance_valid(mote):
			continue
		var angle := _bomb_time * (2.0 + gathered * 7.0) + index * TAU / 4.0
		var at := center + Vector2(cos(angle) * 96.0, sin(angle) * 34.0) * (1.0 - gathered * 0.4)
		at = at.lerp(Vector2(_bomb_from.x, _bomb_from.y - SKY_HEIGHT), up)
		mote.position = at - mote.size / 2.0


func _free_motes() -> void:
	for mote in _motes:
		if is_instance_valid(mote):
			mote.queue_free()
	_motes.clear()


## 排下一發:一半瞄準對手(往他正在跑的方向多抓一點),一半落在他附近。元素照順序輪流。
func _add_strike() -> void:
	var strike := Strike.new()
	strike.element = _strike_index % ELEMENTS.size()
	var element: Dictionary = ELEMENTS[strike.element]
	strike.time = element.warn
	var foe_x := opponent.global_position.x
	if _strike_index % 2 == 0:
		strike.x = foe_x + opponent.velocity.x * element.warn * GameState.rng.randf_range(0.0, 1.0)
	else:
		strike.x = foe_x + GameState.rng.randf_range(-STRIKE_SPREAD, STRIKE_SPREAD)
	if arena_min_x > -INF and arena_max_x < INF:
		strike.x = clampf(strike.x, arena_min_x, arena_max_x)
	_strike_index += 1
	strike.mark = _sheet_prop(FX_DIR, "mark", Vector2(element.width, 10), Color(element.color, 0.6))
	strike.mark.z_index = 0
	strike.mark.global_position = Vector2(strike.x, _bomb_from.y)
	strike.mark.modulate = _bright(element.color, 1.3)
	strike.mark.scale = Vector2(float(element.width) / 160.0, 1.0)  # 預告的圖寬大約 160(畫面像素)
	_strikes.append(strike)


func _tick_strikes(delta: float) -> void:
	_strike_mercy = maxf(_strike_mercy - delta, 0.0)
	for strike: Strike in _strikes.duplicate():
		strike.time -= delta
		var element: Dictionary = ELEMENTS[strike.element]
		var ground := Vector2(strike.x, _bomb_from.y)
		if not strike.falling and strike.time <= STRIKE_FALL:
			strike.falling = true
			var fall := _spawn_sheet_effect(FX_DIR, element.id, ground)
			if fall != null:
				fall.z_index = 2
		if strike.time > 0.0:
			continue
		_strikes.erase(strike)
		if is_instance_valid(strike.mark):
			strike.mark.queue_free()
		Sfx.play(element.sound)
		screen_shake.emit(6.0)
		if _strike_mercy <= 0.0 and _rect_hits_opponent(ground + Vector2(0, -STRIKE_REACH / 2.0), Vector2(element.width, STRIKE_REACH)):
			if _land(_strike_hit_amp if _bomb_amp else _strike_hit):
				_strike_mercy = STRIKE_MERCY


## 大招結束(轟炸完、對手倒了,或凝聚的時候被打斷):魔法陣淡掉,人自己落下來。
func _end_bomb(finished: bool) -> void:
	if _bomb == Bomb.NONE and not is_instance_valid(_sky_node):
		return
	_bomb = Bomb.NONE
	for strike: Strike in _strikes:
		if is_instance_valid(strike.mark):
			strike.mark.queue_free()
	_strikes.clear()
	_free_motes()
	if finished and state == State.CAST:
		_cast_duration = _state_time + BOMB_END
	if is_instance_valid(_sky_node):
		if is_inside_tree():
			var sky := _sky_node
			var tween := sky.create_tween()
			tween.tween_property(sky, "modulate:a", 0.0, 0.3)
			tween.tween_callback(sky.queue_free)
		else:
			_sky_node.queue_free()
	_sky_node = null


## 給電腦對手的提示:地上預告中的每一發(擋不住,只能走開),以及正要射過去的魔力彈、光束(一整條射線,要用擋的)。
func ai_hazards() -> Array[Dictionary]:
	var hazards: Array[Dictionary] = []
	for strike: Strike in _strikes:
		hazards.append({"x": strike.x, "half_width": float(ELEMENTS[strike.element].width) / 2.0, "time": maxf(strike.time, 0.0),
				"unblockable": true})
	var reach := 0.0
	var time := 0.0
	if _beaming:
		reach = BEAM_LENGTH
		time = maxf(BEAM_CHARGE + BEAM_GAP * _beam_count - _beam_time, 0.0) + 0.1
	elif state == State.ATTACK and _move == _volley_move:
		reach = VOLLEY_REACH
		time = maxf(_move.startup - _state_time, 0.0) + 0.3
	elif state == State.ATTACK and _move == _ray_move and _ray_count <= RAY_TICKS:
		reach = RAY_LENGTH
		time = maxf(_move.startup - _state_time, 0.0) + 0.05
	elif not _bolts.is_empty():
		reach = VOLLEY_REACH
		time = 0.2
	if reach > 0.0:
		# 貼在她身邊的人不算在內:這個距離與其防禦,不如趁她施法的空檔打她
		var near := AI_POINT_BLANK
		var far := CAST_POINT.x + reach
		hazards.append({"x": global_position.x + facing * (near + far) / 2.0, "half_width": (far - near) / 2.0 - 30.0, "time": time, "block": true})
	return hazards


# ---------- 電腦操作 ----------

## 決定存氣的回合:把氣留到 6 格放元素轟炸。
func ai_saving_energy() -> bool:
	return ai_saves_this_round and energy < BOMB_COST


func _ai_save_chance() -> float:
	return 0.35


## 普通攻擊是遠距離的:對手在魔力彈打得到的地方、差不多同一個高度就出手。
func ai_wants_attack() -> bool:
	if opponent == null or opponent.is_invulnerable() or state not in [State.IDLE, State.MOVE] or _ai_rest > 0.0:
		return false
	var dx := absf(opponent.global_position.x - global_position.x)
	return dx >= AI_POINT_BLANK - 40.0 and dx <= VOLLEY_REACH - 60.0 and opponent.global_position.y >= _floor_y - 70.0


## 魔法陣還沒畫好、蓄力中、收招中:貼身的對手可以直接打她。
func ai_open() -> bool:
	if state == State.ATTACK and (_move == _volley_move or _move == _ray_move):
		return _state_time < VOLLEY_AT - 0.08 or _state_time > _move.startup
	if state == State.CAST:
		return (_beaming and _beam_time < BEAM_CHARGE - 0.08) or (not _beaming and _bomb != Bomb.RAIN)
	return false


## 連續光束魔法:對手在光束打得到的地方就放。
func ai_skill_range() -> float:
	if ai_saving_energy() or _beaming or energy < BEAM_COST or opponent == null:
		return 0.0
	return BEAM_LENGTH - 80.0 if opponent.global_position.y >= _floor_y - 60.0 else 0.0


## 按住招式一多久:氣越多射越多道(魔力增幅中盡量多射),留一格氣應急。
func ai_skill_hold() -> float:
	@warning_ignore("integer_division")
	var shots := clampi(energy / BEAM_COST - 1, 1, BEAM_MAX if _amp else 3)
	return BEAM_CHARGE + BEAM_GAP * (shots - 1) + 0.1


## 魔力解放:冷卻好了、氣還裝得下,而且對手一時打不到自己就放。
func ai_followup_skill2() -> bool:
	if _release_cooldown > 0.0 or energy > max_energy - RELEASE_GAIN + 100 or state not in [State.IDLE, State.MOVE, State.GUARD]:
		return false
	return _ai_opponent_cannot_interrupt(320.0)


func ai_skill2_ready() -> bool:
	return false


## 元素轟炸:決定存氣的回合氣夠就放;其他回合氣快滿了(9 格)才放,平常把氣拿去射光束。
## 還有兩個以上的魔法陣可以硬撐過凝聚的時間,不然要等對手打不到自己。
func ai_wants_super() -> bool:
	if energy < super_cost() or opponent == null:
		return false
	return ai_saves_this_round or energy >= max_energy - 100


func ai_super_is_safe() -> bool:
	return _wards >= 2 or _ai_opponent_cannot_interrupt(420.0)


# ---------- 顯示 ----------

func _update_status() -> void:
	if _bomb == Bomb.CHARGE:
		_status_label.text = "詠唱 %.1f" % maxf(BOMB_CHARGE - _bomb_time, 0.0)
	elif _bomb == Bomb.RAIN:
		_status_label.text = "元素轟炸 %d" % ceili(maxf(BOMB_TIME - _bomb_time, 0.0))
	elif _amp:
		_status_label.text = "魔力增幅"
	else:
		_status_label.text = ""


func _update_visual() -> void:
	super()
	# 魔力增幅:整個人泛著淡紫色的光
	if _amp and _has_sprite and state != State.KO:
		_sprite.modulate = Color(1.12, 1.05, 1.4) * look_tint
