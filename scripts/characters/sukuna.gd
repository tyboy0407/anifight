class_name SukunaFighter
extends Fighter
## 以兩面宿儺為藍本的角色。氣量上限是 5 格(在 sukuna.tscn 設定 max_energy = 500)。
## 普通攻擊:揮兩拳、伸手抓住對手往上拋,人還在半空時再補兩道斬擊。
## 解(skill):遠距離斬擊,判定高、飛得遠、傷害低。不耗氣,有冷卻。跳躍中也能放,往斜下方砍。
##   沿著放出來那一刻自己站的縱深直直飛,對手往裡或往外走開就躲得掉。
## 捌(skill2):只有近身(而且在同一條縱深上)才能發動的多段斬擊,傷害高,最後一擊擊飛。耗 1 格氣。
## 領域展開・伏魔御廚子(super):開放型領域,10 秒內每 0.3 秒就有一道斬擊直接落在對手身上。耗 4 格氣。
##   整個場地都在領域裡:不管對手站在哪一條縱深、離多遠都砍得到。
## 裂傷:三個招式的斬擊確實砍中(被無下限這類效果擋下不算)就讓對手多一層裂傷,捌一次給兩層。見 Fighter.lacerate。

const SLASH_COLOR := Color(1.0, 0.95, 0.95)
const BLOOD_COLOR := Color(0.9, 0.15, 0.2)

# 裂傷
const LACERATE_TIME := 10.0
const LACERATE_RATE := 10.0   # 每一層每秒扣多少血
const CLEAVE_LACERATE := 2    # 捌一次給幾層
# 普通攻擊:抓住、上拋、空中兩斬
const GRAB_HOLD := 0.2          # 抓住之後過多久拋出去
const GRAB_GAP := 56.0          # 抓住時把對手拉到離自己多遠
const TOSS_FOLLOW := 0.1        # 拋出去之後過多久才接得了斬擊
const TOSS_RECOVERY := 0.28     # 拋出去之後沒有接斬擊的話,過多久收招
const AIR_SLASH_REACH := 300.0  # 空中的斬擊砍得到多遠(水平距離)
const AIR_SLASH_STEP := 3       # 連段的第四、五段(不在 _ground_moves 裡,要先把人拋起來才接得出來)
# 解
const DISMANTLE_COOLDOWN := 1.2
const DISMANTLE_CAST := 0.42
const DISMANTLE_RELEASE := 0.16
const DISMANTLE_SIZE := Vector2(46, 150)
const DISMANTLE_OFFSET := Vector2(50, -75)
const DISMANTLE_SPEED := 1150.0
const DISMANTLE_LIFETIME := 0.75
# 跳躍中放的解
const DISMANTLE_AIR_CAST := 0.36
const DISMANTLE_AIR_RELEASE := 0.12
const DISMANTLE_AIR_ANGLE := 0.61            # 往斜下方砍的角度(弧度,大約 35 度)
const DISMANTLE_AIR_HOP := -160.0            # 出手時在半空中稍微頓一下
const DISMANTLE_AIR_SIZE := Vector2(96, 110) # 斜著飛的斬擊的判定
# 捌
const CLEAVE_COST := 100
const CLEAVE_RANGE := 140.0
const CLEAVE_HEIGHT_TOLERANCE := 90.0
const CLEAVE_CAST := 0.95
const CLEAVE_FIRST_HIT := 0.15
const CLEAVE_INTERVAL := 0.11
const CLEAVE_HITS := 6
# 伏魔御廚子
const DOMAIN_COST := 400
const DOMAIN_CAST := 0.85
const DOMAIN_RELEASE := 0.55
const DOMAIN_DURATION := 10.0
const DOMAIN_SLASH_INTERVAL := 0.3   # 每隔多久在對手身上砍一刀
const DOMAIN_FX_DIR := "res://assets/domain_shrine_fx"  # 領域背景的點陣圖:日蝕與骷髏

var _grab_move: AttackData
var _toss_move: AttackData
var _air_slash_moves: Array[AttackData] = []
var _grab_time := 0.0         # 抓著對手,還有幾秒拋出去
var _toss_done := false       # 這一次抓取已經把人拋上去了
var _toss_at := 0.0           # 拋出去時這一招已經過了幾秒
var _health_before_hit := 0   # 這一下打下去之前對手的血量(用來分辨有沒有被無下限這類效果擋下)

