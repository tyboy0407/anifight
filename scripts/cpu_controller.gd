class_name CpuController
extends Node
## 電腦對手:透過按下 / 放開該玩家的輸入動作來操作角色,所以對任何角色都適用,不需要改角色本身的程式。
##
## 分成兩層:
##   反應:脫出、把打中的連段打完、閃範圍招式、閃對手的普攻、抓對手揮空或收招的破綻、放超必殺的時機。
##        這些看當下的狀況馬上做,做得多準看 skill。
##   打法:沒有東西要反應的時候,不是一直往對手走,而是從 CpuBrain 挑一種打法維持一小段時間
##        (正面強攻、繞側面接近、保持距離等對手揮空、遠距離牽制、錯開一步引對手出手、拉開重整、跳進去),
##        打完看結果好不好,下一次照結果調整。對手倒地、回合剛開始各有自己的一套選擇。
## 電腦只看得到畫面上看得到的東西(對手的位置、正在做的動作),不會偷看玩家按了什麼鍵。

const THINK_MIN := 0.08
const THINK_MAX := 0.22
const TAP := 0.05
const HOLD_BASE := 0.1      # 要一直按住的按鍵:每次判斷都重按,按到下一次判斷之後再多這麼久
const FAR := 380.0
# 閃避對手的範圍攻擊。只打一條縱深的招式往裡或往外走開,整個縱深都打得到的左右走開。
const DODGE_MARGIN := 10.0
const DODGE_ROOM := 200.0  # 離場邊不到這個距離就當作沒有退路
const PUNISH_REACH := 460.0 # 對手收招的破綻:這個距離內走上去打
# 縱深:和對手差在這之內才算對齊(比 Fighter.LANE_REACH 小一點,留一點餘裕)
const LANE_ALIGNED := 20.0
const LANE_MARGIN := 14.0   # 閃開的時候多走這麼遠才算安全
const SIDESTEP := 0.28      # 近身側移閃普攻:往裡或往外走這麼久
const FLANK_OFFSET := 50.0  # 繞側面:和對手錯開這麼遠的縱深走過去
const BAIT_OFFSET := 42.0   # 引誘:站在剛好打不到的那條線上
const ZONE_RANGE := 340.0   # 牽制:至少拉開這麼遠
const RETREAT_RANGE := 440.0
## 每種打法維持多久(秒,最短與最長),順序同 CpuBrain.Intent
const INTENT_TIME: Array[Vector2] = [Vector2(0.9, 1.5), Vector2(1.1, 1.8), Vector2(1.0, 1.9), Vector2(1.2, 2.2),
		Vector2(0.9, 1.6), Vector2(0.6, 1.1), Vector2(0.9, 1.2)]
const OKI_TIME := 1.8       # 對手倒地時選的打法:維持到他起身後一下子
const S := Fighter.State
const I := CpuBrain.Intent

var fighter: Fighter
var enabled: bool = true
## 要代按哪一位玩家的按鍵;-1 是 fighter 自己的。連線對戰的測試會指定成 0(這台裝置上的人)。
var action_player := -1
## 強度:think_scale 越大反應越慢;idle_chance 是每次該出手時發呆的機率;
## skill(0..1 多一點)是戰術的精準度:越高越常選對的打法、連段越完整、越會閃、越會抓破綻。
var think_scale := 1.0
var idle_chance := 0.0
var skill := 0.6
## 打法的風格(CpuBrain.STYLES 的 id)。
var style := "balanced"
## 要不要學這位對手的習慣並存檔(牌位賽)。
var learn := false
## 用不用模擬訓練出來的戰術表(訓練工具做對照時才會關掉)。
var trained := true

