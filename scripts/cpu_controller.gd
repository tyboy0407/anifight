class_name CpuController
extends Node
## 簡易電腦對手:透過按下 / 放開該玩家的輸入動作來操作角色,
## 所以對任何角色都適用,不需要改角色本身的程式。

const THINK_MIN := 0.08
const THINK_MAX := 0.22
const TAP := 0.05
const HOLD_BASE := 0.1      # 要一直按住的按鍵:每次判斷都重按,按到下一次判斷之後再多這麼久
const FAR := 380.0
const CLOSE := 115.0
# 閃避對手的範圍攻擊。不是每次都閃;只打一條縱深的招式往裡或往外走開,整個縱深都打得到的左右走開。
const DODGE_CHANCE := 0.8
const DODGE_MARGIN := 10.0
const DODGE_ROOM := 200.0  # 離場邊不到這個距離就當作沒有退路
const PUNISH_REACH := 460.0 # 對手收招的破綻:這個距離內走上去打
# 縱深:和對手差在這之內才算對齊(比 Fighter.LANE_REACH 小一點,留一點餘裕)
const LANE_ALIGNED := 20.0
const LANE_MARGIN := 14.0   # 閃開的時候多走這麼遠才算安全
const SIDESTEP := 0.28      # 近身側移閃普攻:往裡或往外走這麼久

var fighter: Fighter
var enabled: bool = true
## 要代按哪一位玩家的按鍵;-1 是 fighter 自己的。連線對戰的測試會指定成 0(這台裝置上的人)。
var action_player := -1
## 強度(故事模式的敵人用):think_scale 越大反應越慢;idle_chance 是每次該出手時發呆的機率。
var think_scale := 1.0
var idle_chance := 0.0

var _held: Dictionary = {}  # 動作名稱 -> 剩餘按住秒數
var _think := 0.0


func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		_release_all()


func _exit_tree() -> void:
	_release_all()


func _physics_process(delta: float) -> void:
	if not enabled or fighter == null or fighter.opponent == null:
		return
	_tick_held(delta)
	if not fighter.input_enabled:
		_release_all()
		return
	_think -= delta
	if _think > 0.0:
		return
	_think = randf_range(THINK_MIN, THINK_MAX) * think_scale
	if idle_chance > 0.0 and randf() < idle_chance:
		return
	_decide()


