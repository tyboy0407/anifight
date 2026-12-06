class_name GojoFighter
extends Fighter
## 以五條悟為藍本的角色。氣量上限是 5 格(在 gojo.tscn 設定 max_energy = 500)。
## 無下限(被動):平常一直開著,對手的攻擊全部無效、也拉不動他。自己一出手(普攻、蒼、赫、領域、大招)
##   就解除,之後要連續 10 秒不出手、也沒被打中才會恢復;期間再出手或被打中都重新等 10 秒。
## 普通攻擊四段:兩拳、一腳把人往上踢、伸手抓住落下來的人、一拳打飛。
## 蒼(skill):在前方生成吸引點,把對手拉過去(左右、縱深都拉),最多造成 5 下小傷害。不耗氣,有冷卻。
##   吸引點留在放出來的那條縱深上:離得太裡面或太外面的吸不到,被吸住的人往裡或往外走得出去。
## 赫(skill2):向前射出排斥彈,命中造成大傷害並擊飛。耗 1 格氣。
##   按住可以凝聚最多 2.5 秒,球體越大、傷害越高;放開就射出。凝聚時可以慢慢往裡、往外挪,瞄準對手的縱深。
##   射出去之後沿著那條縱深直線飛,往裡或往外走開就閃得掉。
## 領域展開・無量空處(super):定身對手 5 秒,期間對手受到的傷害變成 1.5 倍,
##   並讓對手「氣閉」20 秒(無法累積氣量)。耗 4 格氣,取代通用超必殺。領域涵蓋整個場地,站在哪條縱深都躲不掉。

# 無下限
const INFINITY_WAIT := 10.0   # 解除之後要等幾秒才恢復
const INFINITY_COLOR := Color(0.72, 0.9, 1.0)
# 普通攻擊:兩拳之後,往上踢、抓住落下來的人、一拳打飛
const RISE_DAMAGE := 60
const RISE_LAUNCH := Vector2(40, -760)   # 往上踢的擊飛速度
const CATCH_FROM := 0.06                 # 第四段出手後,從這時候開始伸手抓人
const CATCH_UNTIL := 0.30                # 到這時候還沒抓到就算了,拳頭照樣打出去
const CATCH_REACH := Vector2(190, 340)   # 抓得到前方多遠、頭上多高的對手
const CATCH_BEHIND := 50.0               # 稍微飛到背後的也抓得到
const CATCH_LANE := 45.0                 # 縱深差在這之內才搆得到(比拳腳寬一點:是伸手去抓)
const CATCH_HOLD := Vector2(60, -26)     # 抓住時,對手的腳底相對於自己的位置
const CATCH_SPEED := 1500.0              # 把人拉到手上的速度
const CATCH_PIN := 0.6                   # 被抓住的人動彈不得多久(夠撐到拳頭打到)
const CATCH_PUNCH_AT := 0.40                   # 第四段出手後多久拳頭打到
const CATCH_PUNCH_DAMAGE := 110
const CATCH_PUNCH_LAUNCH := Vector2(880, -340)
# 蒼
const BLUE_MAX_HITS := 5      # 一顆蒼最多打幾下
const BLUE_COOLDOWN := 5.5  # 從出招算起;比吸引點的持續時間長,所以不能無縫連放
const BLUE_CAST := 0.45
const BLUE_RELEASE := 0.20
const BLUE_OFFSET := Vector2(240, -60)
const BLUE_DURATION := 2.9
const BLUE_RANGE := 430.0
const BLUE_PULL_SPEED := 430.0
const BLUE_TICK := 0.2
const BLUE_HIT_RADIUS := 80.0
const BLUE_SIZE := 96.0
const BLUE_LANE_RANGE := 70.0  # 縱深差在這之內才吸得到(站在中間放,幾乎整個場地;貼著邊放,另一邊吸不到)
const BLUE_LANE_PULL := 110.0  # 往吸引點的縱深拉過去的速度:大約是走路的一半,往裡或往外走得出去
const BLUE_HIT_LANE := 36.0    # 縱深差在這之內才會被吸引點打到
const BLUE_COLOR := Color(0.3, 0.55, 1.0)
# 赫:按住凝聚,放開(或凝聚到上限)射出。點一下就是最小的赫。
const RED_COST := 100
const RED_RELEASE := 0.28      # 抬手到最快能射出的時間
const RED_CHARGE_MAX := 2.5    # 最多凝聚幾秒(從抬手算起)
const RED_RECOVERY := 0.22     # 射出後的收招時間
const RED_OFFSET := Vector2(50, -60)
const RED_SPEED := 950.0
const RED_LIFETIME := 0.9
const RED_SIZE := 56.0
const RED_SIZE_MAX := 130.0
const RED_DAMAGE := 160
const RED_DAMAGE_MAX := 360
const RED_COLOR := Color(1.0, 0.25, 0.25)
const RED_LANE_MAX := 52.0         # 凝聚到最大的赫在縱深上打得到多遠(最小的是 LANE_REACH)
const RED_AIM_SCALE := 0.5         # 凝聚時往裡、往外挪的速度(相對於平常走路)
const AI_CHARGE_DISTANCE := 380.0  # 電腦:離對手超過這個距離才會凝聚
const AI_CHARGE_MAX := 1.2         # 電腦:平常最多凝聚幾秒
# 領域展開
const DOMAIN_COST := 400
const DOMAIN_CAST := 0.90
const DOMAIN_RELEASE := 0.55
const DOMAIN_STUN := 5.0
const DOMAIN_DAMAGE := 120
const DOMAIN_VULNERABILITY := 1.5  # 定身期間對手受到的傷害倍率
const DOMAIN_SEAL := 20.0          # 中招後「氣閉」幾秒:期間無法累積氣量
const DOMAIN_FADE := 0.25
const DOMAIN_FX_DIR := "res://assets/domain_void_fx"  # 領域背景的點陣圖:星空與黑洞