var _held: Dictionary = {}  # 動作名稱 -> 剩餘按住秒數
var _think := 0.0
var _brain: CpuBrain
var _intent := -1
var _intent_ctx := -1
var _intent_left := 0.0
var _beat := 0.0            # 等對手出手的耐心:歸零就自己踏進去
var _side := 1              # 繞側面、引誘時站哪一邊(1 往外、-1 往裡)
var _jumped := false        # 跳進去:已經起跳了
var _round_fresh := true    # 回合剛開始,還沒選過打法
var _had_input := false
var _last_health := 0
var _chip_left := 0.0       # 剛被遠處的東西打到(招式、領域):這段時間不站著等,壓上去
# 觀察對手的習慣(牌位賽)
var _foe_state := -1
var _foe_ground := 0.0
var _wake_left := 0.0
# 對手隱身的時候看不到他:只記得最後看到他的地方
var _seen_x := 0.0
var _seen_ground := 0.0


func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		_release_all()


func _exit_tree() -> void:
	_release_all()


## 一場打完(或中途結束):把還沒結算的那一段打法結算掉。
func finish_round() -> void:
	if _brain != null and fighter != null and fighter.opponent != null:
		_brain.settle(fighter.health, fighter.opponent.health)
	_intent = -1


## 目前的戰術腦(第一次用到才建立)。
func brain() -> CpuBrain:
	if _brain == null:
		_brain = CpuBrain.new()
		_brain.learn = learn
		_brain.trained = trained
		_brain.setup(fighter, fighter.opponent)
	_brain.skill = skill
	_brain.style = style
	return _brain


func _physics_process(delta: float) -> void:
	if fighter != null:
		# 讓角色知道自己是電腦在操作(代按某位玩家的按鍵做連線測試時不算:那時要照按鍵走,兩邊才會一樣)
		fighter.cpu_driven = enabled and action_player < 0
	if not enabled or fighter == null or fighter.opponent == null:
		return
	_tick_held(delta)
	if fighter.world_freeze or fighter.opponent.world_freeze:
		# 全場暫停(升級系統選卡牌):什麼都不按。代按玩家按鍵的時候,輪到自己選就按攻擊確定
		if fighter.world_freeze and not fighter.cpu_driven and not _held.has("attack") and randf() < 0.05:
			_press("attack", TAP)
		elif not fighter.world_freeze:
			_release_all()
		return
	if not fighter.opponent.ai_hidden():
		_seen_x = fighter.opponent.global_position.x
		_seen_ground = fighter.opponent.ground_y
	if not fighter.input_enabled:
		_release_all()
		if _had_input:
			# 回合結束:把最後一段打法結算掉
			_had_input = false
			if _brain != null:
				_brain.settle(fighter.health, fighter.opponent.health)
			_intent = -1
		return
	if not _had_input:
		_had_input = true
		_round_fresh = true
		_intent = -1
		_foe_state = fighter.opponent.state
		_foe_ground = fighter.opponent.ground_y
		if _brain != null:
			_brain.forget()
	if learn:
		_observe(delta)
	# 對手不在身邊卻掉血了:是被招式或領域之類的東西打到。站著等只會一直挨打,接下來一小段時間改成壓上去
	if fighter.health < _last_health and absf(fighter.opponent.global_position.x - fighter.global_position.x) > 170.0:
		_chip_left = 1.5
	_last_health = fighter.health
	_chip_left -= delta
	_intent_left -= delta
	_beat -= delta
	_think -= delta
	if _think > 0.0:
		return
	_think = randf_range(THINK_MIN, THINK_MAX) * think_scale
	if idle_chance > 0.0 and randf() < idle_chance:
		return
	_decide()


## 記下對手(玩家)的習慣:在什麼距離出手、多常跳、起身後會不會馬上出手、閃的時候往哪邊走。
func _observe(delta: float) -> void:
	var foe := fighter.opponent
	var distance := absf(foe.global_position.x - fighter.global_position.x)
	CpuBrain.note("seconds", delta)
	if foe.state != _foe_state:
		if foe.state == S.ATTACK or foe.state == S.CAST:
			CpuBrain.note("attack_far" if distance > FAR else ("attack_mid" if distance > 170.0 else "attack_close"))
			if _wake_left > 0.0:
				_wake_left = 0.0
				CpuBrain.note("wake_attack")
		elif foe.state == S.JUMP and (_foe_state == S.IDLE or _foe_state == S.MOVE) and distance < 450.0:
			CpuBrain.note("jumps")
		if _foe_state == S.GETUP:
			_wake_left = 0.45
		_foe_state = foe.state
	if _wake_left > 0.0:
		_wake_left -= delta
		if _wake_left <= 0.0:
			CpuBrain.note("wake_other")
	var lane_step := foe.ground_y - _foe_ground
	_foe_ground = foe.ground_y
	if fighter.state == Fighter.State.ATTACK and distance < 220.0 and absf(lane_step) > 0.5:
		CpuBrain.note("lane_down" if lane_step > 0.0 else "lane_up", delta)