func _decide() -> void:
	var me := fighter
	var foe := fighter.opponent
	var dx := foe.global_position.x - me.global_position.x
	var distance := absf(dx)
	var toward := "right" if dx > 0.0 else "left"
	var away := "left" if dx > 0.0 else "right"
	var roll := randf()
	# 存氣中:先不放耗氣的招式(脫出與超必殺不受影響)
	var saving := me.ai_saving_energy()

	if me.can_escape():
		# 地面硬直或在空中被追打
		# 存氣中比較捨不得用氣脫出
		if me.energy >= me.escape_cost() and roll < (0.05 if saving else 0.2):
			_press("escape", TAP)
		return
	# 有「某招打中後按招式二追擊」的角色:時機很短,排在其他判斷前面(例如瞬身踢後的螺旋丸)
	if me.ai_followup_skill2() and roll < 0.75:
		_press("skill2", TAP)
		return
	# 按著招式一邊走邊凝聚的角色(例如自來也的螺旋丸):走向對手,打得到了就放開
	if me.ai_charging():
		if me.ai_charge_done():
			_release("skill")
		else:
			_press("skill", HOLD_BASE + THINK_MAX * think_scale)
			# 還沒凝聚夠就先和對手保持距離,夠了再走過去(順便對齊縱深)
			_move(away if me.ai_charge_keeps_away() else toward, 0.3)
			_align(0.3)
		return
	# 按住大招集氣的角色(例如自來也的仙人能量):對手打不到自己才集,有危險就放開
	if me.ai_gathering():
		if me.ai_wants_gather() and _hazard_on_me().is_empty():
			_hold_super()
		else:
			_release("super")
		return
	# 連段最後一下把人打飛了:取消收招,直接開始集氣
	if me.state == Fighter.State.ATTACK and me.ai_wants_gather() and roll < 0.8:
		_release("left")
		_release("right")
		_hold_super()
		return
	match me.state:
		Fighter.State.DOWN:
			if roll < 0.5:
				_press("jump", TAP)  # 倒地時按跳:快一點起身
			return
		Fighter.State.ATTACK:
			# 連段:繼續按攻擊,偶爾取消接大招。
			if me.ai_hold_back():
				# 連段中要按住後退才會變化的角色(例如把苦無留在地上)
				_move(away, 0.25)
			if roll < 0.7:
				_press("attack", TAP)
			elif roll < 0.8 and not saving and me.energy >= Fighter.SPECIAL_COST + me.ai_energy_reserve():
				_press("special", TAP)
			elif roll < 0.87 and not saving and me.ai_combo_skill():
				# 連段中招式一會變化的角色(例如千鳥雷槍)
				_press("skill", TAP)
			return

	# 自己正在飛(例如芙莉蓮的飛行魔法):另一套操作
	if me.ai_flying():
		_fly(distance, toward, away, roll)
		return
	if me.ai_wants_fly() and roll < 0.6:
		# 在地上先跳起來,在空中再按一次就飛起來
		_release("jump")
		_press("jump", TAP)
		return

	var gap := me.lane_gap(foe)
	var lined := gap <= LANE_ALIGNED
	var hazard := _hazard_on_me()
	# 對手飄在半空中而且有破綻(例如正在凝聚大招、飛得不夠高):跳上去打他。對手正瞄準著自己要打過來的時候先閃
	if foe.ai_open() and foe.height() > me.height() + 60.0 and not foe.is_invulnerable() \
			and not hazard.get("aimed", false):
		if me.state == Fighter.State.JUMP:
			if distance < 130.0 and lined:
				_press("attack", TAP)
			else:
				_move(toward, 0.2)
				_align(0.2)
			return
		if me.on_ground() and roll < 0.7:
			_move(toward, 0.3)
			_align(0.3)
			if distance < 150.0 and lined:
				_press("jump", TAP)
			return

	# 閃得掉的才閃;沒得閃的(整個縱深都打得到、又瞄準著人的射線)就照常打
	if not hazard.is_empty() and roll < DODGE_CHANCE and _dodge(hazard):
		return
	# 對手在地上露出破綻(慢招收招中):走上去打
	if hazard.is_empty() and foe.ai_open() and foe.on_ground() and (distance > CLOSE or not lined) and distance <= PUNISH_REACH and roll < 0.75:
		_move(toward, 0.25)
		_align(0.25)
		return

	# 對手打不到自己(離得遠、被打飛、倒地):按住大招集氣
	if hazard.is_empty() and me.ai_wants_gather() and roll < 0.7:
		_release("left")
		_release("right")
		_hold_super()
		return

	# 排在「對手無敵就不出招」之前:對手倒地正是放超必殺的好時機
	if me.ai_wants_super():
		if gap > me.ai_super_lane():
			_align(0.3)  # 縱深差太多,放了也打不到:先對齊
			return
		if me.ai_super_is_safe():
			if roll < 0.5:
				_press("super", TAP)
				return
		elif roll < 0.35 and not foe.is_invulnerable():
			# 現在放會被打斷:先拉開距離
			_move(away, 0.3)
			return

	# 有「某招之後按普攻追擊」的角色:時機到了就按(例如豪火球命中後的瞬身)
	if me.ai_wants_attack() and roll < 0.8:
		_press("attack", TAP)
		return

	if foe.is_invulnerable():
		# 對手倒地或無敵時不浪費招式,保持中距離。
		if distance < 200.0:
			_move(away, 0.2)
		return

	# 對手正在近身出招、而且對得上自己的縱深:往裡或往外側移閃開,或是退後
	if foe.state == Fighter.State.ATTACK and distance < 170.0 and gap <= Fighter.LANE_REACH + LANE_MARGIN \
			and roll < 0.55 and not foe.ai_open():
		if roll < 0.38:
			_sidestep(SIDESTEP)
		else:
			_move(away, 0.3)
		return

	# 招式在縱深上打不打得到對手
	var skill_ok := gap <= me.ai_skill_lane() and distance <= me.ai_skill_range()
	var skill2_ok := gap <= me.ai_skill2_lane() and distance <= me.ai_skill2_range() and me.ai_skill2_ready()
	if distance > FAR:
		if roll < 0.2 and not saving and skill2_ok:
			_press("skill2", maxf(TAP, me.ai_skill2_hold()))
		elif roll < 0.5 and skill_ok:
			_press("skill", maxf(TAP, me.ai_skill_hold()))
		else:
			_move(toward, 0.3)
			_align(0.3)
	elif distance > CLOSE:
		if roll < 0.12 and lined:
			_press("jump", TAP)
			_move(toward, 0.3)
		elif roll < 0.22 and skill_ok:
			_press("skill", maxf(TAP, me.ai_skill_hold()))
		else:
			_move(toward, 0.2)
			_align(0.2)
	elif not lined:
		# 左右已經夠近,但縱深沒對上:先對齊(有時候順便退一步,免得被對手先打到)
		_align(0.25)
		if roll < 0.2:
			_move(away, 0.2)
	else:
		if roll < 0.48:
			_press("attack", TAP)
		elif roll < 0.55 and skill_ok:
			_press("skill", maxf(TAP, me.ai_skill_hold()))
		elif roll < 0.65 and not saving and skill2_ok:
			# 近身型的招式二(例如捌)在這個距離才放得出來
			_press("skill2", maxf(TAP, me.ai_skill2_hold()))
		elif roll < 0.73 and not saving and me.energy >= Fighter.SPECIAL_COST + me.ai_energy_reserve():
			_press("special", TAP)
		elif roll < 0.8 and me.energy >= me.super_cost() and me.ai_super_is_safe():
			_press("super", TAP)
		elif roll < 0.9:
			_sidestep(SIDESTEP)
		else:
			_move(away, 0.25)