var _infinity_on := false     # 無下限現在開著
var _infinity_wait := 0.0     # 還要等幾秒才恢復
var _infinity_shown := -1
var _barrier: AnimatedSprite2D
var _barrier_tried := false

var _rise_move: AttackData
var _catch_move: AttackData
var _caught := false          # 第四段:手上抓著對手

var _blue_cooldown := 0.0
var _blue_time := 0.0
var _blue_tick := 0.0
var _blue_hits := 0
var _blue_position := Vector2.ZERO
var _blue_ground := 0.0       # 吸引點所在的縱深(放出來那一刻自己腳下的地面)
var _blue_node: ColorRect
var _blue_move: AttackData

var _red_charging := false
var _red_charge_time := 0.0
var _red_size := RED_SIZE
var _red_time := 0.0
var _red_direction := 1
var _red_ground := 0.0        # 射出去的赫所在的縱深
var _red_lane := LANE_REACH   # 這一發在縱深上打得到多遠(球越大越寬)
var _red_node: ColorRect
var _red_move: AttackData

var _domain_node: Node2D

@onready var _hair: ColorRect = $Hair


func _ready() -> void:
	super()
	_preload_sheet(DOMAIN_FX_DIR)
	_blue_move = AttackData.make(14, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.28, false, 0.0)
	_blue_move.builds_energy = false
	_red_move = AttackData.make(RED_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(750, -500), 0.0, true, 0.0)
	_red_move.builds_energy = false


