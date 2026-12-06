class_name FrierenFighter
extends Fighter
## 以芙莉蓮為藍本的角色。魔力量龐大:氣量上限 10 格(在 frieren.tscn 設定 max_energy = 1000)。
## 沒有近身招式,普通攻擊和三招都是從法杖前的魔法陣放出去的魔法。
##
## 全自動防禦魔法(血條下方的一排魔法陣):開場 3 個,每 12 秒自動補 1 個,最多 8 個,整場對戰延續
##   (每回合開始至少有 3 個)。被打中時自動用掉一個,把那一下完全擋掉:不扣血、不硬直、動作不中斷。
##
## 場地有縱深:魔法都只往左右放,打的是自己站的那一條線(縱深差在 LANE_REACH 以內才打得到)。
##
##   普通攻擊(按兩下):在身前畫出小魔法陣,0.3 秒後射出 4 顆魔力彈;接著一道光束連續命中後把人擊飛。
##     魔力彈沿著射出去那一刻的縱深直直飛,往裡或往外走開就躲得掉。
##   連續光束魔法(skill,1 到 5 格):短暫蓄力後射出一道光束;按住不放就一道接一道射,每一道 1 格氣,最多 5 道。
##   魔力解放(skill2,不耗氣,冷卻 25 秒):恢復 5 格氣,進入魔力增幅:下一個招式(含大招)傷害 +30%。
##   古代精靈魔法・元素轟炸(super,6 格):飄上半空,凝聚火、水、雷、風並在天上展開巨大的魔法陣;
##     3 秒後對地面轟炸 8 秒。每一發都是地上的一圈(有左右的寬度,也有縱深的範圍),瞄準的是對手當下站的地方:
##     看地上的預告,往左右或往裡往外走開就躲得掉;整個場地的縱深都落得到。
##     凝聚的 3 秒可以被打斷(魔法陣擋不下的那一下),轟炸開始後到結束她都在半空中、無敵、不能做別的事。
##
## 飛行魔法(跳起來之後在空中再按一次跳躍):自己升到固定的高度飄著;左右 = 左右飛,上下 = 和在地上一樣走縱深。
##   飛行中每 3 秒耗 1 格氣,氣用完、再按一次跳躍就解除;被擊飛、定身也會掉下來。
##   飛行中可以邊飛邊出招:普通攻擊與連續光束魔法都改成瞄準對手當下的高低位置(縱深還是要自己對齊);
##   魔力解放照常可用;大招、通用大招不能用。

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
# 飛行魔法
const FLY_DRAIN := 100.0 / 3.0          # 每秒耗多少氣(每 3 秒 1 格)
const FLY_MIN := 34                     # 氣至少要有這麼多才飛得起來(大約撐 1 秒)
const FLY_SPEED := 380.0                # 左右飛的速度(和夏油傑的魟魚一樣)
const FLY_CLIMB := 340.0                # 升到(或降到)飛行高度的速度
const FLY_HEIGHT := 150.0               # 飛行的高度(離地):地面的普通招式打不到,跳起來打得到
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
const STRIKE_SPREAD := 400.0            # 亂落的那幾發離對手最遠多遠(左右)
const STRIKE_LANE_SPREAD := 60.0        # 亂落的那幾發在縱深上離對手最遠多遠
const STRIKE_MERCY := 0.7               # 打中一發之後,這麼久之內其他幾發打不到他(被轟到半空的人不會一路被追打到落地)
const MARK_ART := Vector2(160.0, 36.0)  # 預告的圖上那一圈有多大(畫面像素):照每一發的範圍拉寬、拉高
const AI_POINT_BLANK := 170.0           # 電腦:對手比這個距離還近就算貼身
const AI_REST := 1.0                    # 電腦:打完一套普攻之後歇多久
const AI_FLY_ENERGY := 500              # 電腦:氣有這麼多才考慮飛
const AI_FLY_LAND := 150                # 電腦:氣剩這麼少就降落
const AI_FLY_NEAR := 260.0              # 電腦:對手逼到這麼近就飛起來
const AI_FLY_REST := 14.0               # 電腦:降落之後隔多久才會再飛
const AI_FLY_TIME := 6.0                # 電腦:一次最多飛這麼久(沒有防禦之後,一直飄在天上瞄準著打的電腦太難對付)
## 四種元素:火的範圍最大、落雷最窄但預告最短。順序就是輪流落下的順序。
## width 是左右的寬度;depth 是縱深上打得到多遠(離這一發落下的那條線):地上的預告就畫成這麼大的一圈。
const ELEMENTS: Array[Dictionary] = [
	{"id": "fire", "color": Color(1.0, 0.56, 0.24), "warn": 0.62, "width": 190.0, "depth": 52.0, "sound": "fireball"},
	{"id": "water", "color": Color(0.36, 0.72, 1.0), "warn": 0.55, "width": 140.0, "depth": 42.0, "sound": "teleport"},
	{"id": "thunder", "color": Color(1.0, 0.9, 0.35), "warn": 0.42, "width": 110.0, "depth": 34.0, "sound": "thunder"},
	{"id": "wind", "color": Color(0.5, 0.95, 0.66), "warn": 0.55, "width": 160.0, "depth": 46.0, "sound": "swing"},
]

