class_name GetoYoungFighter
extends GetoFighter
## 夏油傑(青年):高專時期的夏油傑,赤手空拳,用咒靈操術叫咒靈出來作戰。
## 咒靈顆數、「氣越多普通攻擊越痛」的被動都和夏油傑一樣(見 geto.gd),招式是自己的:
##
## 普通攻擊(按四下):拳、踢、拳,第四下一記重拳把對手打退,接著叫出一群飛魚咒靈往前衝撞。
##   蠕蟲型(skill,1 格氣 + 1 顆):蠕蟲咒靈從前方地面竄出來,打中一片範圍,附加【流血】5 秒。
##   魟魚型(skill2,3 格氣 + 1 顆):騎上魟魚咒靈 10 秒。期間浮在半空(高度是自動的):
##     搖桿左右 = 左右飛、上下 = 往裡往外(縱深);只能用普通攻擊,普通攻擊變成朝對手連續射出飛魚(按住連發)。
##     再按一次跳就下來;被擊飛、定身也會摔下來。
##   來吧!虹龍(super,4 格氣 + 1 顆):龍型咒靈往前衝,咬住對手連續撕咬,
##     接著把人拖上半空再俯衝砸回地面。
##
## 縱深(場地有前後):
##   第四下的飛魚沿著自己這條線直直飛出去。蠕蟲從自己這條線的地面竄出來,範圍大,縱深上打得到 WORM_LANE。
##   騎著魟魚射的飛魚是瞄準著人射的:左右、高低、縱深都對著對手「現在」的位置,他走開(往哪個方向都行)就落空。
##   虹龍沿著自己這條線衝出去,途中只會慢慢往對手那條線偏(DRAGON_TRACK):看到喊招就往裡或往外走開躲得掉。
##   咬住之後整段演出都在對手腳下那條線上,最後砸回他自己的地面。

const FISH_COLOR := Color(0.6, 0.85, 1.0)
const WORM_COLOR := Color(0.95, 0.72, 0.78)
const RAINBOW_COLOR := Color(0.85, 0.95, 1.0)

# 普通攻擊第四下:重拳打退,接著放飛魚
const HEAVY_PUSH := 1150.0        # 重拳把人推出去的速度(靠地面摩擦停下來,大約退兩三步)
const VOLLEY_AT := 0.30           # 出手後幾秒放出第一隻飛魚
const VOLLEY_GAP := 0.07
const VOLLEY_HEIGHTS: Array[float] = [-76.0, -52.0, -66.0, -44.0]  # 每一隻從多高的地方飛出去
const VOLLEY_DAMAGE := 25
const VOLLEY_SPEED := 1250.0
const VOLLEY_REACH := 760.0
const FISH_SIZE := Vector2(54, 30)
# 招式一:蠕蟲型咒靈
const WORM_COST := 100
const WORM_CAST := 0.44
const WORM_RELEASE := 0.18
const WORM_DELAY := 0.16          # 竄出來之後多久咬下去
const WORM_AHEAD := 40.0          # 從腳前多遠的地面竄出來
const WORM_OFFSET := Vector2(130, -84)   # 判定的中心(相對竄出來的那一點)
const WORM_SIZE := Vector2(250, 168)
const WORM_LANE := 50.0           # 縱深上打得到多遠(一片範圍:比一般招式寬)
const WORM_DAMAGE := 130
const WORM_LAUNCH := Vector2(260, -520)
const WORM_BLEED := 5.0
# 招式二:魟魚型咒靈
const RAY_COST := 300
const RAY_CAST := 0.4
const RAY_RELEASE := 0.28
const RAY_TIME := 10.0
const RAY_SPEED := 380.0          # 左右飛的速度(往裡往外也照同樣的比例比走路快)
const RAY_CLIMB := 340.0          # 升到定點的速度
const RAY_HOVER := 120.0          # 自動停在離地多高的地方
const RAY_RISE := 0.28            # 剛騎上去這段時間內按跳不會下來(免得結印時多按的那一下馬上解除)
const RAY_FIRE := 0.24            # 按住普通攻擊時,每隔多久射一隻飛魚
const RAY_FISH_DAMAGE := 18
const RAY_FISH_SPEED := 1050.0
const RAY_FISH_REACH := 1100.0
const BARRAGE_COUNT := 6          # 被拷貝去用的時候不騎魟魚,改成一口氣射這麼多隻飛魚
const BARRAGE_GAP := 0.07
# 超必殺:來吧!虹龍
const DRAGON_COST := 400
const DRAGON_CALL := 0.45         # 喊完之後多久龍才衝出來
const DRAGON_SPEED := 1500.0
const DRAGON_RANGE := 900.0
const DRAGON_HEIGHT := -68.0      # 龍頭離地多高
const DRAGON_HEAD := Vector2(120, 110)
const DRAGON_LANE := 40.0         # 縱深上咬得到多遠(龍頭比人大)
const DRAGON_TRACK := 90.0        # 衝的途中往對手那條線偏過去的速度(比人走得慢)
const DRAGON_SNOUT := 40.0        # 判定的中心在龍頭中心前方多遠(嘴在頭的前半)
const DRAGON_JAW := 66.0          # 被咬住的人掛在龍頭中心前方多遠
const DRAGON_FIRST := 40          # 咬住的那一口
const DRAGON_BITES := 6
const DRAGON_BITE_GAP := 0.15
const DRAGON_BITE_DAMAGE := 28
const DRAGON_DRIFT := 130.0       # 咬著人繼續往前拖的速度
const DRAGON_LIFT := 0.45
const DRAGON_LIFT_BY := Vector2(190, -230)
const DRAGON_DIVE := 0.22
const DRAGON_DIVE_BY := 150.0
const DRAGON_SLAM := 240
const DRAGON_BOUNCE := Vector2(260, -480)
const DRAGON_END := 0.3
const DRAGON_LEAVE := 0.35