var _dismantle_cooldown := 0.0
var _dismantle_time := 0.0
var _dismantle_velocity := Vector2.ZERO
var _dismantle_node: ColorRect
var _dismantle_move: AttackData
var _dismantle_ground := 0.0  # 這道斬擊所在的縱深:放出來那一刻腳下的地面(斜著飛的砍到這片地面就消失)

var _cleave_hits_left := 0
var _cleave_timer := 0.0
var _cleave_marked := false   # 這一次的捌已經留下裂傷了
var _cleave_move: AttackData
var _cleave_final_move: AttackData
var _cleave_fx: AnimatedSprite2D  # 「捌」正在播的斬擊特效;被打斷時要收掉

var _domain_time := 0.0
var _domain_slash_timer := 0.0
var _domain_backdrop: Node2D
var _domain_move: AttackData
var _rng := RandomNumberGenerator.new()  # 只用在特效的位置與角度,不影響勝負

@onready var _hair: ColorRect = $Hair
@onready var _marks: ColorRect = $Marks


func _ready() -> void:
	super()
	_preload_sheet(DOMAIN_FX_DIR)
	_rng.randomize()
	_dismantle_move = AttackData.make(35, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(200, 0), 0.30, false, 0.0)
	_cleave_move = AttackData.make(30, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.30, false, 0.0)
	_cleave_move.builds_energy = false
	_cleave_final_move = AttackData.make(48, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(380, -520), 0.0, true, 0.0)
	_cleave_final_move.builds_energy = false
	# 領域的斬擊:傷害低、硬直短(下一刀之前還來得及動一下、還手),主要是一層一層疊上去的裂傷
	_domain_move = AttackData.make(10, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(30, 0), 0.14, false, 0.0)
	_domain_move.builds_energy = false


func _build_moves() -> void:
	super()
	# 一、二:兩拳。整套連段比別人多兩下,每一下的傷害低一點
	_ground_moves[0].damage = 34
	_ground_moves[1].damage = 42
	# 三:伸手抓人。抓到了才會往上拋(被無下限這類效果擋下就抓不起來)
	_grab_move = AttackData.make(22, 0.10, 0.10, 0.30, Vector2(60, -66), Vector2(84, 64), Vector2.ZERO, 0.40, false, 200.0)
	_ground_moves = [_ground_moves[0], _ground_moves[1], _grab_move]
	_toss_move = AttackData.make(12, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(40, -800), 0.0, true, 0.0)
	# 四、五:砍向半空中的對手。不走攻擊框,斬擊直接落在對手身上(見 _air_slash)
	_air_slash_moves = [
		AttackData.make(36, 0.12, 0.06, 0.24, Vector2(60, -120), Vector2(4, 4), Vector2(60, 0), 0.30, false, 0.0),
		AttackData.make(52, 0.14, 0.06, 0.32, Vector2(60, -120), Vector2(4, 4), Vector2(420, -380), 0.0, true, 0.0),
	]
	for move in _air_slash_moves:
		move.color = Color(SLASH_COLOR, 0.0)


func reset(spawn_position: Vector2, spawn_facing: int) -> void:
	_clear_dismantle()
	_cleave_hits_left = 0
	_grab_time = 0.0
	_toss_done = false
	_end_domain()
	_dismantle_cooldown = 0.0
	super(spawn_position, spawn_facing)


func _physics_process(delta: float) -> void:
	super(delta)
	_dismantle_cooldown = maxf(_dismantle_cooldown - delta, 0.0)
	_tick_grab(delta)
	_tick_dismantle(delta)
	_tick_cleave(delta)
	_tick_domain(delta)


func skill_cooldown(key: String) -> float:
	return _dismantle_cooldown if key == "skill" else 0.0


func _try_character_actions() -> bool:
	if _skill2_pressed():
		# 捌:對手不在近身範圍內就放不出來,也不扣氣。
		if _opponent_in_cleave_range(1.0) and _spend_energy(CLEAVE_COST):
			_start_cast(CLEAVE_CAST, CLEAVE_FIRST_HIT, _begin_cleave)
			return true
		return false
	if _skill1_pressed() and _dismantle_cooldown <= 0.0:
		_dismantle_cooldown = DISMANTLE_COOLDOWN
		_start_cast(DISMANTLE_CAST, DISMANTLE_RELEASE, _release_dismantle)
		return true
	return false