func _decide() -> void:
	var me := fighter
	var foe := fighter.opponent
	var dx := foe.global_position.x - me.global_position.x
	var distance := absf(dx)
	var toward := "right" if dx > 0.0 else "left"
	var away := "left" if dx > 0.0 else "right"
	var roll := randf()
	var sharp := clampf(skill, 0.0, 1.0)
	# 存氣中:先不放耗氣的招式(脫出與超必殺不受影響)
	var saving := me.ai_saving_energy()

	# 自己被打飛、倒地、被定身:原本的打法作廢,起來之後重新看局面。
	# 只是挨了一下小的(地面硬直)不算:不然一直被零星的傷害打到(例如領域裡的斬擊)就永遠在重新想、出不了手
	if me.state in [S.LAUNCHED, S.DOWN, S.GETUP, S.STUNNED]:
		_intent_left = 0.0

	if me.can_escape():
		# 地面硬直或在空中被追打:血少的時候比較捨得用氣脫出,存氣中比較捨不得
		if me.energy >= me.escape_cost():
			var chance := lerpf(0.08, 0.26, sharp)
			if me.health < me.max_health * 0.35:
				chance *= 2.0
			if saving:
				chance *= 0.25
			if roll < chance:
				_press("escape", TAP)
				return
		# 不脫出:對手就在面前的話先按著普攻,硬直一結束就出手(一直被零星的傷害打到的時候才還得了手)
		_mash_back(roll, sharp)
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
	if me.state == S.ATTACK and me.ai_wants_gather() and roll < 0.8:
		_stop()
		_hold_super()
		return
	match me.state:
		S.DOWN:
			if roll < lerpf(0.3, 0.75, sharp):
				_press("jump", TAP)  # 倒地時按跳:快一點起身
			return
		S.GETUP:
			# 起身的瞬間對手貼在面前:有時候直接出手搶回來
			_mash_back(roll * 2.0, sharp)
			return
		S.ATTACK:
			_combo(roll, saving, away)
			return

	# 換武器的角色(例如成振宇):想換、也換得了的時候就換
	if me.ai_wants_swap() and roll < 0.5:
		_press("swap", TAP)
		return
	# 對手隱身了:看不到人,只能憑最後看到的位置行動
	if foe.ai_hidden():
		_lost_target(roll, sharp)
		return
	# 對手擺好架式等著反擊(例如成振宇的長槍):出手就會被反擊,先不打、退開一點等他收招
	if foe.ai_counter_ready() and roll < lerpf(0.45, 0.95, sharp):
		_release("attack")
		if distance < me.ai_attack_reach() + 70.0:
			_move(away, 0.25)
		else:
			_stop()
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
	var close := me.ai_attack_reach()
	var hazard := _hazard_on_me()
	# 對手飄在半空中而且有破綻(例如正在凝聚大招、飛得不夠高):跳上去打他。對手正瞄準著自己要打過來的時候先閃
	if foe.ai_open() and foe.height() > me.height() + 60.0 and not foe.is_invulnerable() \
			and not hazard.get("aimed", false):
		if me.state == S.JUMP:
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
	if not hazard.is_empty() and roll < lerpf(0.55, 0.95, sharp) and _dodge(hazard):
		return
	# 對手在地上露出破綻(慢招收招中):走上去打
	if hazard.is_empty() and foe.ai_open() and foe.on_ground() and (distance > close or not lined) and distance <= PUNISH_REACH \
			and roll < lerpf(0.5, 0.92, sharp):
		_move(toward, 0.25)
		_align(0.25)
		return

	# 對手打不到自己(離得遠、被打飛、倒地):按住大招集氣
	if hazard.is_empty() and me.ai_wants_gather() and roll < 0.7:
		_stop()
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

	var down := foe.state == S.DOWN or foe.state == S.GETUP or (foe.state == S.LAUNCHED and foe.is_invulnerable())
	if foe.is_invulnerable() and not down:
		# 對手正在脫出、演出中:碰不到,先退開
		if distance < 200.0:
			_move(away, 0.2)
		return

	if not down and me.on_ground():
		var foe_reach := foe.ai_attack_reach()
		var threatened := distance < foe_reach + 60.0 and gap <= Fighter.LANE_REACH + LANE_MARGIN
		# 對手正在近身出招、而且打得到自己:往裡或往外側移閃開,或是退後
		if foe.state == S.ATTACK and threatened and not foe.ai_open() and roll < lerpf(0.25, 0.72, sharp):
			if roll < lerpf(0.25, 0.72, sharp) * 0.65:
				_sidestep(SIDESTEP)
			else:
				_move(away, 0.3)
			_beat = 0.0  # 閃完就可以抓他收招
			return
		# 對手出招揮空了(打不到自己):趁他收招踏進去打
		if foe.state == S.ATTACK and not threatened and distance < 300.0 and not foe.ai_open() and roll < lerpf(0.2, 0.8, sharp):
			if distance <= close and lined:
				_strike(roll * 0.55, saving, gap, distance)
			else:
				_move(toward, 0.2)
				_align(0.2)
			return
		# 對手跳過來:不站在他落下來的地方,退一步或錯開,等他落地
		if foe.state == S.JUMP and foe.height() > 40.0 and distance < 260.0 \
				and roll < lerpf(0.15, 0.6, sharp) * (0.7 + 0.5 * (CpuBrain.jump_rate() if learn else 0.0)):
			if roll < 0.2:
				_sidestep(SIDESTEP)
			else:
				_move(away, 0.25)
			_beat = 0.0
			return

	# 對手被打飛在半空(還打得到)、被定身、或吃了招式還在硬直:不管原本想怎麼打,追上去打
	var helpless := (foe.state == S.LAUNCHED and not foe.is_invulnerable() and distance < 280.0) or foe.state == S.STUNNED \
			or (foe.state == S.HITSTUN and distance < 240.0)
	if helpless and me.on_ground() and roll < lerpf(0.55, 0.95, sharp):
		if distance > close:
			_move(toward, 0.2)
		if not lined:
			_align(0.2)
		elif distance <= close + 12.0 and foe.height() < 140.0:
			_strike(roll * 0.8, saving, gap, distance)
		return

	# ---- 沒有東西要反應:照現在的打法行動 ----
	var ctx := -1
	if down:
		ctx = CpuBrain.CTX_OKI
	if (down and _intent_ctx != CpuBrain.CTX_OKI) or _intent < 0 or _intent_left <= 0.0:
		_choose(ctx, distance)
	_run_intent(roll, saving, distance, gap, lined, close, toward, away, down)