enum Dragon { NONE, CALL, RUSH, BITE, LIFT, DIVE, LEAVE }


## 飛出去的一隻飛魚咒靈。
class Fish:
	var node: Node2D
	var velocity := Vector2.ZERO
	var left := 0.0          # 還能飛多遠
	var ground := 0.0        # 牠所在的縱深(腳下地面的 y)
	var lane_rate := 0.0     # 每秒在縱深上移動多少(瞄準著人射的才有)
	var move: AttackData


## 故事模式裡咒靈會沉下去叫不動、再一隻一隻叫醒(見 apply_story);一般對戰是全部都會。
const STORY_ABILITIES: Array[String] = ["worm", "ray", "dragon"]

var _abilities: Array[String] = STORY_ABILITIES.duplicate()

var _heavy_move: AttackData
var _volley_move: AttackData
var _volley_last_move: AttackData
var _volley_fired := 0
var _fish: Array[Fish] = []

var _worm_move: AttackData
var _worm_pending := false
var _worm_time := 0.0
var _worm_at := Vector2.ZERO
var _worm_ground := 0.0          # 蠕蟲竄出來的那條縱深
var _worm_dir := 1

var _riding := false
var _ray_time := 0.0
var _ray_rise := 0.0
var _ray_fire := 0.0
var _ray_node: Node2D
var _ray_fish_move: AttackData
var _barrage_left := 0
var _barrage_clock := 0.0

var _dragon := Dragon.NONE
var _dragon_time := 0.0
var _dragon_dir := 1
var _dragon_at := Vector2.ZERO
var _dragon_ground := 0.0        # 龍所在的縱深;咬住人之後就是他腳下的地面
var _dragon_from := Vector2.ZERO
var _dragon_to := Vector2.ZERO
var _dragon_travel := 0.0
var _dragon_bites := 0
var _dragon_heading := Vector2.RIGHT
var _dragon_node: Node2D
var _dragon_victim: Fighter
var _dragon_first_move: AttackData


func _build_moves() -> void:
	super()
	_heavy_move = AttackData.make(60, 0.12, 0.10, 0.36, Vector2(66, -62), Vector2(100, 58), Vector2(HEAVY_PUSH, 0), 0.62, false, 130.0)
	_ground_moves = [
		AttackData.make(40, 0.06, 0.10, 0.18, Vector2(60, -70), Vector2(74, 38), Vector2(170, 0), 0.32, false, 60.0),
		AttackData.make(45, 0.08, 0.10, 0.20, Vector2(64, -52), Vector2(86, 46), Vector2(180, 0), 0.34, false, 70.0),
		AttackData.make(45, 0.07, 0.10, 0.20, Vector2(62, -68), Vector2(80, 40), Vector2(180, 0), 0.36, false, 70.0),
		_heavy_move,
	]
	_air_move = AttackData.make(60, 0.05, 0.20, 0.10, Vector2(45, -40), Vector2(80, 60), Vector2(260, 0), 0.30, false, 0.0)
	_volley_move = AttackData.make(VOLLEY_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(110, 0), 0.34, false, 0.0)
	_volley_last_move = AttackData.make(VOLLEY_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(420, -380), 0.0, true, 0.0)
	_ray_fish_move = AttackData.make(RAY_FISH_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(40, 0), 0.22, false, 0.0)
	_ray_fish_move.builds_energy = false
	_worm_move = AttackData.make(WORM_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, WORM_LAUNCH, 0.0, true, 0.0)
	_worm_move.builds_energy = false
	_dragon_first_move = AttackData.make(DRAGON_FIRST, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(60, 0), 0.5, false, 0.0)
	_dragon_first_move.builds_energy = false
	_dragon_first_move.ignores_combo_limit = true


## 赤手空拳:揮擊畫成拳腳的弧線。
func _slash_effect() -> String:
	return "swish"