func _build_moves() -> void:
	super()
	# 三:往上踢,把人踢到半空
	_rise_move = AttackData.make(RISE_DAMAGE, 0.10, 0.12, 0.30, Vector2(62, -80), Vector2(90, 96), RISE_LAUNCH, 0.0, true, 120.0)
	# 四:先伸手抓住落下來的人(見 _tick_catch),再一拳把他打得一路翻滾到場邊。
	# 沒抓到人的話,拳頭照樣打出去,打得到站在面前的對手。
	_catch_move = AttackData.make(CATCH_PUNCH_DAMAGE, CATCH_PUNCH_AT, 0.10, 0.28, Vector2(74, -64), Vector2(116, 64), CATCH_PUNCH_LAUNCH, 0.0, true, 0.0)
	_catch_move.tumbles = true
	_ground_moves = [_ground_moves[0], _ground_moves[1], _rise_move, _catch_move]


func reset(spawn_position: Vector2, spawn_facing: int) -> void:
	_clear_blue()
	_clear_red()
	_clear_domain()
	_blue_cooldown = 0.0
	_caught = false
	super(spawn_position, spawn_facing)
	# 每回合開場無下限都是開著的
	_infinity_on = _infinity_passive()
	_infinity_wait = 0.0
	_infinity_shown = -1
	_emit_infinity()


func _physics_process(delta: float) -> void:
	super(delta)
	_tick_catch(delta)
	_tick_infinity(delta)
	_blue_cooldown = maxf(_blue_cooldown - delta, 0.0)
	_tick_blue(delta)
	_tick_red_charge(delta)
	_tick_red(delta)
	# 領域的星空與黑洞跟著鏡頭走,一直鋪滿畫面
	if is_instance_valid(_domain_node) and _domain_node.has_node("Art"):
		(_domain_node.get_node("Art") as Node2D).global_position = _screen_center()


func skill_cooldown(key: String) -> float:
	return _blue_cooldown if key == "skill" else 0.0


func _try_character_actions() -> bool:
	if _skill2_pressed():
		if _spend_energy(RED_COST):
			_start_red_charge()
			return true
		return false
	if _skill1_pressed() and _blue_cooldown <= 0.0:
		_blue_cooldown = BLUE_COOLDOWN
		_start_cast(BLUE_CAST, BLUE_RELEASE, _release_blue)
		return true
	return false


func super_cost() -> int:
	return DOMAIN_COST


func _start_super() -> void:
	_start_cast(DOMAIN_CAST, DOMAIN_RELEASE, _release_domain)


## 電腦操作時:決定存氣的回合不放赫,存滿 4 格馬上開領域。
func ai_saving_energy() -> bool:
	return ai_saves_this_round and energy < DOMAIN_COST


func ai_wants_super() -> bool:
	return energy >= DOMAIN_COST and opponent != null and opponent.state != State.STUNNED


## 領域的施法時間長,被打斷就白白損失 4 格氣。
func ai_super_is_safe() -> bool:
	return _ai_opponent_cannot_interrupt()


## 蒼:縱深差在吸得到的範圍內就值得放(會把人拉過來)。
func ai_skill_lane() -> float:
	return BLUE_LANE_RANGE


## 領域涵蓋整個場地。
func ai_super_lane() -> float:
	return INF


## 電腦操作時赫要凝聚多久:對手被定身就凝聚到滿,離得遠就隨意凝聚一下,近身直接射。
func ai_skill2_hold() -> float:
	if opponent == null:
		return 0.0
	if opponent.state == State.STUNNED:
		return RED_CHARGE_MAX
	if absf(opponent.global_position.x - global_position.x) > AI_CHARGE_DISTANCE:
		return randf_range(RED_RELEASE, AI_CHARGE_MAX)
	return 0.0


# ---------- 無下限 ----------

## 這個角色有沒有常駐的無下限。當別人的替身時沒有(不然拷貝他一招就附送一層);別的型態覆寫成沒有。
func _infinity_passive() -> bool:
	return puppet_of == null


func in_infinity() -> bool:
	return _infinity_on


## 自己出手:無下限解除,重新等 10 秒。
func _break_infinity() -> void:
	if not _infinity_passive():
		return
	_infinity_on = false
	_infinity_wait = INFINITY_WAIT
	_emit_infinity()


