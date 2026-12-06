class_name JiraiyaFighter
extends Fighter
## 以自來也為藍本的角色。氣量上限 5 格(在 jiraiya.tscn 設定 max_energy = 500)。
##
## 仙人能量(血條下方的計量條):只有按住大招(super)才會累積;整場對戰延續。
##   還沒滿的時候按住大招:站在原地結印集氣(上下左右都不能走),從零到滿要 6 秒;放開就停,
##   被打到會中斷(已經集的留著)。
##   滿了之後放大招(3 格氣)進入仙人模式,持續 40 秒(回合結束也會解除,不會帶到下一回合):
##   持續回氣,移動速度、攻擊力、跳躍力 +20%,普攻與三招都換成仙人模式的版本。
##   時間到了仙人能量歸零,重新集。
## 仙人模式中破壁:追擊的最後一下換成蛤蟆文太補上一刀,傷害更高(見 wall_break.gd 的 ASSIST)。
##
## 場地有縱深(見 fighter.gd 的「縱深」):招式只分左右,和對手的縱深差在招式打得到的範圍內才會中。
## 沒特別寫的都是 LANE_REACH;範圍大的招式寬一點(見下面各招的 *_LANE)。
##
## 一般:
##   普攻(按六下):手掌推三下;踩對手的頭跳到背後;一腳踢遠再用頭髮勾回身前(連縱深一起拉過來);一拳揍飛。
##   螺旋丸(skill,1 格):手上凝出螺旋丸往前衝,打中擊飛。點一下馬上衝;按住就邊走邊凝聚
##     (上下左右都能走,不能跳、不能出別的招),最多 3 秒,凝聚越久傷害越高、往前推得越遠(滿了是 2 倍)。
##     衝出去之後只走自己那一條縱深,不會跟著對手轉彎:對手往裡或往外走開就躲得掉。
##   毛蝟(skill2,2 格):用頭髮把自己包起來 2 秒,期間什麼都打不到他,尖刺會刺中身邊的人。
##   仙人模式(super,3 格,仙人能量要滿)。
## 仙人模式:
##   普攻(按六下):手掌推兩下;肩上的蛤蟆吐舌頭兩下;一腳往上踢;跳到對手上方踹回地面,落地一踩把人震飛。
##   大玉螺旋丸(skill,1 格):跳起來往斜下方砸(砸在自己那一條縱深上),打中的人陷進地面 1 秒不能動。
##   蛤蟆油炎彈(skill2,2 格):第一下蛤蟆往前方地上吐油(留在吐的那一條縱深上,踩到會緩速);3 秒內再按一次
##     吐火點燃(站在哪裡都點得著),火燒 4 秒,在火裡的人會【燒傷】(每秒 30 點,離開後再燒 5 秒)。
##   仙法・超大玉螺旋丸(super,4 格):凝聚 0.5 秒後閃到對手背後(不管對手站在哪一條縱深),連續輾壓再擊飛;
##     被打中的人到招式結束前都不能脫出,而且不看累積次數、一定破壁。

const FX_DIR := "res://assets/jiraiya_fx"
const NARUTO_FX := "res://assets/naruto_fx"
const SASUKE_FX := "res://assets/sasuke_fx"
const SAGE_SPRITES := "res://assets/characters/jiraiya_sage"
const FIRE_COLOR := Color(1.0, 0.55, 0.2)
const CHAKRA_COLOR := Color(0.55, 0.85, 1.0)
const SAGE_COLOR := Color(1.0, 0.56, 0.3)
const HAIR_COLOR := Color(0.95, 0.95, 0.9)
const TONGUE_COLOR := Color(0.95, 0.5, 0.56)
const CHEST := Vector2(0, -60)

# 仙人能量
const SAGE_MAX := 100.0
const SAGE_CHARGE_TIME := 6.0           # 按住大招集氣,從零到滿要幾秒
const SAGE_CHARGE_END := 0.2            # 放開之後收招多久
const SAGE_AURA_GAP := 0.08             # 集氣時每隔多久冒兩道氣
const SAGE_COST := 300
const SAGE_TIME := 40.0                 # 仙人模式持續多久
const SAGE_CAST := 0.9
const SAGE_RELEASE := 0.45
const SAGE_BOOST := 1.2                 # 移動速度、攻擊力
const SAGE_JUMP := 1.1                  # 起跳速度(跳躍高度大約 +20%)
const SAGE_REGEN := 6.0                 # 仙人模式每秒回多少氣(20 秒一格)
const BUNTA_SCALE := 1.4
const BUNTA_HEAD := Vector2(96, -404)   # 蛤蟆文太的頭頂(相對牠腳下的地面,牠面向右的時候)
# 一般普攻:踩頭、踢遠拉回
const STOMP_AT := 0.10
const STOMP_BEHIND := 78.0
const KICK_AT := 0.08
const PULL_AT := 0.26
const PULL_TIME := 0.2
const PULL_REACH := 640.0
const PULL_TO := Vector2(86, -30)       # 拉回來落在身前哪裡(y 是離地多高,負的是往上)
# 仙人普攻:跳到上方踹下來、落地震飛
const RISE_AT := 0.10
const SPIKE_AT := 0.22
const QUAKE_LATEST := 0.46
const QUAKE_SIZE := Vector2(360, 150)
const QUAKE_LANE := 50.0                # 落地的震波在縱深上打得到多遠(一圈震波,比拳腳寬)
# 螺旋丸
const BALL_COST := 100
const BALL_COOLDOWN := 3.0
const BALL_DAMAGE := 175
const BALL_LUNGE := 1500.0
const BALL_ACTIVE := 0.20
const BALL_TAP := 0.12                  # 按不到這麼久算「點一下」,威力和以前一樣
const BALL_CHARGE_MAX := 3.0            # 最多按住幾秒
const BALL_CHARGE_SCALE := 2.0          # 按滿之後傷害與往前推的距離是幾倍
const BALL_CHARGE_SIZE := 1.7           # 按滿之後手上的螺旋丸放大幾倍
const BALL_REACH := 125.0               # 推出去的判定比腳下遠多少
const BALL_HAND := Vector2(54, -64)
# 大玉螺旋丸(仙人)
const DUNK_RISE := 0.28
const DUNK_MAX := 0.9
const DUNK_SIZE := Vector2(300, 180)
const DUNK_LANE := 50.0                 # 砸在地上炸開的那一團在縱深上打得到多遠
const DUNK_PIN := 1.0
const DUNK_END := 0.3
# 毛蝟
const NEEDLE_COST := 200
const NEEDLE_TIME := 2.0
const NEEDLE_TICK := 0.4
const NEEDLE_SIZE := Vector2(230, 180)
const NEEDLE_LANE := 45.0               # 尖刺往四面八方伸:縱深上也比拳腳刺得遠一點
# 蛤蟆油炎彈(仙人)
const OIL_COST := 200
const OIL_CAST := 0.45
const OIL_RELEASE := 0.25
const OIL_NEAR := 50.0                  # 油從身前多遠開始
const OIL_LENGTH := 420.0
const OIL_LANE := 45.0                  # 那一攤油(與火)在縱深上有多寬:離油所在的縱深這麼遠以內都算踩到
const OIL_HEIGHT := 70.0                # 離地這麼高以內才算在油(火)裡,跳起來就碰不到
const OIL_WINDOW := 3.0                 # 吐完油之後幾秒內可以點火
const OIL_SLOW := 0.7
const IGNITE_CAST := 0.5
const IGNITE_RELEASE := 0.22
const FIRE_TIME := 4.0
const FIRE_TICK := 0.5
const BURN_TIME := 5.0
const BURN_PER_SECOND := 30.0
const OIL_ART := 120.0                  # 油與火的圖有多寬(點陣圖像素,見 tools/pixelfx_custom/anifight/toad-oil.js)
# 仙法・超大玉螺旋丸(仙人)
const BIG_COST := 400
const BIG_GATHER := 0.5
const BIG_BEHIND := 96.0
const BIG_TICK := 0.12
const BIG_TICKS := 5
const BIG_SIZE := Vector2(250, 210)
const BIG_LANE := 60.0                  # 超大玉在縱深上輾得到多遠(閃到背後的那一刻已經站到對手那一條線上)
const BIG_END := 0.4
const BIG_ESCAPE_LOCK := 0.35           # 最後一下打完之後,還有多久不能脫出(這時已經被打飛去撞牆了)
const BIG_HAND := Vector2(74, -84)
# 電腦操作
const AI_GATHER_ROOM := 380.0           # 對手離這麼遠才敢集氣
const AI_BALL_TAP_RANGE := 320.0        # 這個距離內螺旋丸點一下就衝得到
const AI_BALL_RANGE := 760.0            # 更遠就不放螺旋丸了(邊走邊凝聚也追不上)
const AI_BALL_MARGIN := 70.0            # 打得到的距離扣掉這麼多才放開,免得差一點點
const AI_BALL_CLOSE := 190.0            # 對手貼到這麼近:不等了,馬上推出去
const AI_BALL_KEEP := 380.0             # 還沒凝聚夠的時候,和對手至少保持這麼遠
const AI_OIL_LAST := 0.7                # 油剩這麼久就要乾了:沒人踩也先點火