## 故事模式:只叫得動已經醒來的咒靈。
func apply_story(setup: Dictionary) -> void:
	super(setup)
	if setup.has("abilities"):
		_abilities.assign(setup.abilities)


func _knows(ability: String) -> bool:
	return _abilities.has(ability)


func action_available(key: String) -> bool:
	match key:
		"skill": return _knows("worm")
		"skill2": return _knows("ray")
		"super": return _knows("dragon")
	return true


func reset(spawn_position: Vector2, spawn_facing: int) -> void:
	_clear_young()
	super(spawn_position, spawn_facing)


func _exit_tree() -> void:
	super()
	_clear_young()


func _clear_young() -> void:
	for fish: Fish in _fish:
		if is_instance_valid(fish.node):
			fish.node.queue_free()
	_fish.clear()
	_worm_pending = false
	_barrage_left = 0
	_end_ride(false)
	_clear_dragon()


func _physics_process(delta: float) -> void:
	# 騎在魟魚上挨打:人還在魟魚背上,不會往下掉(先把這一格的重力抵掉)
	if _riding and state == State.HITSTUN and _hitstop <= 0.0:
		velocity.y = -GRAVITY * delta
	super(delta)
	_tick_volley()
	_tick_barrage(delta)
	_tick_fish(delta)
	_tick_worm(delta)
	_tick_ride_time(delta)
	_tick_dragon(delta)


# ---------- 招式的出手條件 ----------

func _try_character_actions() -> bool:
	if _super_pressed() and energy < super_cost():
		# 虹龍放不出來(氣或咒靈不夠、還沒醒):把這一下按鍵丟掉,不留到之後
		_buffer.erase("super")
		return false
	if _skill2_pressed():
		if _knows("ray") and _stock >= 1 and not _riding and _barrage_left <= 0 and _spend_energy(RAY_COST):
			_use_stock(1)
			_start_ray()
			return true
		# 放不出來:把這一下按鍵丟掉,不留到之後
		_buffer.erase("skill2")
		return false
	if _skill1_pressed():
		if _knows("worm") and _stock >= 1 and not _worm_pending and _spend_energy(WORM_COST):
			_use_stock(1)
			_start_worm()
			return true
	return false


## 超必殺要 4 格氣加 1 顆咒靈;正在放、騎著魟魚的時候放不出來。
func super_cost() -> int:
	return DRAGON_COST if _knows("dragon") and _stock >= 1 and _dragon == Dragon.NONE and not _riding else max_energy + 1


## 觸控按鈕上的倒數:騎著魟魚時,招式二顯示還能騎多久。
func skill_cooldown(key: String) -> float:
	return _ray_time if key == "skill2" and _riding else 0.0


func _is_normal_attack(move: AttackData) -> bool:
	return move == _air_move or move == _volley_move or move == _volley_last_move or move == _ray_fish_move \
			or _ground_moves.has(move)


## 飛魚算普通攻擊(把人打到牆上不計入破壁)。
func hit_is_normal(move: AttackData) -> bool:
	if move == _volley_move or move == _volley_last_move or move == _ray_fish_move:
		return true
	return super(move)


# ---------- 普通攻擊:第四下的飛魚 ----------

func _start_attack(move: AttackData, combo_step: int) -> void:
	super(move, combo_step)
	if move == _heavy_move:
		_volley_fired = 0


## 重拳打完,飛魚一隻接一隻從身前飛出去;最後一隻把人撞倒。
func _tick_volley() -> void:
	if state != State.ATTACK or _move != _heavy_move:
		return
	if _abilities.is_empty():
		return  # 故事模式:咒靈全都叫不動的時候,第四下只有那一記重拳
	while _volley_fired < VOLLEY_HEIGHTS.size() and _state_time >= VOLLEY_AT + VOLLEY_GAP * _volley_fired:
		var last := _volley_fired == VOLLEY_HEIGHTS.size() - 1
		var from := global_position + Vector2(facing * 44.0, VOLLEY_HEIGHTS[_volley_fired])
		_spawn_fish(from, Vector2(facing, 0), VOLLEY_SPEED, VOLLEY_REACH, _volley_last_move if last else _volley_move)
		if _volley_fired == 0:
			_curse_puff(from)
			Sfx.play("teleport")
		_volley_fired += 1


## 放一隻飛魚。牠在放出來那一刻自己站的那條縱深上飛(from、heading 都是照那條線算的:左右與高低);
## lane_rate 不是 0 的話,飛的途中縱深也跟著移(瞄準著人射的,見 _shoot_fish)。
func _spawn_fish(from: Vector2, heading: Vector2, speed: float, reach: float, move: AttackData, lane_rate: float = 0.0) -> void:
	var fish := Fish.new()
	fish.node = _sheet_prop(FX_DIR, "fish", Vector2(40, 16), FISH_COLOR)
	fish.node.global_position = from
	fish.velocity = heading * speed
	fish.left = reach
	fish.move = move
	fish.ground = ground_y
	fish.lane_rate = lane_rate
	# 圖是朝右的:往左飛就整個左右翻過來,再照畫面上飛的方向傾斜(縱深的移動在畫面上也是上下)
	var seen := (fish.velocity + Vector2(0, lane_rate)).normalized()
	if seen.x < 0.0:
		fish.node.scale.x = -1.0
		fish.node.rotation = (-seen).angle()
	else:
		fish.node.rotation = seen.angle()
	_fish.append(fish)