enum Bomb { NONE, CHARGE, RAIN }


## 飛出去的一顆魔力彈。
class Bolt:
	var node: Node2D
	var velocity := Vector2.ZERO
	var left := 0.0          # 還能飛多遠
	var ground := 0.0        # 它飛在哪一條縱深上(射出去那一刻她腳下的地面)
	var move: AttackData


## 元素轟炸的一發:先在地上預告,時間到了才落下。
class Strike:
	var x := 0.0
	var ground := 0.0        # 落在哪一條縱深上(地面的 y)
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
var _foe_ground := 0.0           # 轟炸中:對手上一格站在哪一條縱深
var _foe_lane_speed := 0.0       # 轟炸中:對手正在往裡(負)或往外(正)走多快(走縱深不會反映在 velocity 上,要自己量)
var _strikes: Array[Strike] = []
var _strike_hit: AttackData
var _strike_hit_amp: AttackData
var _sky_node: Node2D
var _motes: Array[ColorRect] = []

var _story_flight := true        # 故事模式:這一場會不會用飛行魔法(見 apply_story)
var _flying := false
var _fly_drain := 0.0            # 還沒扣掉的零頭(氣量是整數)
var _fly_time := 0.0             # 這一次飛了多久(電腦操作用:飛夠久就降落)
var _fly_node: Node2D            # 腳下的魔法陣
var _ray_dir := Vector2.RIGHT    # 普攻的光束這一次往哪裡射
var _beam_fx: Array[Node2D] = [] # 還亮著的光束(飛行中要跟著人走)

var _ai_rest := 0.0              # 電腦操作:打完一套普攻之後歇一下再出手
var _ai_fly_rest := 0.0          # 電腦操作:降落之後隔一陣子才再飛
var _status_label: Label


func _ready() -> void:
	super()
	_preload_sheet(FX_DIR)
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
	# 硬直比兩道光束的間隔短:挨了一道的人來得及往裡或往外走出這條線、躲下一道(不是打中第一道就整串吃到底)。
	# 以前留的是「來得及擋」的 0.06 秒;用走的要走出 LANE_REACH(加上命中的定格),所以留 0.22 秒
	_beam_hit = AttackData.make(BEAM_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(120, 0), BEAM_GAP - 0.22, false, 0.0)
	_beam_hit.builds_energy = false
	_beam_last_hit = AttackData.make(BEAM_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(620, -460), 0.0, true, 0.0)
	_beam_last_hit.builds_energy = false
	_beam_hit_amp = _boosted(_beam_hit)
	_beam_last_hit_amp = _boosted(_beam_last_hit)
	_strike_hit = AttackData.make(STRIKE_DAMAGE, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ZERO, Vector2(220, -540), 0.0, true, 0.0)
	_strike_hit.builds_energy = false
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
	_beam_fx.clear()
	_beaming = false
	_end_bomb(false)
	_end_flight()
	_ai_fly_rest = 0.0


func _physics_process(delta: float) -> void:
	# 飛行中挨打、脫出:人還留在半空,不會往下掉(先把這一格的重力抵掉)
	if _flying and state in [State.HITSTUN, State.BURST] and _hitstop <= 0.0:
		velocity.y = -GRAVITY * delta
	super(delta)
	if input_enabled:
		_release_cooldown = maxf(_release_cooldown - delta, 0.0)
	_ai_rest = AI_REST if state == State.ATTACK else maxf(_ai_rest - delta, 0.0)
	_tick_wards(delta)
	_tick_chain()
	_tick_bolts(delta)
	_tick_beams(delta)
	_tick_bomb(delta)
	_tick_flight(delta)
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