## 選下一段要用的打法。ctx 給 -1 就照現在的局面算。
func _choose(ctx: int, distance: float) -> void:
	var me := fighter
	var foe := fighter.opponent
	var valid: Array[bool] = [true, true, true, true, true, true, true]
	var ranged := me.ai_skill_range() > 300.0 or me.ai_skill2_range() > 300.0
	if ctx == CpuBrain.CTX_OKI:
		valid = CpuBrain.OKI_VALID.duplicate()
	else:
		ctx = CpuBrain.CTX_OPENING if _round_fresh else CpuBrain.context(distance, float(me.health) / me.max_health,
				float(foe.health) / foe.max_health, me.global_position.x, foe.global_position.x, me.arena_min_x, me.arena_max_x)
		valid[CpuBrain.Intent.FLANK] = distance > 150.0
		valid[CpuBrain.Intent.BAIT] = distance < 430.0
		valid[CpuBrain.Intent.JUMP_IN] = me.on_ground() and distance > 130.0 and distance < 420.0 and not _pressed()
	valid[CpuBrain.Intent.ZONE] = valid[CpuBrain.Intent.ZONE] and ranged
	_round_fresh = false
	var previous := _intent
	_intent = brain().pick(ctx, valid, me.health, foe.health)
	_intent_ctx = ctx
	var span := INTENT_TIME[_intent]
	_intent_left = OKI_TIME if ctx == CpuBrain.CTX_OKI else randf_range(span.x, span.y)
	_beat = randf_range(0.35, 0.95)
	_jumped = false
	# 站哪一邊:已經錯開了就留在那一邊;記得玩家常往哪邊閃的話,偏向站在那一邊等他
	var difference := me.ground_y - foe.ground_y
	if absf(difference) > 8.0:
		_side = 1 if difference > 0.0 else -1
	else:
		var lean := CpuBrain.side_bias() if learn else 0.0
		_side = 1 if randf() < 0.5 + 0.4 * lean else -1
	# 換打法的時候偶爾頓一下,像人在想下一步(越強頓得越少)
	if previous >= 0 and previous != _intent and randf() < lerpf(0.3, 0.06, clampf(skill, 0.0, 1.0)):
		_think += randf_range(0.12, 0.35)