func fish_count() -> int:
	return _fish.size()


func _tick_fish(delta: float) -> void:
	for fish: Fish in _fish.duplicate():
		if not is_instance_valid(fish.node):
			_fish.erase(fish)
			continue
		var step := fish.velocity * delta
		fish.left -= step.length()
		if fish.lane_rate != 0.0:
			# 縱深也在移:牠腳下的地面跟著換,畫面上的位置多一點上下的位移(離地的高度不受影響)
			var before := fish.ground
			fish.ground = clampf(fish.ground + fish.lane_rate * delta, LANE_TOP, LANE_BOTTOM)
			step.y += fish.ground - before
		fish.node.global_position += step
		var at := fish.node.global_position
		# 只打得到牠那條線上的人
		if _rect_hits_opponent(at, FISH_SIZE, fish.ground):
			_land(_effective_move(fish.move))
			_spawn_effect("spark", at, _bright(FISH_COLOR, 1.3), 0.8)
			_remove_fish(fish, false)
		elif fish.left <= 0.0 or at.y > fish.ground + 6.0 or at.x < stage_min_x - 80.0 or at.x > stage_max_x + 80.0:
			_remove_fish(fish, true)


func _remove_fish(fish: Fish, fades: bool) -> void:
	_fish.erase(fish)
	if not is_instance_valid(fish.node):
		return
	if fades and is_inside_tree():
		var node := fish.node
		var tween := node.create_tween()
		tween.tween_property(node, "modulate:a", 0.0, 0.12)
		tween.tween_callback(node.queue_free)
	else:
		fish.node.queue_free()


# ---------- 招式一:蠕蟲型咒靈 ----------

func _start_worm() -> void:
	_face_opponent()
	_worm_pending = true
	_worm_time = -1.0  # 還沒放出來
	_callout("咒靈操術", WORM_COLOR, "powerup")
	_start_cast(WORM_CAST, WORM_RELEASE, _release_worm)


## 蠕蟲從腳前的地面(自己站的這條線)竄出來,往前上方撲過去。
func _release_worm() -> void:
	_worm_dir = facing
	_worm_ground = ground_y
	_worm_at = Vector2(clampf(global_position.x + facing * WORM_AHEAD, arena_min_x, arena_max_x), _worm_ground)
	_worm_time = WORM_DELAY
	var worm := _spawn_sheet_effect(FX_DIR, "worm", _worm_at)
	if worm != null:
		worm.z_index = 2
		worm.scale.x *= _worm_dir  # 圖是往右撲的
	_spawn_dust(_worm_at, 6, 0.9)
	Sfx.play("rika_claw")


func _worm_center() -> Vector2:
	return _worm_at + Vector2(_worm_dir * WORM_OFFSET.x, WORM_OFFSET.y)


func _tick_worm(delta: float) -> void:
	if not _worm_pending:
		return
	if _worm_time < 0.0:
		# 還在結印:被打斷就沒了
		if state != State.CAST:
			_worm_pending = false
		return
	_worm_time -= delta
	if _worm_time > 0.0:
		return
	_worm_pending = false
	if _rect_hits_opponent(_worm_center(), WORM_SIZE, _worm_ground, WORM_LANE) and _land(_worm_move):
		opponent.bleed(WORM_BLEED, BLEED_RATE)
		screen_shake.emit(9.0)


# ---------- 招式二:魟魚型咒靈 ----------

func riding() -> bool:
	return _riding


func _start_ray() -> void:
	_face_opponent()
	_callout("咒靈操術", FISH_COLOR, "powerup")
	if puppet_of != null:
		# 被拷貝去用:不騎魟魚(替身放完招式就收掉了),改成一口氣射出一群飛魚
		_start_cast(RAY_CAST + BARRAGE_GAP * BARRAGE_COUNT, RAY_RELEASE, _start_barrage)
		return
	_start_cast(RAY_CAST, RAY_RELEASE, _mount_ray)


func _start_barrage() -> void:
	_barrage_left = BARRAGE_COUNT
	_barrage_clock = 0.0


func _tick_barrage(delta: float) -> void:
	if _barrage_left <= 0:
		return
	_barrage_clock -= delta
	if _barrage_clock > 0.0:
		return
	_barrage_clock = BARRAGE_GAP
	_barrage_left -= 1
	_shoot_fish(Vector2(facing * 40.0, -84.0 + 14.0 * (_barrage_left % 3)))