## 這一下由防禦魔法擋掉了沒。本來就打不到她的時候(無敵中)不用魔法陣。
## (縱深差太多、根本沒打中的攻擊不會走到這裡:打不打得到是出手的那一方先判斷的。)
func _ward_blocks(attacker: Fighter) -> bool:
	if puppet_of != null or _wards <= 0 or is_invulnerable():
		return false
	var side := int(signf(attacker.global_position.x - global_position.x)) if attacker != null else -facing
	if side == 0:
		side = -attacker.facing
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
	if _ward_blocks(attacker):
		return
	var was_flying := _flying and state != State.LAUNCHED
	super(move, attacker)
	# 飛行中挨了不會擊飛的一下:只是硬直,人還留在半空(和夏油傑騎魟魚一樣)。會擊飛的招式、連段打滿照樣把她打下來
	if was_flying and state == State.LAUNCHED and not move.launches and not _launch_protected and health > 0:
		var away := int(signf(global_position.x - attacker.global_position.x))
		velocity = Vector2((away if away != 0 else attacker.facing) * move.knockback.x, 0.0)
		_stun_time = move.hitstun
		_set_state(State.HITSTUN, true)


## 定身類的招式(例如無量空處)也算一次攻擊:有魔法陣就擋掉。轟炸中(無敵)完全不受影響。
func stun(duration: float, damage: int = 0, stun_damage_scale: float = 1.0) -> void:
	if _bomb == Bomb.RAIN:
		return
	if state not in [State.KO, State.BURST, State.SCRIPTED] and _ward_blocks(opponent):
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
	# 魔力解放冷卻中按了沒有反應(每一招都有自己的按鍵,不會被當成別的招式)
	if _skill2_pressed() and (_release_cooldown <= 0.0 or puppet_of != null):
		_start_release()
		return true
	if _skill1_pressed():
		if not _beaming and _spend_energy(BEAM_COST):
			_start_beams()
			return true
	return false


## 正在放、飛行中都放不出大招。
func super_cost() -> int:
	return BOMB_COST if _bomb == Bomb.NONE and not _flying else max_energy + 1


## 飛行中不能用通用大招。
func _special_pressed() -> bool:
	return not _flying and super()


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

## 魔法從哪個高度放出去(法杖的高度)。
func _cast_base() -> Vector2:
	return global_position + Vector2(0, CAST_POINT.y)


## 對手的胸口換算到自己這一條縱深上的位置:左右和離地的高度照他的,縱深當成和自己一樣。
## 瞄準只管左右和高低;魔法還是只打自己這一條線,縱深要自己(用上下)對齊。
func _foe_chest() -> Vector2:
	return Vector2(opponent.global_position.x, ground_y - opponent.height()) + CHEST


## 現在往哪個方向放魔法:平常是正前方;飛行中瞄準對手當下的位置(左右與高低)。
func _aim() -> Vector2:
	if _flying and opponent != null:
		var to := _foe_chest() - _cast_base()
		if to.length() > 1.0:
			return to.normalized()
	return Vector2(facing, 0)


func _cast_point() -> Vector2:
	return _cast_base() + _aim() * CAST_POINT.x


## 朝右的圖要轉幾度才會指向 dir。往左的時候圖另外左右翻過來(見 _point_node),所以角度照反方向算。
func _tilt(dir: Vector2) -> float:
	return dir.angle() if dir.x >= 0.0 else (-dir).angle()


## 把一張朝右的圖指向 dir:往左就整個左右翻過來,再照方向傾斜。
func _point_node(node: Node2D, dir: Vector2, length_scale: float = 1.0) -> void:
	node.scale = Vector2(length_scale if dir.x >= 0.0 else -length_scale, 1.0)
	node.rotation = _tilt(dir)


## 在法杖前面畫出魔法陣(由小變大)。已經有了就不重畫。
func _show_circle() -> void:
	if is_instance_valid(_circle_node):
		return
	_circle_node = _sheet_prop(FX_DIR, "circle", Vector2(18, 100), Color(MANA_COLOR, 0.7))
	_circle_node.z_index = 2
	_circle_node.global_position = _cast_point()
	_circle_node.rotation = _tilt(_aim())
	_circle_node.scale = Vector2.ONE * 0.2
	var tween := _circle_node.create_tween()
	tween.tween_property(_circle_node, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT)