enum Big { NONE, GATHER, GRIND }

var _sage := false
var _sage_energy := 0.0
var _sage_time := 0.0            # 仙人模式還剩幾秒(故事裡整場都是仙人模式的那一場不倒數)
var _sage_shown := -1
var _sage_locked := false        # 故事:這一場不會累積仙人能量
var _sage_forced := false        # 故事:這一場從頭到尾都是仙人模式
var _sage_charging := false      # 正按住大招結印集氣
var _sage_aura := 0.0
var _base_damage := 1.0
var _regen_bank := 0.0
var _normal_frames: SpriteFrames
var _sage_frames: SpriteFrames

var _normal_moves: Array[AttackData] = []
var _sage_moves: Array[AttackData] = []
var _stomp_move: AttackData      # 只管時間;判定在 _tick_stomp
var _stomp_hit: AttackData
var _kickpull_move: AttackData
var _kick_hit: AttackData
var _hair_hit: AttackData
var _tongue_move: AttackData
var _slam_move: AttackData
var _spike_hit: AttackData
var _quake_hit: AttackData
var _step_a := false             # 自己算判定的那幾下:第一段、第二段、第三段做過了沒
var _step_b := false
var _step_c := false
var _step_hit := false
var _pull_time := 0.0            # 頭髮正把人拉回來:還要拉多久(這段時間把對手的縱深也拉到自己這一條)
var _tongue_node: ColorRect

var _ball_move: AttackData
var _ball_node: Node2D
var _ball_cooldown := 0.0
var _ball_charging := false      # 正按著招式一邊走邊凝聚
var _ball_charge := 0.0          # 已經按住幾秒
var _ai_ball_target := 0.0       # 電腦這一次想凝聚到幾成才推出去

var _dunking := false
var _dunk_time := 0.0
var _dunk_landed := false
var _dunk_hit: AttackData

var _needle_time := 0.0
var _needle_tick := 0.0
var _needle_hit: AttackData
var _needle_node: Node2D

var _oil_time := 0.0             # 還能點火的時間;0 以下就是地上沒有(沒點著的)油
var _fire_time := 0.0
var _fire_tick := 0.0
var _fire_touched := false
var _oil_from := 0.0             # 油的兩端(場景座標)
var _oil_to := 0.0
var _oil_ground := 0.0           # 油在哪一條縱深上(吐出來那一刻自己腳下的 ground_y);之後人走開了油還是留在那裡
var _oil_node: Node2D
var _flame_hit: AttackData

var _big := Big.NONE
var _big_time := 0.0
var _big_count := 0
var _grind_hit: AttackData
var _big_final: AttackData

var _status_label: Label


func _ready() -> void:
	super()
	_preload_sheet(FX_DIR)
	_preload_sheet(NARUTO_FX)
	_preload_sheet(SASUKE_FX)
	_base_damage = damage_scale
	if _has_sprite:
		_normal_frames = _sprite.sprite_frames
		var loaded := SpriteSheetLoader.load_character(SAGE_SPRITES)
		_sage_frames = loaded.frames if not loaded.is_empty() else _normal_frames
	_status_label = Label.new()
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", SAGE_COLOR.lightened(0.3))
	_status_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_status_label.add_theme_constant_override("outline_size", 5)
	_status_label.size = Vector2(240, 20)
	_status_label.position = Vector2(-120, -BODY_SIZE.y - 66)
	add_child(_status_label)


func _build_moves() -> void:
	super()
	_stomp_move = AttackData.make(0, 0.16, 0.0, 0.22, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, false, 60.0)
	_stomp_hit = AttackData.make(50, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.55, false, 0.0)
	_kickpull_move = AttackData.make(0, PULL_AT + 0.04, 0.0, 0.40, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, false, 40.0)
	_kick_hit = AttackData.make(55, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(600, -380), 0.0, true, 0.0)
	_hair_hit = AttackData.make(15, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.3, false, 0.0)
	_normal_moves = [
		_palm(40), _palm(40), _palm(45),
		_stomp_move,
		_kickpull_move,
		AttackData.make(100, 0.12, 0.16, 0.32, Vector2(70, -62), Vector2(124, 100), Vector2(640, -540), 0.0, true, 60.0),
	]
	_tongue_move = AttackData.make(45, 0.10, 0.10, 0.20, Vector2(134, -80), Vector2(226, 44), Vector2(120, 0), 0.38, false, 0.0)
	_tongue_move.color = TONGUE_COLOR
	_slam_move = AttackData.make(0, QUAKE_LATEST, 0.0, 0.16, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, false, 0.0)
	_spike_hit = AttackData.make(60, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(0, 900), 0.0, true, 0.0)
	_quake_hit = AttackData.make(80, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(360, -640), 0.0, true, 0.0)
	_sage_moves = [
		_palm(42), _palm(42),
		_tongue_move, _tongue_move,
		AttackData.make(50, 0.10, 0.10, 0.30, Vector2(62, -72), Vector2(104, 116), Vector2(30, -760), 0.0, true, 40.0),
		_slam_move,
	]
	_ground_moves = _normal_moves
	_ball_move = AttackData.make(BALL_DAMAGE, 0.26, BALL_ACTIVE, 0.34, Vector2(70, -62), Vector2(110, 84), Vector2(540, -500), 0.0, true, BALL_LUNGE)
	_ball_move.builds_energy = false
	_ball_move.color = CHAKRA_COLOR
	_dunk_hit = AttackData.make(170, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(40, 0), 0.5, false, 0.0)
	_dunk_hit.builds_energy = false
	_needle_hit = AttackData.make(28, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(230, 0), 0.3, false, 0.0)
	_needle_hit.builds_energy = false
	_flame_hit = AttackData.make(40, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(60, 0), 0.25, false, 0.0)
	_flame_hit.builds_energy = false
	_grind_hit = AttackData.make(45, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.4, false, 0.0)
	_grind_hit.builds_energy = false
	_grind_hit.ignores_combo_limit = true
	_big_final = AttackData.make(140, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(900, -420), 0.0, true, 0.0)
	_big_final.builds_energy = false
	_big_final.ignores_combo_limit = true