func _mount_ray() -> void:
	_riding = true
	_ray_time = RAY_TIME
	_ray_rise = RAY_RISE
	_ray_fire = 0.0
	_free_ray()
	_ray_node = Node2D.new()
	_ray_node.z_index = -1
	_ray_node.position = Vector2(0, 4)
	add_child(_ray_node)
	var sprite := _sheet_sprite(FX_DIR, "ray")
	if sprite != null:
		_ray_node.add_child(sprite)
	else:
		var body := ColorRect.new()
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.color = Color(0.2, 0.24, 0.4)
		body.size = Vector2(150, 16)
		body.position = Vector2(-75, 0)
		_ray_node.add_child(body)
	_curse_puff(global_position + Vector2(0, -10))
	Sfx.play("teleport")


## 還在魟魚上的時間;被擊飛、定身、打倒就摔下來。
func _tick_ride_time(delta: float) -> void:
	if not _riding:
		return
	_ray_time -= delta
	_ray_fire = maxf(_ray_fire - delta, 0.0)
	if state != State.CAST:
		_ray_rise = maxf(_ray_rise - delta, 0.0)  # 結印的動作收完才開始算
	if _ray_time <= 0.0 or state in [State.LAUNCHED, State.DOWN, State.KO, State.STUNNED, State.SCRIPTED]:
		_end_ride(true)
		return
	if is_instance_valid(_ray_node):
		_ray_node.scale.x = facing


## 騎在魟魚上挨了不會擊飛的一下:人在半空本來會被打成浮空(然後摔下來),
## 改成像站在地上一樣只是硬直,人還留在魟魚背上。會擊飛的招式、連段打滿照樣把他打下來。
func take_hit(move: AttackData, attacker: Fighter) -> void:
	var was_riding := _riding and state != State.LAUNCHED
	super(move, attacker)
	if was_riding and state == State.LAUNCHED and not move.launches and not _launch_protected and health > 0:
		var away := int(signf(global_position.x - attacker.global_position.x))
		velocity = Vector2((away if away != 0 else attacker.facing) * move.knockback.x, 0.0)
		_stun_time = move.hitstun
		_set_state(State.HITSTUN, true)


func _end_ride(announce: bool) -> void:
	if not _riding and not is_instance_valid(_ray_node):
		return
	_riding = false
	_ray_time = 0.0
	if announce and is_inside_tree() and is_instance_valid(_ray_node):
		# 魟魚留在原地散掉,人自己掉下去
		var ray := _ray_node
		var at := ray.global_position
		remove_child(ray)
		get_parent().add_child(ray)
		ray.global_position = at
		var tween := ray.create_tween()
		tween.tween_property(ray, "modulate:a", 0.0, 0.25)
		tween.tween_callback(ray.queue_free)
		_ray_node = null
	else:
		_free_ray()


func _free_ray() -> void:
	if is_instance_valid(_ray_node):
		_ray_node.queue_free()
	_ray_node = null


func _tick_ground() -> void:
	if _riding:
		_tick_ride()
	else:
		super()


func _tick_air() -> void:
	if _riding:
		_tick_ride()
	else:
		super()


## 騎在魟魚上:搖桿左右 = 左右飛、上下 = 往裡往外(縱深,和走路一樣);高度是自動的,升到 RAY_HOVER 就停在那裡。
## 普通攻擊是朝對手射飛魚;再按一次跳就從魟魚上下來。
func _tick_ride() -> void:
	_face_opponent()
	if _ray_rise <= 0.0 and _pressed("jump"):
		# 解除:魟魚留在原地散掉,人自己落下去(落地前和平常跳在半空一樣)
		_buffer.clear()
		_end_ride(true)
		velocity.y = 0.0
		_set_state(State.JUMP)
		return
	var move := _move_input()
	var lift := RAY_HOVER - height()
	velocity = Vector2(move.x * RAY_SPEED * _slow_factor(), -clampf(lift / _tick_delta, -RAY_CLIMB, RAY_CLIMB))
	lane_step(move.y * LANE_SPEED * RAY_SPEED / MOVE_SPEED * _slow_factor() * _tick_delta)
	if (_held("attack") or _pressed("attack")) and _ray_fire <= 0.0:
		_ray_fire = RAY_FIRE
		_shoot_fish(Vector2(facing * 36.0, -66.0))
		Sfx.play("swing")
	# 其他按鍵(招式…)騎著的時候都沒有作用,也不留到下來之後
	_buffer.clear()
	var wanted := State.IDLE if on_ground() else State.JUMP
	if state != wanted:
		_set_state(wanted)