## 照目前的打法行動一次。down 是對手倒地或起身中(碰不到)。
func _run_intent(roll: float, saving: bool, distance: float, gap: float, lined: bool, close: float,
		toward: String, away: String, down: bool) -> void:
	var me := fighter
	var foe := fighter.opponent
	var skill_ok := not down and gap <= me.ai_skill_lane() and distance <= me.ai_skill_range()
	var skill2_ok := not down and gap <= me.ai_skill2_lane() and distance <= me.ai_skill2_range() and me.ai_skill2_ready()
	# 對手快起身了:貼著壓的打法在這時候出手,剛好打在他起身的那一刻
	var waking := foe.state == S.GETUP
	var plan := _intent
	if _pressed() and not down and (plan in [I.FOOTSIE, I.ZONE, I.BAIT, I.RETREAT] or (plan == I.JUMP_IN and not _jumped)):
		plan = I.RUSH
	match plan:
		I.RUSH:
			if distance > close:
				if distance > FAR and roll < 0.2 and not saving and skill2_ok:
					_press("skill2", maxf(TAP, me.ai_skill2_hold()))
				elif distance > FAR and roll < 0.45 and skill_ok:
					_press("skill", maxf(TAP, me.ai_skill_hold()))
				else:
					_move(toward, 0.25)
					_align(0.25)
			elif not lined:
				_align(0.25)
			elif not down or waking:
				_strike(roll, saving, gap, distance)
			else:
				_stop()
		I.FLANK:
			if distance > close + 25.0:
				_move(toward, 0.25)
				_lane_to(_offset_lane(FLANK_OFFSET), 0.25)
			elif not lined:
				# 到身邊了:切進他那條線
				_stop()
				_align(0.25)
			elif not down or waking:
				_strike(roll, saving, gap, distance)
		I.BAIT:
			var trigger := (foe.state == S.ATTACK or foe.ai_open() or _beat <= 0.0) and not down
			if trigger:
				# 對手出手了、或等夠了:切進去打
				if distance > close:
					_move(toward, 0.2)
				if lined:
					if distance <= close:
						_strike(roll * 0.7, saving, gap, distance)
				else:
					_align(0.25)
			elif distance > close + 30.0:
				_move(toward, 0.2)
				_lane_to(_offset_lane(BAIT_OFFSET), 0.2)
			else:
				_stop()
				_lane_to(_offset_lane(BAIT_OFFSET), 0.2)
		I.FOOTSIE:
			# 站在對手剛好打不到的距離,等他揮空;等夠了就自己踏進去戳一下
			var edge := foe.ai_attack_reach() + 55.0
			_align(0.2)
			if _beat <= 0.0 and not down:
				if distance > close:
					_move(toward, 0.2)
				elif lined:
					_strike(roll * 0.7, saving, gap, distance)
					_beat = randf_range(0.5, 1.1)
			elif distance < edge:
				_move(away, 0.15)
			elif distance > edge + 70.0:
				_move(toward, 0.15)
			else:
				_stop()
				if roll < 0.12 and skill_ok and me.ai_skill_range() > 300.0:
					_press("skill", maxf(TAP, me.ai_skill_hold()))
		I.ZONE:
			if distance < ZONE_RANGE:
				if _room_behind(away) < DODGE_ROOM * 0.6:
					# 背後沒路了:換一條線,下次重新選
					_sidestep(SIDESTEP)
					_intent_left = 0.0
				else:
					_move(away, 0.3)
			else:
				_stop()
				if gap > minf(me.ai_skill_lane(), me.ai_skill2_lane()) - 8.0:
					_align(0.25)
				if roll < 0.5 and skill_ok:
					_press("skill", maxf(TAP, me.ai_skill_hold()))
				elif roll < 0.72 and not saving and skill2_ok:
					_press("skill2", maxf(TAP, me.ai_skill2_hold()))
		I.RETREAT:
			if distance < RETREAT_RANGE and _room_behind(away) > 40.0:
				_move(away, 0.3)
				if gap < BAIT_OFFSET:
					_lane_to(_offset_lane(FLANK_OFFSET), 0.2)
			elif distance < 200.0:
				# 退到底了還被貼著:換線脫身
				_sidestep(SIDESTEP)
				_intent_left = 0.0
			else:
				_stop()
				if me.ai_wants_gather():
					_hold_super()
		I.JUMP_IN:
			if me.state == S.JUMP:
				_move(toward, 0.2)
				_align(0.2)
				if distance < 135.0 and lined and not down:
					_press("attack", TAP)
			elif not _jumped:
				if distance > 330.0:
					_move(toward, 0.25)
					_align(0.25)
				else:
					_jumped = true
					_press("jump", TAP)
					_move(toward, 0.4)
			elif distance > close or not lined:
				# 落地了:接著貼上去
				_move(toward, 0.2)
				_align(0.2)
			elif not down or waking:
				_strike(roll, saving, gap, distance)