func _palm(damage: int) -> AttackData:
	return AttackData.make(damage, 0.06, 0.10, 0.18, Vector2(62, -66), Vector2(86, 42), Vector2(150, 0), 0.32, false, 70.0)


## 故事模式:{"sage": true} 是這一場從頭到尾都是仙人模式;{"sage": false} 是這一場不會進仙人模式。
func apply_story(setup: Dictionary) -> void:
	super(setup)
	_base_damage = damage_scale
	if setup.has("sage"):
		_sage_forced = bool(setup.sage)
		_sage_locked = not _sage_forced
	if _sage_forced:
		_set_sage(true)


## 一場新的對戰:仙人模式解除,仙人能量歸零(之後整場延續,換回合不重置)。
func new_match() -> void:
	_set_sage(_sage_forced)
	_sage_energy = SAGE_MAX if _sage_forced else 0.0
	_sage_shown = -1
	_emit_sage()


func reset(spawn_position: Vector2, spawn_facing: int) -> void:
	_clear_moves()
	if _sage and not _sage_forced:
		_end_sage()  # 仙人模式不會帶到下一回合
	_ball_cooldown = 0.0
	_regen_bank = 0.0
	super(spawn_position, spawn_facing)
	_sage_shown = -1
	_emit_sage()


func _exit_tree() -> void:
	_clear_moves()


func _clear_moves() -> void:
	_free_ball()
	_ball_charging = false
	_sage_charging = false
	_pull_time = 0.0
	_free_tongue()
	_dunking = false
	_end_needle()
	_clear_oil()
	_big = Big.NONE


func _physics_process(delta: float) -> void:
	super(delta)
	if input_enabled:
		_ball_cooldown = maxf(_ball_cooldown - delta, 0.0)
	_tick_sage(delta)
	_tick_sage_charge(delta)
	_tick_chain()
	_tick_pull(delta)
	if _ball_charging and state != State.CAST:
		# 凝聚到一半被打斷:這一顆散掉,照樣進冷卻
		_ball_charging = false
		_ball_cooldown = BALL_COOLDOWN
	_tick_ball()
	_tick_dunk(delta)
	_tick_needle(delta)
	_tick_oil(delta)
	_tick_big(delta)
	if _needle_time > 0.0:
		_status_label.text = "毛蝟 %.1f" % _needle_time
	elif _ball_charging:
		_status_label.text = "凝聚 %d%%" % int(round(_ball_power() * 100.0))
	else:
		_status_label.text = ""


# ---------- 仙人能量與仙人模式 ----------

func in_sage() -> bool:
	return _sage


func sage_energy() -> float:
	return _sage_energy


func meter_info() -> Dictionary:
	var text := "仙人能量"
	if _sage:
		text = "仙人模式" if _sage_forced else "仙人模式 %d" % ceili(_sage_time)
	return {"name": "仙人能量", "color": SAGE_COLOR, "text": text}


func _tick_sage(delta: float) -> void:
	if _sage:
		if state != State.KO and not energy_sealed():
			# 氣量是整數,不足 1 點的部分先存著
			_regen_bank += SAGE_REGEN * delta
			var whole := int(_regen_bank)
			if whole > 0:
				_regen_bank -= whole
				_set_energy(energy + whole)
		if not _sage_forced and input_enabled:
			_sage_time -= delta
			if _sage_time <= 0.0:
				_end_sage()
			else:
				_emit_sage()
		return


## 現在能不能集仙人能量:還沒進仙人模式、還沒滿(故事裡不會進仙人模式的那一場、當替身的時候都不行)。
func _can_charge_sage() -> bool:
	return not _sage and not _sage_locked and puppet_of == null and _sage_energy < SAGE_MAX


func sage_charging() -> bool:
	return _sage_charging


func _super_held() -> bool:
	return _held("super")


## 按住大招:站在原地結印,開始集仙人能量。結印是施法狀態:上下左右都不會走(方向鍵按著也一樣)。
func _start_sage_charge() -> void:
	_sage_charging = true
	_sage_aura = 0.0
	_callout("凝聚自然能量", SAGE_COLOR, "powerup")
	_start_cast(SAGE_CHARGE_TIME + 1.0, INF, Callable(), "seal")


## 按著就一直集;放開、集滿就收招。被打到的話施法中斷,已經集的留著。
func _tick_sage_charge(delta: float) -> void:
	if not _sage_charging:
		return
	if state != State.CAST:
		_sage_charging = false
		return
	if _has_sprite:
		_sprite.speed_scale = 1.0  # 結印的動作照原本的速度播(施法預設會把動畫拉長到整段施法時間)
	_gain_sage(SAGE_MAX / SAGE_CHARGE_TIME * delta)
	_sage_aura -= delta
	if _sage_aura <= 0.0:
		_sage_aura = SAGE_AURA_GAP
		_spawn_aura()
	var full := _sage_energy >= SAGE_MAX
	if full:
		_callout("仙人能量已滿", SAGE_COLOR, "parry")
		_power_burst(SAGE_COLOR, 0.6)
	if full or not _super_held():
		_sage_charging = false
		_cast_duration = _state_time + SAGE_CHARGE_END