## 魔法陣跟著人、對著瞄準的方向,用不到了就收掉(普通攻擊與連續光束魔法期間才有)。
## 飛行中還亮著的光束也跟著人走。
func _tick_circle() -> void:
	for index in range(_beam_fx.size() - 1, -1, -1):
		if not is_instance_valid(_beam_fx[index]):
			_beam_fx.remove_at(index)  # 已經淡掉收走了
		elif _flying:
			_beam_fx[index].global_position = _cast_base() + (_beam_fx[index].get_meta("dir") as Vector2) * CAST_POINT.x
	if not is_instance_valid(_circle_node):
		return
	var needed := _beaming or (state == State.ATTACK and (_move == _volley_move or _move == _ray_move))
	if not needed:
		_free_circle()
		return
	_circle_node.global_position = _cast_point()
	_circle_node.rotation = _tilt(_aim())


func _free_circle() -> void:
	if is_instance_valid(_circle_node):
		_circle_node.queue_free()
	_circle_node = null


## 從魔法陣往 dir 射出去的一道光束的樣子(判定另外算):亮一下就淡掉。往下射的只畫到地面為止。
func _flash_beam(animation: String, length: float, hold: float, dir: Vector2) -> void:
	var from := _cast_base() + dir * CAST_POINT.x
	if dir.y > 0.01:
		var to_floor := maxf((ground_y + 6.0 - from.y) / dir.y, 20.0)
		if to_floor < length:
			length = to_floor
			_spawn_effect("spark", from + dir * length, _bright(MANA_COLOR, 1.3), 1.2)
	var beam := _sheet_prop(FX_DIR, animation, Vector2(BEAM_ART * 3.0, 20), MANA_COLOR)
	beam.z_index = 2
	beam.global_position = from
	_point_node(beam, dir, length / (BEAM_ART * 3.0))
	beam.set_meta("dir", dir)
	_beam_fx.append(beam)
	var tween := beam.create_tween()
	tween.tween_interval(hold)
	tween.tween_property(beam, "modulate:a", 0.0, 0.1)
	tween.tween_callback(beam.queue_free)


## 光束的判定:從身前往 dir 一路到 length 那麼遠的一長條。光束是從她手上射出去的,
## 所以打的是她當下站的那一條縱深(_rect_hits_opponent 預設的),對手的縱深差太多就打不到。
func _beam_reaches(length: float, height: float, dir: Vector2) -> bool:
	var from := VOLLEY_FROM
	var far := CAST_POINT.x + length
	if is_zero_approx(dir.y):
		var center := _cast_base() + Vector2(signf(dir.x) * (from + (far - from) / 2.0), 0.0)
		return _rect_hits_opponent(center, Vector2(far - from, height))
	# 斜的:沿著光束一小段一小段地量(每一段都要量完,場上被掃到的東西才算得到)
	var hit := false
	var along := from
	while along <= far:
		if _rect_hits_opponent(_cast_base() + dir * along, Vector2(height, height)):
			hit = true
		along += height / 2.0
	return hit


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
		# 每一顆都朝出手那一刻瞄準的方向飛;幾顆在魔法陣上錯開一點
		var aim := _aim()
		var across := Vector2(-aim.y, aim.x) * (1.0 if aim.x >= 0.0 else -1.0)
		var from := _cast_base() + aim * VOLLEY_FROM + across * VOLLEY_HEIGHTS[_volley_fired]
		_spawn_bolt(from, aim, _bolt_move)
		Sfx.play("kunai")
		_volley_fired += 1


func _spawn_bolt(from: Vector2, heading: Vector2, move: AttackData) -> void:
	var bolt := Bolt.new()
	bolt.node = _sheet_prop(FX_DIR, "bolt", Vector2(30, 14), MANA_COLOR)
	bolt.node.global_position = from
	_point_node(bolt.node, heading)  # 圖是朝右的
	bolt.velocity = heading * VOLLEY_SPEED
	bolt.left = VOLLEY_REACH
	bolt.ground = ground_y  # 之後就留在這一條縱深上飛,她走開了也不會跟著跑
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
		if bolt.velocity.y > 0.0 and at.y > bolt.ground + 6.0:
			# 從空中往下射的:打到(它那一條縱深的)地面就散掉
			_spawn_effect("spark", at, _bright(MANA_COLOR, 1.3), 0.6)
			_remove_bolt(bolt, false)
			continue
		if _rect_hits_opponent(at, BOLT_SIZE, bolt.ground):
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
			_ray_dir = _aim()  # 方向在射出去的那一刻定下來
			_flash_beam("beam", RAY_LENGTH, RAY_TICK * RAY_TICKS + 0.06, _ray_dir)
			Sfx.play("special")
		_ray_count += 1
		if _beam_reaches(RAY_LENGTH, RAY_HEIGHT, _ray_dir) and _land(_ray_final_hit if last else _ray_hit):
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
	var dir := _aim()  # 每一道都在射出去的那一刻瞄準
	_flash_beam("beam_big", BEAM_LENGTH, 0.14, dir)
	Sfx.play("cannon_fire")
	screen_shake.emit(7.0 if _beam_amp else 5.0)
	if not _beam_reaches(BEAM_LENGTH, BEAM_HEIGHT, dir):
		return
	var move := _beam_last_hit if last else _beam_hit
	if _beam_amp:
		move = _beam_last_hit_amp if last else _beam_hit_amp
	_land(move)