## 站著等只會一直挨打的時候(對手開著領域、或剛被遠處的東西打到):不等、不退、不跳,壓上去。
func _pressed() -> bool:
	return _chip_left > 0.0 or fighter.opponent.ai_field_active()


## 對手隱身、看不到人:憑最後看到的位置行動。有時候朝那裡揮一下碰運氣、有時候退開換一條線、有時候站著等。
## 越強的電腦越會注意地上的腳步灰塵(對手走動的時候),把「最後看到的位置」更新成現在的位置。
func _lost_target(roll: float, sharp: float) -> void:
	var me := fighter
	var foe := fighter.opponent
	if foe.state == S.MOVE and randf() < lerpf(0.04, 0.3, sharp):
		_seen_x = foe.global_position.x
		_seen_ground = foe.ground_y
	var dx := _seen_x - me.global_position.x
	var toward := "right" if dx > 0.0 else "left"
	var away := "left" if dx > 0.0 else "right"
	var lined := absf(_seen_ground - me.ground_y) <= LANE_ALIGNED
	if roll < 0.3:
		# 朝最後看到的地方打打看
		if absf(dx) <= me.ai_attack_reach() and lined:
			_stop()
			_press("attack", TAP)
		else:
			_move(toward, 0.25)
			_lane_to(_seen_ground, 0.25)
	elif roll < 0.6:
		# 退開、換一條線:他多半會繞到背後
		if _room_behind(away) > DODGE_ROOM:
			_move(away, 0.3)
		else:
			_move(toward, 0.3)
		_lane_to(_offset_lane(FLANK_OFFSET), 0.3)
	else:
		_stop()


## 自己還在硬直或起身中:對手就在打得到的地方的話,先按普攻(按鍵會被記住,能動的那一刻就出手)。
func _mash_back(roll: float, sharp: float) -> void:
	var me := fighter
	var foe := fighter.opponent
	if me.state == S.LAUNCHED or foe.is_invulnerable():
		return
	var distance := absf(foe.global_position.x - me.global_position.x)
	if distance <= me.ai_attack_reach() and me.lane_gap(foe) <= LANE_ALIGNED and roll < lerpf(0.35, 0.85, sharp):
		_press("attack", TAP)