## 跳躍中按招式一:在半空中頓一下,往斜下方砍出一道解。
func _tick_air() -> void:
	if not haunted() and _dismantle_cooldown <= 0.0 and _skill1_pressed():
		_buffer.clear()
		skill_uses += 1
		_dismantle_cooldown = DISMANTLE_COOLDOWN
		_face_opponent()
		velocity = Vector2(velocity.x * 0.4, minf(velocity.y, DISMANTLE_AIR_HOP))
		_start_cast(DISMANTLE_AIR_CAST, DISMANTLE_AIR_RELEASE, _release_air_dismantle)
		return
	super()


func super_cost() -> int:
	return DOMAIN_COST


func _start_super() -> void:
	_start_cast(DOMAIN_CAST, DOMAIN_RELEASE, _release_domain)


func ai_skill2_range() -> float:
	return CLEAVE_RANGE


## 電腦操作時:決定存氣的回合不放捌,存滿 4 格馬上開領域。
func ai_saving_energy() -> bool:
	return ai_saves_this_round and energy < DOMAIN_COST


func ai_wants_super() -> bool:
	return energy >= DOMAIN_COST and _domain_time <= 0.0


## 領域的施法時間長,被打斷就白白損失 4 格氣。
func ai_super_is_safe() -> bool:
	return _ai_opponent_cannot_interrupt()


## 解沿著一條縱深飛、捌要貼身:都用預設的縱深範圍。伏魔御廚子整個場地都砍得到,對手在哪一條線上都可以開。
func ai_super_lane() -> float:
	return INF


# 伏魔御廚子的斬擊不列進 ai_hazards:它直接落在對手身上,往哪裡走都躲不掉(也沒有防禦可以擋了)。
# 列進去的話,電腦對手只會站在原地等著被砍;不列,它就照常進攻——在兩刀之間還手是唯一有用的對策。


## 給對手身上多疊幾層裂傷。
func _lacerate(stacks: int = 1) -> void:
	if opponent != null:
		opponent.lacerate(LACERATE_TIME, LACERATE_RATE, stacks)


# ---------- 普通攻擊:抓住、上拋、空中兩斬 ----------

func _start_attack(move: AttackData, combo_step: int) -> void:
	_grab_time = 0.0
	_toss_done = false
	super(move, combo_step)
	if move == _grab_move:
		_attack_anim = "special"  # 雙手往前伸的那組圖:伸手抓人
	elif combo_step == AIR_SLASH_STEP:
		_attack_anim = "cast"
	elif combo_step == AIR_SLASH_STEP + 1:
		_attack_anim = "special"


func _tick_attack(delta: float) -> void:
	if _move == _grab_move and (_grab_time > 0.0 or _toss_done):
		# 抓到人了:等著把他拋出去,之後再按攻擊就接空中的斬擊
		_apply_friction(delta)
		_set_hitbox(false)
		if _pressed("attack"):
			_combo_queued = true
		if _toss_done:
			var since := _state_time - _toss_at
			if _combo_queued and since >= TOSS_FOLLOW:
				_start_air_slash(0)
			elif since >= TOSS_RECOVERY:
				_end_attack()
		return
	super(delta)
	if state == State.ATTACK and _move == _air_slash_moves[0] and _combo_queued \
			and _state_time >= _move.startup + _move.active:
		_start_air_slash(1)


func _start_air_slash(index: int) -> void:
	_face_opponent()
	_start_attack(_air_slash_moves[index], AIR_SLASH_STEP + index)


func _check_hits() -> void:
	if _air_slash_moves.has(_move):
		return  # 這兩段不走攻擊框
	if opponent != null:
		_health_before_hit = opponent.health
	super()


func _show_slash() -> void:
	var index := _air_slash_moves.find(_move)
	if index >= 0:
		_air_slash(index)
	elif _move != _grab_move:  # 伸手抓人沒有刀光
		super()


func _on_attack_hit(target: Fighter, move: AttackData) -> void:
	if move != _grab_move or target != opponent:
		return
	# 確實抓到(沒被無下限擋下):把人拉到手邊,頓一下再往上拋
	if target.health < _health_before_hit and target.state != State.KO:
		_begin_grab()


func _begin_grab() -> void:
	opponent.pin(GRAB_HOLD + 0.15)
	if opponent.state != State.STUNNED:
		return
	_grab_time = GRAB_HOLD
	velocity.x = 0.0
	# 拉到手邊:縱深也拉到自己這條線上(抓得到的時候本來就只差一點),之後上拋、空中補刀都在同一條線
	opponent.join_lane(self)
	opponent.global_position.x = clampf(global_position.x + facing * GRAB_GAP, arena_min_x, arena_max_x)