func _start_attack(move: AttackData, combo_step: int) -> void:
	_break_infinity()
	super(move, combo_step)


## 蒼、赫、領域都從施法開始:一抬手就算出手。
func _start_cast(duration: float, release_at: float, callback: Callable, animation: String = "cast") -> void:
	_break_infinity()
	super(duration, release_at, callback, animation)


func _tick_infinity(delta: float) -> void:
	if not _infinity_passive() or _infinity_on:
		return
	if input_enabled and _hitstop <= 0.0:
		_infinity_wait = maxf(_infinity_wait - delta, 0.0)
	if _infinity_wait <= 0.0 and state in [State.IDLE, State.MOVE, State.JUMP]:
		_infinity_on = true
		Sfx.play("infinity")
		_power_burst(INFINITY_COLOR, 0.6)
	_emit_infinity()


## 血條下方的計量條:開著是滿的,解除後隨著等待的時間慢慢回滿。
func meter_info() -> Dictionary:
	if not _infinity_passive():
		return {}
	var text := "無下限" if _infinity_on else "無下限 %d" % ceili(_infinity_wait)
	return {"name": "無下限", "color": INFINITY_COLOR, "text": text, "full_text": "無下限 展開中"}


func _emit_infinity() -> void:
	if not _infinity_passive():
		return
	var ratio := 1.0 if _infinity_on else 1.0 - _infinity_wait / INFINITY_WAIT
	var shown := 100000 if _infinity_on else int(ratio * 300.0) + ceili(_infinity_wait) * 1000
	if shown != _infinity_shown:
		_infinity_shown = shown
		meter_changed.emit(ratio, _infinity_on)


## 無下限開著:任何招式都停在身前,沒有任何效果。
## (不把自己當成無敵,對手的招式才會照常打上來,電腦也才會主動進攻。)
## 沒開的時候被打中:重新等 10 秒。
func take_hit(move: AttackData, attacker: Fighter) -> void:
	if in_infinity():
		if not is_invulnerable():
			_infinity_ripple(attacker)
		return
	var before := health
	super(move, attacker)
	if _infinity_passive() and health < before:
		_infinity_wait = INFINITY_WAIT
		_emit_infinity()


## 定身類的招式(例如領域)一樣擋得下來;沒擋下來就算被打中。
func stun(duration: float, damage: int = 0, damage_scale_taken: float = 1.0) -> void:
	if in_infinity():
		if not is_invulnerable() and opponent != null:
			_infinity_ripple(opponent)
		return
	super(duration, damage, damage_scale_taken)
	if _infinity_passive() and state in [State.STUNNED, State.KO]:
		_infinity_wait = INFINITY_WAIT
		_emit_infinity()


func stagger(duration: float) -> void:
	if not in_infinity():
		super(duration)


func pin(duration: float, sink: float = 0.0) -> void:
	if not in_infinity():
		super(duration, sink)


## 無下限期間,吸引類的招式拉不動他。
func is_immovable() -> bool:
	return in_infinity() or super()


# 無下限期間,附加在身上的狀態也都上不了身。

func seal_energy(duration: float) -> void:
	if not in_infinity():
		super(duration)


func break_guard(duration: float, scale_factor: float) -> void:
	if not in_infinity():
		super(duration, scale_factor)


func haunt(duration: float) -> void:
	if not in_infinity():
		super(duration)


func slow(duration: float, scale_factor: float) -> void:
	if not in_infinity():
		super(duration, scale_factor)


func scorch(duration: float, per_second: float) -> void:
	if not in_infinity():
		super(duration, per_second)


func lacerate(duration: float, per_second: float, stacks: int = 1) -> void:
	if not in_infinity():
		super(duration, per_second, stacks)


func bleed(duration: float, rate: float) -> void:
	if not in_infinity():
		super(duration, rate)