## 貼身、縱深也對上了:出手。普攻為主,穿插招式、重擊與超必殺。
func _strike(roll: float, saving: bool, gap: float, distance: float) -> void:
	var me := fighter
	var skill_ok := gap <= me.ai_skill_lane() and distance <= me.ai_skill_range()
	var skill2_ok := gap <= me.ai_skill2_lane() and distance <= me.ai_skill2_range() and me.ai_skill2_ready()
	if fighter.opponent.state == Fighter.State.GETUP:
		_press("attack", TAP)  # 壓起身只用普攻:招式放早了會被無敵時間吃掉
	elif roll < 0.58:
		_press("attack", TAP)
	elif roll < 0.68 and skill_ok:
		_press("skill", maxf(TAP, me.ai_skill_hold()))
	elif roll < 0.8 and not saving and skill2_ok:
		# 近身型的招式二(例如捌)在這個距離才放得出來
		_press("skill2", maxf(TAP, me.ai_skill2_hold()))
	elif roll < 0.89 and not saving and me.energy >= Fighter.SPECIAL_COST + me.ai_energy_reserve():
		_press("special", TAP)
	elif roll < 0.95 and me.energy >= me.super_cost() and me.ai_super_is_safe():
		_press("super", TAP)
	else:
		_press("attack", TAP)


## 普通攻擊打到一半:打中了就把連段打完,偶爾取消接重擊或招式;揮空了就不一定整套打完。
func _combo(roll: float, saving: bool, away: String) -> void:
	var me := fighter
	var sharp := clampf(skill, 0.0, 1.0)
	if me.ai_hold_back():
		# 連段中要按住後退才會變化的角色(例如把苦無留在地上)
		_move(away, 0.25)
	if not me.ai_hit_confirmed():
		if roll < lerpf(0.75, 0.6, sharp):
			_press("attack", TAP)
		return
	# 連段中換武器會變成一招的角色(成振宇的武器連擊)
	if roll > lerpf(0.9, 0.8, sharp) and me.ai_wants_swap():
		_press("swap", TAP)
		return
	var finisher := lerpf(0.08, 0.24, sharp)
	if roll < finisher and not saving and me.energy >= Fighter.SPECIAL_COST + me.ai_energy_reserve():
		_press("special", TAP)
	elif roll < finisher + 0.08 and not saving and me.ai_combo_skill():
		# 連段中招式一會變化的角色(例如千鳥雷槍)
		_press("skill", TAP)
	elif roll < finisher + 0.08 + lerpf(0.62, 0.76, sharp):
		_press("attack", TAP)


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
		_move(toward if _room_behind(away) < DODGE_ROOM else away, 0.25)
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


## 左右不動。
func _stop() -> void:
	_release("left")
	_release("right")


## 往某個方向("left" / "right")退的話,背後還有多少空間。
func _room_behind(direction: String) -> float:
	var x := fighter.global_position.x
	return x - fighter.arena_min_x if direction == "left" else fighter.arena_max_x - x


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


## 走到某一條縱深上,最多走 duration 秒;差不多到了就不動。
func _lane_to(target: float, duration: float) -> void:
	var difference := target - fighter.ground_y
	if absf(difference) <= 6.0:
		_release("up")
		_release("down")
		return
	_lane("down" if difference > 0.0 else "up", minf(duration, absf(difference) / fighter.lane_speed()))


## 和對手錯開 offset 的那條線(站在 _side 那一邊;那一邊場地不夠寬就換邊)。
func _offset_lane(offset: float) -> float:
	var foe_ground := fighter.opponent.ground_y
	var target := foe_ground + _side * offset
	if target > Fighter.LANE_BOTTOM or target < Fighter.LANE_TOP:
		_side = -_side
		target = foe_ground + _side * offset
	return clampf(target, Fighter.LANE_TOP, Fighter.LANE_BOTTOM)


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
	_stop()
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