# ---------- 飛行魔法 ----------

func flying() -> bool:
	return _flying


func _can_fly() -> bool:
	return puppet_of == null and _story_flight and not _flying and _bomb == Bomb.NONE and energy >= FLY_MIN


## 故事模式:{"flight": false} 是這一場不用飛行魔法(主角只有拳腳、打不到天上的時候)。
func apply_story(setup: Dictionary) -> void:
	super(setup)
	_story_flight = bool(setup.get("flight", true))


func _start_flight() -> void:
	_flying = true
	_fly_drain = 0.0
	_fly_time = 0.0
	velocity = Vector2.ZERO
	_buffer.clear()  # 起飛的這一下跳躍用掉了:不會馬上又被當成「再按一次解除」
	_callout("飛行魔法", MANA_COLOR, "teleport")
	_free_fly_node()
	# 腳下一圈平放的魔法陣
	_fly_node = _sheet_prop(FX_DIR, "circle", Vector2(18, 100), Color(MANA_COLOR, 0.6))
	_fly_node.z_index = -1
	_fly_node.rotation = PI / 2.0
	_fly_node.scale = Vector2.ONE * 0.6
	_fly_node.modulate.a = 0.8
	_fly_node.global_position = global_position + Vector2(0, 6)


## 解除飛行:腳下的魔法陣留在原地淡掉,人自己落下去。
func _end_flight() -> void:
	if _flying:
		_ai_fly_rest = AI_FLY_REST
	_flying = false
	if is_instance_valid(_fly_node) and is_inside_tree():
		var circle := _fly_node
		_fly_node = null
		var tween := circle.create_tween()
		tween.tween_property(circle, "modulate:a", 0.0, 0.25)
		tween.tween_callback(circle.queue_free)
	else:
		_free_fly_node()


func _free_fly_node() -> void:
	if is_instance_valid(_fly_node):
		_fly_node.queue_free()
	_fly_node = null


## 飛行中:持續耗氣;氣用完、落到地面、被擊飛或定身就解除。出招、施法中再按一次跳躍也能解除
## (沒有在出招的時候由 _tick_fly 處理)。
func _tick_flight(delta: float) -> void:
	_ai_fly_rest = maxf(_ai_fly_rest - delta, 0.0)
	if not _flying:
		return
	if _hitstop > 0.0:
		return
	_fly_time += delta
	if input_enabled:
		_fly_drain += FLY_DRAIN * delta
		var whole := int(_fly_drain)
		if whole > 0:
			_fly_drain -= whole
			_set_energy(energy - whole)
	var cancelled := state in [State.ATTACK, State.CAST] and _pressed("jump")
	if cancelled:
		_buffer.erase("jump")
	if cancelled or energy <= 0 or (on_ground() and velocity.y >= 0.0) or _bomb != Bomb.NONE \
			or state in [State.LAUNCHED, State.DOWN, State.KO, State.STUNNED, State.SCRIPTED, State.GETUP]:
		_end_flight()
		return
	if is_instance_valid(_fly_node):
		_fly_node.global_position = global_position + Vector2(0, 6)


func _tick_ground() -> void:
	if _flying:
		_tick_fly()
	else:
		super()


## 跳起來之後在空中再按一次跳躍:飛起來。
func _tick_air() -> void:
	if _flying:
		_tick_fly()
	elif _pressed("jump") and not on_ground() and _can_fly():
		_start_flight()
	else:
		super()


## 飛行中的移動:左右 = 左右飛;上下和在地上一樣是走縱深(往裡、往外),不是升降。
## 高度是自動的:自己升(或降)到 FLY_HEIGHT 就停在那裡。
func _fly_move() -> void:
	var move := _move_input()
	# 這一格剛好補到飛行高度為止(往上是負的),不會超過
	var climb := clampf((height() - FLY_HEIGHT) / _tick_delta, -FLY_CLIMB, FLY_CLIMB)
	velocity = Vector2(move.x * FLY_SPEED * _slow_factor(), climb)
	lane_step(move.y * lane_speed() * _slow_factor() * _tick_delta)


