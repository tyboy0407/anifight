class_name JiraiyaFighter
extends Fighter
## 自來也。目前只在故事模式當對手出現,招式是暫定的(之後正式做成可選角色時再換成完整的招式)。
##
##   火遁・炎彈(skill,1 格):吐出一顆火球往前飛,打中擊飛。
##   螺旋丸(上 + skill,1 格):手上凝出螺旋丸往前衝,打中擊飛。
## 仙人模式(故事的 foe_setup 給 {"sage": true}):換成有隈取的圖,跑得更快、傷害更高、火球更大,
##   多一招超必殺「仙法・超大玉螺旋丸」(下 + special,3 格)。

const NARUTO_FX := "res://assets/naruto_fx"
const SASUKE_FX := "res://assets/sasuke_fx"
const SAGE_SPRITES := "res://assets/characters/jiraiya_sage"
const FIRE_COLOR := Color(1.0, 0.55, 0.2)
const CHAKRA_COLOR := Color(0.55, 0.85, 1.0)
const SAGE_COLOR := Color(1.0, 0.5, 0.35)

const FIRE_COST := 100
const FIRE_CAST := 0.5
const FIRE_RELEASE := 0.3
const FIRE_SPEED := 720.0
const FIRE_RANGE := 820.0
const FIRE_SIZE := 70.0
const FIRE_DAMAGE := 110
const FIRE_COOLDOWN := 2.5
const BALL_COST := 100
const BALL_DAMAGE := 150
const BALL_COOLDOWN := 3.0
const BALL_HAND := Vector2(54, -64)
const BIG_COST := 300
const BIG_DAMAGE := 330
const BIG_HAND := Vector2(74, -84)
const SAGE_SPEED := 1.2
const SAGE_DAMAGE := 1.2
const SAGE_FIRE_SCALE := 1.45

var _sage := false
var _fire_move: AttackData
var _fire_node: Node2D
var _fire_at := Vector2.ZERO
var _fire_dir := 1
var _fire_left := 0.0            # 火球還能飛多遠;0 以下就是場上沒有火球
var _fire_cooldown := 0.0
var _ball_move: AttackData
var _big_move: AttackData
var _ball_node: Node2D
var _ball_cooldown := 0.0


func _ready() -> void:
	super()
	_preload_sheet(NARUTO_FX)
	_preload_sheet(SASUKE_FX)


func _build_moves() -> void:
	super()
	_fire_move = AttackData.make(FIRE_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(380, -260), 0.0, true, 0.0)
	_fire_move.builds_energy = false
	_ball_move = AttackData.make(BALL_DAMAGE, 0.30, 0.20, 0.36, Vector2(70, -62), Vector2(110, 84), Vector2(540, -500), 0.0, true, 1500.0)
	_ball_move.builds_energy = false
	_ball_move.color = CHAKRA_COLOR
	_big_move = AttackData.make(BIG_DAMAGE, 0.42, 0.24, 0.50, Vector2(86, -72), Vector2(170, 130), Vector2(760, -640), 0.0, true, 1700.0)
	_big_move.builds_energy = false
	_big_move.color = CHAKRA_COLOR


## 故事模式:{"sage": true} 的話這一場整場都是仙人模式。
func apply_story(setup: Dictionary) -> void:
	super(setup)
	if setup.get("sage", false):
		_enter_sage()


func _enter_sage() -> void:
	_sage = true
	damage_scale *= SAGE_DAMAGE
	var loaded := SpriteSheetLoader.load_character(SAGE_SPRITES)
	if _has_sprite and not loaded.is_empty():
		_sprite.sprite_frames = loaded.frames
		_current_anim = ""


func in_sage() -> bool:
	return _sage


func move_speed() -> float:
	return super() * (SAGE_SPEED if _sage else 1.0)


func reset(spawn_position: Vector2, spawn_facing: int) -> void:
	_clear_fire()
	_free_ball()
	super(spawn_position, spawn_facing)
	_fire_cooldown = 0.0
	_ball_cooldown = 0.0


func _exit_tree() -> void:
	_clear_fire()
	_free_ball()


func _physics_process(delta: float) -> void:
	super(delta)
	if input_enabled:
		_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
		_ball_cooldown = maxf(_ball_cooldown - delta, 0.0)
	_tick_fire(delta)
	_tick_ball()


func _try_character_actions() -> bool:
	if _super_pressed() and energy < super_cost():
		# 超大玉螺旋丸放不出來(不是仙人模式,或氣不夠):把這一下按鍵丟掉,免得被當成通用大招
		_buffer.erase("special")
		_buffer.erase("super")
		return false
	if _skill2_pressed():
		if _ball_cooldown <= 0.0 and _spend_energy(BALL_COST):
			_start_ball(_ball_move, "螺旋丸")
			return true
		_buffer.erase("skill")
		_buffer.erase("skill2")
		return false
	if _skill1_pressed() and _fire_cooldown <= 0.0 and _fire_left <= 0.0 and _spend_energy(FIRE_COST):
		_start_fire()
		return true
	return false