## 朝對手現在的位置射一隻飛魚:左右、高低、縱深都對著他現在在的地方(在畫面上就是直直朝他飛過去)。
## 他之後走開(左右、往裡往外都行)就落空。
func _shoot_fish(offset: Vector2) -> void:
	var from := global_position + offset
	var heading := Vector2(facing, 0)
	var lane_rate := 0.0
	if opponent != null:
		# 高低照「離各自地面的高度」瞄準;縱深差另外算:飛到他那裡的時候,剛好也移到他那條線上
		var depth := opponent.ground_y - ground_y
		var aim := opponent.global_position + CHEST - from - Vector2(0, depth)
		if aim.length() > 1.0:
			heading = aim.normalized()
			lane_rate = depth / maxf(aim.length() / RAY_FISH_SPEED, 0.05)
	_spawn_fish(from, heading, RAY_FISH_SPEED, RAY_FISH_REACH, _ray_fish_move, lane_rate)


## 騎著魟魚時,站、走、跳都是同一個站在魟魚背上的姿勢。
func _resolve_animation(animation: String) -> String:
	if _riding and animation in ["idle", "walk", "jump"]:
		animation = "ride" if _sprite.sprite_frames.has_animation("ride") else "idle"
	return super(animation)


# ---------- 超必殺:來吧!虹龍 ----------

func _start_super() -> void:
	_use_stock(1)
	_face_opponent()
	_clear_dragon()
	_dragon = Dragon.CALL
	_dragon_time = DRAGON_CALL
	_dragon_dir = facing
	_callout("來吧!虹龍", RAINBOW_COLOR, "cannon_charge")
	# 節奏由 _tick_dragon 自己推進;放完才把施法的時間收掉
	_start_cast(60.0, INF, Callable())


func dragon_active() -> bool:
	return _dragon != Dragon.NONE


func _tick_dragon(delta: float) -> void:
	if _dragon == Dragon.NONE:
		return
	if _dragon == Dragon.LEAVE:
		# 龍照原本的方向游走、淡掉
		_dragon_time -= delta
		_dragon_at += _dragon_heading * DRAGON_SPEED * 0.5 * delta
		_place_dragon(_dragon_time / DRAGON_LEAVE)
		if _dragon_time <= 0.0:
			_clear_dragon()
		return
	if state != State.CAST:
		_release_victim()
		_leave_dragon()  # 自己被打斷:龍放開人游走
		return
	match _dragon:
		Dragon.CALL:
			_dragon_time -= delta
			if _dragon_time <= 0.0:
				_launch_dragon()
		Dragon.RUSH:
			_tick_dragon_rush(delta)
		Dragon.BITE:
			_tick_dragon_bite(delta)
		Dragon.LIFT:
			_dragon_time += delta
			var lift := clampf(_dragon_time / DRAGON_LIFT, 0.0, 1.0)
			_move_dragon(_dragon_from.lerp(_dragon_to, 1.0 - (1.0 - lift) * (1.0 - lift)))
			if lift >= 1.0:
				_dragon = Dragon.DIVE
				_dragon_time = 0.0
				_dragon_from = _dragon_at
				_dragon_to = Vector2(clampf(_dragon_at.x + _dragon_dir * DRAGON_DIVE_BY, arena_min_x, arena_max_x), _dragon_ground - 26.0)
				Sfx.play("swing")
		Dragon.DIVE:
			_dragon_time += delta
			var dive := clampf(_dragon_time / DRAGON_DIVE, 0.0, 1.0)
			_move_dragon(_dragon_from.lerp(_dragon_to, dive * dive))
			if dive >= 1.0:
				_slam_dragon()


func _launch_dragon() -> void:
	_dragon = Dragon.RUSH
	_dragon_travel = 0.0
	_dragon_heading = Vector2(_dragon_dir, 0)
	# 龍沿著放出來那一刻自己站的這條線衝出去
	_dragon_ground = ground_y
	_dragon_at = Vector2(global_position.x - _dragon_dir * 90.0, _dragon_ground + DRAGON_HEIGHT)
	_dragon_node = _sheet_prop(FX_DIR, "dragon", Vector2(320, 64), Color(RAINBOW_COLOR, 0.85))
	_dragon_node.z_index = 2
	_place_dragon(1.0)
	Sfx.play("cannon_fire")
	screen_shake.emit(8.0)


func _tick_dragon_rush(delta: float) -> void:
	var step := DRAGON_SPEED * delta
	_dragon_at.x += _dragon_dir * step
	_dragon_travel += step
	# 衝的途中慢慢往對手那條線偏過去(偏得比人走得慢:往裡或往外走開就躲得掉)
	if opponent != null:
		_dragon_ground = move_toward(_dragon_ground, clampf(opponent.ground_y, LANE_TOP, LANE_BOTTOM), DRAGON_TRACK * delta)
		_dragon_at.y = _dragon_ground + DRAGON_HEIGHT
	_place_dragon(1.0)
	if _rect_hits_opponent(_dragon_at + Vector2(_dragon_dir * DRAGON_SNOUT, 0.0), DRAGON_HEAD, _dragon_ground, DRAGON_LANE):
		if _land(_dragon_first_move) and opponent.state != State.KO and not opponent.is_invulnerable():
			_grab_victim()
		else:
			_leave_dragon()  # 這一口沒咬實(被無下限這類效果擋下,或這一口就打倒了):咬不住人
	elif _dragon_travel >= DRAGON_RANGE or _dragon_at.x < stage_min_x - 40.0 or _dragon_at.x > stage_max_x + 40.0:
		_leave_dragon()