func _tick_grab(delta: float) -> void:
	if _grab_time <= 0.0:
		return
	if state != State.ATTACK or _move != _grab_move or opponent == null or opponent.state != State.STUNNED:
		_grab_time = 0.0  # 自己被打斷,或對手已經不在手上
		return
	if _hitstop > 0.0:
		return
	_grab_time -= delta
	if _grab_time > 0.0:
		return
	_grab_time = 0.0
	_spawn_dust(opponent.global_position, 4, 0.6)
	opponent.take_hit(_toss_move, self)
	_attack_anim = "cast"  # 手往上揚的那組圖:把人拋出去
	_anim_restart = true
	if opponent.state == State.LAUNCHED:
		_toss_done = true
		_toss_at = _state_time


## 砍向被拋到半空中的對手:斬擊直接落在他身上。對手不在半空中、離得太遠、或不在同一條縱深上就落空。
func _air_slash(index: int) -> void:
	Sfx.play("slash")
	var final := index == _air_slash_moves.size() - 1
	var airborne := opponent != null and not opponent.is_invulnerable() \
			and (opponent.state == State.LAUNCHED or not opponent.on_ground()) \
			and absf(opponent.global_position.x - global_position.x) <= AIR_SLASH_REACH \
			and lane_hits(opponent)
	if not airborne:
		_flash_slash(global_position + Vector2(facing * 95.0, -165.0), Vector2(170, 6), -0.9 * facing, SLASH_COLOR, 0.14)
		return
	var at := opponent.global_position + Vector2(0, -BODY_SIZE.y / 2.0)
	var color := _bright(BLOOD_COLOR.lightened(0.25)) if final else _bright(SLASH_COLOR)
	if _spawn_effect("cut", at, color, 1.6 if final else 1.3, facing < 0, 0.0 if final else -0.5 * facing) == null:
		_flash_slash(at, Vector2(190, 7), -0.9 * facing if final else 0.6 * facing, SLASH_COLOR, 0.16)
	_hit_targets.append(opponent)
	opponent.take_hit(_air_slash_moves[index], self)


# ---------- 解 ----------

func _release_dismantle() -> void:
	_launch_dismantle(Vector2(facing, 0.0))
	_callout("解", SLASH_COLOR, "slash")


## 跳躍中放的解:往斜下方砍。出手前就落地了的話,照地面上的砍法。
func _release_air_dismantle() -> void:
	if on_ground():
		_launch_dismantle(Vector2(facing, 0.0))
	else:
		_launch_dismantle(Vector2(facing * cos(DISMANTLE_AIR_ANGLE), sin(DISMANTLE_AIR_ANGLE)))
	_callout("解", SLASH_COLOR, "slash")


func _launch_dismantle(direction: Vector2) -> void:
	_clear_dismantle()
	_dismantle_velocity = direction * DISMANTLE_SPEED
	_dismantle_time = DISMANTLE_LIFETIME
	# 斬擊留在放出來那一刻的縱深上直直飛:之後自己走開,判定也不會跟著跑;對手往裡、往外走開就躲得掉
	_dismantle_ground = ground_y
	var center := global_position + Vector2(DISMANTLE_OFFSET.x * facing, DISMANTLE_OFFSET.y)
	_dismantle_node = _spawn_rect(DISMANTLE_SIZE, SLASH_COLOR, center)
	_dismantle_node.rotation = facing * (0.25 + atan2(direction.y, absf(direction.x)))
	# 飛行的斬擊圖高 50 像素,放大後剛好是判定的高度
	_dress_rect(_dismantle_node, "airslash", SLASH_COLOR, DISMANTLE_SIZE.y / (50.0 * _fx_scale), facing < 0)


func _tick_dismantle(delta: float) -> void:
	if _dismantle_time <= 0.0:
		return
	_dismantle_time -= delta
	_dismantle_node.position += _dismantle_velocity * delta
	var center := _dismantle_node.position + DISMANTLE_SIZE / 2.0
	var diving := _dismantle_velocity.y > 0.0
	if _rect_hits_opponent(center, DISMANTLE_AIR_SIZE if diving else DISMANTLE_SIZE, _dismantle_ground):
		if _land(_dismantle_move):
			_lacerate()
		_clear_dismantle()
	elif diving and center.y >= _dismantle_ground - 20.0:
		# 砍進地面(它那條縱深的地面)
		_spawn_dust(Vector2(center.x, _dismantle_ground), 5, 0.8)
		_flash_slash(Vector2(center.x, _dismantle_ground - 6.0), Vector2(120, 5), 0.0, SLASH_COLOR, 0.2)
		_clear_dismantle()
	elif _dismantle_time <= 0.0:
		_clear_dismantle()