## 攻擊被無下限擋在身前:面向攻擊者的那一側亮起半圓的屏障。
func _infinity_ripple(attacker: Fighter) -> void:
	Sfx.play("guard")
	var side := signf(attacker.global_position.x - global_position.x)
	if side == 0.0:
		side = facing
	if _spawn_effect("guard", global_position, _bright(INFINITY_COLOR, 1.3), 1.0, side < 0.0) != null:
		return
	var barrier := _spawn_rect(Vector2(10, 130), INFINITY_COLOR, global_position + Vector2(side * 42.0, -62), 3)
	var tween := barrier.create_tween()
	tween.tween_property(barrier, "scale", Vector2(2.2, 1.15), 0.2)
	tween.parallel().tween_property(barrier, "modulate:a", 0.0, 0.2)
	tween.tween_callback(barrier.queue_free)


# ---------- 普通攻擊第四段:抓住落下來的人,一拳打飛 ----------

func _tick_catch(delta: float) -> void:
	if state != State.ATTACK or _move != _catch_move or opponent == null:
		_caught = false
		return
	if not _caught:
		if _state_time < CATCH_FROM or _state_time > CATCH_UNTIL or not _can_catch():
			return
		opponent.pin(CATCH_PIN)
		if opponent.state != State.STUNNED:
			return
		_caught = true
		Sfx.play("parry")
	elif opponent.state != State.STUNNED:
		_caught = false  # 被別的東西打走了
		return
	# 抓在手上的人和自己踩同一塊地面(人還在畫面上原本的位置,接著才被拉過來):
	# 之後被打飛、或中途被放開,都落在這條縱深上
	opponent.adopt_ground(ground_y)
	# 把人拉到手上,拳頭打到之前都停在那裡
	var hold := global_position + Vector2(CATCH_HOLD.x * facing, CATCH_HOLD.y)
	hold.x = clampf(hold.x, arena_min_x, arena_max_x)
	opponent.global_position = opponent.global_position.move_toward(hold, CATCH_SPEED * delta)
	opponent.velocity = Vector2.ZERO
	velocity.x = 0.0


## 抓得到的只有被打到半空、還沒落地的對手,而且要在伸手搆得到的範圍內(左右、高低、縱深都要)。
func _can_catch() -> bool:
	if opponent.state != State.LAUNCHED or opponent.is_invulnerable() or opponent.is_immovable():
		return false
	if not lane_hits(opponent, CATCH_LANE):
		return false
	var ahead := (opponent.global_position.x - global_position.x) * facing
	# 高低用離地的高度比:雙方站的縱深不同時,畫面上的 y 本來就不一樣
	var above := opponent.height() - height()
	return ahead >= -CATCH_BEHIND and ahead <= CATCH_REACH.x and above >= -20.0 and above <= CATCH_REACH.y


func _check_hits() -> void:
	if _move == _catch_move and _caught and opponent != null and not _hit_targets.has(opponent):
		# 手上抓著人:這一拳一定打在他身上
		_caught = false
		_hit_targets.append(opponent)
		opponent.take_hit(_effective_move(_move), self)
		_on_attack_hit(opponent, _move)
		screen_shake.emit(8.0)
	super()


# ---------- 蒼 ----------

func _release_blue() -> void:
	_clear_blue()
	_blue_position = global_position + Vector2(BLUE_OFFSET.x * facing, BLUE_OFFSET.y)
	_blue_position.x = clampf(_blue_position.x, arena_min_x, arena_max_x)
	_blue_ground = ground_y  # 吸引點留在這條縱深上,之後自己走開它也不會跟著跑
	_blue_time = BLUE_DURATION
	_blue_tick = 0.0
	_blue_hits = 0
	# 球體比角色大,畫成半透明才看得到被吸進去的對手
	_blue_node = _make_orb(BLUE_SIZE, Color(BLUE_COLOR, 0.7), _blue_position, "void")
	_callout("蒼", BLUE_COLOR, "blue")