## 咬住了:對手進入演出狀態,之後的位置都跟著龍的嘴。
func _grab_victim() -> void:
	_dragon_victim = opponent
	# 之後整段演出都在他腳下那條線上(拖上半空、砸回他自己的地面):放開之後他不會掉到別條線上
	_dragon_ground = clampf(_dragon_victim.ground_y, LANE_TOP, LANE_BOTTOM)
	_dragon_victim.adopt_ground(_dragon_ground)
	_dragon_at.y = _dragon_ground + DRAGON_HEIGHT
	_dragon_victim.begin_scripted()
	_dragon_victim.scripted_pose("hit", -1, -_dragon_dir)
	_dragon = Dragon.BITE
	_dragon_time = 0.0
	_dragon_bites = 0
	_dragon_at.x = _dragon_victim.global_position.x - _dragon_dir * DRAGON_JAW
	_summon_play(_dragon_node, "dragon_bite")
	screen_shake.emit(12.0)
	Sfx.play("rika_claw")
	_carry_victim()


func _tick_dragon_bite(delta: float) -> void:
	if not _victim_held():
		_leave_dragon()
		return
	_dragon_time += delta
	_dragon_at.x = clampf(_dragon_at.x + _dragon_dir * DRAGON_DRIFT * delta, arena_min_x - DRAGON_JAW, arena_max_x + DRAGON_JAW)
	_place_dragon(1.0)
	_carry_victim()
	while _dragon_bites < DRAGON_BITES and _dragon_time >= DRAGON_BITE_GAP * (_dragon_bites + 1):
		_dragon_bites += 1
		_dragon_victim.scripted_damage(DRAGON_BITE_DAMAGE, self, false)
		_dragon_victim.scripted_impact(-_dragon_dir, false)
	if _dragon_bites >= DRAGON_BITES and _dragon_time >= DRAGON_BITE_GAP * (DRAGON_BITES + 1):
		_dragon = Dragon.LIFT
		_dragon_time = 0.0
		_dragon_from = _dragon_at
		_dragon_to = Vector2(clampf(_dragon_at.x + _dragon_dir * DRAGON_LIFT_BY.x, arena_min_x, arena_max_x), _dragon_at.y + DRAGON_LIFT_BY.y)
		_dragon_victim.scripted_pose("launched", -1, -_dragon_dir)
		Sfx.play("swing")


func _victim_held() -> bool:
	return is_instance_valid(_dragon_victim) and _dragon_victim.is_scripted()


## 龍頭移到 to(拖著咬住的人),並照移動的方向轉。
func _move_dragon(to: Vector2) -> void:
	if not _victim_held():
		_leave_dragon()
		return
	var step := to - _dragon_at
	if step.length() > 0.5:
		_dragon_heading = step.normalized()
	_dragon_at = to
	_place_dragon(1.0)
	_carry_victim()


## 被咬住的人掛在龍嘴前面。
func _carry_victim() -> void:
	if not _victim_held():
		return
	var jaw := _dragon_at + _dragon_heading * DRAGON_JAW + Vector2(0, 58.0)
	_dragon_victim.global_position = Vector2(clampf(jaw.x, arena_min_x, arena_max_x), minf(jaw.y, _dragon_ground))
	_dragon_victim.velocity = Vector2.ZERO


## 俯衝到底:把人砸在他自己腳下的地面上。
func _slam_dragon() -> void:
	var ground := Vector2(_dragon_at.x, _dragon_ground)
	_spawn_effect("blast", ground + Vector2(0, -30), _bright(RAINBOW_COLOR, 1.2), 1.0)
	_spawn_dust(ground, 14, 1.6)
	screen_shake.emit(24.0)
	Sfx.play("wall_crash")
	if _victim_held():
		var victim := _dragon_victim
		victim.global_position = Vector2(clampf(ground.x + _dragon_dir * 30.0, arena_min_x, arena_max_x), _dragon_ground)
		victim.scripted_impact(-_dragon_dir, true)
		if not victim.scripted_damage(DRAGON_SLAM, self, true):
			victim.end_scripted_launched(Vector2(_dragon_dir * DRAGON_BOUNCE.x, DRAGON_BOUNCE.y))
	_dragon_victim = null
	_cast_duration = _state_time + DRAGON_END
	_leave_dragon()


## 放開咬住的人(招式被打斷):讓他自己掉下來。
func _release_victim() -> void:
	if _victim_held():
		_dragon_victim.end_scripted()
	_dragon_victim = null