## 飛行中:和對手保持一段距離、對齊縱深,瞄準著打;該降落的時候再按一次跳解除。(飛行的高度是自動的。)
func _fly(distance: float, toward: String, away: String, roll: float) -> void:
	var me := fighter
	if me.ai_fly_done():
		_release("jump")
		_press("jump", TAP)
		return
	_align(0.25)
	if distance < 200.0:
		# 背後就是場邊的話,從對手頭上飛過去
		var x := me.global_position.x
		var cornered := (away == "left" and x < me.arena_min_x + DODGE_ROOM) or (away == "right" and x > me.arena_max_x - DODGE_ROOM)
		_move(toward if cornered else away, 0.25)
	elif distance > 420.0:
		_move(toward, 0.25)
	if me.state != Fighter.State.JUMP:
		return
	if me.ai_wants_attack() and roll < 0.6:
		_press("attack", TAP)
	elif roll >= 0.6 and roll < 0.8 and distance <= me.ai_skill_range():
		_press("skill", maxf(TAP, me.ai_skill_hold()))


## 對手放出的範圍攻擊(例如伏魔御廚子的斬擊)中,會打到自己的那一個;沒有就回傳空字典。
## 只打一條縱深的(帶 ground),自己不在那條線上就不算。
func _hazard_on_me() -> Dictionary:
	var x := fighter.global_position.x
	for hazard in fighter.opponent.ai_hazards():
		if absf(x - hazard.x) > hazard.half_width + Fighter.BODY_SIZE.x / 2.0 + DODGE_MARGIN:
			continue
		if hazard.has("ground") and absf(fighter.ground_y - float(hazard.ground)) > float(hazard.get("reach", Fighter.LANE_REACH)) + DODGE_MARGIN:
			continue
		return hazard
	return {}