## 集氣時身邊往上飄的氣(只是畫面效果)。
func _spawn_aura() -> void:
	for i in 2:
		var from := global_position + Vector2(randf_range(-62.0, 62.0), randf_range(-30.0, -4.0))
		var wisp := _spawn_rect(Vector2(6, randf_range(20.0, 40.0)), _bright(SAGE_COLOR, 1.3), from, 2)
		var tween := wisp.create_tween()
		tween.tween_property(wisp, "position:y", wisp.position.y - randf_range(110.0, 170.0), 0.5)
		tween.parallel().tween_property(wisp, "modulate:a", 0.0, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		tween.tween_callback(wisp.queue_free)


func _gain_sage(amount: float) -> void:
	if _sage or _sage_locked or puppet_of != null:
		return
	_sage_energy = minf(_sage_energy + amount, SAGE_MAX)
	_emit_sage()


func _emit_sage() -> void:
	# 仙人模式中計量條顯示剩下的時間,一路倒扣回零
	var ratio := _sage_energy / SAGE_MAX
	if _sage:
		ratio = 1.0 if _sage_forced else clampf(_sage_time / SAGE_TIME, 0.0, 1.0)
	var shown := int(ratio * 300.0) + (1000 + ceili(_sage_time) * 10000 if _sage else 0)
	if shown == _sage_shown:
		return
	_sage_shown = shown
	meter_changed.emit(ratio, _sage or ratio >= 1.0)


func _set_sage(on: bool) -> void:
	_sage = on
	damage_scale = _base_damage * (SAGE_BOOST if on else 1.0)
	_ground_moves = _sage_moves if on else _normal_moves
	if _has_sprite and _sage_frames != null:
		_sprite.sprite_frames = _sage_frames if on else _normal_frames
		_current_anim = ""
	_sage_shown = -1
	_emit_sage()


func move_speed() -> float:
	return super() * (SAGE_BOOST if _sage else 1.0)


func jump_velocity() -> float:
	return super() * (SAGE_JUMP if _sage else 1.0)


func _start_sage() -> void:
	_callout("仙人模式", SAGE_COLOR, "powerup")
	_start_cast(SAGE_CAST, SAGE_RELEASE, _enter_sage, "seal")


func _enter_sage() -> void:
	_sage_time = SAGE_TIME
	_set_sage(true)
	_power_burst(SAGE_COLOR)
	screen_shake.emit(10.0)


## 仙人模式結束(時間到,或回合結束):變回一般狀態,仙人能量從零重新累積。
func _end_sage() -> void:
	_sage_time = 0.0
	_sage_energy = 0.0
	_set_sage(false)


func sage_time() -> float:
	return _sage_time


## 用不走攻擊框的招式打對手。
func _strike(move: AttackData) -> bool:
	return _land(move)


func _on_attack_hit(target: Fighter, move: AttackData) -> void:
	if move == _ball_move:
		# 凝聚得越久,炸開得越大
		var boost := float(_ball_move.damage) / BALL_DAMAGE
		_spawn_effect("blast", target.global_position + CHEST, _bright(CHAKRA_COLOR, 1.3), 0.7 * boost)
		Sfx.play("rasengan_burst")
		screen_shake.emit(9.0 * boost)


## 仙人模式中破壁:追擊的最後一下換成蛤蟆文太補上一刀。
func wall_assist_ready() -> bool:
	return _sage


func wall_assist_summon(at: Vector2, side: int) -> void:
	_callout("通靈之術・蛤蟆文太", SAGE_COLOR, "poof")
	var toad := _spawn_sheet_effect(FX_DIR, "bunta", at)
	if toad != null:
		toad.z_index = 2
		toad.scale *= BUNTA_SCALE  # 大型的蛤蟆:比圖再放大一些
		toad.scale.x *= side
	_spawn_dust(at, 12, 1.5)
	screen_shake.emit(14.0)
	# 自己站到蛤蟆文太的頭頂上
	if is_scripted():
		global_position = at + Vector2(side * BUNTA_HEAD.x, BUNTA_HEAD.y)


# ---------- 招式的出手條件 ----------

func _try_character_actions() -> bool:
	if _super_pressed() and _can_charge_sage():
		# 仙人能量還沒滿:按住大招是集氣。集氣不算用了一招(呼叫的那一邊會加一,這裡先扣回來)
		_start_sage_charge()
		skill_uses -= 1
		return true
	# 大招放不出來(氣不夠、仙人能量沒滿)的話不會變成別的招:大招、招式二、通用重擊現在各有各的按鍵
	if _skill2_pressed() and _start_skill2():
		return true
	if _skill1_pressed():
		if _sage:
			if not _dunking and _spend_energy(BALL_COST):
				_start_dunk()
				return true
		elif _ball_cooldown <= 0.0 and not _ball_charging and _spend_energy(BALL_COST):
			_start_ball_charge()
			return true
	return false


func _start_skill2() -> bool:
	if not _sage:
		if _needle_time <= 0.0 and _spend_energy(NEEDLE_COST):
			_start_needle()
			return true
		return false
	if _oil_time > 0.0 and _fire_time <= 0.0:
		_start_ignite()  # 地上有油:這一下是點火,不耗氣
		return true
	if _oil_time <= 0.0 and _fire_time <= 0.0 and _spend_energy(OIL_COST):
		_start_oil()
		return true
	return false


## 一般:3 格氣加上仙人能量滿了才能進仙人模式;仙人模式:4 格氣的超大玉螺旋丸。
func super_cost() -> int:
	if _sage:
		return BIG_COST if _big == Big.NONE else max_energy + 1
	return SAGE_COST if _sage_energy >= SAGE_MAX and not _sage_locked else max_energy + 1


func _start_super() -> void:
	if _sage:
		_start_big()
	else:
		_start_sage()


func skill_cooldown(key: String) -> float:
	match key:
		"skill": return 0.0 if _sage or _ball_charging else _ball_cooldown
		"skill2": return _fire_time if _sage else _needle_time
	return 0.0


## 招式二現在是不是「再按一次點火」(觸控按鈕會亮起來)。
func skill2_empowered() -> bool:
	return _sage and _oil_time > 0.0 and _fire_time <= 0.0


# ---------- 普通攻擊 ----------

func _start_attack(move: AttackData, combo_step: int) -> void:
	super(move, combo_step)
	_step_a = false
	_step_b = false
	_step_c = false
	_step_hit = false
	_free_tongue()
	# 每一下用哪個動作(圖上沒有的會自己退回通用的動作)
	if combo_step >= 0 and combo_step < _ground_moves.size():
		var anims: Array[String] = ["attack1", "attack3", "attack3", "attack4", "attack2", "attack5"]
		if _sage:
			anims = ["attack1", "attack3", "cast", "cast", "attack4", "raise"]
		_attack_anim = anims[combo_step]


## 自己算判定的那幾下(踩頭、踢遠拉回、舌頭的樣子、踹下來震飛)。
func _tick_chain() -> void:
	if state != State.ATTACK:
		_free_tongue()
		return
	if _move == _stomp_move:
		_tick_stomp()
	elif _move == _kickpull_move:
		_tick_kickpull()
	elif _move == _tongue_move:
		_tick_tongue()
	elif _move == _slam_move:
		_tick_slam()


func _mark_hit() -> void:
	if opponent != null and not _hit_targets.has(opponent):
		_hit_targets.append(opponent)  # 打到了:可以取消接大招


## 第四下:一腳踩在對手頭上,借力翻到他背後。
func _tick_stomp() -> void:
	if _step_a or _state_time < STOMP_AT:
		return
	_step_a = true
	if not _rect_hits_opponent(global_position + Vector2(facing * 60.0, -66.0), Vector2(136, 130)):
		return
	if _strike(_stomp_hit):
		_mark_hit()
	_spawn_effect("spark", opponent.global_position + Vector2(0, -BODY_SIZE.y), SPARK_COLOR, 1.1)
	_move_behind_opponent(STOMP_BEHIND)
	velocity = Vector2(0, -240.0)


## 第五下:一腳把人踢遠,頭髮伸長甩出去勾住,再拉回身前。
func _tick_kickpull() -> void:
	if not _step_a and _state_time >= KICK_AT:
		_step_a = true
		_spawn_effect("swish", global_position, Color.WHITE, 1.1, facing < 0, 0.0, true)
		if _rect_hits_opponent(global_position + Vector2(facing * 70.0, -58.0), Vector2(126, 96)):
			_step_hit = _strike(_kick_hit)
			if _step_hit:
				_mark_hit()
	if not _step_b and _state_time >= PULL_AT:
		_step_b = true
		if _step_hit:
			_pull_back()


func _pull_back() -> void:
	var foe := opponent
	if foe == null or foe.state != State.LAUNCHED or foe.is_invulnerable():
		return
	var ahead := (foe.global_position.x - global_position.x) * facing
	if ahead < 0.0 or ahead > PULL_REACH:
		return
	# 頭髮伸長成一條線勾上去
	var head := global_position + Vector2(-facing * 6.0, -BODY_SIZE.y + 14.0)
	var chest := foe.global_position + CHEST
	var rope := _spawn_rect(Vector2(head.distance_to(chest), 7.0), HAIR_COLOR, (head + chest) / 2.0, 2)
	rope.rotation = (chest - head).angle()
	var tween := rope.create_tween()
	tween.tween_property(rope, "modulate:a", 0.0, PULL_TIME)
	tween.tween_callback(rope.queue_free)
	Sfx.play("swing")
	foe.take_hit(_hair_hit, self)
	if foe.state != State.LAUNCHED:
		return
	# 算好速度,讓人剛好在最後一拳揮出去的時候落到身前。高低用對手自己腳下的地面算(離地 -PULL_TO.y);
	# 縱深另外在 _tick_pull 慢慢拉到自己這一條,兩邊一起動,所以落點的高度不受影響
	var target := Vector2(clampf(global_position.x + facing * PULL_TO.x, arena_min_x, arena_max_x), foe.ground_y + PULL_TO.y)
	foe.velocity = (target - foe.global_position) / PULL_TIME - Vector2(0, GRAVITY * PULL_TIME * 0.5)
	_pull_time = PULL_TIME


## 頭髮把人拉回來的這段時間:連縱深一起拉到自己這一條線上(踢中的時候最多差 LANE_REACH,剛好拉得完),
## 最後一拳才不會因為差了一點縱深而揮空。
func _tick_pull(delta: float) -> void:
	if _pull_time <= 0.0:
		return
	_pull_time -= delta
	var foe := opponent
	if foe == null or foe.state != State.LAUNCHED:
		_pull_time = 0.0
		return
	foe.lane_toward(ground_y, LANE_REACH / PULL_TIME * delta)


## 仙人普攻的第三、四下:肩上的蛤蟆吐舌頭(判定走攻擊框,這裡只畫舌頭)。
func _tick_tongue() -> void:
	var out := _state_time >= _move.startup and _state_time < _move.startup + _move.active + 0.06
	if not out:
		_free_tongue()
		return
	if is_instance_valid(_tongue_node):
		return
	var from := global_position + Vector2(-facing * 10.0, -BODY_SIZE.y + 26.0)
	var to := global_position + Vector2(facing * (_tongue_move.hitbox_offset.x + _tongue_move.hitbox_size.x / 2.0), _tongue_move.hitbox_offset.y)
	_tongue_node = _spawn_rect(Vector2(from.distance_to(to), 8.0), TONGUE_COLOR, (from + to) / 2.0, 2)
	_tongue_node.rotation = (to - from).angle()
	Sfx.play("swing")


func _free_tongue() -> void:
	if is_instance_valid(_tongue_node):
		_tongue_node.queue_free()
	_tongue_node = null


## 仙人普攻的第六下:跳到對手上方把人踹回地面,自己跟著砸下來,落地一踩把人震飛。
func _tick_slam() -> void:
	var foe := opponent
	if not _step_a and _state_time >= RISE_AT:
		_step_a = true
		# 對手被踢到半空的話,跳到他正上方(站到他那一條縱深上;差太多就是上一腳沒踢中的人,不追);不然就原地跳起來
		if foe != null and foe.state == State.LAUNCHED and not foe.is_invulnerable() and lane_hits(foe) \
				and absf(foe.global_position.x - global_position.x) <= 300.0:
			join_lane(foe)
			global_position = Vector2(clampf(foe.global_position.x - facing * 8.0, arena_min_x, arena_max_x), ground_y - maxf(foe.height() + 96.0, 150.0))
		else:
			global_position.y = ground_y - 190.0
		_attack_anim = "dive"
		_spawn_effect("swish", global_position, Color.WHITE, 1.0, facing < 0, 0.0, true)
	if _step_a and not _step_b:
		velocity = Vector2.ZERO  # 在半空停一下
		if _state_time >= SPIKE_AT:
			_step_b = true
			if _rect_hits_opponent(global_position + Vector2(0, 40.0), Vector2(150, 190)):
				if _strike(_spike_hit):
					_mark_hit()
			velocity = Vector2(0, 2400.0)
	if _step_b and not _step_c and (on_ground() or _state_time >= QUAKE_LATEST):
		_step_c = true
		velocity = Vector2.ZERO
		_spawn_effect("blast", global_position + Vector2(0, -20), _bright(SAGE_COLOR, 1.2), 0.9)
		_spawn_dust(global_position, 12, 1.5)
		Sfx.play("wall_crash")
		screen_shake.emit(14.0)
		if _rect_hits_opponent(global_position + Vector2(0, -QUAKE_SIZE.y / 2.0), QUAKE_SIZE, NAN, QUAKE_LANE):
			if _strike(_quake_hit):
				_mark_hit()


# ---------- 螺旋丸 ----------

## 按下招式一:螺旋丸在手上凝出來。還按著就邊走邊凝聚,放開(或按滿 3 秒)才往前衝。
func _start_ball_charge() -> void:
	_face_opponent()
	_ball_charging = true
	_ball_charge = 0.0
	_ai_ball_target = randf_range(0.25, 1.0)
	_callout("螺旋丸", CHAKRA_COLOR, "rasengan")
	_start_cast(BALL_CHARGE_MAX + 1.0, INF, Callable(), "rasengan_charge")
	_free_ball()
	_ball_node = _sheet_prop(NARUTO_FX, "rasengan", Vector2(36, 36), CHAKRA_COLOR)
	_tick_ball()


## 凝聚了幾成(0 到 1)。點一下(按不到 BALL_TAP 秒)是 0,和不能凝聚的時候一樣。
func _ball_power() -> float:
	return clampf((_ball_charge - BALL_TAP) / (BALL_CHARGE_MAX - BALL_TAP), 0.0, 1.0)


func ball_charging() -> bool:
	return _ball_charging


## 現在放開的話,螺旋丸打得到多遠(從腳下算)。
func ball_reach() -> float:
	var lunge := BALL_LUNGE * sqrt(lerpf(1.0, BALL_CHARGE_SCALE, _ball_power()))
	return lunge * lunge / (2.0 * GROUND_FRICTION) + BALL_REACH


## 凝聚螺旋丸的時候:可以走(左右和縱深都行,速度和平常一樣),不能跳、不能出別的招。
## 衝出去之後就只走那一條縱深了,所以要在這裡先對齊對手。
func _tick_cast(delta: float) -> void:
	if not _ball_charging:
		super(delta)
		return
	_face_opponent()
	_ball_charge += delta
	var move := _move_input()
	velocity.x = move.x * move_speed() * _slow_factor()
	lane_step(move.y * lane_speed() * _slow_factor() * delta)
	_cast_anim = "walk" if move != Vector2.ZERO else "rasengan_charge"
	if _ball_charge >= BALL_CHARGE_MAX or not _held("skill"):
		_release_ball()


## 把螺旋丸推出去:凝聚越久傷害越高、衝得越遠。
func _release_ball() -> void:
	var boost := lerpf(1.0, BALL_CHARGE_SCALE, _ball_power())
	_ball_charging = false
	_ball_cooldown = BALL_COOLDOWN
	_ball_move.damage = int(round(BALL_DAMAGE * boost))
	# 地面的摩擦力是固定的,所以距離要變成 boost 倍,起步的速度是根號 boost 倍;多滑行的那段時間判定也留著
	_ball_move.lunge = BALL_LUNGE * sqrt(boost)
	_ball_move.active = BALL_ACTIVE + (_ball_move.lunge - BALL_LUNGE) / GROUND_FRICTION
	_face_opponent()
	_start_attack(_ball_move, SPECIAL_STEP)
	if boost > 1.0:
		_spawn_dust(global_position, 4 + int(boost * 3.0), 0.8)


## 螺旋丸一直在手上(凝聚、衝刺、大玉往下砸、超大玉凝聚的時候都是);招式結束或被打斷就散掉。
func _tick_ball() -> void:
	if not is_instance_valid(_ball_node):
		return
	var holding := _ball_charging or _dunking or _big != Big.NONE or (state == State.ATTACK and _move == _ball_move)
	if not holding:
		_free_ball()
		return
	if _ball_charging:
		_ball_node.scale = Vector2.ONE * lerpf(1.0, BALL_CHARGE_SIZE, _ball_power())
		if _has_sprite:
			_sprite.speed_scale = 1.0  # 走路的動作照原本的速度播
	var hand := BIG_HAND if _big != Big.NONE else BALL_HAND
	if state == State.ATTACK and opponent != null and lane_hits(opponent):
		# 衝到對手面前就停下來,不然會整個人穿過去(對手不在這一條縱深上就是被躲開了,照樣衝過頭)
		var ahead := (opponent.global_position.x - global_position.x) * facing
		if ahead >= 0.0 and ahead <= hand.x + 30.0:
			velocity.x = 0.0
	_ball_node.global_position = global_position + Vector2(facing * hand.x, hand.y)


func _free_ball() -> void:
	if is_instance_valid(_ball_node):
		_ball_node.queue_free()
	_ball_node = null


# ---------- 大玉螺旋丸(仙人) ----------

func _start_dunk() -> void:
	_face_opponent()
	_dunking = true
	_dunk_time = 0.0
	_dunk_landed = false
	_callout("大玉螺旋丸", CHAKRA_COLOR, "rasengan")
	_start_cast(DUNK_MAX + DUNK_END + 0.2, INF, Callable(), "raise")
	_free_ball()
	_ball_node = _sheet_prop(NARUTO_FX, "rasengan_big", Vector2(56, 56), CHAKRA_COLOR)
	_ball_node.scale = Vector2.ONE * 0.8
	velocity = Vector2(facing * 220.0, -620.0)


## 先跳起來,再往斜下方砸;落地的那一刻判定。整段都在起跳時的那一條縱深上(不會跟著對手轉),
## 炸開的範圍在縱深上比拳腳寬(DUNK_LANE)。
func _tick_dunk(delta: float) -> void:
	if not _dunking:
		return
	if state != State.CAST:
		_dunking = false  # 被打斷
		return
	if _dunk_landed:
		return
	_dunk_time += delta
	if _dunk_time < DUNK_RISE:
		velocity = Vector2(facing * 220.0, -620.0 * (1.0 - _dunk_time / DUNK_RISE))
		return
	_cast_anim = "dive"
	velocity = Vector2(facing * 640.0, 980.0)
	if on_ground() or _dunk_time >= DUNK_MAX:
		_dunk_landed = true
		velocity = Vector2.ZERO
		var center := global_position + Vector2(facing * 70.0, -DUNK_SIZE.y / 2.0)
		_spawn_effect("blast", global_position + Vector2(facing * 70.0, -40.0), _bright(CHAKRA_COLOR, 1.3), 1.2)
		_spawn_dust(global_position + Vector2(facing * 70.0, 0.0), 12, 1.6)
		Sfx.play("rasengan_burst")
		screen_shake.emit(16.0)
		if _rect_hits_opponent(center, DUNK_SIZE, NAN, DUNK_LANE) and _strike(_dunk_hit):
			opponent.pin(DUNK_PIN, 22.0)  # 整個人被砸進地面
		_cast_duration = _state_time + DUNK_END
		_dunking = false


# ---------- 毛蝟 ----------

func needling() -> bool:
	return _needle_time > 0.0


func _start_needle() -> void:
	_needle_time = NEEDLE_TIME
	_needle_tick = 0.15
	_callout("毛蝟", HAIR_COLOR, "powerup")
	_start_cast(NEEDLE_TIME + 0.15, INF, Callable(), "guard")
	_end_needle_node()
	_needle_node = Node2D.new()
	_needle_node.z_index = 1
	_needle_node.position = Vector2(0, -BODY_SIZE.y * 0.5)
	add_child(_needle_node)
	var sprite := _sheet_sprite(FX_DIR, "needle")
	if sprite != null:
		sprite.scale *= 0.8
		_needle_node.add_child(sprite)
	else:
		var ball := ColorRect.new()
		ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ball.color = Color(HAIR_COLOR, 0.85)
		ball.size = Vector2(150, 150)
		ball.position = Vector2(-75, -75)
		_needle_node.add_child(ball)


## 包在頭髮裡的時候什麼都打不到他;每隔一小段時間尖刺刺一次身邊的人。
func _tick_needle(delta: float) -> void:
	if _needle_time <= 0.0:
		return
	if state != State.CAST:
		_end_needle()
		return
	_needle_time -= delta
	_needle_tick -= delta
	if _needle_tick <= 0.0:
		_needle_tick = NEEDLE_TICK
		if _rect_hits_opponent(global_position + Vector2(0, -NEEDLE_SIZE.y / 2.0), NEEDLE_SIZE, NAN, NEEDLE_LANE):
			_strike(_needle_hit)
	if _needle_time <= 0.0:
		_end_needle()


func _end_needle() -> void:
	_needle_time = 0.0
	_end_needle_node()


func _end_needle_node() -> void:
	if is_instance_valid(_needle_node):
		_needle_node.queue_free()
	_needle_node = null


func is_invulnerable() -> bool:
	return _needle_time > 0.0 or super()


func is_immovable() -> bool:
	return _needle_time > 0.0 or super()


func stun(duration: float, damage: int = 0, stun_damage_scale: float = 1.0) -> void:
	if _needle_time <= 0.0:
		super(duration, damage, stun_damage_scale)


func stagger(duration: float) -> void:
	if _needle_time <= 0.0:
		super(duration)


# ---------- 蛤蟆油炎彈(仙人) ----------

func oil_ready() -> bool:
	return _oil_time > 0.0 and _fire_time <= 0.0


func oil_burning() -> bool:
	return _fire_time > 0.0


func _start_oil() -> void:
	_face_opponent()
	_callout("蛤蟆油", Color(0.85, 0.75, 0.3), "powerup")
	_start_cast(OIL_CAST, OIL_RELEASE, _release_oil)


## 肩上的蛤蟆把油吐在前方的地上:油留在吐的那一刻自己站的那一條縱深上。
func _release_oil() -> void:
	_clear_oil()
	var near := global_position.x + facing * OIL_NEAR
	var far := near + facing * OIL_LENGTH
	_oil_from = minf(near, far)
	_oil_to = maxf(near, far)
	_oil_ground = ground_y
	_oil_time = OIL_WINDOW
	_fire_time = 0.0
	_show_oil("oil")
	Sfx.play("teleport")  # 只是借用這個音效當吐油的聲音


func _show_oil(animation: String) -> void:
	if is_instance_valid(_oil_node):
		_oil_node.queue_free()
	_oil_node = _sheet_prop(FX_DIR, animation, Vector2(_oil_to - _oil_from, 12 if animation == "oil" else 60),
			Color(0.5, 0.42, 0.12, 0.85) if animation == "oil" else Color(FIRE_COLOR, 0.8))
	# 油是貼在地上的一攤:畫在所有人腳下(影子 -3 的上面);火焰畫在最前面
	_oil_node.z_index = -2 if animation == "oil" else 2
	_oil_node.global_position = Vector2((_oil_from + _oil_to) / 2.0, _oil_ground)
	var sprite := _oil_node.get_node_or_null("Sprite") as AnimatedSprite2D
	if sprite != null:
		sprite.scale.x *= (_oil_to - _oil_from) / (OIL_ART * sprite.scale.y)


func _start_ignite() -> void:
	_face_opponent()
	_callout("炎遁・蛤蟆油炎彈", FIRE_COLOR, "fireball")
	_start_cast(IGNITE_CAST, IGNITE_RELEASE, _ignite_oil)


## 吐火把地上的油點著。人已經走到別的地方(別條縱深)也點得著:火球會飛到油那裡。
func _ignite_oil() -> void:
	if _oil_time <= 0.0:
		return
	var breath := _sheet_prop(SASUKE_FX, "fireball", Vector2(60, 60), FIRE_COLOR)
	breath.scale = Vector2(facing, 1.0) * 0.6
	breath.global_position = global_position + Vector2(facing * 56.0, -70.0)
	var lands := Vector2(clampf(global_position.x + facing * (OIL_NEAR + OIL_LENGTH * 0.4), _oil_from, _oil_to), _oil_ground - 24.0)
	var tween := breath.create_tween()
	tween.tween_property(breath, "global_position", lands, 0.18)
	tween.tween_callback(breath.queue_free)
	_oil_time = 0.0
	_fire_time = FIRE_TIME
	_fire_tick = 0.0
	_fire_touched = false
	_show_oil("oilfire")
	screen_shake.emit(6.0)


## 對手是不是踩在油(火)裡:左右在油的範圍內、縱深離油那一條線不超過 OIL_LANE、而且沒有跳得太高。
## 用的是油自己的縱深(_oil_ground),不是自來也現在站的地方。
func _foe_on_oil() -> bool:
	var foe := opponent
	if foe == null or foe.state == State.KO:
		return false
	return foe.global_position.x >= _oil_from - 24.0 and foe.global_position.x <= _oil_to + 24.0 \
			and foe.height() <= OIL_HEIGHT and lane_hits(foe, OIL_LANE, _oil_ground)


func _tick_oil(delta: float) -> void:
	if _oil_time > 0.0:
		# 還沒點著的油:踩到會緩速;時間到沒點火就乾掉
		_oil_time -= delta
		if _foe_on_oil() and opponent.on_ground():
			opponent.slow(0.4, OIL_SLOW)
		if _oil_time <= 0.0:
			_clear_oil()
		return
	if _fire_time <= 0.0:
		return
	_fire_time -= delta
	_fire_tick -= delta
	if _fire_tick <= 0.0:
		_fire_tick = FIRE_TICK
		# 對手留在場上的東西(分身之類)站在火裡也會被燒掉:不管本人在不在火裡,每一跳都掃一次
		if opponent != null:
			opponent.swept_by(Vector2((_oil_from + _oil_to) / 2.0, _oil_ground - 40.0), Vector2(_oil_to - _oil_from, 80.0), _oil_ground, OIL_LANE)
		if _foe_on_oil() and not opponent.is_invulnerable():
			if not _fire_touched:
				_fire_touched = true
				_strike(_flame_hit)
			opponent.scorch(BURN_TIME, BURN_PER_SECOND)
	if _fire_time <= 0.0:
		_clear_oil()


func _clear_oil() -> void:
	_oil_time = 0.0
	_fire_time = 0.0
	if is_instance_valid(_oil_node):
		if is_inside_tree():
			var node := _oil_node
			var tween := node.create_tween()
			tween.tween_property(node, "modulate:a", 0.0, 0.25)
			tween.tween_callback(node.queue_free)
		else:
			_oil_node.queue_free()
	_oil_node = null


# ---------- 仙法・超大玉螺旋丸(仙人) ----------

func big_active() -> bool:
	return _big != Big.NONE


func _start_big() -> void:
	_face_opponent()
	_big = Big.GATHER
	_big_time = 0.0
	_big_count = 0
	_callout("仙法・超大玉螺旋丸", SAGE_COLOR, "rasengan")
	_start_cast(10.0, INF, Callable(), "rasengan_charge")
	_free_ball()
	_ball_node = _sheet_prop(NARUTO_FX, "rasengan_big", Vector2(60, 60), CHAKRA_COLOR)
	_ball_node.scale = Vector2.ONE * 0.3


func _tick_big(delta: float) -> void:
	if _big == Big.NONE:
		return
	if state != State.CAST:
		_big = Big.NONE  # 被打斷
		return
	_big_time += delta
	if _big == Big.GATHER:
		if is_instance_valid(_ball_node):
			_ball_node.scale = Vector2.ONE * lerpf(0.3, 1.25, clampf(_big_time / BIG_GATHER, 0.0, 1.0))
		if _big_time >= BIG_GATHER:
			# 閃到對手背後:連縱深一起換到對手那一條(_move_behind_opponent 會 join_lane),所以走開躲不掉
			_big = Big.GRIND
			_big_time = 0.0
			if opponent != null:
				_vanish_effect(CHAKRA_COLOR)
				_move_behind_opponent(BIG_BEHIND)
				_appear_effect(CHAKRA_COLOR)
			_cast_anim = "rasengan_push"
			Sfx.play("rasengan_burst")
		return
	# 輾壓:每隔一小段時間判定一次,最後一下擊飛並撞破牆
	while _big_count <= BIG_TICKS and _big_time >= BIG_TICK * _big_count:
		var last := _big_count == BIG_TICKS
		_big_count += 1
		var center := global_position + Vector2(facing * 76.0, -BIG_SIZE.y / 2.0 + 20.0)
		_spawn_effect("blast", global_position + Vector2(facing * BIG_HAND.x, BIG_HAND.y), _bright(CHAKRA_COLOR, 1.3), 1.3 if last else 0.8)
		screen_shake.emit(20.0 if last else 6.0)
		if not _rect_hits_opponent(center, BIG_SIZE, NAN, BIG_LANE):
			continue
		if _strike(_big_final if last else _grind_hit):
			# 被打中的人到招式結束前都不能脫出
			opponent.lock_escape(BIG_TICK * (BIG_TICKS + 1 - _big_count) + BIG_ESCAPE_LOCK)
			if last:
				opponent.force_wall_break(self, facing)
	if _big_count > BIG_TICKS:
		_big = Big.NONE
		_cast_duration = _state_time + BIG_END


# ---------- 電腦操作 ----------

## 仙人能量集了一半以上就開始留氣(進仙人模式要 3 格);仙人模式裡,有些回合會把氣留給超大玉螺旋丸。
func ai_saving_energy() -> bool:
	if _sage:
		return ai_saves_this_round
	return not _sage_locked and _sage_energy >= SAGE_MAX * 0.5 and energy < SAGE_COST + NEEDLE_COST


## 仙人能量還沒滿、對手又打不到自己(離得遠、被打飛、倒地):按住大招集氣。
func ai_wants_gather() -> bool:
	if not _can_charge_sage() or not on_ground() or _ball_charging:
		return false
	if state == State.ATTACK:
		# 普攻最後一下把人打飛了:可以取消收招直接集氣
		return _combo_step == _ground_moves.size() - 1 and not _hit_targets.is_empty() and opponent != null \
				and opponent.state == State.LAUNCHED
	if not _sage_charging and state not in [State.IDLE, State.MOVE]:
		return false
	return _ai_opponent_cannot_interrupt(AI_GATHER_ROOM)


func ai_gathering() -> bool:
	return _sage_charging


## 正邊走邊凝聚螺旋丸:凝聚到這一次想要的程度、而且打得到對手了就放開;
## 對手貼上來了也馬上推出去。衝出去只走自己那一條縱深,所以還沒對齊對手就先不放
## (電腦凝聚的時候會順便走去對齊;一直對不上的話按滿 3 秒會自己推出去)。
func ai_charging() -> bool:
	return _ball_charging


func ai_charge_done() -> bool:
	if opponent == null:
		return true
	if not lane_hits(opponent):
		return false
	var distance := absf(opponent.global_position.x - global_position.x)
	if distance <= AI_BALL_CLOSE and not opponent.is_invulnerable():
		return true
	if opponent.is_invulnerable() or distance > ball_reach() - AI_BALL_MARGIN:
		return false  # 對手倒地、無敵,或還打不到:繼續凝聚
	return _ball_power() >= _ai_ball_target


func ai_charge_keeps_away() -> bool:
	if opponent == null or _ball_power() >= _ai_ball_target:
		return false
	return absf(opponent.global_position.x - global_position.x) < AI_BALL_KEEP


## 對手在點一下衝不到的地方:先按住,邊走邊凝聚。
func ai_skill_hold() -> float:
	if _sage or opponent == null:
		return 0.0
	return 0.3 if absf(opponent.global_position.x - global_position.x) > AI_BALL_TAP_RANGE else 0.0


func _ai_save_chance() -> float:
	return 0.25


## 地上有油還沒點:對手踩進去了就再按一次招式二點火;一直沒人踩,快乾掉之前也點
## (油只在它那一條縱深上,對手不在裡面的時候點了也燒不到人)。
func ai_followup_skill2() -> bool:
	return oil_ready() and (_foe_on_oil() or _oil_time <= AI_OIL_LAST)


## 對手的電腦:火在燒的時候告訴它火在哪一條縱深、多寬,它會往裡或往外走出去。
## (還沒點著的油不算:電腦不會預先繞開。)
func ai_hazards() -> Array[Dictionary]:
	var hazards: Array[Dictionary] = []
	if _fire_time > 0.0:
		hazards.append({"x": (_oil_from + _oil_to) / 2.0, "half_width": (_oil_to - _oil_from) / 2.0, "time": _fire_time,
				"ground": _oil_ground, "reach": OIL_LANE})
	return hazards


## 招式在縱深上打得到多遠。螺旋丸:要按住凝聚的距離可以邊走邊對齊,從哪一條縱深開始都行;
## 點一下就衝的距離要先對齊。大玉螺旋丸砸下來的範圍寬一點。
func ai_skill_lane() -> float:
	if _sage:
		return DUNK_LANE
	return INF if ai_skill_hold() > 0.0 else LANE_REACH


## 毛蝟的尖刺比拳腳寬一點;蛤蟆油吐在自己這一條縱深上,點火則站在哪裡都行。
func ai_skill2_lane() -> float:
	if not _sage:
		return NEEDLE_LANE
	return INF if oil_ready() else OIL_LANE


## 進仙人模式不用打到人;超大玉螺旋丸會閃到對手背後,不管他站在哪一條縱深。
func ai_super_lane() -> float:
	return INF


## 螺旋丸要衝得到人才放;大玉螺旋丸是跳起來往前砸。
func ai_skill_range() -> float:
	if ai_saving_energy() or energy < BALL_COST:
		return 0.0
	if _sage:
		return 0.0 if _dunking else 300.0
	return AI_BALL_RANGE if _ball_cooldown <= 0.0 and not _ball_charging else 0.0


## 毛蝟:對手貼身出招的時候包起來讓他打不到;蛤蟆油:地上有油就點火(時機見 ai_followup_skill2),沒有就吐。
func ai_skill2_ready() -> bool:
	if _sage:
		return ai_followup_skill2() or (_oil_time <= 0.0 and _fire_time <= 0.0 and energy >= OIL_COST)
	return not ai_saving_energy() and _needle_time <= 0.0 and energy >= NEEDLE_COST and opponent != null \
			and opponent.state == State.ATTACK


func ai_skill2_range() -> float:
	return OIL_NEAR + OIL_LENGTH if _sage else 150.0


## 仙人能量滿了、氣也夠就進仙人模式;仙人模式裡氣夠就放超大玉螺旋丸。
func ai_wants_super() -> bool:
	if energy < super_cost() or opponent == null:
		return false
	return not _sage or absf(opponent.global_position.x - global_position.x) <= 700.0


func ai_super_is_safe() -> bool:
	return _ai_opponent_cannot_interrupt(300.0)


func ai_energy_reserve() -> int:
	return BALL_COST

# ---------- 開場演出 ----------

## 開場:白煙裡登場,擺出歌舞伎的架式報上名號。
func intro_length() -> float:
	return 2.0


func _intro_step(_time: float) -> void:
	if _intro_at(0.0):
		_intro_hide(true)
	if _intro_at(0.15):
		var smoke := _spawn_sheet_effect("res://assets/naruto_fx", "poof", global_position)
		if smoke != null:
			smoke.scale *= 1.5
		Sfx.play("poof")
		_intro_hide(false)
		scripted_pose("seal")
	if _intro_at(0.6):
		scripted_pose("raise")
		_spawn_effect("landing", global_position)
		Sfx.play("land")
		screen_shake.emit(8.0)
		_intro_line("妙木山蛤蟆仙人,自來也!", SAGE_COLOR)
	if _intro_at(1.6):
		scripted_pose("idle")