func _tick_blue(delta: float) -> void:
	if _blue_time <= 0.0:
		return
	_blue_time -= delta
	_blue_tick -= delta
	# 讓吸引點有脈動感
	var pulse := 1.0 + 0.25 * sin(_blue_time * 30.0)
	_blue_node.scale = Vector2(pulse, pulse)

	# 左右夠近、縱深差也在範圍內才吸得到:站得太裡面或太外面的不受影響
	if opponent != null and not opponent.is_invulnerable() and lane_hits(opponent, BLUE_LANE_RANGE, _blue_ground):
		var distance := absf(_blue_position.x - opponent.global_position.x)
		if distance <= BLUE_RANGE:
			if not opponent.is_immovable():
				opponent.global_position.x = move_toward(opponent.global_position.x, _blue_position.x, BLUE_PULL_SPEED * delta)
				# 縱深也往吸引點拉;拉得比走路慢,所以往裡或往外走是掙脫得掉的
				opponent.lane_toward(_blue_ground, BLUE_LANE_PULL * delta)
			distance = absf(_blue_position.x - opponent.global_position.x)
			# 最多打 5 下;打完之後還是會繼續把人拉住。還沒被拉到吸引點的縱深附近就打不到
			if distance <= BLUE_HIT_RADIUS and lane_hits(opponent, BLUE_HIT_LANE, _blue_ground) \
					and _blue_tick <= 0.0 and _blue_hits < BLUE_MAX_HITS:
				_blue_tick = BLUE_TICK
				_blue_hits += 1
				opponent.take_hit(_blue_move, self)

	if _blue_time <= 0.0:
		_clear_blue()


func _clear_blue() -> void:
	_blue_time = 0.0
	if is_instance_valid(_blue_node):
		_blue_node.queue_free()
	_blue_node = null


# ---------- 赫 ----------

## 開始凝聚:紅色球體出現在身前,按住期間越來越大。
func _start_red_charge() -> void:
	_clear_red()
	# 施法時間先設成放不完,射出時才改成「現在 + 收招時間」。
	_start_cast(RED_CHARGE_MAX + RED_RECOVERY + 1.0, INF, Callable())
	_red_charging = true
	_red_charge_time = 0.0
	_red_node = _make_orb(RED_SIZE, RED_COLOR, global_position)
	_resize_red(RED_SIZE * 0.3)


func _tick_red_charge(delta: float) -> void:
	if not _red_charging:
		return
	if state != State.CAST:
		_clear_red()  # 凝聚途中被打斷
		return
	_red_charge_time += delta
	# 凝聚的時候可以慢慢往裡、往外挪:赫只會沿著一條縱深直線飛,這樣才瞄得到走開的對手
	if on_ground():
		lane_step(_move_input().y * lane_speed() * RED_AIM_SCALE * _slow_factor() * delta)
	# 抬手期間球體長到基本大小;之後才算凝聚,越久越大、傷害越高。
	var charge := clampf(inverse_lerp(RED_RELEASE, RED_CHARGE_MAX, _red_charge_time), 0.0, 1.0)
	if _red_charge_time < RED_RELEASE:
		_resize_red(RED_SIZE * lerpf(0.3, 1.0, _red_charge_time / RED_RELEASE))
	else:
		_resize_red(lerpf(RED_SIZE, RED_SIZE_MAX, charge))
	# 蓄得越久越亮(用 modulate:光球的圖是貼在這個節點底下的)
	_red_node.modulate = Color.WHITE.lerp(Color(1.6, 1.5, 1.5), charge)

	var holding := _held("skill2") or _held("skill")
	if _red_charge_time >= RED_CHARGE_MAX or (_red_charge_time >= RED_RELEASE and not holding):
		_fire_red(charge)