## 超大玉螺旋丸只有仙人模式才有。
func super_cost() -> int:
	return BIG_COST if _sage else max_energy + 1


func _start_super() -> void:
	_start_ball(_big_move, "仙法・超大玉螺旋丸")


func skill_cooldown(key: String) -> float:
	match key:
		"skill": return _fire_cooldown
		"skill2": return _ball_cooldown
	return 0.0


# ---------- 火遁・炎彈 ----------

func _start_fire() -> void:
	_face_opponent()
	_fire_cooldown = FIRE_COOLDOWN
	_callout("火遁・炎彈", FIRE_COLOR, "fireball")
	_start_cast(FIRE_CAST, FIRE_RELEASE, _release_fire)


func _fire_size() -> float:
	return FIRE_SIZE * (SAGE_FIRE_SCALE if _sage else 1.0)


func _release_fire() -> void:
	_clear_fire()
	_fire_dir = facing
	_fire_at = global_position + Vector2(facing * 60.0, -70.0)
	_fire_left = FIRE_RANGE
	_fire_node = _sheet_prop(SASUKE_FX, "fireball", Vector2(_fire_size(), _fire_size()), FIRE_COLOR)
	_fire_node.scale = Vector2(_fire_dir, 1.0) * (SAGE_FIRE_SCALE if _sage else 1.0) * 0.6
	_fire_node.global_position = _fire_at


## 火球放出去之後自己往前飛(自來也被打也不會消失),碰到人只算一次。
func _tick_fire(delta: float) -> void:
	if _fire_left <= 0.0:
		return
	var step := FIRE_SPEED * delta
	_fire_at.x += _fire_dir * step
	_fire_left -= step
	if is_instance_valid(_fire_node):
		_fire_node.global_position = _fire_at
	if _rect_hits_opponent(_fire_at, Vector2.ONE * _fire_size() * 0.8):
		_land(_fire_move)
		_spawn_effect("blast", _fire_at, _bright(FIRE_COLOR, 1.3), 0.6)
		_clear_fire()
	elif _fire_left <= 0.0:
		_clear_fire()


func _clear_fire() -> void:
	_fire_left = 0.0
	if is_instance_valid(_fire_node):
		_fire_node.queue_free()
	_fire_node = null


# ---------- 螺旋丸 / 超大玉螺旋丸 ----------

func _start_ball(move: AttackData, title: String) -> void:
	_face_opponent()
	if move == _ball_move:
		_ball_cooldown = BALL_COOLDOWN
	_callout(title, SAGE_COLOR if move == _big_move else CHAKRA_COLOR, "rasengan")
	_start_attack(move, SPECIAL_STEP)
	_free_ball()
	var big := move == _big_move
	_ball_node = _sheet_prop(NARUTO_FX, "rasengan_big" if big else "rasengan", Vector2(60, 60) if big else Vector2(36, 36), CHAKRA_COLOR)
	_tick_ball()


## 螺旋丸一直在手上,人往前衝;收招(或被打斷)就散掉。
func _tick_ball() -> void:
	if not is_instance_valid(_ball_node):
		return
	if state != State.ATTACK or (_move != _ball_move and _move != _big_move):
		_free_ball()
		return
	var hand := BIG_HAND if _move == _big_move else BALL_HAND
	# 衝到對手面前就停下來,不然會整個人穿過去、螺旋丸打在對手背後的空氣上
	if opponent != null:
		var ahead := (opponent.global_position.x - global_position.x) * facing
		if ahead >= 0.0 and ahead <= hand.x + 30.0:
			velocity.x = 0.0
	_ball_node.global_position = global_position + Vector2(facing * hand.x, hand.y)


func _free_ball() -> void:
	if is_instance_valid(_ball_node):
		_ball_node.queue_free()
	_ball_node = null


func _on_attack_hit(target: Fighter, move: AttackData) -> void:
	if move != _ball_move and move != _big_move:
		return
	var big := move == _big_move
	_spawn_effect("blast", target.global_position + Vector2(0, -60), _bright(CHAKRA_COLOR, 1.3), 1.1 if big else 0.7)
	Sfx.play("rasengan_burst")
	screen_shake.emit(18.0 if big else 9.0)


# ---------- 電腦操作 ----------

## 火球:放得出來的時候,對手在飛得到的距離內才放。
func ai_skill_range() -> float:
	return FIRE_RANGE * 0.8 if _fire_cooldown <= 0.0 and _fire_left <= 0.0 and energy >= FIRE_COST else 0.0


func ai_skill2_ready() -> bool:
	return _ball_cooldown <= 0.0 and energy >= BALL_COST


## 螺旋丸要衝得到人才放。
func ai_skill2_range() -> float:
	return 330.0


func ai_wants_super() -> bool:
	if not _sage or energy < BIG_COST or opponent == null:
		return false
	return absf(opponent.global_position.x - global_position.x) <= 420.0


func ai_super_is_safe() -> bool:
	return _ai_opponent_cannot_interrupt(260.0)


func ai_energy_reserve() -> int:
	return BALL_COST