## 閃避範圍攻擊。只打一條縱深的(hazard.ground):往裡或往外走出那條線。
## 整個縱深都打得到的:左右走開;一整條射線(hazard.block)左右躲不掉,就趁還沒打到往對手那邊壓上去。
## 回傳有沒有做出閃避的動作(沒得閃的時候是 false,電腦就照常出手)。
func _dodge(hazard: Dictionary) -> bool:
	var foe := fighter.opponent
	if hazard.has("ground"):
		var lane: float = hazard.ground
		var reach: float = float(hazard.get("reach", Fighter.LANE_REACH)) + LANE_MARGIN
		# 往比較近的那一邊走出去;那一邊已經到場地邊緣、走不出去就換另一邊
		var direction := "down" if fighter.ground_y >= lane else "up"
		if direction == "down" and lane + reach > Fighter.LANE_BOTTOM:
			direction = "up"
		elif direction == "up" and lane - reach < Fighter.LANE_TOP:
			direction = "down"
		var target := lane + reach if direction == "down" else lane - reach
		_lane(direction, absf(target - fighter.ground_y) / fighter.lane_speed() + 0.05)
		return true
	var x := fighter.global_position.x
	if hazard.get("block", false):
		if hazard.get("aimed", false):
			return false
		_move("right" if foe.global_position.x > x else "left", 0.25)
		return true
	var direction := "right" if x >= hazard.x else "left"
	# 背後就是場邊、走不出去的話改往另一邊
	if direction == "right" and x > fighter.arena_max_x - DODGE_ROOM:
		direction = "left"
	elif direction == "left" and x < fighter.arena_min_x + DODGE_ROOM:
		direction = "right"
	_move(direction, 0.3)
	return true


## 按住大招(集氣之類要按住的)到下一次判斷之後。
func _hold_super() -> void:
	_press("super", HOLD_BASE + THINK_MAX * think_scale)


func _move(direction: String, duration: float) -> void:
	_release("right" if direction == "left" else "left")
	_press(direction, duration)


## 往裡("up")或往外("down")走一段時間。
func _lane(direction: String, duration: float) -> void:
	_release("down" if direction == "up" else "up")
	_press(direction, duration)


## 往對手的縱深靠過去,最多走 duration 秒;已經對齊就不動。
func _align(duration: float) -> void:
	var foe := fighter.opponent
	var difference := foe.ground_y - fighter.ground_y
	if absf(difference) <= LANE_ALIGNED * 0.5:
		return
	_lane("down" if difference > 0.0 else "up", minf(duration, absf(difference) / fighter.lane_speed()))


## 側移:離開對手的縱深。已經錯開一點就繼續往同一邊,否則往比較寬的那一邊。
func _sidestep(duration: float) -> void:
	var foe := fighter.opponent
	var difference := fighter.ground_y - foe.ground_y
	var direction := "down" if difference > 0.0 else "up"
	if absf(difference) < 2.0:
		direction = "down" if Fighter.LANE_BOTTOM - fighter.ground_y > fighter.ground_y - Fighter.LANE_TOP else "up"
	# 那一邊沒路了就換邊
	if direction == "down" and fighter.ground_y > Fighter.LANE_BOTTOM - 20.0:
		direction = "up"
	elif direction == "up" and fighter.ground_y < Fighter.LANE_TOP + 20.0:
		direction = "down"
	_release("left")
	_release("right")
	_lane(direction, duration)


func _action(action_name: String) -> String:
	return "p%d_%s" % [fighter.player_id if action_player < 0 else action_player, action_name]


func _press(action_name: String, duration: float) -> void:
	if not _held.has(action_name):
		Input.action_press(_action(action_name))
	_held[action_name] = maxf(duration, _held.get(action_name, 0.0))


func _release(action_name: String) -> void:
	if _held.has(action_name):
		Input.action_release(_action(action_name))
		_held.erase(action_name)


func _tick_held(delta: float) -> void:
	for action_name: String in _held.keys():
		_held[action_name] -= delta
		if _held[action_name] <= 0.0:
			_release(action_name)


func _release_all() -> void:
	for action_name: String in _held.keys():
		_release(action_name)