## 飛行中沒有在出招的時候:移動、出招(普通攻擊、招式一、招式二),再按一次跳躍解除飛行。
## (起飛的那一下跳躍在 _start_flight 就從按鍵緩衝清掉了,所以要「再」按一次才會解除。)
func _tick_fly() -> void:
	_face_opponent()
	_fly_move()
	if _pressed("jump"):
		_buffer.clear()
		_end_flight()
		_set_state(State.JUMP)
		return
	if _try_energy_actions():
		return
	if _pressed("attack"):
		_start_attack(_ground_moves[0], 0)
		return
	if state != State.JUMP:
		_set_state(State.JUMP)


## 飛行中出招、施法:人照樣可以移動(邊飛邊射)。
func _tick_attack(delta: float) -> void:
	super(delta)
	if _flying:
		_face_opponent()
		_fly_move()


func _tick_cast(delta: float) -> void:
	super(delta)
	if _flying:
		_face_opponent()
		_fly_move()


## 飛行中沒有在出招的時候都是同一個飄在半空的姿勢。
func _resolve_animation(animation: String) -> String:
	if _flying and animation in ["idle", "walk", "jump"]:
		animation = "float"
	return super(animation)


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
	_bomb_from = Vector2(global_position.x, ground_y)  # 從自己腳下的地面飄起來,整段大招都留在這一條縱深上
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
			_foe_ground = opponent.ground_y if opponent != null else ground_y
			_foe_lane_speed = 0.0
			_free_motes()
			_callout("元素轟炸", ELEMENTS[0].color, "kirin_charge")
			screen_shake.emit(14.0)
		return
	# 轟炸:每隔一小段時間在地上預告一發,預告的時間到了就落下
	if opponent == null or opponent.state == State.KO:
		_end_bomb(true)
		return
	# 對手在縱深上走多快(瞄準的那幾發要往他走的方向多抓一點;瞬間換線的不算)
	_foe_lane_speed = clampf((opponent.ground_y - _foe_ground) / maxf(delta, 0.001), -LANE_SPEED * 1.5, LANE_SPEED * 1.5)
	_foe_ground = opponent.ground_y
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
## 每一發落在哪一條縱深,在排的這一刻就定下來:瞄準的落在對手當下站的那一條線上
## (他正在往裡或往外走的話,和左右一樣往那個方向多抓一點),亂落的在他附近的縱深隨機挑。
## 之後他往左右、或往裡往外走出那一圈就躲得掉。
func _add_strike() -> void:
	var strike := Strike.new()
	strike.element = _strike_index % ELEMENTS.size()
	var element: Dictionary = ELEMENTS[strike.element]
	strike.time = element.warn
	var foe_x := opponent.global_position.x
	strike.ground = opponent.ground_y
	if _strike_index % 2 == 0:
		var lead: float = element.warn * GameState.rng.randf_range(0.0, 1.0)
		strike.x = foe_x + opponent.velocity.x * lead
		strike.ground += _foe_lane_speed * lead
	else:
		strike.x = foe_x + GameState.rng.randf_range(-STRIKE_SPREAD, STRIKE_SPREAD)
		strike.ground += GameState.rng.randf_range(-STRIKE_LANE_SPREAD, STRIKE_LANE_SPREAD)
	if arena_min_x > -INF and arena_max_x < INF:
		strike.x = clampf(strike.x, arena_min_x, arena_max_x)
	strike.ground = clampf(strike.ground, LANE_TOP, LANE_BOTTOM)
	_strike_index += 1
	var depth: float = element.depth
	strike.mark = _sheet_prop(FX_DIR, "mark", MARK_ART, Color(element.color, 0.6))
	strike.mark.z_index = -2  # 畫在地上:在地面的圖和影子上面、所有人的腳下
	strike.mark.global_position = Vector2(strike.x, strike.ground)
	strike.mark.modulate = _bright(element.color, 1.3)
	# 地上的那一圈照實際打得到的範圍畫:左右是 width,上下(縱深)是 depth 的兩倍
	strike.mark.scale = Vector2(float(element.width) / MARK_ART.x, depth * 2.0 / MARK_ART.y)
	_strikes.append(strike)


func _tick_strikes(delta: float) -> void:
	_strike_mercy = maxf(_strike_mercy - delta, 0.0)
	for strike: Strike in _strikes.duplicate():
		strike.time -= delta
		var element: Dictionary = ELEMENTS[strike.element]
		var ground := Vector2(strike.x, strike.ground)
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
		# 判定在這一發自己的縱深上:離那條線 depth 以內的人才會中
		if _strike_mercy <= 0.0 and _rect_hits_opponent(ground + Vector2(0, -STRIKE_REACH / 2.0), Vector2(element.width, STRIKE_REACH),
				strike.ground, element.depth):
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