func _clear_dismantle() -> void:
	_dismantle_time = 0.0
	if is_instance_valid(_dismantle_node):
		_dismantle_node.queue_free()
	_dismantle_node = null


# ---------- 捌 ----------

func _opponent_in_cleave_range(range_scale: float) -> bool:
	if opponent == null:
		return false
	# 高低用各自離地的高度比(畫面上的 y 還含了縱深);縱深要在同一條線附近才砍得到
	return absf(opponent.global_position.x - global_position.x) <= CLEAVE_RANGE * range_scale \
			and absf(opponent.height() - height()) <= CLEAVE_HEIGHT_TOLERANCE \
			and lane_hits(opponent, LANE_REACH * range_scale)


func _begin_cleave() -> void:
	_cleave_hits_left = CLEAVE_HITS
	_cleave_timer = 0.0
	_cleave_marked = false
	_callout("捌", BLOOD_COLOR, "slash")
	# 一連串小斬擊、最後一刀大的,整段落在對手身上;長度和六下判定差不多
	_cleave_fx = null
	if opponent != null:
		_cleave_fx = _spawn_effect("flurry", opponent.global_position + Vector2(0, -60), _bright(SLASH_COLOR), 1.3, facing < 0)


func _tick_cleave(delta: float) -> void:
	if _cleave_hits_left <= 0:
		return
	if state != State.CAST:
		# 被打斷:還沒砍完的斬擊跟著消失
		_cleave_hits_left = 0
		if is_instance_valid(_cleave_fx):
			_cleave_fx.queue_free()
		_cleave_fx = null
		return
	_cleave_timer -= delta
	if _cleave_timer > 0.0:
		return
	_cleave_timer = CLEAVE_INTERVAL
	_cleave_hits_left -= 1

	if _cleave_fx == null:
		# 沒有點陣特效時:每一下一條斬擊線
		var slash_center := global_position + Vector2(facing * 85.0, -60.0) \
				+ Vector2(_rng.randf_range(-25, 25), _rng.randf_range(-35, 35))
		_flash_slash(slash_center, Vector2(190, 7), _rng.randf_range(-1.2, 1.2), SLASH_COLOR, 0.16)

	# 發動後對手被打退一點也還打得到,所以判定範圍放寬。
	if _opponent_in_cleave_range(1.4) and not opponent.is_invulnerable():
		if _cleave_hits_left == 0:
			# 最後一擊:一道血紅的交叉斬
			_spawn_effect("cut", opponent.global_position + Vector2(0, -60), _bright(BLOOD_COLOR.lightened(0.25)), 1.5, facing < 0)
		# 整招只留一次裂傷(兩層):第一下確實砍中的時候
		if _land(_cleave_final_move if _cleave_hits_left == 0 else _cleave_move) and not _cleave_marked:
			_cleave_marked = true
			_lacerate(CLEAVE_LACERATE)
	if _cleave_hits_left == 0:
		_cleave_fx = null  # 砍完了,剩下的動畫讓它自己播完


# ---------- 領域展開・伏魔御廚子 ----------

## 領域開著的時候:整個場地都會被斬擊打到,電腦對手不該站著等或跳起來。
func ai_field_active() -> bool:
	return _domain_time > 0.0


func _release_domain() -> void:
	Sfx.play("domain_shrine")
	_end_domain()
	_domain_time = DOMAIN_DURATION
	_domain_slash_timer = DOMAIN_SLASH_INTERVAL
	_domain_backdrop = _make_domain_backdrop()


func _tick_domain(delta: float) -> void:
	if _domain_time <= 0.0:
		return
	if state == State.KO:
		_end_domain()
		return

	if is_instance_valid(_domain_backdrop) and _domain_backdrop.has_node("Art"):
		(_domain_backdrop.get_node("Art") as Node2D).global_position.x = _screen_center().x

	_domain_slash_timer -= delta
	if _domain_slash_timer <= 0.001:
		_domain_slash_timer += DOMAIN_SLASH_INTERVAL
		_domain_slash()
	_domain_time -= delta
	if _domain_time <= 0.001:
		_end_domain()