## 把凝聚好的球體射出去。charge 是 0~1 的凝聚程度。
func _fire_red(charge: float) -> void:
	_red_charging = false
	_red_move.damage = int(round(lerpf(RED_DAMAGE, RED_DAMAGE_MAX, charge)))
	_red_direction = facing
	_red_time = RED_LIFETIME
	# 射出去之後沿著這條縱深飛;球越大,往裡、往外打得到的範圍也越寬
	_red_ground = ground_y
	_red_lane = lerpf(LANE_REACH, RED_LANE_MAX, charge)
	_cast_fired = true
	_cast_duration = _state_time + RED_RECOVERY
	_callout("赫", RED_COLOR, "red")


## 調整凝聚中的球體大小。球體靠近自己的那一側固定不動,變大時往前、往上長。
func _resize_red(orb_size: float) -> void:
	_red_size = orb_size
	var center := global_position + Vector2(
			(RED_OFFSET.x + (orb_size - RED_SIZE) / 2.0) * facing,
			minf(RED_OFFSET.y, -orb_size / 2.0 - 4.0))
	_red_node.size = Vector2(orb_size, orb_size)
	_red_node.pivot_offset = _red_node.size / 2.0
	_red_node.position = center - _red_node.size / 2.0


func _tick_red(delta: float) -> void:
	if _red_time <= 0.0:
		return
	_red_time -= delta
	_red_node.position.x += _red_direction * RED_SPEED * delta
	var center := _red_node.position + _red_node.size / 2.0

	# 球的位置是照射出那一刻的縱深(_red_ground)算的
	if _rect_hits_opponent(center, Vector2(_red_size, _red_size), _red_ground, _red_lane):
		opponent.take_hit(_red_move, self)
		_clear_red()
		return

	if _red_time <= 0.0:
		_clear_red()


func _clear_red() -> void:
	_red_charging = false
	_red_time = 0.0
	if is_instance_valid(_red_node):
		_red_node.queue_free()
	_red_node = null


# ---------- 領域展開・無量空處 ----------

func _release_domain() -> void:
	Sfx.play("domain_void")
	_clear_domain()
	_domain_node = _make_domain_effect()
	# 領域涵蓋整個場地:不看縱深,站在哪裡都會中
	if opponent != null:
		opponent.stun(DOMAIN_STUN, DOMAIN_DAMAGE, DOMAIN_VULNERABILITY)
		if opponent.state == State.STUNNED:
			opponent.seal_energy(DOMAIN_SEAL)


