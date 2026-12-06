class_name WallBreak
extends RefCounted
## 「破壁」與「追擊」的演出。由對戰場景(main.gd)每一格呼叫 tick() 推進;
## 連線對戰時兩邊在同一格做同樣的事,所以這裡只照經過的格數算,不用真實時間、也不用亂數。
##
## 流程:
##   SMASH  牆被撞破:被打飛的人轉著飛出畫面,追擊的人跟著衝出去,畫面逐漸刷白。
##   ENTER  換到另一個場景:兩個人從另一邊飛進來,畫面由白淡回來。
##   BEATS  追擊:追上去在半空連打幾下,最後一下把人砸到地上。追擊的人回 2 格氣。
##   ASSIST 助攻(追擊的人有助攻、而且條件成立時,取代 BEATS 最後砸地的那一下):被打飛的人掛在半空,
##          追擊的人落地叫出助攻的東西(蛤蟆文太)補上一刀,傷害比砸地更高。
## 期間雙方都在「演出」狀態(Fighter.State.SCRIPTED):不會動、不會被別的東西打到。

enum Phase { NONE, SMASH, ENTER, BEATS, ASSIST }

const SMASH_TIME := 0.5
const SMASH_HOLD := 0.1          # 撞破的那一刻先停一下
const FLY_SPEED := 1500.0        # 被打飛的人飛出畫面的速度
const RUN_SPEED := 1700.0        # 追擊的人衝出去的速度
const FLASH_FROM := 0.26         # 幾秒後畫面開始刷白
const ENTER_TIME := 0.5
const FLASH_FADE := 0.24         # 進新場景後,白畫面多久淡完
const VICTIM_FROM := -90.0       # 被打飛的人從牆外多遠飛進來(負的是畫面外)
const VICTIM_TO := 470.0         # 飛到離牆多遠的地方被追上
const CHASER_FROM := -360.0
const CHASER_GAP := 95.0
const AIR_HEIGHT := 215.0        # 追擊時離地多高
const BEAT_OFFSETS: Array[Vector2] = [Vector2(-72, 22), Vector2(72, -34), Vector2(-62, -52), Vector2(76, 8)]
const BEAT_ANIMS: Array[String] = ["attack1", "attack2", "attack3", "attack1"]
const BEAT_GAP := 0.14
const BEAT_DAMAGE := 30
const SLAM_DELAY := 0.22         # 最後一下連打之後,過多久把人砸下去
const SLAM_DAMAGE := 80
const SLAM_LAUNCH := Vector2(160, 1500)
const ENERGY_GAIN := 200         # 追擊完回 2 格氣
const CHASE_COLOR := Color(1.0, 0.8, 0.45)
const ASSIST_HEIGHT := 250.0     # 助攻時被打飛的人掛在離地多高
const ASSIST_BACK := 330.0       # 追擊的人落在他後面多遠的地面上
const ASSIST_AT := 190.0         # 助攻的東西出現在他後面多遠的地面上
const ASSIST_SUMMON := 0.25      # 落地後幾秒叫出來
const ASSIST_STRIKE := 0.75      # 叫出來之後幾秒砍中
const ASSIST_END := 0.45         # 砍中之後演出再停留多久
const ASSIST_BONUS := 100        # 助攻的那一刀比砸地多多少傷害
const ASSIST_LAUNCH := Vector2(520, -380)
## 整套追擊的傷害(有助攻的話再加 ASSIST_BONUS)
const TOTAL_DAMAGE := BEAT_DAMAGE * 4 + SLAM_DAMAGE

var phase := Phase.NONE
var chaser: Fighter
var victim: Fighter
var side := 1                    # 撞破的是哪一邊的牆(-1 左、1 右);進了新場景也繼續往這個方向飛
## 地圖的左右邊界(場景座標),由對戰場景設定
var stage_left := 0.0
var stage_right := 0.0
## 這一次演出的地面高度:被打飛的人腳下的地面(開始時記下來,追擊的人也換到這條線上)
var floor_y := 0.0
## 對戰場景提供的動作:換背景、設定白畫面的濃度(0 到 1)、演出結束
var on_swap: Callable
var on_flash: Callable
var on_done: Callable