## 領域裡的一刀:不管對手在哪裡(離多遠、站在哪一條縱深、在不在半空中),直接砍在他身上。
## 整個場地都在領域裡,所以故意不看縱深。對手倒地、無敵的時候砍不到。
func _domain_slash() -> void:
	Sfx.play("slash")
	if opponent == null:
		return
	var at := opponent.global_position + Vector2(_rng.randf_range(-10, 10), -BODY_SIZE.y / 2.0 + _rng.randf_range(-22, 22))
	if _spawn_effect("cut", at, _bright(SLASH_COLOR, 1.7), 1.0, _rng.randf() < 0.5, _rng.randf_range(-0.9, 0.9)) == null:
		_flash_slash(at, Vector2(170, 6), _rng.randf_range(-1.2, 1.2), SLASH_COLOR, 0.16)
	if opponent.is_invulnerable():
		return
	if _land(_domain_move):
		_lacerate()


func _make_domain_backdrop() -> Node2D:
	var effect := Node2D.new()
	effect.z_index = -1  # 蓋住背景,但在角色後面
	effect.modulate = Color(1, 1, 1, 0)
	get_parent().add_child(effect)

	var haze := ColorRect.new()
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haze.color = Color(0.22, 0.02, 0.04, 0.82)
	haze.size = Vector2(6000, 4000)
	haze.position = global_position + Vector2(0, -250) - haze.size / 2.0
	effect.add_child(haze)

	# 點陣的背景:天上一輪血色的日蝕,地上一圈骷髏繞著火焰轉。整組跟著鏡頭走(見 _tick_domain)
	var eclipse := _sheet_sprite(DOMAIN_FX_DIR, "eclipse")
	if eclipse != null:
		var art := Node2D.new()
		art.name = "Art"
		effect.add_child(art)
		art.global_position = _screen_center()
		eclipse.position = Vector2(230, -150)
		art.add_child(eclipse)
		var skulls := _sheet_sprite(DOMAIN_FX_DIR, "skulls")
		if skulls != null:
			# 圖的對齊點在火焰底下的地面:放在場地縱深的正中間(領域蓋住整個場地,不跟著宿儺站的那條線)
			skulls.position = Vector2(0, LANE_MID - art.global_position.y)
			skulls.modulate = Color(1, 1, 1, 0.85)
			art.add_child(skulls)

	var title := Label.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.text = "領域展開\n伏魔御廚子"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.8))
	title.size = Vector2(700, 180)
	var backdrop_art := effect.get_node_or_null("Art") as Node2D
	if backdrop_art != null:
		# 標題和背景一起對齊畫面:字在左,日蝕在右,不互相擋到
		title.position = Vector2(-610, 110 - backdrop_art.global_position.y)
		backdrop_art.add_child(title)
	else:
		title.position = Vector2(global_position.x - 350, 110)
		effect.add_child(title)

	var tween := effect.create_tween()
	tween.tween_property(effect, "modulate:a", 1.0, 0.25)
	tween.tween_interval(1.4)
	tween.tween_property(title, "modulate:a", 0.0, 0.4)
	return effect


func _end_domain() -> void:
	_domain_time = 0.0
	if is_instance_valid(_domain_backdrop):
		var backdrop := _domain_backdrop
		var tween := backdrop.create_tween()
		tween.tween_property(backdrop, "modulate:a", 0.0, 0.3)
		tween.tween_callback(backdrop.queue_free)
	_domain_backdrop = null


# ---------- 共用 ----------

## 一閃即逝的斬擊線。
func _flash_slash(center: Vector2, slash_size: Vector2, angle: float, color: Color, duration: float) -> void:
	var node := _spawn_rect(slash_size, color, center, 2)
	node.rotation = angle
	var tween := node.create_tween()
	tween.tween_property(node, "modulate:a", 0.0, duration)
	tween.tween_callback(node.queue_free)


func _update_visual() -> void:
	super()
	_hair.visible = _eye.visible
	_marks.visible = _eye.visible

# ---------- 開場演出 ----------

## 開場:抬起手,三道斬擊憑空劃過面前。
func intro_length() -> float:
	return 1.8


func _intro_step(_time: float) -> void:
	if _intro_at(0.2):
		scripted_pose("cast")
	for index in 3:
		if _intro_at(0.35 + index * 0.22):
			var at := _intro_point(70.0 + index * 45.0, 95.0 - index * 28.0)
			_spawn_effect("cut", at, _bright(SLASH_COLOR), 1.3, facing < 0, (-0.6 + index * 0.6) * facing)
			Sfx.play("slash")
			screen_shake.emit(4.0)
	if _intro_at(0.55):
		_intro_line("讓我看看你的能耐", BLOOD_COLOR)
	if _intro_at(1.35):
		scripted_pose("idle")