## duration 是領域從出現到消失的總時間,fade 是淡入、淡出各花多久。
func _make_domain_effect(duration: float = DOMAIN_STUN, fade: float = DOMAIN_FADE) -> Node2D:
	var effect := Node2D.new()
	effect.z_index = -1  # 蓋住背景,但在角色後面
	effect.modulate = Color(1, 1, 1, 0)
	get_parent().add_child(effect)

	var center := global_position + Vector2(0, -250)
	var darkness := ColorRect.new()
	darkness.mouse_filter = Control.MOUSE_FILTER_IGNORE
	darkness.color = Color(0.02, 0.02, 0.07, 0.94)
	darkness.size = Vector2(6000, 4000)
	darkness.position = center - darkness.size / 2.0
	effect.add_child(darkness)

	var sky := _sheet_sprite(DOMAIN_FX_DIR, "sky")
	if sky != null:
		# 點陣的星空(偶爾有流星劃過)加上正中央的黑洞,整組跟著鏡頭走。
		# 一張星空不夠寬螢幕用,左右各再接一張鏡像的。
		var backdrop := Node2D.new()
		backdrop.name = "Art"
		effect.add_child(backdrop)
		backdrop.global_position = _screen_center()
		var width := (sky.sprite_frames.get_frame_texture("sky", 0) as AtlasTexture).region.size.x * sky.scale.x
		for side in [-1, 0, 1]:
			var piece := sky if side == 0 else _sheet_sprite(DOMAIN_FX_DIR, "sky")
			piece.position.x = side * width
			if side != 0:
				piece.scale.x = -piece.scale.x
			backdrop.add_child(piece)
		var hole := _sheet_sprite(DOMAIN_FX_DIR, "hole")
		if hole != null:
			hole.position = Vector2(230, -80)
			backdrop.add_child(hole)
	else:
		# 沒有點陣圖時:用色塊撒星點
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261111
		for i in 140:
			var star := ColorRect.new()
			star.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var star_size := rng.randf_range(2.0, 6.0)
			star.size = Vector2(star_size, star_size)
			star.position = center + Vector2(rng.randf_range(-1300, 1300), rng.randf_range(-520, 320))
			star.color = Color(0.8, 0.9, 1.0, rng.randf_range(0.4, 1.0))
			effect.add_child(star)

	var title := Label.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.text = "領域展開\n無量空處"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	title.size = Vector2(700, 180)
	var art := effect.get_node_or_null("Art") as Node2D
	if art != null:
		# 標題和背景一起對齊畫面:字在左,黑洞在右,不互相擋到
		title.position = Vector2(-610, 110 - art.global_position.y)
		art.add_child(title)
	else:
		title.position = Vector2(global_position.x - 350, 110)
		effect.add_child(title)

	var tween := effect.create_tween()
	tween.tween_property(effect, "modulate:a", 1.0, fade)
	tween.tween_interval(maxf(duration - fade * 2.0, 0.0))
	tween.tween_property(effect, "modulate:a", 0.0, fade)
	tween.tween_callback(effect.queue_free)
	return effect


func _clear_domain() -> void:
	if is_instance_valid(_domain_node):
		_domain_node.queue_free()
	_domain_node = null


# ---------- 共用 ----------

## 在場景中建立一團咒力:style 是 "orb"(光球,赫)或 "void"(把東西吸進去的漩渦,蒼)。
func _make_orb(orb_size: float, color: Color, center: Vector2, style: String = "orb") -> ColorRect:
	return _spawn_rect(Vector2(orb_size, orb_size), color, center, 1, style)


func _update_visual() -> void:
	super()
	_hair.visible = _eye.visible
	# 無下限的光球:第一次用到才建立(特效素材在 _ready 的後半才載入)
	var shielded := in_infinity() and state != State.KO and not intro_active()
	if shielded and not _barrier_tried:
		_barrier_tried = true
		_barrier = _effect_sprite("barrier")
		if _barrier != null:
			# 圖的原點在腳底;畫在角色後面,光球才不會蓋住人
			add_child(_barrier)
			move_child(_barrier, 0)
	if _barrier != null:
		_barrier.visible = shielded
		_barrier.modulate.a = 0.55 + 0.15 * sin(Time.get_ticks_msec() / 140.0)

# ---------- 開場演出 ----------

## 開場:抬手在指尖凝聚一顆「蒼」,越轉越大,最後隨手捏散。
func intro_length() -> float:
	return 1.9


func _intro_step(time: float) -> void:
	var hand := _intro_point(34.0, 100.0)
	if _intro_at(0.15):
		scripted_pose("cast")
		_intro_keep(_spawn_rect(Vector2(14, 14), BLUE_COLOR, hand, 3))
		Sfx.play("blue")
	if _intro_at(0.45):
		_intro_line("因為我是最強的", BLUE_COLOR)
	var orb := _intro_rect(0)
	if orb != null and time < 1.25:
		var size := lerpf(14.0, 76.0, clampf((time - 0.15) / 1.0, 0.0, 1.0))
		orb.size = Vector2(size, size)
		orb.position = hand - orb.size / 2.0
	if _intro_at(1.25):
		_intro_drop(0)
		_spawn_effect("flash", hand, _bright(BLUE_COLOR), 1.2)
		screen_shake.emit(5.0)
		scripted_pose("idle")