## 給電腦對手的提示:地上預告中的每一發(左右走開,或往裡往外走出那一圈),
## 以及正要射過去的魔力彈、光束(一整條射線,左右躲不掉:要往裡或往外走出她那一條縱深)。
## 每一項都帶 ground / reach:不在那條線上的人不用閃。
func ai_hazards() -> Array[Dictionary]:
	var hazards: Array[Dictionary] = []
	for strike: Strike in _strikes:
		var element: Dictionary = ELEMENTS[strike.element]
		hazards.append({"x": strike.x, "half_width": float(element.width) / 2.0, "time": maxf(strike.time, 0.0),
				"ground": strike.ground, "reach": float(element.depth)})
	var reach := 0.0
	var time := 0.0
	var lane := ground_y  # 光束、還沒射出去的魔力彈都打她現在站的這一條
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
		lane = _bolts[0].ground  # 已經飛出去的:留在射出去那一刻的縱深上
	if reach > 0.0 and _flying and opponent != null:
		# 飛行中是瞄準著打的:對手(在她這一條線上)站在哪裡,射線就到哪裡;左右、跳都躲不掉,只能走出這條線
		if (_foe_chest() - _cast_base()).length() <= CAST_POINT.x + reach:
			hazards.append({"x": opponent.global_position.x, "half_width": 60.0, "time": time, "block": true, "aimed": true,
					"ground": lane, "reach": LANE_REACH})
	elif reach > 0.0:
		# 貼在她身邊的人不算在內:這個距離與其閃開,不如趁她施法的空檔打她
		var near := AI_POINT_BLANK
		var far := CAST_POINT.x + reach
		hazards.append({"x": global_position.x + facing * (near + far) / 2.0, "half_width": (far - near) / 2.0 - 30.0, "time": time,
				"block": true, "ground": lane, "reach": LANE_REACH})
	return hazards


## 給電腦的提示:招式在縱深上打得到多遠。連續光束魔法只打自己這一條線(預設的 LANE_REACH);
## 魔力解放不用打到人;元素轟炸瞄準對手站的地方落下,整個場地的縱深都落得到。
func ai_skill2_lane() -> float:
	return INF


func ai_super_lane() -> float:
	return INF


# ---------- 電腦操作 ----------

## 決定存氣的回合:把氣留到 6 格放元素轟炸。
func ai_saving_energy() -> bool:
	return ai_saves_this_round and energy < BOMB_COST


func _ai_save_chance() -> float:
	return 0.35


## 普通攻擊是遠距離的:對手在魔力彈打得到的地方、差不多同一個高度、同一條縱深就出手。
func ai_wants_attack() -> bool:
	if opponent == null or opponent.is_invulnerable() or _ai_rest > 0.0 or not lane_hits(opponent):
		return false
	if _flying:
		# 飛行中是瞄準著打的:對手在魔力彈飛得到的距離就出手
		return state == State.JUMP and (_foe_chest() - _cast_base()).length() <= VOLLEY_REACH - 40.0
	if state not in [State.IDLE, State.MOVE]:
		return false
	var dx := absf(opponent.global_position.x - global_position.x)
	return dx >= AI_POINT_BLANK - 40.0 and dx <= VOLLEY_REACH - 60.0 and opponent.height() <= 70.0


## 魔法陣還沒畫好、蓄力中、收招中:貼身的對手可以直接打她。
## 飛行中:飛行的高度是固定的(FLY_HEIGHT),跳起來就打得到。
func ai_open() -> bool:
	if _flying:
		return true
	if state == State.ATTACK and (_move == _volley_move or _move == _ray_move):
		return _state_time < VOLLEY_AT - 0.08 or _state_time > _move.startup
	if state == State.CAST:
		return (_beaming and _beam_time < BEAM_CHARGE - 0.08) or (not _beaming and _bomb != Bomb.RAIN)
	return false


## 連續光束魔法:對手在光束打得到的地方就放。
func ai_skill_range() -> float:
	if ai_saving_energy() or _beaming or energy < BEAM_COST or opponent == null:
		return 0.0
	if _flying:
		return BEAM_LENGTH - 240.0  # 瞄準著打,對手跳起來也打得到;斜著射比較短
	return BEAM_LENGTH - 80.0 if opponent.height() <= 60.0 else 0.0