var _time := 0.0
var _beat := 0
var _spin := 0.0
var _assist := false             # 這一次最後一下換成助攻
var _assist_step := 0


func active() -> bool:
	return phase != Phase.NONE


## 牆破掉、人飛出畫面的那一段:鏡頭先停在原地。
func camera_locked() -> bool:
	return phase == Phase.SMASH


func start(attacker: Fighter, target: Fighter, wall_side: int) -> void:
	chaser = attacker
	victim = target
	side = wall_side
	phase = Phase.SMASH
	_time = 0.0
	_beat = 0
	_spin = 0.0
	_assist = chaser.wall_assist_ready()
	_assist_step = 0
	chaser.input_enabled = false
	victim.input_enabled = false
	victim.begin_scripted()
	chaser.begin_scripted()
	victim.scripted_pose("launched", -1, -side)
	floor_y = victim.ground_y
	chaser.adopt_ground(floor_y)
	chaser.global_position.y = floor_y
	chaser.scripted_pose("dash", -1, side)
	victim.wall_break_effect(side)


func tick(delta: float) -> void:
	if phase == Phase.NONE:
		return
	if phase == Phase.ASSIST and _assist_step == 2:
		# 助攻砍中之後對手已經摔出去(不在演出狀態了):追擊的人再站一下才收掉
		_time += delta
		_tick_assist(delta)
		if _time >= ASSIST_SUMMON + ASSIST_STRIKE + ASSIST_END or not chaser.is_scripted():
			_finish()
		return
	if not chaser.is_scripted() or not victim.is_scripted():
		_finish()  # 有人被別的東西拉出演出了(回合被重置之類):收掉
		return
	_time += delta
	match phase:
		Phase.SMASH: _tick_smash(delta)
		Phase.ENTER: _tick_enter(delta)
		Phase.BEATS: _tick_beats(delta)
		Phase.ASSIST: _tick_assist(delta)


func _tick_smash(delta: float) -> void:
	if _time >= SMASH_HOLD:
		_spin += side * 14.0 * delta
		victim.scripted_spin(_spin)
		victim.global_position += Vector2(side * FLY_SPEED, -140.0) * delta
		chaser.global_position.x += side * RUN_SPEED * delta
	on_flash.call(clampf((_time - FLASH_FROM) / (SMASH_TIME - FLASH_FROM), 0.0, 1.0))
	if _time >= SMASH_TIME:
		# 畫面全白的這一格換場景
		on_swap.call()
		phase = Phase.ENTER
		_time = 0.0
		chaser.scripted_pose("dash", -1, side)
		_place_entering(0.0)


func _tick_enter(delta: float) -> void:
	var t := minf(_time / ENTER_TIME, 1.0)
	_spin += side * 11.0 * (1.0 - t) * delta
	victim.scripted_spin(_spin)
	_place_entering(t)
	on_flash.call(maxf(1.0 - _time / FLASH_FADE, 0.0))
	if _time >= ENTER_TIME:
		_time = 0.0
		phase = Phase.BEATS
		victim.scripted_spin(0.0)
		chaser.scripted_callout("追擊", CHASE_COLOR, "dash")


## 兩個人飛進新場景:一開始很快,越來越慢,追擊的人在最後追上。
func _place_entering(t: float) -> void:
	var eased := 1.0 - (1.0 - t) * (1.0 - t)
	victim.global_position = Vector2(_into(lerpf(VICTIM_FROM, VICTIM_TO, eased)), floor_y - AIR_HEIGHT - 24.0 * sin(PI * t))
	chaser.global_position = Vector2(_into(lerpf(CHASER_FROM, VICTIM_TO - CHASER_GAP, eased)), floor_y - AIR_HEIGHT + 14.0)


## 進到新場景多深(從飛進來的那一側的牆算起)換成場景座標。
func _into(depth: float) -> float:
	return stage_left + depth if side > 0 else stage_right - depth