func _leave_dragon() -> void:
	_release_victim()
	if state == State.CAST and _cast_duration > _state_time + DRAGON_END:
		_cast_duration = _state_time + DRAGON_END
	if not is_instance_valid(_dragon_node):
		_dragon = Dragon.NONE
		return
	_dragon = Dragon.LEAVE
	_dragon_time = DRAGON_LEAVE
	_summon_play(_dragon_node, "dragon")


func _place_dragon(alpha: float) -> void:
	if not is_instance_valid(_dragon_node):
		return
	_dragon_node.global_position = _dragon_at
	_dragon_node.modulate.a = clampf(alpha, 0.0, 1.0)
	# 圖是朝右的:往左就整個左右翻過來,再照移動的方向轉
	if _dragon_dir < 0:
		_dragon_node.scale.x = -1.0
		_dragon_node.rotation = (-_dragon_heading).angle()
	else:
		_dragon_node.scale.x = 1.0
		_dragon_node.rotation = _dragon_heading.angle()


func _clear_dragon() -> void:
	_release_victim()
	_dragon = Dragon.NONE
	if is_instance_valid(_dragon_node):
		_dragon_node.queue_free()
	_dragon_node = null


# ---------- 電腦操作 ----------

## 決定存氣的回合:還有咒靈的話,把 4 格氣留給虹龍。
func ai_saving_energy() -> bool:
	return ai_saves_this_round and _stock >= 1 and not _riding


## 蠕蟲:打身前一片範圍,對手在範圍裡才放。咒靈還有兩顆以上、氣也快夠騎魟魚的時候先不放,把氣留給魟魚。
func ai_skill_range() -> float:
	if ai_saving_energy() or _riding or _stock < 1 or _worm_pending or energy < WORM_COST:
		return 0.0
	if _stock >= 2 and energy >= RAY_COST - 100:
		return 0.0
	return WORM_AHEAD + WORM_OFFSET.x + WORM_SIZE.x / 2.0 - 30.0


## 蠕蟲打一片範圍,縱深上不用對得很準(留一點餘裕)。
func ai_skill_lane() -> float:
	return WORM_LANE - 10.0


## 魟魚是騎上去的,不用打到人。
func ai_skill2_lane() -> float:
	return INF


## 虹龍沿著自己這條線衝:對齊了才放。
func ai_super_lane() -> float:
	return LANE_REACH


## 魟魚:氣和咒靈都夠就可以騎,距離不限。
func ai_skill2_ready() -> bool:
	return _stock >= 1 and not _riding and energy >= RAY_COST and opponent != null


func ai_skill2_range() -> float:
	return 900.0


## 騎著魟魚:電腦改用飛行的那一套操作(保持距離、對齊縱深、射飛魚)。時間到自己會下來,不用提早解除。
func ai_flying() -> bool:
	return _riding


## 騎著魟魚:一直射飛魚。
func ai_wants_attack() -> bool:
	return _riding and opponent != null and not opponent.is_invulnerable()


## 虹龍:氣和咒靈都夠,對手在前方龍衝得到的地方、而且沒有跳得太高就放。
func ai_wants_super() -> bool:
	if energy < DRAGON_COST or _stock < 1 or _dragon != Dragon.NONE or _riding or opponent == null:
		return false
	return absf(opponent.global_position.x - global_position.x) <= DRAGON_RANGE * 0.75 and opponent.height() <= 90.0


func ai_super_is_safe() -> bool:
	return _ai_opponent_cannot_interrupt(300.0)


## 還有咒靈的時候,氣留給魟魚,不拿去放通用大招。
func ai_energy_reserve() -> int:
	return RAY_COST if _stock >= 1 else 0


# ---------- 顯示 ----------

func _update_status() -> void:
	_status_label.text = "魟魚 %d" % ceili(_ray_time) if _riding else ""

# ---------- 開場演出 ----------

## 開場:掌心浮著一顆咒靈玉,一口吞下去。
func intro_length() -> float:
	return 1.9


func _intro_step(time: float) -> void:
	var hand := _intro_point(34.0, 84.0)
	var mouth := _intro_point(10.0, 100.0)
	if _intro_at(0.15):
		scripted_pose("cast")
		_intro_keep(_sheet_prop(FX_DIR, "orb", Vector2(20, 20), CURSE_COLOR))
	var orb := _intro_node(0)
	if orb != null:
		var swallow := smoothstep(0.9, 1.2, time)
		orb.global_position = hand.lerp(mouth, swallow) + Vector2(0.0, sin(time * 6.0) * 3.0 * (1.0 - swallow))
		orb.scale = Vector2.ONE * (1.0 - 0.7 * swallow)
	if _intro_at(0.5):
		_intro_line("咒靈操術", CURSE_COLOR)
	if _intro_at(1.2):
		_intro_drop(0)
		scripted_pose("burst")
		_power_burst(CURSE_COLOR)
		Sfx.play("powerup")
	if _intro_at(1.6):
		scripted_pose("idle")