## 按住招式一多久:氣越多射越多道(魔力增幅中盡量多射),留一格氣應急。
func ai_skill_hold() -> float:
	@warning_ignore("integer_division")
	var shots := clampi(energy / BEAM_COST - 1, 1, BEAM_MAX if _amp else 3)
	return BEAM_CHARGE + BEAM_GAP * (shots - 1) + 0.1


## 魔力解放:冷卻好了、氣還裝得下,而且對手一時打不到自己就放。
func ai_followup_skill2() -> bool:
	if _release_cooldown > 0.0 or energy > max_energy - RELEASE_GAIN + 100 or state not in [State.IDLE, State.MOVE]:
		return false
	return _ai_opponent_cannot_interrupt(320.0)


func ai_skill2_ready() -> bool:
	return false


## 元素轟炸:決定存氣的回合氣夠就放;其他回合氣快滿了(9 格)才放,平常把氣拿去射光束。
## 還有兩個以上的魔法陣可以硬撐過凝聚的時間,不然要等對手打不到自己。
func ai_wants_super() -> bool:
	return energy >= super_cost() and _ai_super_due()


## 氣夠了、也到了該放元素轟炸的時候(不管現在放不放得出來:飛行中要先降落)。
func _ai_super_due() -> bool:
	if energy < BOMB_COST or opponent == null:
		return false
	return ai_saves_this_round or energy >= max_energy - 100


func ai_super_is_safe() -> bool:
	return _wards >= 2 or _ai_opponent_cannot_interrupt(420.0)


## 飛行魔法:氣夠多、對手逼近的時候飛起來拉開距離(已經跳在半空就再按一次跳躍)。存氣、等著放大招的時候不飛。
func ai_flying() -> bool:
	return _flying


func ai_wants_fly() -> bool:
	if _ai_fly_rest > 0.0 or not _can_fly() or energy < AI_FLY_ENERGY or ai_saves_this_round or ai_wants_super():
		return false
	if opponent == null or opponent.is_invulnerable():
		return false
	if state == State.JUMP:
		return not on_ground()
	return state in [State.IDLE, State.MOVE] and absf(opponent.global_position.x - global_position.x) < AI_FLY_NEAR


## 氣快用完、飛得夠久了、對手倒了,或該落地放大招了:解除飛行(電腦會再按一次跳躍)。
## (飛行中 super_cost 是放不出來的價錢,所以這裡不能問 ai_wants_super。)
func ai_fly_done() -> bool:
	return energy < AI_FLY_LAND or _fly_time >= AI_FLY_TIME or opponent == null or opponent.state == State.KO or _ai_super_due()


# ---------- 顯示 ----------

func _update_status() -> void:
	if _bomb == Bomb.CHARGE:
		_status_label.text = "詠唱 %.1f" % maxf(BOMB_CHARGE - _bomb_time, 0.0)
	elif _bomb == Bomb.RAIN:
		_status_label.text = "元素轟炸 %d" % ceili(maxf(BOMB_TIME - _bomb_time, 0.0))
	elif _flying:
		_status_label.text = "飛行・魔力增幅" if _amp else "飛行"
	elif _amp:
		_status_label.text = "魔力增幅"
	else:
		_status_label.text = ""


func _update_visual() -> void:
	super()
	# 魔力增幅:整個人泛著淡紫色的光
	if _amp and _has_sprite and state != State.KO:
		_sprite.modulate = Color(1.12, 1.05, 1.4) * look_tint

# ---------- 開場演出 ----------

## 開場:從半空中飄下來,腳下亮起魔法陣,落地後舉起法杖。
func intro_length() -> float:
	return 1.9


func _intro_step(time: float) -> void:
	global_position = _intro_home + Vector2(0.0, -170.0 * (1.0 - smoothstep(0.0, 0.95, time)))
	if _intro_at(0.0):
		scripted_pose("float")
	if _intro_at(0.25):
		var circle := _sheet_prop(FX_DIR, "mark", Vector2(120, 10), Color(MANA_COLOR, 0.6))
		circle.global_position = _intro_home
		circle.modulate = _bright(MANA_COLOR)
		circle.z_index = -1
		_intro_keep(circle)
	if _intro_at(0.95):
		scripted_pose("chant")
		Sfx.play("land")
	if _intro_at(0.55):
		_intro_line("我是魔法使芙莉蓮", MANA_COLOR)
	if _intro_at(1.5):
		_intro_drop(0, 0.3)
	if _intro_at(1.6):
		scripted_pose("idle")