func _tick_beats(delta: float) -> void:
	victim.global_position.x += side * 45.0 * delta
	while _beat < BEAT_OFFSETS.size() and _time >= _beat * BEAT_GAP:
		_strike(_beat)
		_beat += 1
	if _time >= (BEAT_OFFSETS.size() - 1) * BEAT_GAP + SLAM_DELAY:
		if _assist:
			_begin_assist()
		else:
			_slam()


## 連打的其中一下:追擊的人閃到對手身邊出手。
func _strike(index: int) -> void:
	var offset := BEAT_OFFSETS[index]
	var from := int(signf(offset.x)) * side   # 這一下從對手的哪一邊打過來(場景座標)
	chaser.global_position = victim.global_position + Vector2(offset.x * side, offset.y)
	chaser.scripted_pose(BEAT_ANIMS[index], 1, -from)
	victim.scripted_pose("hit", index % 2, from)
	victim.global_position += Vector2(-from * 12.0, -6.0)
	victim.scripted_impact(from, false)
	victim.scripted_damage(BEAT_DAMAGE, chaser, false)


## 最後一下:從上面把人砸到地上。對手血不夠就直接打倒。
func _slam() -> void:
	chaser.global_position = victim.global_position + Vector2(-side * 24.0, -82.0)
	chaser.scripted_pose("air_attack", 0, side)
	victim.scripted_impact(-side, true)
	if not victim.scripted_damage(SLAM_DAMAGE, chaser, true):
		victim.end_scripted_launched(Vector2(side * SLAM_LAUNCH.x, SLAM_LAUNCH.y))
	chaser._set_energy(chaser.energy + ENERGY_GAIN)
	chaser.end_scripted(Vector2(-side * 140.0, -260.0))
	_finish()


## 連打完不砸地,改成助攻:追擊的人落到地面上結印。
func _begin_assist() -> void:
	phase = Phase.ASSIST
	_time = 0.0
	_assist_step = 0
	_spin = 0.0
	victim.scripted_pose("launched", -1, -side)
	chaser.global_position = Vector2(victim.global_position.x - side * ASSIST_BACK, floor_y)
	chaser.scripted_pose("seal", -1, side)


## 助攻:被打飛的人慢慢轉著飄在半空;追擊的人叫出助攻的東西,補上一刀把人砍飛。對手血不夠就直接打倒。
func _tick_assist(delta: float) -> void:
	_spin += side * 3.0 * delta
	if _assist_step < 2:
		victim.scripted_spin(_spin)
		victim.global_position.x += side * 30.0 * delta
		victim.global_position.y = move_toward(victim.global_position.y, floor_y - ASSIST_HEIGHT, 160.0 * delta)
	if _assist_step == 0 and _time >= ASSIST_SUMMON:
		_assist_step = 1
		chaser.wall_assist_summon(Vector2(victim.global_position.x - side * ASSIST_AT, floor_y), side)
	if _assist_step == 1 and _time >= ASSIST_SUMMON + ASSIST_STRIKE:
		_assist_step = 2
		victim.scripted_spin(0.0)
		victim.scripted_impact(-side, true)
		on_flash.call(0.7)
		chaser._set_energy(chaser.energy + ENERGY_GAIN)
		if not victim.scripted_damage(SLAM_DAMAGE + ASSIST_BONUS, chaser, true):
			victim.end_scripted_launched(Vector2(side * ASSIST_LAUNCH.x, ASSIST_LAUNCH.y))
		# 對手已經不在演出狀態,下面的 tick 檢查會把演出收掉,所以在這裡自己數完剩下的時間
	if _assist_step == 2:
		on_flash.call(maxf(0.7 - (_time - ASSIST_SUMMON - ASSIST_STRIKE) * 3.0, 0.0))


## 中途取消(回合或整場重新開始)。
func cancel() -> void:
	if phase != Phase.NONE:
		_finish()


func _finish() -> void:
	phase = Phase.NONE
	for fighter: Fighter in [chaser, victim]:
		if fighter != null and fighter.is_scripted():
			fighter.end_scripted()
	on_flash.call(0.0)
	on_done.call()
