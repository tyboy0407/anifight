class_name Fighter
extends CharacterBody2D
## 原型用格鬥角色:狀態機 + 攻擊框 / 受擊框。目前用色塊代替美術。

signal health_changed(current: int, maximum: int)
signal energy_changed(current: int, maximum: int)
signal defeated(fighter: Fighter)
## 自己「被」連段的狀況:hits 為連續受擊數,damage 為這段連段的累計傷害。歸零代表連段結束。
signal combo_changed(hits: int, damage: int)
## 要求畫面震動(重擊命中、摔在地上、撞到場邊)。strength 是震動的最大位移(像素)。
signal screen_shake(strength: float)
## 角色專屬的計量條變了(例如大蛇之力)。ratio 是 0 到 1;full 代表已經滿了、可以使用。
## 有計量條的角色覆寫 meter_info(),介面才會在血條下方畫出來。
signal meter_changed(ratio: float, full: bool)
## 被招式擊飛後撞上地圖最邊緣的牆。source 是把自己打飛的人,side 是哪一邊的牆(-1 左、1 右)。
## 對戰場景用它累計「破壁」(見 main.gd 與 wall_break.gd)。
signal wall_slammed(source: Fighter, side: int)

## SCRIPTED:演出中(破壁與追擊)。自己不會動、不會被打到,位置與姿勢都由演出的那一方指定。
# DASH、GUARD、TELEPORT 是以前的衝刺、防禦、幽步:這三個動作已經拿掉,不會再進入這些狀態(值留著,順序才不會變)。
enum State { IDLE, MOVE, JUMP, DASH, ATTACK, GUARD, HITSTUN, LAUNCHED, DOWN, GETUP, KO, TELEPORT, BURST, CAST, STUNNED, SCRIPTED }

# 氣量:一格 100,預設最多三格(實際上限看 max_energy)。
const MAX_ENERGY := 300
const START_ENERGY := 100
const SPECIAL_COST := 100
const SUPER_COST := 300
const ESCAPE_COST := 200
const ENERGY_PER_DAMAGE_DEALT := 0.3
const ENERGY_PER_DAMAGE_TAKEN := 0.2
const TELEPORT_OFFSET := 75.0
const BURST_TIME := 0.3
const BURST_RADIUS := 170.0
# 連段保護:每多一段傷害少 10%,最低 30%;到達上限的那一擊強制擊飛倒地。
const COMBO_DAMAGE_STEP := 0.1
const COMBO_DAMAGE_FLOOR := 0.3
const COMBO_HIT_LIMIT := 25
# 浮空中被普通招式打到時:往上彈的速度,以及水平擊退的縮小比例。
const AIR_HIT_POP := -300.0
const AIR_HIT_PUSH_SCALE := 0.3
## 普攻連段最後一擊的擊飛方向:打高、不打遠,走上去還來得及在空中接著打。
const CHAIN_LAUNCH := Vector2(250, -700)
## 耗氣招式用的連段編號:視為地面招式,但不能再接下一段。
const SPECIAL_STEP := 99
## 黑閃:傷害倍率與演出用的顏色(虎杖的被動、乙骨的「不准欺負我的朋友!」共用)。
const BLACK_FLASH_DAMAGE_SCALE := 2.0
const BLACK_FLASH_COLOR := Color(0.85, 0.08, 0.12)
## 電腦操作時,每回合有這個機率選擇存氣放超必殺(只對超必殺很貴的角色有意義)。
const AI_SAVE_CHANCE := 0.6
# 打擊手感
const HITSTOP_LIGHT := 0.05   # 命中的瞬間雙方定格多久:輕攻擊
const HITSTOP_HEAVY := 0.10   # 擊飛的重攻擊
const HITSTOP_GUARD := 0.04   # 打在屏障上(無下限、防禦魔法這類擋下攻擊的效果)
const HITSTOP_KO := 0.22      # 打倒對手的最後一擊
const HITSTOP_SHAKE := 3.0    # 定格期間,挨打的一方左右抖動的幅度(像素)
const INPUT_BUFFER := 0.12    # 按鍵提早這麼久按下也算數(收招、定格、落地前先按好)
const BUFFERED_ACTIONS: Array[String] = ["attack", "jump", "skill", "skill2", "special", "super", "escape", "swap"]
const EFFECTS_DIR := "res://assets/effects"
const EFFECTS_FX_DIR := "res://assets/effects_fx"
const EFFECTS_FX2_DIR := "res://assets/effects2_fx"  # 第一張排不下的特效;用名字找,不必管在哪一張
const SUMMONS_FX_DIR := "res://assets/summons_fx"  # 召喚物的點陣圖(式神、里香)
const TELEPORT_FX_COLOR := Color(0.75, 0.88, 1.0)   # 瞬身特效預設的顏色
# pixelfx 的光球與漩渦在圖上的直徑(像素):用來把圖縮放到招式指定的大小
const ORB_ART_DIAMETER := {"orb": 44.0, "void": 46.0}
const SPARK_COLOR := Color(1.0, 0.95, 0.7)
const GUARD_SPARK_COLOR := Color(0.7, 0.86, 1.0)
# 翻滾擊飛(AttackData.tumbles):落地後彈跳幾次,彈不起來就貼地翻滾,撞到場邊或停下來才倒地。
const TUMBLE_BOUNCES: Array[float] = [-400.0, -310.0, -220.0]  # 每次著地彈起的速度
const TUMBLE_BOUNCE_KEEP := 0.85       # 每次著地保留的水平速度比例
const TUMBLE_ROLL_FRICTION := 1500.0   # 貼地翻滾時的減速
const TUMBLE_STOP_SPEED := 140.0       # 慢到這個速度就停下來倒地
const TUMBLE_SPIN := 15.0              # 翻滾的旋轉速度(弧度 / 秒)
const TUMBLE_WALL_REBOUND := Vector2(170, -330)  # 撞到場邊後彈回來的速度
const TUMBLE_DUST_INTERVAL := 0.04     # 貼近地面時每隔多久揚起一次沙土
const TUMBLE_DUST_HEIGHT := 70.0       # 離地多高以內算貼近地面
const DUST_COLORS: Array[Color] = [Color(0.80, 0.68, 0.46), Color(0.62, 0.50, 0.33), Color(0.90, 0.82, 0.62)]
const DEBRIS_COLORS: Array[Color] = [Color(0.55, 0.55, 0.6), Color(0.38, 0.38, 0.43), Color(0.80, 0.68, 0.46)]

const MOVE_SPEED := 320.0
# 縱深:場地從側面看,但地面有前後的深度。每個人腳下的地面高度是 ground_y(越大越靠近鏡頭、畫面上越下面),
# 人的 global_position.y 是「地面 - 離地高度」,所以畫面上的位置已經含了縱深。
# 招式只分左右:雙方的縱深差在 LANE_REACH 以內才打得到(見 lane_hits、_check_hits、_rect_hits_opponent)。
const LANE_TOP := 470.0       # 場地最裡面(畫面上最上面)的地面
const LANE_BOTTOM := 600.0    # 最外面(最靠近鏡頭)的地面
const LANE_MID := 535.0       # 開場站的位置
const LANE_SPEED := 210.0     # 往裡、往外走的速度(移動速度是 MOVE_SPEED 的角色)
const LANE_REACH := 30.0      # 縱深差在這之內,招式才打得到
const JUMP_VELOCITY := -720.0
const GRAVITY := 2000.0
const DOWN_TIME := 0.7
const QUICK_GETUP_AFTER := 0.15
const GETUP_TIME := 0.25
const GROUND_FRICTION := 3000.0
const BODY_SIZE := Vector2(50, 110)
const LYING_SIZE := Vector2(110, 36)
const WALL_SLAM_SPEED := 150.0   # 被擊飛後往牆的方向至少要這麼快,碰到牆才算「撞牆」
const WALL_BOUNCE := 0.25        # 撞牆後往回彈的速度比例
const LACERATE_MAX := 5          # 「裂傷」最多疊幾層

@export var player_id: int = 1
@export var body_color: Color = Color(0.9, 0.35, 0.3)
@export var max_health: int = 2500
## 氣量上限(每格 100)。預設三格,個別角色可以在場景裡調整。
@export var max_energy: int = MAX_ENERGY
## 電腦操作時,這一回合要不要存氣放超必殺。每回合開始時隨機決定,
## 所以電腦有的回合會存氣開領域,有的回合有氣就用。
var ai_saves_this_round := false
## 角色素材資料夾(內含 sheet.png 與 sheet.json)。留空或沒有素材時以色塊顯示。
@export_dir var sprite_dir: String = ""

## 缺少某個動畫時改播的替代動畫。不在表內的名稱(角色專屬動作)會先試 "cast"。
const ANIM_FALLBACKS := {
	"walk": "idle", "jump": "idle", "dash": "walk", "teleport": "dash", "guard": "idle",
	"attack1": "idle", "attack2": "attack1", "attack3": "attack1", "air_attack": "attack1",
	"attack4": "attack2", "attack5": "attack3",
	"special": "attack3", "super": "special", "cast": "special", "burst": "cast",
	"hit": "idle", "stunned": "hit", "launched": "hit", "down": "launched", "ko": "down",
	"getup": "idle",
}

var opponent: Fighter
var state: State = State.IDLE
var facing: int = 1
## 腳下地面的 y(所在的縱深)。走上走下、被拉過去時用 lane_step / lane_toward / join_lane / set_lane 改,
## 不要直接改 global_position.y 來換縱深。
var ground_y: float = LANE_MID
var _grounded := true      # 腳踩在地上(見 on_ground)
var _tick_delta := 1.0 / 60.0
var _hit_base_y := 0.0     # 這一招攻擊框原本的高度(判定時會跟著對手的縱深上下移,見 _check_hits)
var _shadow: Polygon2D     # 腳下地面上的影子
var health: int = 0
var energy: int = 0
var input_enabled: bool = true
## 連線對戰時為 true:按鍵由對戰場景每一格用 set_pad() 指定,不讀引擎的輸入(見 _down)。
var pad_driven := false
var _pad := 0         # 這一格按著哪些鍵
var _pad_before := 0  # 上一格按著哪些鍵
## 整個人的染色(故事裡用同一套圖的另一個人);一般對戰是白色,也就是不染。
var look_tint := Color.WHITE
## 這個角色現在是不是由電腦操作(CpuController 會設定)。會隱身的角色用它決定要不要在玩家的畫面上真的消失。
var cpu_driven := false
## 「全場暫停」(升級系統這類讓時間停下來的招式):為 true 的時候對戰場景什麼都不推進,
## 只有每一格呼叫這個角色的 freeze_tick();角色自己把它設回 false,對戰就繼續。
var world_freeze := false
var _freeze_paused := false       # 全場暫停時有沒有把動畫停住
var _tag: Label                   # 頭上的 1P / 2P
var _intro_clock := -1.0          # 開場演出演到第幾秒;-1 是沒有在演
var _intro_before := -1.0         # 上一格演到第幾秒(判斷「剛好演到某個時間點」用)
var _intro_home := Vector2.ZERO   # 開場演出開始時站的位置;演完回到這裡
var _intro_label: Label             # 開場的台詞浮字
var _intro_props: Array[Node] = []  # 開場演出放在場上的東西,演完(或被跳過)一起清掉
## 造成傷害的倍率、累積氣量的倍率。故事模式的成長與敵人強度用(見 apply_story);一般對戰都是 1。
var damage_scale := 1.0
var energy_gain_scale := 1.0
## 放出角色專屬招式(招式一、招式二、超必殺)的次數。會拷貝招式的角色靠它知道對手用了幾次招式。
var skill_uses := 0
## 不是 null 的話,這個角色是別人的「替身」(見 kakashi.gd):由主人代替它出招,它不會被打到
## (打到它的效果都轉給主人),它的攻擊也不會打到主人。要在放進場景之前設定。
var puppet_of: Fighter
## 目前可活動的水平範圍,由主場景依鏡頭位置更新。
var arena_min_x: float = -INF
var arena_max_x: float = INF
## 地圖最邊緣的牆(角色中心能到的最左、最右),由主場景設定。沒設定就沒有「撞牆」這回事(替身、測試)。
var stage_min_x: float = -INF
var stage_max_x: float = INF

var _state_time := 0.0
var _stun_time := 0.0
var _stun_damage_scale := 1.0
var _energy_seal_time := 0.0
var _seal_label: Label
var _break_time := 0.0   # 「破防」狀態還剩幾秒
var _haunt_time := 0.0   # 「回憶」狀態還剩幾秒(放不出招式)
var _slow_time := 0.0    # 「緩速」狀態還剩幾秒
var _slow_scale := 1.0   # 緩速期間移動速度的倍率
var _bleed_time := 0.0   # 「流血」狀態還剩幾秒
var _scorch_time := 0.0    # 「燒傷」狀態還剩幾秒
var _scorch_rate := 0.0    # 燒傷每秒扣多少血
var _scorch_clock := 0.0
var _lacerate_time := 0.0    # 「裂傷」狀態還剩幾秒(最晚結束的那一層)
var _lacerate_left: Array[float] = []    # 裂傷的每一層各自還剩幾秒
var _lacerate_clocks: Array[float] = []  # 每一層離下一次扣血還有幾秒
var _lacerate_rate := 0.0    # 裂傷每一層每秒扣多少血
## 被「必定破牆」的招式擊飛(見 force_wall_break);對戰場景讀完就清掉
var wall_forced := false
var _escape_lock := 0.0  # 這段時間內不能用受擊脫出(見 lock_escape)
var _bleed_rate := 0.0   # 流血期間每秒扣掉「當下血量」的比例
var _bleed_clock := 0.0  # 離下一次扣血還有幾秒
var _break_scale := 1.0  # 破防期間受到傷害的倍率
var _sink := 0.0         # 被壓進地面時,圖往下沉幾個像素(只影響顯示)
var _move: AttackData
var _combo_step := 0  # 地面連段的第幾段;-1 代表空中攻擊
var _combo_queued := false
var _hit_targets: Array[Fighter] = []
var _ground_moves: Array[AttackData] = []
var _air_move: AttackData
var _special_move: AttackData
var _super_move: AttackData
# 施法(CAST)狀態:到 release 時間點呼叫一次 callback,到 duration 結束。
var _cast_duration := 0.0
var _cast_release := 0.0
var _cast_callback: Callable
var _cast_fired := false
var _combo_hits := 0
var _combo_light := 0  # 其中幾下不加深傷害衰減(AttackData.light_combo)
var _combo_damage := 0
## 連段到達上限後的那次擊飛:落地前不能再被追打。一般的擊飛則可以在空中被連擊。
var _launch_protected := false
## 這一次被擊飛是誰用招式打的(普通攻擊打的是 null)。撞上地圖邊緣的牆時算在他頭上,一次擊飛只算一次。
var _wall_credit: Fighter
var _scripted_anim := "idle"   # 演出中要播的動畫
var _scripted_frame := -1      # 演出中固定在第幾格;-1 是照動畫自己播
# 打擊手感
var _hitstop := 0.0            # 命中定格還剩幾秒;定格中不移動、不計時
var _hitstop_shakes := false   # 定格中要不要左右抖(挨打的一方)
var _hitstop_paused_sprite := false  # 定格時有沒有把動畫停住(結束時要接著播)
var _buffer: Dictionary = {}   # 按鍵緩衝:動作名稱 -> 還記得幾秒
var _slash_shown := false      # 這一招的刀光放過了沒
var _effect_frames: SpriteFrames  # 自己畫的特效(tools/make_effects.py)
var _effect_scale := 3.0
var _fx_frames: SpriteFrames      # pixelfx 匯出的特效(tools/import_pixelfx.py);有同名的優先用這套
var _fx_scale := 3.0
var _fx2_frames: SpriteFrames     # pixelfx 匯出的第二張(倍率和第一張相同)
var _sheets: Dictionary = {}      # 其他幾組點陣圖(召喚物、領域背景):資料夾 -> 載入的結果;第一次用到才載入
# 翻滾擊飛中
var _tumbling := false
var _tumble_dir := 1          # 飛出去的方向
var _tumble_bounces := 0      # 已經在地上彈了幾次
var _tumble_angle := 0.0      # 目前轉到的角度
var _tumble_floor_y := INF    # 地面高度;還沒著地過就不知道
var _tumble_dust_timer := 0.0
var _sprite_offset := Vector2.ZERO  # 素材原本的位移,翻滾時要暫時改成以身體中心為軸
var _has_sprite := false
var _current_anim := ""
var _anim_restart := false
var _attack_anim := "attack1"
var _cast_anim := "cast"

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _body: ColorRect = $Body
@onready var _eye: ColorRect = $Eye
@onready var _hitbox: Area2D = $Hitbox
@onready var _hit_shape: CollisionShape2D = $Hitbox/Shape
@onready var _hit_visual: ColorRect = $Hitbox/Visual


func _ready() -> void:
	# 場景內的子資源會被所有實例共用,所以攻擊框形狀在這裡各自建立。
	_hit_shape.shape = RectangleShape2D.new()
	_build_shadow()
	_load_sprite()
	var effects := SpriteSheetLoader.load_character(EFFECTS_DIR)
	if not effects.is_empty():
		_effect_frames = effects.frames
		_effect_scale = effects.scale
	var fx := SpriteSheetLoader.load_character(EFFECTS_FX_DIR)
	if not fx.is_empty():
		_fx_frames = fx.frames
		_fx_scale = fx.scale
	var fx2 := SpriteSheetLoader.load_character(EFFECTS_FX2_DIR)
	if not fx2.is_empty():
		_fx2_frames = fx2.frames
	_build_moves()
	health = max_health
	_set_hitbox(false)
	if puppet_of != null:
		($Hurtbox as Area2D).monitorable = false  # 替身沒有受擊判定
	_update_visual()


func _build_moves() -> void:
	# 地面三連擊:輕、輕、重(第三段擊飛倒地)
	_ground_moves = [
		AttackData.make(40, 0.06, 0.10, 0.18, Vector2(60, -70), Vector2(70, 36), Vector2(180, 0), 0.32),
		AttackData.make(50, 0.07, 0.10, 0.20, Vector2(65, -60), Vector2(80, 40), Vector2(200, 0), 0.34),
		AttackData.make(90, 0.10, 0.12, 0.30, Vector2(70, -65), Vector2(95, 60), CHAIN_LAUNCH, 0.0, true, 220.0),
	]
	_air_move = AttackData.make(60, 0.05, 0.20, 0.10, Vector2(45, -40), Vector2(80, 60), Vector2(260, 0), 0.30, false, 0.0)
	# 大招(耗 1 格):前衝的大範圍擊飛,可以從連段第一、二段取消接上。
	_special_move = AttackData.make(160, 0.14, 0.14, 0.34, Vector2(95, -60), Vector2(170, 90), Vector2(520, -560), 0.0, true, 380.0)
	_special_move.builds_energy = false
	_special_move.color = Color(0.3, 0.95, 1.0, 0.8)
	# 超必殺(耗 3 格)
	_super_move = AttackData.make(380, 0.22, 0.20, 0.50, Vector2(140, -75), Vector2(300, 150), Vector2(700, -700), 0.0, true, 500.0)
	_super_move.builds_energy = false
	_super_move.color = Color(1.0, 0.35, 0.9, 0.8)


## 一場新的對戰開始(第一回合的 reset 之前呼叫)。有「整場對戰都保留」的東西的角色在這裡清掉。
func new_match() -> void:
	pass


## 故事模式:套用這一場的設定(生命、傷害、氣量累積的倍率)。進場後、第一回合開始前呼叫一次。
## 有「隨劇情解鎖的招式」的角色覆寫這裡,讀 setup.abilities(已經領悟的能力)。
## setup.tint 是把整個人染成某個顏色(用同一套圖的另一個人,例如銀幕上的影子)。
func apply_story(setup: Dictionary) -> void:
	look_tint = setup.get("tint", Color.WHITE)
	max_health = int(round(max_health * float(setup.get("health", 1.0))))
	damage_scale = float(setup.get("damage", 1.0))
	energy_gain_scale = float(setup.get("energy", 1.0))


## 這個招式鍵("skill"、"skill2"、"super")現在有沒有招式可以放。故事模式裡還沒領悟的招式回傳 false,
## 觸控按鈕與按鍵提示就不顯示它。
func action_available(_key: String) -> bool:
	return true


## 全場暫停期間每一格呼叫一次(只有開啟暫停的那個角色):在這裡讀按鍵、決定什麼時候結束暫停。
func freeze_tick(_delta: float) -> void:
	world_freeze = false


## 全場暫停開始 / 結束:把動畫停在這一格 / 接著播。
func freeze_visual(frozen: bool) -> void:
	if not _has_sprite:
		return
	if frozen:
		if _sprite.is_playing():
			_sprite.pause()
			_freeze_paused = true
	elif _freeze_paused:
		_freeze_paused = false
		_sprite.play()


## 給觸控按鈕的提示:這個角色有沒有「切換」鍵(跳躍鍵下方那一顆)。有的話回傳 {"text": 按鈕上的字};
## 冷卻用 skill_cooldown("swap")。沒有就回傳空字典,按鈕不顯示。
func swap_info() -> Dictionary:
	return {}


## 回合開始時重置角色。
func reset(spawn_position: Vector2, spawn_facing: int) -> void:
	# 開場站在地上:給的位置超出場地的縱深範圍就拉回來
	ground_y = clampf(spawn_position.y, LANE_TOP, LANE_BOTTOM)
	global_position = Vector2(spawn_position.x, ground_y)
	_grounded = true
	velocity = Vector2.ZERO
	facing = spawn_facing
	health = max_health
	_end_hitstop()
	_buffer.clear()
	ai_saves_this_round = randf() < _ai_save_chance()
	_energy_seal_time = 0.0
	_break_time = 0.0
	_haunt_time = 0.0
	_slow_time = 0.0
	_bleed_time = 0.0
	_scorch_time = 0.0
	_lacerate_time = 0.0
	_lacerate_left.clear()
	_lacerate_clocks.clear()
	wall_forced = false
	_escape_lock = 0.0
	_scripted_frame = -1
	_update_seal_label()
	_set_hitbox(false)
	_end_combo()
	_set_state(State.IDLE, true)
	health_changed.emit(health, max_health)
	_set_energy(START_ENERGY)
	_update_visual()


func _physics_process(delta: float) -> void:
	_tick_delta = delta
	_tick_input_buffer(delta)
	if _hitstop > 0.0:
		_tick_hitstop(delta)
		return
	_state_time += delta
	_tick_energy_seal(delta)
	_escape_lock = maxf(_escape_lock - delta, 0.0)
	if state != State.SCRIPTED:
		velocity.y += GRAVITY * delta

	match state:
		State.IDLE, State.MOVE: _tick_ground()
		State.JUMP: _tick_air()
		State.ATTACK: _tick_attack(delta)
		State.HITSTUN: _tick_hitstun(delta)
		State.LAUNCHED: _tick_launched(delta)
		State.DOWN: _tick_down(delta)
		State.GETUP: _tick_getup()
		State.KO: _tick_ko(delta)
		State.BURST: _tick_burst()
		State.CAST: _tick_cast(delta)
		State.STUNNED: _tick_stunned(delta)

	move_and_slide()
	_settle_on_ground()
	_update_visual()
	_apply_spin()
	_update_shadow()


# ---------- 打擊手感 ----------

## 命中定格:這段時間內整個人停住不動,打擊才有「打到東西」的重量。
## shakes 為 true 時(挨打的一方)會在原地左右抖。
func hitstop(duration: float, shakes: bool = false) -> void:
	if duration <= 0.0:
		return
	if _hitstop <= 0.0:
		# 先把這一下造成的姿勢與顏色換上去,再停住畫面
		_update_visual()
		_apply_spin()
		if _has_sprite and _sprite.is_playing():
			_sprite.pause()
			_hitstop_paused_sprite = true
	_hitstop = maxf(_hitstop, duration)
	_hitstop_shakes = _hitstop_shakes or shakes


func _tick_hitstop(delta: float) -> void:
	_hitstop -= delta
	if _hitstop <= 0.0:
		_end_hitstop()
	elif _hitstop_shakes and _has_sprite:
		_sprite.position.x = randf_range(-HITSTOP_SHAKE, HITSTOP_SHAKE)


func _end_hitstop() -> void:
	if _hitstop_shakes and _has_sprite:
		_sprite.position.x = 0.0
	if _hitstop_paused_sprite:
		_sprite.play()  # 不指定動畫:從剛才停住的地方繼續播
	_hitstop = 0.0
	_hitstop_shakes = false
	_hitstop_paused_sprite = false


## 記住剛按下的按鍵一小段時間。這樣在收招、定格或落地前先按好,能動的那一刻就會出招。
func _tick_input_buffer(delta: float) -> void:
	for action_name: String in _buffer.keys():
		_buffer[action_name] -= delta
		if _buffer[action_name] <= 0.0:
			_buffer.erase(action_name)
	if not input_enabled:
		_buffer.clear()
		return
	for action_name in BUFFERED_ACTIONS:
		if _just_down(action_name):
			_buffer[action_name] = INPUT_BUFFER


## 被打中(或擋下)時的回饋:火花、定格、重擊時畫面震動。
func _hit_feedback(attacker: Fighter, heavy: bool, guarded: bool = false) -> void:
	var toward := signf(attacker.global_position.x - global_position.x)
	if toward == 0.0:
		toward = -float(attacker.facing)
	var at := global_position + Vector2(toward * 18.0, -BODY_SIZE.y * 0.58)
	var knocked_out := state == State.KO
	var duration := HITSTOP_GUARD
	if _fx_frames != null:
		# pixelfx 的命中特效以挨打的人腳底為原點:火花在胸口炸開、掉到地上。
		# 圖面朝右(攻擊由左往右打);攻擊從右邊來就左右翻轉。
		var feet := global_position + Vector2(toward * 10.0, 0.0)
		if guarded:
			_spawn_effect("guard", global_position, Color.WHITE, 1.0, toward < 0.0)
		else:
			_spawn_effect("crit" if heavy else "spark", feet, Color.WHITE, 1.0, toward > 0.0)
	elif guarded:
		_spawn_effect("guard", at, GUARD_SPARK_COLOR, 1.0, toward < 0.0)
	else:
		_spawn_effect("spark", at, SPARK_COLOR, 1.5 if heavy else 1.0, false, randf_range(0.0, PI / 4.0))
		if heavy:
			_spawn_effect("ring", at, SPARK_COLOR, 1.3)
	if not guarded:
		duration = HITSTOP_KO if knocked_out else (HITSTOP_HEAVY if heavy else HITSTOP_LIGHT)
		if heavy:
			screen_shake.emit(12.0 if knocked_out else 4.0)
	# 近身打中:雙方一起定格。遠程招式打中:只有挨打的一方頓一下
	if attacker.state == State.ATTACK:
		attacker.hitstop(duration)
		hitstop(duration, not guarded)
	else:
		hitstop(duration * 0.5, not guarded)


## 播放一個特效(見 tools/make_effects.py)。圖是白色的,用 color 染色;size 是相對原始大小的倍率。
## attach 為 true 時跟著角色移動(例如刀光),否則留在原地。素材沒載到時回傳 null。
func _spawn_effect(animation: String, center: Vector2, color: Color = Color.WHITE, size: float = 1.0,
		flip: bool = false, angle: float = 0.0, attach: bool = false) -> AnimatedSprite2D:
	var frames := _effect_source(animation)
	if frames == null:
		return null
	var effect := AnimatedSprite2D.new()
	effect.sprite_frames = frames
	effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	effect.modulate = color
	effect.scale = Vector2(-1.0 if flip else 1.0, 1.0) * _effect_scale_of(frames) * size
	effect.rotation = angle
	effect.z_index = 2
	if attach:
		add_child(effect)
		effect.position = center - global_position
	else:
		get_parent().add_child(effect)
		effect.global_position = center
	effect.play(animation)
	if not frames.get_animation_loop(animation):
		effect.animation_finished.connect(effect.queue_free)
	return effect


## 建立一個正在播 animation 的特效 Sprite,但不放進場景:給要一直留在身上的循環特效用
## (例如罩住全身的光球),由呼叫的人自己加到節點底下並決定何時顯示。素材沒載到時回傳 null。
func _effect_sprite(animation: String) -> AnimatedSprite2D:
	var frames := _effect_source(animation)
	if frames == null:
		return null
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * _effect_scale_of(frames)
	sprite.play(animation)
	return sprite


## 某個特效動畫在哪一套素材裡:先找 pixelfx 匯出的那套,沒有再找自己畫的。都沒有就回傳 null。
func _effect_source(animation: String) -> SpriteFrames:
	if _fx_frames != null and _fx_frames.has_animation(animation):
		return _fx_frames
	if _fx2_frames != null and _fx2_frames.has_animation(animation):
		return _fx2_frames
	if _effect_frames != null and _effect_frames.has_animation(animation):
		return _effect_frames
	return null


func _effect_scale_of(frames: SpriteFrames) -> float:
	return _fx_scale if frames == _fx_frames or frames == _fx2_frames else _effect_scale


## 這個角色揮擊時用哪一種軌跡:"slash" 是刀光(拿武器的角色覆寫成這個),
## "swish" 是拳腳揮動的弧線。
func _slash_effect() -> String:
	return "swish"


## 出招的那一刻畫出揮擊的軌跡。
func _show_slash() -> void:
	var reach := maxf(_move.hitbox_size.x, _move.hitbox_size.y * 1.3)
	var color := Color(_move.color, 1.0).lightened(0.25)
	# 通用大招:由下往上的一擊加上命中的星芒(對手會被往上打飛),取代一般的揮擊軌跡
	if _move == _special_move and _spawn_effect("uppercut", global_position, _bright(color, 1.3), 1.5, facing < 0, 0.0, true) != null:
		return
	# 超必殺:攻擊範圍裡炸開一團咒力,再加上原本的揮擊軌跡
	if _move == _super_move:
		_spawn_effect("blast", global_position + _hit_shape.position, _bright(color, 1.4), clampf(reach / 420.0, 0.6, 1.1))
	if _slash_effect() == "slash" and _effect_source("slash") != null:
		# 刀光的圖以持刀者的腳底為原點,弧線畫在身前
		_spawn_effect("slash", global_position, color, clampf(reach / 135.0, 0.7, 1.35), facing < 0, 0.0, true)
	else:
		_spawn_effect("swish", global_position + _hit_shape.position, color, clampf(reach / 130.0, 0.5, 1.9), facing < 0, 0.0, true)


# ---------- 各狀態 ----------

func _tick_ground() -> void:
	_face_opponent()
	if not on_ground():
		_set_state(State.JUMP)
		return
	if _try_energy_actions():
		return
	if _pressed("attack"):
		_start_attack(_ground_moves[0], 0)
		return
	if _pressed("jump"):
		Sfx.play("jump")
		_spawn_dust(global_position, 3, 0.45)
		velocity.y = jump_velocity()
		_set_state(State.JUMP)
		return
	var move := _move_input()
	velocity.x = move.x * move_speed() * _slow_factor()
	lane_step(move.y * lane_speed() * _slow_factor() * _tick_delta)
	_set_state(State.MOVE if move != Vector2.ZERO else State.IDLE)


## 起跳的速度(負的是往上)。有「跳躍力提升」這類狀態的角色覆寫。
func jump_velocity() -> float:
	return JUMP_VELOCITY


func _tick_air() -> void:
	var move := _move_input()
	velocity.x = move.x * move_speed() * _slow_factor()
	lane_step(move.y * lane_speed() * _slow_factor() * _tick_delta)
	if _pressed("attack"):
		_start_attack(_air_move, -1)
		return
	if _landed():
		Sfx.play("land")
		_spawn_dust(global_position, 3, 0.5)
		_set_state(State.IDLE)


func _tick_attack(delta: float) -> void:
	var airborne := _combo_step < 0
	if airborne:
		if _landed():
			_end_attack()
			return
	else:
		_apply_friction(delta)
		# 普通招式命中後,可以取消接招式或大招。
		if _combo_step < _ground_moves.size() and not _hit_targets.is_empty() and _try_energy_actions():
			return

	var active_end := _move.startup + _move.active
	var active_now := _state_time >= _move.startup and _state_time < active_end
	_set_hitbox(active_now)
	if active_now:
		if not _slash_shown:
			_slash_shown = true
			_show_slash()
		_check_hits()

	if airborne:
		if _state_time >= active_end + _move.recovery:
			_end_attack()
		return

	if _pressed("attack"):
		_combo_queued = true
	# 判定結束後就能取消接下一段,手感比等收招結束更順。
	if _state_time >= active_end and _combo_queued and _combo_step + 1 < _ground_moves.size():
		_start_attack(_ground_moves[_combo_step + 1], _combo_step + 1)
	elif _state_time >= active_end + _move.recovery:
		_end_attack()


func _tick_hitstun(delta: float) -> void:
	_apply_friction(delta)
	if can_escape() and _pressed("escape") and _spend_energy(escape_cost()):
		_start_burst()
	elif _state_time >= _stun_time:
		_set_state(State.IDLE)


func _tick_burst() -> void:
	velocity.x = 0.0
	if _state_time >= BURST_TIME:
		_set_hitbox(false)
		_set_state(State.IDLE)


func _tick_cast(delta: float) -> void:
	_apply_friction(delta)
	if not _cast_fired and _state_time >= _cast_release:
		_cast_fired = true
		_cast_callback.call()
	if state == State.CAST and _state_time >= _cast_duration:
		_set_state(State.IDLE)


func _tick_stunned(delta: float) -> void:
	_apply_friction(delta)
	if _state_time >= _stun_time:
		_set_state(State.IDLE)


func _tick_launched(delta: float) -> void:
	if can_escape() and _pressed("escape") and _spend_energy(escape_cost()):
		_start_burst()
	elif _tumbling:
		_tick_tumble(delta)
	elif _state_time > 0.05 and _landed():
		velocity.x = 0.0
		Sfx.play("down")
		_spawn_landing()
		_set_state(State.DOWN)
	else:
		_check_wall_slam()


## 被招式擊飛、還在半空中就撞上地圖邊緣的牆:揚起一點煙塵、稍微彈回來,並回報給對戰場景。
func _check_wall_slam() -> void:
	if _wall_credit == null:
		return
	var side := 0
	if global_position.x <= stage_min_x + 2.0 and velocity.x < -WALL_SLAM_SPEED:
		side = -1
	elif global_position.x >= stage_max_x - 2.0 and velocity.x > WALL_SLAM_SPEED:
		side = 1
	if side == 0:
		return
	var wall := Vector2(global_position.x + side * BODY_SIZE.x / 2.0, global_position.y - BODY_SIZE.y / 2.0)
	_spawn_effect("wallhit", wall, Color.WHITE, 1.2, side < 0)
	screen_shake.emit(9.0)
	Sfx.play("bounce")
	velocity.x = -velocity.x * WALL_BOUNCE
	_report_wall_slam(side)


## 被「必定破牆」的招式擊飛:不看累積的次數、也不必真的飛到場邊,直接當作把牆撞破了。
## side 是往哪一邊飛出去(-1 左、1 右)。
func force_wall_break(source: Fighter, side: int) -> void:
	if state != State.LAUNCHED or _launch_protected:
		return
	_wall_credit = null
	wall_forced = true
	wall_slammed.emit(source, side)


## 追擊的最後一下要不要換成「助攻」的演出(見 wall_break.gd 的 ASSIST)。有助攻的角色覆寫。
func wall_assist_ready() -> bool:
	return false


## 助攻演出:叫出助攻的東西(例如蛤蟆文太)。at 是牠站的地面位置,side 是面向哪一邊;
## 叫出來之後 WallBreak.ASSIST_STRIKE 秒砍中。
func wall_assist_summon(_at: Vector2, _side: int) -> void:
	pass


func _report_wall_slam(side: int) -> void:
	var source := _wall_credit
	_wall_credit = null
	if source != null and state == State.LAUNCHED:
		wall_slammed.emit(source, side)


func _tick_ko(delta: float) -> void:
	if _tumbling:
		_tick_tumble(delta)
	else:
		_apply_friction(delta)


# ---------- 翻滾擊飛 ----------

func _begin_tumble(direction: int) -> void:
	_tumbling = true
	_tumble_dir = direction
	_tumble_bounces = 0
	_tumble_angle = 0.0
	_tumble_dust_timer = 0.0
	_tumble_floor_y = ground_y


func _stop_tumble() -> void:
	_tumbling = false
	_tumble_angle = 0.0


## 被翻滾擊飛的招式打中後:低空飛出、著地彈跳、貼地翻滾,撞到場邊或停下來為止。
func _tick_tumble(delta: float) -> void:
	_tumble_angle += _tumble_dir * TUMBLE_SPIN * delta
	var at_edge := global_position.x >= arena_max_x - 1.0 if _tumble_dir > 0 else global_position.x <= arena_min_x + 1.0
	if at_edge:
		_tumble_hit_wall()
		return
	if _state_time > 0.05 and _landed():
		_tumble_floor_y = ground_y
		if _tumble_bounces < TUMBLE_BOUNCES.size():
			# 重重摔在地上再彈起來
			velocity.y = TUMBLE_BOUNCES[_tumble_bounces]
			velocity.x *= TUMBLE_BOUNCE_KEEP
			_tumble_bounces += 1
			_spawn_landing()
			screen_shake.emit(6.0)
			Sfx.play("bounce")
		else:
			# 彈不起來了:貼著地面滾到停
			velocity.x = move_toward(velocity.x, 0.0, TUMBLE_ROLL_FRICTION * delta)
			if absf(velocity.x) < TUMBLE_STOP_SPEED:
				_stop_tumble()
				if state == State.LAUNCHED:
					velocity.x = 0.0
					Sfx.play("down")
					_set_state(State.DOWN)
				return
	_tumble_dust_timer -= delta
	if _tumble_dust_timer <= 0.0 and global_position.y >= _tumble_floor_y - TUMBLE_DUST_HEIGHT:
		_tumble_dust_timer = TUMBLE_DUST_INTERVAL
		_spawn_dust(Vector2(global_position.x, _tumble_floor_y), 2, 0.55)


## 撞上場邊:碎石與沙塵炸開、畫面震動,人被彈回來後倒地。
func _tumble_hit_wall() -> void:
	var wall := Vector2(global_position.x + _tumble_dir * BODY_SIZE.x / 2.0, global_position.y - BODY_SIZE.y / 2.0)
	# 撞擊點一道閃光、往場內噴的火花與碎石(圖是撞上右邊的牆,撞左邊就翻轉);沒有點陣特效時用線條與方塊
	var crashed := _spawn_effect("wallhit", wall, Color.WHITE, 2.0, _tumble_dir < 0) != null
	for i in (0 if crashed else 5):
		var crack := _spawn_rect(Vector2(randf_range(70, 150), 5), Color(1, 1, 1, 0.9), wall, 3)
		crack.rotation = PI / 2.0 + randf_range(-1.0, 1.0)
		var crack_tween := crack.create_tween()
		crack_tween.tween_property(crack, "modulate:a", 0.0, 0.3)
		crack_tween.tween_callback(crack.queue_free)
	# 往場內噴的碎石
	for i in (0 if crashed else 16):
		var piece_size := randf_range(8, 22)
		var piece := _spawn_rect(Vector2(piece_size, piece_size), DEBRIS_COLORS[i % DEBRIS_COLORS.size()], wall + Vector2(0, randf_range(-50, 50)), 3)
		piece.rotation = randf_range(-PI, PI)
		var drift := Vector2(-_tumble_dir * randf_range(60, 300), randf_range(-190, 90))
		var time := randf_range(0.4, 0.7)
		var tween := piece.create_tween()
		tween.tween_property(piece, "position", piece.position + drift, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(piece, "rotation", piece.rotation + randf_range(-5.0, 5.0), time)
		tween.parallel().tween_property(piece, "modulate:a", 0.0, time)
		tween.tween_callback(piece.queue_free)
	if _tumble_floor_y < INF:
		_spawn_dust(Vector2(global_position.x, _tumble_floor_y), 14, 1.5)
	screen_shake.emit(18.0)
	Sfx.play("wall_crash")
	velocity = Vector2(-_tumble_dir * TUMBLE_WALL_REBOUND.x, TUMBLE_WALL_REBOUND.y)
	var side := _tumble_dir
	_stop_tumble()
	# 撞上的是地圖最邊緣的牆(不是鏡頭的邊緣)才算一次撞牆
	if (side < 0 and global_position.x <= stage_min_x + 2.0) or (side > 0 and global_position.x >= stage_max_x - 2.0):
		_report_wall_slam(side)


## 重重摔在地上:腳下的地面裂開、兩圈煙塵往外滾。沒有這個特效時退回一般的沙土。
func _spawn_landing() -> void:
	if _spawn_effect("landing", global_position, Color.WHITE, 1.0, randf() < 0.5) == null:
		_spawn_dust(global_position, 6, 0.8)


## 揚起沙土:幾團點陣圖的煙塵,貼著地面冒出來。amount 越大團數越多,spread 是大小與散開的範圍。
## (沒有特效素材時退回用土色方塊。)
func _spawn_dust(at: Vector2, amount: int, spread: float) -> void:
	if _effect_frames != null:
		@warning_ignore("integer_division")
		for i in maxi((amount + 2) / 4, 1):
			var puff_size := randf_range(0.45, 0.7) * spread
			# 煙塵圖案的底部在格子中心下方約 20 像素處,往上移這麼多才會貼在地面
			var center := at + Vector2(randf_range(-26.0, 26.0) * spread, -20.0 * _effect_scale * puff_size)
			_spawn_effect("dust", center, DUST_COLORS[randi() % DUST_COLORS.size()], puff_size, randf() < 0.5)
		return
	for i in amount:
		var dust_size := randf_range(7, 17) * minf(spread + 0.4, 1.4)
		var dust := _spawn_rect(Vector2(dust_size, dust_size), Color(DUST_COLORS[randi() % DUST_COLORS.size()], 0.85), at + Vector2(randf_range(-22, 22) * spread, -dust_size / 2.0), 1)
		dust.rotation = randf_range(-PI, PI)
		var drift := Vector2(randf_range(-80, 80), randf_range(-95, -20)) * spread
		var time := randf_range(0.3, 0.55)
		var tween := dust.create_tween()
		tween.tween_property(dust, "position", dust.position + drift, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(dust, "scale", Vector2(1.7, 1.7), time)
		tween.parallel().tween_property(dust, "modulate:a", 0.0, time)
		tween.tween_callback(dust.queue_free)


## 翻滾時讓角色以身體中心為軸旋轉;平常角度是 0,等於沒有作用。
func _apply_spin() -> void:
	var pivot := BODY_SIZE.y / 2.0 if _tumbling else 0.0
	if _has_sprite:
		_sprite.rotation = _tumble_angle
		_sprite.position = Vector2(0, _sink - pivot)
		_sprite.offset = _sprite_offset + Vector2(0, pivot / _sprite.scale.y)
	else:
		_body.pivot_offset = _body.size / 2.0
		_body.rotation = _tumble_angle
		if _tumbling:
			_eye.visible = false


func _tick_down(delta: float) -> void:
	_apply_friction(delta)
	var quick := (_pressed("jump") or _pressed("attack")) and _state_time >= QUICK_GETUP_AFTER
	if quick or _state_time >= DOWN_TIME:
		_set_state(State.GETUP)


func _tick_getup() -> void:
	velocity.x = 0.0
	if _state_time >= GETUP_TIME:
		_set_state(State.IDLE)


# ---------- 動作 ----------

## 耗氣動作:招式一、招式二、大招(super)、通用的重擊(special)。
## 有放出任何一招就把按鍵緩衝清掉,免得同一下按鍵在接下來幾個影格又觸發一次。
func _try_energy_actions() -> bool:
	if _do_energy_actions():
		_buffer.clear()
		return true
	return false


func _do_energy_actions() -> bool:
	if haunted():
		# 陷入回憶:招式都放不出來,按了也不留到之後
		for action_name: String in ["skill", "skill2", "special", "super"]:
			_buffer.erase(action_name)
	elif _try_character_actions():
		skill_uses += 1
		return true
	elif _super_pressed():
		if _spend_energy(super_cost()):
			skill_uses += 1
			_start_super()
			return true
	elif _special_pressed():
		if _spend_energy(SPECIAL_COST):
			_start_attack(_special_move, SPECIAL_STEP)
			return true
	return false


# 招式的輸入判斷。每一招都有自己的按鍵:方向鍵(搖桿)只管上下左右走動,不會改變按鍵的意思。
# (以前鍵盤用「上 + 招式」「下 + 大招」的組合,場地有了上下軸之後就拿掉了。)

func _skill1_pressed() -> bool:
	return _pressed("skill")


func _skill2_pressed() -> bool:
	return _pressed("skill2")


func _special_pressed() -> bool:
	return _pressed("special")


func _super_pressed() -> bool:
	return _pressed("super")


## 角色專屬技能的掛勾。子類別覆寫;有發動就回傳 true。
func _try_character_actions() -> bool:
	return false


## 當替身、即將被叫出來放招式一(skill 是 1)或招式二(2)之前呼叫:
## 招式要先滿足某個條件才放得出來的角色,在這裡把自己準備好(例如先換好武器)。
func prepare_copy(_skill: int) -> void:
	pass


## 普通攻擊的傷害倍率(有「強化普攻」這類狀態的角色覆寫)。這個狀態是替身身上的話,主人的普攻會套用它。
func normal_attack_scale() -> float:
	return 1.0


## 超必殺的內容。子類別可覆寫成自己的招式;氣量已在呼叫前扣除。
func _start_super() -> void:
	_start_attack(_super_move, SPECIAL_STEP)


## 進入施法狀態:release_at 秒時呼叫 callback,duration 秒後恢復行動。
## 施法途中被打會中斷,callback 不會觸發。
## animation 是施法時播放的動畫名稱;素材沒有這個動畫時會退回 "cast"。
func _start_cast(duration: float, release_at: float, callback: Callable, animation: String = "cast") -> void:
	_set_hitbox(false)
	_cast_anim = animation
	_cast_duration = duration
	_cast_release = release_at
	_cast_callback = callback
	_cast_fired = false
	_set_state(State.CAST, true)


## 被定身:期間無法行動,仍會受到攻擊。脫出與 KO 期間無效。
## damage_scale 是定身期間受到傷害的倍率(定身本身的 damage 不套用)。
func stun(duration: float, damage: int = 0, damage_scale: float = 1.0) -> void:
	if puppet_of != null:
		puppet_of.puppet_was_stunned(duration, damage, damage_scale)
		return
	if state in [State.KO, State.BURST, State.SCRIPTED]:
		return
	_set_hitbox(false)
	_stun_damage_scale = 1.0
	_set_health(health - _register_hit(damage))
	_stun_damage_scale = damage_scale
	if health <= 0:
		velocity = Vector2(0.0, -300.0)
		_set_state(State.KO, true)
		defeated.emit(self)
		return
	velocity.x = 0.0
	_stun_time = duration
	_set_state(State.STUNNED, true)


## 被壓制:和定身一樣無法行動、仍會受到攻擊,但不造成傷害、不算一次命中。
## 給「打中之後讓對手動彈不得」的追加效果用。已經在定身中就只會延長,不會縮短。
## sink 是圖要往下沉幾個像素(被壓進地面的樣子);離開定身狀態就會復原。
func pin(duration: float, sink: float = 0.0) -> void:
	if puppet_of != null:
		puppet_of.pin(duration, sink)
		return
	if is_invulnerable():
		return
	_set_hitbox(false)
	velocity.x = 0.0
	if state == State.STUNNED:
		_stun_time = _state_time + maxf(_stun_time - _state_time, duration)
	else:
		_stun_damage_scale = 1.0
		_stun_time = duration
		_set_state(State.STUNNED, true)
	_sink = sink


## 把被壓進地面的圖拉回地面上(還在定身中就被別的招式拖走時用)。
func set_sink(pixels: float) -> void:
	_sink = pixels


## 被打出短暫硬直,不造成傷害、不計入連段。用於格檔反擊這類「打斷對手」的效果。
func stagger(duration: float) -> void:
	if puppet_of != null:
		puppet_of.stagger(duration)
		return
	if is_invulnerable() or state == State.LAUNCHED:
		return  # 已經被打飛在空中的對手維持浮空,不會被拉回站立硬直
	_set_hitbox(false)
	velocity.x = 0.0
	_stun_time = duration
	_set_state(State.HITSTUN, true)


## 持續傷害(燃燒這類狀態):直接扣血,不造成硬直、不算進連段,也不會把人打倒(至少留 1 滴血)。
func chip(amount: int) -> void:
	if puppet_of != null:
		puppet_of.chip(amount)
		return
	if state == State.KO or state == State.SCRIPTED or amount <= 0:
		return
	_set_health(maxi(health - maxi(int(round(amount * _taken_scale())), 1), 1))


## 用某個招式打對手,回傳有沒有「確實打中」:被無下限、防禦魔法這類效果擋下不算。
## 給「打中才附加狀態」的招式用(飛雷神的術式、燃燒)。
func _land(move: AttackData) -> bool:
	if opponent == null:
		return false
	var before := opponent.health
	opponent.take_hit(move, self)
	return opponent.health < before


## 給電腦對手的提示:普通攻擊打到一半時,現在要不要按招式一(連段中招式會變化的角色覆寫)。
func ai_combo_skill() -> bool:
	return false


## 給電腦對手的提示:現在是不是按招式二追擊的時機(例如瞬身踢踢中後接螺旋丸)。
func ai_followup_skill2() -> bool:
	return false


## 給電腦對手的提示:連段中現在要不要按住後退(例如把苦無留在地上)。
func ai_hold_back() -> bool:
	return false


## 角色專屬計量條的名稱與顏色:{"name": ..., "color": ...}。沒有計量條的角色回傳空字典。
func meter_info() -> Dictionary:
	return {}


## 給電腦對手的提示:現在是不是該馬上按普通攻擊(有「某招之後按普攻追擊」的角色覆寫)。
func ai_wants_attack() -> bool:
	return false


## 給電腦對手的提示:現在要不要按切換鍵(有武器切換的角色覆寫)。
func ai_wants_swap() -> bool:
	return false


## 給電腦對手的提示:自己現在是不是隱身中(對手的電腦看不到人,只記得最後看到的位置)。
func ai_hidden() -> bool:
	return false


## 給電腦對手的提示:自己現在擺著「被打到就反擊」的架式(對手的電腦這時候不該出手)。
func ai_counter_ready() -> bool:
	return false


## 給電腦對手的提示:正在揮的這一下普通攻擊有沒有打中人(打中了才值得把連段打完、取消接招式)。
func ai_hit_confirmed() -> bool:
	return state == State.ATTACK and not _hit_targets.is_empty()


## 給電腦對手的提示:普通攻擊第一下大約打得到多遠(自己到對手的左右距離)。電腦用它抓出手的距離,
## 也用對手的這個數字判斷「站在哪裡剛好讓他揮空」。
func ai_attack_reach() -> float:
	if _ground_moves.is_empty():
		return 115.0
	var first := _ground_moves[0]
	return first.hitbox_offset.x + first.hitbox_size.x * 0.5 + BODY_SIZE.x * 0.5 - 5.0


## 給觸控按鈕的提示:這個招式鍵("skill"、"skill2"、"super")的冷卻還剩幾秒;0 就是沒有在冷卻。
## 招式有冷卻時間的角色覆寫。
func skill_cooldown(_key: String) -> float:
	return 0.0


## 這一下是不是普通攻擊打的(地面連段或空中攻擊)。不是的話就是招式,被打飛去撞牆會算一次「破壁」的計數。
func hit_is_normal(move: AttackData) -> bool:
	return move.builds_energy and state == State.ATTACK and _combo_step != SPECIAL_STEP


# ---------- 演出(破壁與追擊,見 wall_break.gd) ----------

## 進入演出:手上的動作全部中斷,之後不會動也不會被打到,等演出的那一方指定位置與姿勢。
func begin_scripted() -> void:
	_set_hitbox(false)
	_end_hitstop()
	_buffer.clear()
	velocity = Vector2.ZERO
	_scripted_anim = "idle"
	_scripted_frame = -1
	_set_state(State.SCRIPTED, true)


func is_scripted() -> bool:
	return state == State.SCRIPTED


## 演出中換姿勢:播哪個動畫、固定在第幾格(-1 是照動畫自己播)、面向哪邊(0 是不變)。
func scripted_pose(animation: String, frame: int = -1, face: int = 0) -> void:
	if state != State.SCRIPTED:
		return
	if animation != _scripted_anim:
		_anim_restart = true
	_scripted_anim = animation
	_scripted_frame = frame
	if face != 0:
		facing = face


## 演出中讓整個人轉起來(被打飛出去的樣子);angle 是目前的角度,0 就是不轉了。
func scripted_spin(angle: float) -> void:
	if state != State.SCRIPTED:
		return
	_tumbling = angle != 0.0
	_tumble_angle = angle


## 演出中挨的一下:直接扣血,不算連段也不受減傷影響。lethal 為 false 時至少留 1 滴血。
## 回傳是不是被打倒了(打倒的話已經進入 KO)。
func scripted_damage(amount: int, source: Fighter, lethal: bool) -> bool:
	if state != State.SCRIPTED:
		return false
	_set_health(health - amount if lethal else maxi(health - amount, 1))
	if health > 0:
		return false
	_stop_tumble()
	var away := int(signf(global_position.x - source.global_position.x))
	velocity = Vector2((away if away != 0 else source.facing) * 350.0, -450.0)
	Sfx.play("ko")
	_set_state(State.KO, true)
	defeated.emit(self)
	return true


## 演出中挨的一下,但算進連段:連段數加一,傷害照連段衰減與減傷計算。
func scripted_combo_damage(amount: int, source: Fighter, lethal: bool) -> bool:
	if state != State.SCRIPTED:
		return false
	return scripted_damage(_register_hit(amount), source, lethal)


## 演出中挨打的特效(不含傷害):from_side 是攻擊從哪一邊來(-1 左、1 右),heavy 是重擊。
func scripted_impact(from_side: int, heavy: bool) -> void:
	var feet := global_position + Vector2(from_side * 10.0, 0.0)
	if _spawn_effect("crit" if heavy else "spark", feet, Color.WHITE, 1.0, from_side > 0) == null:
		_spawn_effect("spark", global_position + Vector2(from_side * 18.0, -BODY_SIZE.y * 0.58), SPARK_COLOR, 1.5 if heavy else 1.0)
	Sfx.play("hit_heavy" if heavy else "hit_light")
	screen_shake.emit(14.0 if heavy else 4.0)


## 把牆撞破的那一下:撞擊點炸開、整個畫面閃過集中線、畫面大震。side 是哪一邊的牆。
func wall_break_effect(side: int) -> void:
	var wall := Vector2(global_position.x + side * BODY_SIZE.x / 2.0, global_position.y - BODY_SIZE.y / 2.0)
	_spawn_effect("wallhit", wall, Color.WHITE, 3.0, side < 0)
	_spawn_effect("blast", wall, Color(1.0, 0.95, 0.8), 0.9)
	_spawn_dust(Vector2(global_position.x, global_position.y), 14, 1.6)
	_impact_frame()
	_callout("破壁", Color(1.0, 0.85, 0.5))
	screen_shake.emit(24.0)
	Sfx.play("wall_crash")


## 演出中的招式名稱浮字。
func scripted_callout(text: String, color: Color, sound: String = "") -> void:
	_callout(text, color, sound)


## 演出結束:被打的一方往 launch 的方向摔出去,落地前不能再被追打。
func end_scripted_launched(launch: Vector2) -> void:
	if state != State.SCRIPTED:
		return
	_stop_tumble()
	velocity = launch
	_set_state(State.LAUNCHED, true)
	_launch_protected = true


## 演出結束:被砸在地上動彈不得 duration 秒(圖往下沉 sink 個像素),期間照樣會被打。連段不中斷。
func end_scripted_pinned(duration: float, sink: float = 0.0) -> void:
	if state != State.SCRIPTED:
		return
	_stop_tumble()
	velocity = Vector2.ZERO
	global_position.y = ground_y
	_grounded = true
	_stun_damage_scale = 1.0
	_stun_time = duration
	_set_state(State.STUNNED, true)
	_sink = sink


## 演出結束:恢復行動(人在半空就讓他自己落下來)。
func end_scripted(fall: Vector2 = Vector2.ZERO) -> void:
	if state != State.SCRIPTED:
		return
	_stop_tumble()
	velocity = fall
	_set_state(State.JUMP if not on_ground() or fall.y < 0.0 else State.IDLE, true)


# ---------- 開場演出 ----------

## 每場對戰第一回合開打前,雙方輪流演一段自己的開場(由對戰場景呼叫,見 main.gd 的 _begin_intros)。
## 各角色覆寫 _intro_step() 排自己的演出、intro_length() 決定演多久。演出只有畫面與聲音,
## 不能動到血量、氣量這些會影響勝負的東西;演完後對戰場景會把雙方重新擺回開場的狀態。
func intro_begin() -> void:
	begin_scripted()
	_intro_clock = 0.0
	_intro_before = -1.0
	_intro_home = global_position
	_intro_props.clear()


func intro_active() -> bool:
	return _intro_clock >= 0.0


## 推進一格;演完了回傳 true。
func intro_tick(delta: float) -> bool:
	if _intro_clock < 0.0:
		return true
	_intro_step(_intro_clock)
	_intro_before = _intro_clock
	_intro_clock += delta
	return _intro_clock >= intro_length()


## 演完或被跳過:清掉場上的道具,人回到原位站好。
func intro_end(skipped: bool = false) -> void:
	if skipped and is_instance_valid(_intro_label):
		_intro_label.queue_free()  # 自己演完的話,台詞留著自己淡出
	if _intro_clock < 0.0:
		return
	_intro_clock = -1.0
	for prop in _intro_props:
		if is_instance_valid(prop):
			prop.queue_free()
	_intro_props.clear()
	_intro_hide(false)
	global_position = _intro_home
	velocity = Vector2.ZERO
	_set_state(State.IDLE, true)
	_update_visual()


## 這段開場演多久(秒)。
func intro_length() -> float:
	return 1.6


## 排演出:time 是演到第幾秒,每一格呼叫一次。預設是大喝一聲、腳下湧出一陣力量。
func _intro_step(_time: float) -> void:
	if _intro_at(0.25):
		scripted_pose("burst")
		_power_burst(Color(1.0, 0.9, 0.6))
		Sfx.play("powerup")
		screen_shake.emit(5.0)
	if _intro_at(1.1):
		scripted_pose("idle")


## 這一格是不是剛好演到第 at 秒(每個時間點只會是 true 一次)。
func _intro_at(at: float) -> bool:
	return _intro_clock >= at and _intro_before < at


## 開場的台詞:浮在頭上的一句話。比招式名稱的浮字停得久,整句看得完才淡出;演出被跳過就馬上消失。
func _intro_line(text: String, color: Color, sound: String = "") -> void:
	if not sound.is_empty():
		Sfx.play(sound)
	if is_instance_valid(_intro_label):
		_intro_label.queue_free()
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 36)
	label.add_theme_color_override("font_color", color.lightened(0.4))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	label.size = Vector2(560, 56)
	label.position = _intro_home + Vector2(-280, -212)
	label.z_index = 4
	get_parent().add_child(label)
	_intro_label = label
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 16.0, 1.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.3)
	tween.tween_callback(label.queue_free)


## 演出中把人藏起來 / 現身(瞬身登場用)。
func _intro_hide(hidden: bool) -> void:
	if _has_sprite:
		_sprite.visible = not hidden


## 身體附近的一個點在場景裡的位置:forward 是往面向的方向幾像素,up 是離腳底多高。
func _intro_point(forward: float, up: float) -> Vector2:
	return global_position + Vector2(facing * forward, -up)


## 把演出放在場上的東西記下來,演完自動清掉;回傳它在清單裡是第幾個。
func _intro_keep(node: Node) -> int:
	_intro_props.append(node)
	return _intro_props.size() - 1


## 清單裡第幾個道具(Node2D);已經消失或不是 Node2D 就回傳 null。
func _intro_node(index: int) -> Node2D:
	if index < 0 or index >= _intro_props.size() or not is_instance_valid(_intro_props[index]):
		return null
	return _intro_props[index] as Node2D


## 同上,道具是色塊 / 光球(_spawn_rect 做出來的)的版本。
func _intro_rect(index: int) -> ColorRect:
	if index < 0 or index >= _intro_props.size() or not is_instance_valid(_intro_props[index]):
		return null
	return _intro_props[index] as ColorRect


## 把清單裡第幾個道具拿掉;fade 大於 0 就先淡出這麼多秒。
func _intro_drop(index: int, fade: float = 0.0) -> void:
	if index < 0 or index >= _intro_props.size() or not is_instance_valid(_intro_props[index]):
		return
	var node := _intro_props[index]
	if fade <= 0.0 or not (node is CanvasItem):
		node.queue_free()
		return
	var tween := node.create_tween()
	tween.tween_property(node, "modulate:a", 0.0, fade)
	tween.tween_callback(node.queue_free)


## 給觸控按鈕的提示:招式一現在是不是強化版(是的話按鈕周圍會冒出黑閃的光芒)。
func skill1_empowered() -> bool:
	return false


## 同上,招式二的版本(乙骨里香在場時的黑閃拳)。
func skill2_empowered() -> bool:
	return false


## 給電腦對手的提示:技能二要按住幾秒(可以蓄力的招式用)。預設點一下就好。
func ai_skill2_hold() -> float:
	return 0.0


## 給電腦對手的提示:技能一要按住幾秒(按住會連發的招式用)。預設點一下就好。
func ai_skill_hold() -> float:
	return 0.0


## 給電腦對手的提示:正按著招式一邊走邊凝聚(例如自來也的螺旋丸);ai_charge_done 是該放開了。
func ai_charging() -> bool:
	return false


func ai_charge_done() -> bool:
	return true


## 同上:凝聚的時候要不要先和對手保持距離(還沒凝聚到想要的程度)。
func ai_charge_keeps_away() -> bool:
	return false


## 給電腦對手的提示:現在該不該按住大招集氣(例如自來也的仙人能量);ai_gathering 是正在集。
func ai_wants_gather() -> bool:
	return false


func ai_gathering() -> bool:
	return false


## 給電腦對手的提示:自己現在是不是有破綻(出手很慢的招式還沒放出來、或正在收招),貼身的對手與其閃開不如直接打。
func ai_open() -> bool:
	return false


## 會飛的角色(例如芙莉蓮的飛行魔法)給電腦的提示:
## ai_wants_fly 是現在該不該按跳躍起飛(在地上先跳、在空中再按一次);ai_flying 是正在飛;
## ai_fly_done 是該解除飛行了(電腦會再按一次跳);ai_fly_low 已經沒有用(飛行的高度是自動的)。
func ai_wants_fly() -> bool:
	return false


func ai_flying() -> bool:
	return false


func ai_fly_done() -> bool:
	return false


func ai_fly_low() -> bool:
	return false


## 給電腦對手的提示:這個角色放出、即將落在場上的範圍攻擊,讓電腦知道要閃。
## 每一項是 {x, half_width, time}:中心位置、半寬、離判定結束還有幾秒。
## 只打某一條縱深的招式要再帶 ground(那條線的 ground_y)與 reach(縱深上打得到多遠,不給就是 LANE_REACH):
## 電腦會往裡或往外走開。沒帶 ground 的當作整個縱深都打得到,只能左右走開。
## 另外可以帶 block(一整條射線,左右躲不掉)、aimed(瞄準著人打的,衝上去也沒用)。
func ai_hazards() -> Array[Dictionary]:
	return []


## 給電腦對手的提示:這個角色現在開著「整個場地都打得到、躲不掉」的持續傷害(領域之類)。
## 電腦在這段時間不會站著等、也不會跳(在空中被打到會一直被打浮起來),只會壓上去打。
func ai_field_active() -> bool:
	return false


## 給電腦對手的提示:招式一、招式二、大招在縱深上打得到多遠(對手的縱深差在這之內,電腦才會放)。
## 整個場地都打得到的招式(領域之類)覆寫成 INF;不用打到人的招式(強化、召喚)也是 INF。
func ai_skill_lane() -> float:
	return LANE_REACH


func ai_skill2_lane() -> float:
	return LANE_REACH


func ai_super_lane() -> float:
	return LANE_REACH


## 給電腦對手的提示:技能一、技能二在離對手多遠以內才值得使用。預設不限距離。
func ai_skill_range() -> float:
	return INF


func ai_skill2_range() -> float:
	return INF


## 給電腦對手的提示:技能二現在放不放得出來。預設要有 1 格氣;不用氣的角色覆寫。
func ai_skill2_ready() -> bool:
	return energy >= SPECIAL_COST


## 給電腦對手的提示:要保留多少氣給角色專屬招式,不花在通用大招上。
func ai_energy_reserve() -> int:
	return 0


## 給電腦對手的提示:現在是不是在存氣(先不放耗氣的招式),準備放耗氣量大的超必殺。
## 超必殺很貴的角色覆寫這個函式,並參考 ai_saves_this_round。
func ai_saving_energy() -> bool:
	return false


## 電腦每回合選擇存氣的機率。超必殺特別貴、存氣代價很高的角色可以調低。
func _ai_save_chance() -> float:
	return AI_SAVE_CHANCE


## 給電腦對手的提示:現在放超必殺會不會被打斷。施法時間長、耗氣又多的角色覆寫。
func ai_super_is_safe() -> bool:
	return true


## 對手離得夠遠,或被擊飛、倒地、定身,來不及打斷自己施法。
func _ai_opponent_cannot_interrupt(room: float = 420.0) -> bool:
	if opponent == null:
		return true
	if opponent.state in [State.LAUNCHED, State.DOWN, State.STUNNED]:
		return true
	return absf(opponent.global_position.x - global_position.x) > room


## 給電腦對手的提示:現在是不是該優先放超必殺(例如條件難得湊齊的招式)。
func ai_wants_super() -> bool:
	return false


## 倒地、起身、脫出與 KO 期間無敵。被擊飛在空中時仍然可以被追打,
## 只有連段到達上限的那次擊飛例外。
func is_invulnerable() -> bool:
	if state == State.LAUNCHED:
		return _launch_protected
	return state in [State.KO, State.DOWN, State.GETUP, State.BURST, State.SCRIPTED]


## 吸引類的招式(蒼、順轉「蒼」)能不能拉動這個角色。
func is_immovable() -> bool:
	return is_invulnerable()


## 現在能不能用受擊脫出:地面硬直中,或是在空中被追打時。
func can_escape() -> bool:
	if _escape_lock > 0.0:
		return false
	return state == State.HITSTUN or (state == State.LAUNCHED and not _launch_protected)


## 接下來這段時間內不能用受擊脫出(被「打中就逃不掉」的招式命中時由對手呼叫)。
func lock_escape(duration: float) -> void:
	if puppet_of != null:
		puppet_of.lock_escape(duration)
		return
	_escape_lock = maxf(_escape_lock, duration)


## 瞬間移到對手背後 offset 的位置,並轉身面向對手。
func _move_behind_opponent(offset: float) -> void:
	var side := int(signf(opponent.global_position.x - global_position.x))
	if side == 0:
		side = facing
	var target_x := opponent.global_position.x + side * offset
	if target_x < arena_min_x or target_x > arena_max_x:
		# 對手貼在畫面邊緣,背後沒有空間:改為瞬移到對手面前。
		side = -side
		target_x = opponent.global_position.x + side * offset
	global_position.x = target_x
	join_lane(opponent)
	velocity = Vector2.ZERO
	facing = -side


## 受擊脫出:無敵並把附近的對手彈開,不造成傷害。
func _start_burst() -> void:
	velocity = Vector2.ZERO
	Sfx.play("burst")
	_set_state(State.BURST, true)
	# 往外擴散的衝擊波,最後擴到脫出的作用半徑
	var center := global_position + Vector2(0, -BODY_SIZE.y / 2.0)
	_spawn_effect("ring", center, Color(1.0, 1.0, 0.75), BURST_RADIUS / (22.5 * _effect_scale))
	_spawn_effect("spark", center, Color(1.0, 1.0, 0.75), 2.0)
	if opponent != null and global_position.distance_to(opponent.global_position) <= BURST_RADIUS:
		opponent.blown_away(self)


## 被對手的受擊脫出彈開。
func blown_away(source: Fighter) -> void:
	if puppet_of != null:
		puppet_of.blown_away(source)
		return
	if state in [State.KO, State.DOWN, State.GETUP, State.LAUNCHED, State.BURST, State.SCRIPTED]:
		return
	var away := int(signf(global_position.x - source.global_position.x))
	if away == 0:
		away = -source.facing
	_set_hitbox(false)
	velocity = Vector2(away * 500.0, -420.0)
	_set_state(State.LAUNCHED, true)

func _start_attack(move: AttackData, combo_step: int) -> void:
	_move = move
	_combo_step = combo_step
	if combo_step < 0:
		_attack_anim = "air_attack"
	elif combo_step < _ground_moves.size():
		_attack_anim = "attack%d" % (combo_step + 1)
	else:
		_attack_anim = "super" if move == _super_move else "special"
	_combo_queued = false
	_slash_shown = false
	_hit_targets.clear()
	var shape := _hit_shape.shape as RectangleShape2D
	shape.size = move.hitbox_size
	var offset := Vector2(move.hitbox_offset.x * facing, move.hitbox_offset.y)
	_hit_shape.position = offset
	_hit_base_y = offset.y
	_hit_visual.color = move.color
	_hit_visual.size = move.hitbox_size
	_hit_visual.position = offset - move.hitbox_size / 2.0
	if combo_step >= 0:
		velocity.x = facing * move.lunge
	_set_state(State.ATTACK, true)
	Sfx.play("special" if combo_step == SPECIAL_STEP else "swing")


func _end_attack() -> void:
	_set_hitbox(false)
	_set_state(State.IDLE)


func _check_hits() -> void:
	# 攻擊框跟著對手的縱深上下移:縱深差在打得到的範圍內時,高低的判定就和站在同一條線上一樣
	if opponent != null:
		_hit_shape.position.y = _hit_base_y + clampf(opponent.ground_y - ground_y, -LANE_REACH, LANE_REACH)
	for area in _hitbox.get_overlapping_areas():
		var target := area.get_parent() as Fighter
		if target == null or target == self or target == puppet_of or _hit_targets.has(target):
			continue
		if not lane_hits(target):
			continue  # 縱深差太多:打不到。判定還在的期間他走進來的話還是會中
		_hit_targets.append(target)
		target.take_hit(_effective_move(_move), self)
		_on_attack_hit(target, _move)


## 替身挨了一下、被定身(它自己沒擋下來)。有替身的角色覆寫:把這一下算在自己身上。
func puppet_was_hit(_move: AttackData, _attacker: Fighter) -> void:
	pass


func puppet_was_stunned(_duration: float, _damage: int, _damage_scale: float) -> void:
	pass


## 實際套用到對手身上的招式數值。子類別可覆寫來做傷害強化等效果。
func _effective_move(move: AttackData) -> AttackData:
	return move


## 自己的招式命中對手後呼叫。子類別可覆寫來做追擊等效果。
func _on_attack_hit(_target: Fighter, _move: AttackData) -> void:
	pass


## 超必殺的耗氣量。子類別可依狀態改變。
func super_cost() -> int:
	return SUPER_COST


func escape_cost() -> int:
	return ESCAPE_COST


## 移動速度。天生跑得快、或有加速狀態的角色覆寫。
func move_speed() -> float:
	return MOVE_SPEED


## 受到傷害的倍率。有減傷狀態的角色覆寫。
func _damage_taken_scale() -> float:
	return 1.0


## 實際受到傷害的倍率:角色自己的減傷,乘上身上的「破防」狀態,再乘上對手的攻擊倍率。
func _taken_scale() -> float:
	var dealt := opponent.damage_scale if opponent != null else 1.0
	return _damage_taken_scale() * (_break_scale if guard_broken() else 1.0) * dealt


## 被招式命中。倒地、起身、脫出與 KO 期間無敵;浮空時可以被連擊。
func take_hit(move: AttackData, attacker: Fighter) -> void:
	if puppet_of != null:
		# 替身被打到:自己的防禦手段(格檔、無下限…)都沒擋下來才會走到這裡,這一下算在主人身上
		puppet_of.puppet_was_hit(move, attacker)
		return
	if is_invulnerable():
		return
	var away := int(signf(global_position.x - attacker.global_position.x))
	if away == 0:
		away = attacker.facing

	_set_hitbox(false)
	_stop_tumble()
	var tumbles := move.launches and move.tumbles
	var damage := _register_hit(move.damage, move.light_combo)
	_set_health(health - damage)
	Sfx.play("ko" if health <= 0 else ("hit_heavy" if move.launches else "hit_light"))
	add_energy(int(damage * ENERGY_PER_DAMAGE_TAKEN))
	if move.builds_energy:
		attacker.add_energy(int(damage * ENERGY_PER_DAMAGE_DEALT))
	if health <= 0:
		# 被翻滾擊飛的招式打倒:一樣滾到場邊
		velocity = Vector2(away * move.knockback.x, move.knockback.y) if tumbles else Vector2(away * 350.0, -450.0)
		_set_state(State.KO, true)
		if tumbles:
			_begin_tumble(away)
		defeated.emit(self)
	elif _combo_hits >= COMBO_HIT_LIMIT and not move.ignores_combo_limit:
		# 連段到達上限:強制擊飛倒地,落地前不能再被追打,結束這段連段。
		velocity = Vector2(away * move.knockback.x, move.knockback.y) if move.launches else Vector2(away * 320.0, -420.0)
		_set_state(State.LAUNCHED, true)
		_launch_protected = true
		if tumbles:
			_begin_tumble(away)
	elif move.launches:
		velocity = Vector2(away * move.knockback.x, move.knockback.y)
		_set_state(State.LAUNCHED, true)
		if tumbles:
			_begin_tumble(away)
	elif state == State.LAUNCHED or not on_ground():
		# 浮空中被打:再往上彈一下,落地前可以繼續被連擊。
		# 空中沒有地面摩擦,水平擊退要縮小,不然第二下就會被推出攻擊範圍。
		velocity = Vector2(away * move.knockback.x * AIR_HIT_PUSH_SCALE, AIR_HIT_POP)
		_set_state(State.LAUNCHED, true)
	elif state == State.STUNNED:
		# 定身中被普通招式打到:扣血但維持定身,不重置時間。
		velocity.x = 0.0
	else:
		velocity.x = away * move.knockback.x
		_stun_time = move.hitstun
		_set_state(State.HITSTUN, true)
	# 這一下把自己打到半空的話,記下是不是招式打的(普通攻擊不算),之後撞牆才知道算誰的
	_wall_credit = null
	if state == State.LAUNCHED and not attacker.hit_is_normal(move):
		_wall_credit = attacker.puppet_of if attacker.puppet_of != null else attacker
	_hit_feedback(attacker, move.launches or health <= 0)


# ---------- 工具 ----------

func _set_state(new_state: State, force: bool = false) -> void:
	if new_state == state and not force:
		return
	state = new_state
	_state_time = 0.0
	# 開始一個新動作:之前緩衝的按鍵已經用掉了
	if new_state in [State.ATTACK, State.JUMP, State.CAST, State.BURST, State.GETUP]:
		_buffer.clear()
	_anim_restart = true
	_launch_protected = false
	if new_state != State.STUNNED:
		_sink = 0.0
	if new_state != State.LAUNCHED and new_state != State.KO:
		_stop_tumble()
	if new_state != State.LAUNCHED:
		_wall_credit = null
	if new_state == State.IDLE:
		_end_combo()


## 記錄一次受擊,回傳套用連段衰減後的實際傷害。
## light 為 true 的這一下不加深衰減:連段數照加,但之後的傷害不會因為它再變低。
func _register_hit(raw_damage: int, light: bool = false) -> int:
	var scale_factor := maxf(1.0 - COMBO_DAMAGE_STEP * (_combo_hits - _combo_light), COMBO_DAMAGE_FLOOR)
	if light:
		_combo_light += 1
	if state == State.STUNNED:
		scale_factor *= _stun_damage_scale
	scale_factor *= _taken_scale()
	var damage := maxi(int(round(raw_damage * scale_factor)), 1) if raw_damage > 0 else 0
	_combo_hits += 1
	_combo_damage += damage
	combo_changed.emit(_combo_hits, _combo_damage)
	return damage


func _end_combo() -> void:
	if _combo_hits == 0:
		return
	_combo_hits = 0
	_combo_light = 0
	_combo_damage = 0
	combo_changed.emit(0, 0)


func _set_health(value: int) -> void:
	health = clampi(value, 0, max_health)
	health_changed.emit(health, max_health)


func add_energy(amount: int) -> void:
	if amount > 0 and energy_sealed():
		return
	if amount > 0 and energy_gain_scale != 1.0:
		amount = int(round(amount * energy_gain_scale))
	_set_energy(energy + amount)


## 氣閉:這段時間內無法以任何方式累積氣量;已經有的氣照常可以使用。
func seal_energy(duration: float) -> void:
	if puppet_of != null:
		puppet_of.seal_energy(duration)
		return
	_energy_seal_time = maxf(_energy_seal_time, duration)
	_show_status_label()


## 破防:這段時間內受到的所有傷害變成 scale 倍。
func break_guard(duration: float, scale_factor: float) -> void:
	if puppet_of != null:
		puppet_of.break_guard(duration, scale_factor)
		return
	if state == State.KO:
		return
	_break_time = maxf(_break_time, duration)
	_break_scale = scale_factor
	_show_status_label()


func guard_broken() -> bool:
	return _break_time > 0.0


## 陷入回憶:這段時間內放不出任何招式(招式一、招式二、大招、超必殺);普攻、移動與脫出照常。
func haunt(duration: float) -> void:
	if puppet_of != null:
		puppet_of.haunt(duration)
		return
	if state == State.KO:
		return
	_haunt_time = maxf(_haunt_time, duration)
	_show_status_label()


func haunted() -> bool:
	return _haunt_time > 0.0


## 緩速:這段時間內走路(含往裡、往外走)與空中移動的速度變成 scale 倍。
func slow(duration: float, scale_factor: float) -> void:
	if puppet_of != null:
		puppet_of.slow(duration, scale_factor)
		return
	if state == State.KO:
		return
	_slow_time = maxf(_slow_time, duration)
	_slow_scale = scale_factor
	_show_status_label()


func slowed() -> bool:
	return _slow_time > 0.0


func _slow_factor() -> float:
	return _slow_scale if slowed() else 1.0


## 燒傷:這段時間內每秒固定扣 per_second 點血(每半秒扣一次);不會把人扣到倒下。
## 已經在燒的時候再被燒到,時間取比較長的。
func scorch(duration: float, per_second: float) -> void:
	if puppet_of != null:
		puppet_of.scorch(duration, per_second)
		return
	if state == State.KO:
		return
	if not scorched():
		_scorch_clock = 0.5
	_scorch_time = maxf(_scorch_time, duration)
	_scorch_rate = per_second
	_show_status_label()


func scorched() -> bool:
	return _scorch_time > 0.0


func _tick_scorch(delta: float) -> void:
	_scorch_clock -= delta
	if _scorch_clock > 0.0:
		return
	_scorch_clock += 0.5
	if state == State.KO or state == State.SCRIPTED:
		return
	_set_health(maxi(health - maxi(int(round(_scorch_rate * 0.5)), 1), 1))
	_spawn_effect("spark", global_position + Vector2(0, -BODY_SIZE.y * 0.5), Color(1.0, 0.55, 0.2), 0.7)


## 裂傷:每一層在 duration 秒內每秒扣 per_second 點血,各自計時、各自消失;不會把人扣到倒下。
## 最多同時 LACERATE_MAX 層:滿了還再中,就把最快要消失的那一層換成新的。
func lacerate(duration: float, per_second: float, stacks: int = 1) -> void:
	if puppet_of != null:
		puppet_of.lacerate(duration, per_second, stacks)
		return
	if state == State.KO:
		return
	for i in stacks:
		if _lacerate_left.size() >= LACERATE_MAX:
			var oldest := 0
			for index in _lacerate_left.size():
				if _lacerate_left[index] < _lacerate_left[oldest]:
					oldest = index
			_lacerate_left.remove_at(oldest)
			_lacerate_clocks.remove_at(oldest)
		_lacerate_left.append(duration)
		_lacerate_clocks.append(1.0)
	_lacerate_time = maxf(_lacerate_time, duration)
	_lacerate_rate = per_second
	_show_status_label()


func lacerated() -> bool:
	return not _lacerate_left.is_empty()


func lacerate_stacks() -> int:
	return _lacerate_left.size()


## 裂傷的每一層各自每秒扣一次血,扣血的時候傷口上閃一道血痕。
func _tick_lacerate(delta: float) -> void:
	var cuts := 0
	var index := 0
	_lacerate_time = 0.0
	while index < _lacerate_left.size():
		_lacerate_left[index] -= delta
		_lacerate_clocks[index] -= delta
		if _lacerate_clocks[index] <= 0.001:
			_lacerate_clocks[index] += 1.0
			cuts += 1
		if _lacerate_left[index] <= 0.001:
			_lacerate_left.remove_at(index)
			_lacerate_clocks.remove_at(index)
		else:
			_lacerate_time = maxf(_lacerate_time, _lacerate_left[index])
			index += 1
	if cuts == 0 or state == State.KO or state == State.SCRIPTED:
		return
	_set_health(maxi(health - maxi(int(round(_lacerate_rate * cuts)), 1), 1))
	var chest := global_position + Vector2(0, -BODY_SIZE.y * 0.5)
	for i in cuts:
		var cut := _spawn_rect(Vector2(randf_range(22.0, 34.0), 3), Color(0.9, 0.12, 0.16, 0.95),
				chest + Vector2(randf_range(-14.0, 14.0), randf_range(-30.0, 30.0)), 2)
		cut.rotation = randf_range(-0.9, 0.9)
		var tween := cut.create_tween()
		tween.tween_property(cut, "modulate:a", 0.0, 0.3)
		tween.tween_callback(cut.queue_free)


## 流血:這段時間內每秒扣掉「當下血量」的 rate(0.005 就是 0.5%);不會把人扣到倒下。
func bleed(duration: float, rate: float) -> void:
	if puppet_of != null:
		puppet_of.bleed(duration, rate)
		return
	if state == State.KO:
		return
	if not bleeding():
		_bleed_clock = 1.0
	_bleed_time = maxf(_bleed_time, duration)
	_bleed_rate = rate
	_show_status_label()


func bleeding() -> bool:
	return _bleed_time > 0.0


## 流血每秒扣一次血,並滴下幾滴血。
func _tick_bleed(delta: float) -> void:
	_bleed_clock -= delta
	if _bleed_clock > 0.0:
		return
	_bleed_clock += 1.0
	if state == State.KO or state == State.SCRIPTED:
		return
	_set_health(maxi(health - maxi(int(round(health * _bleed_rate)), 1), 1))
	for i in 3:
		var drop := _spawn_rect(Vector2(4, 6), Color(0.75, 0.08, 0.12, 0.95), global_position + Vector2(randf_range(-16.0, 16.0), -BODY_SIZE.y * randf_range(0.35, 0.7)), 2)
		var tween := drop.create_tween()
		tween.tween_property(drop, "position:y", drop.position.y + randf_range(26.0, 44.0), 0.35)
		tween.parallel().tween_property(drop, "modulate:a", 0.0, 0.35)
		tween.tween_callback(drop.queue_free)


## 頭上那一行狀態文字(氣閉、破防):第一次用到才建立。
func _show_status_label() -> void:
	if _seal_label == null:
		_seal_label = Label.new()
		_seal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_seal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_seal_label.add_theme_font_size_override("font_size", 14)
		_seal_label.add_theme_color_override("font_color", Color(0.78, 0.74, 0.92))
		_seal_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_seal_label.add_theme_constant_override("outline_size", 5)
		_seal_label.size = Vector2(240, 20)
		# 放在各角色自己的狀態文字上面一行
		_seal_label.position = Vector2(-120, -BODY_SIZE.y - 86)
		add_child(_seal_label)
	_update_seal_label()


func energy_sealed() -> bool:
	return _energy_seal_time > 0.0


func _tick_energy_seal(delta: float) -> void:
	if _energy_seal_time <= 0.0 and _break_time <= 0.0 and _haunt_time <= 0.0 and _slow_time <= 0.0 and _bleed_time <= 0.0 \
			and _scorch_time <= 0.0 and _lacerate_left.is_empty():
		return
	_energy_seal_time = maxf(_energy_seal_time - delta, 0.0)
	_break_time = maxf(_break_time - delta, 0.0)
	_haunt_time = maxf(_haunt_time - delta, 0.0)
	_slow_time = maxf(_slow_time - delta, 0.0)
	if _bleed_time > 0.0:
		_bleed_time = maxf(_bleed_time - delta, 0.0)
		_tick_bleed(delta)
	if _scorch_time > 0.0:
		_scorch_time = maxf(_scorch_time - delta, 0.0)
		_tick_scorch(delta)
	if not _lacerate_left.is_empty():
		_tick_lacerate(delta)
	_update_seal_label()


func _update_seal_label() -> void:
	if _seal_label == null:
		return
	var parts: PackedStringArray = []
	if energy_sealed():
		parts.append("氣閉 %d" % ceili(_energy_seal_time))
	if guard_broken():
		parts.append("破防 %d" % ceili(_break_time))
	if haunted():
		parts.append("回憶 %d" % ceili(_haunt_time))
	if bleeding():
		parts.append("流血 %d" % ceili(_bleed_time))
	if slowed():
		parts.append("緩速 %d" % ceili(_slow_time))
	if scorched():
		parts.append("燒傷 %d" % ceili(_scorch_time))
	if lacerated():
		parts.append("裂傷×%d %d" % [_lacerate_left.size(), ceili(_lacerate_time)])
	_seal_label.text = "  ".join(parts)


func _set_energy(value: int) -> void:
	energy = clampi(value, 0, max_energy)
	energy_changed.emit(energy, max_energy)


func _spend_energy(cost: int) -> bool:
	if energy < cost:
		return false
	_set_energy(energy - cost)
	return true


func _set_hitbox(enabled: bool) -> void:
	_hit_shape.disabled = not enabled
	# 攻擊範圍的色塊只在沒有特效素材時當後備;平常由 _show_slash 的刀光表示
	_hit_visual.visible = enabled and _effect_frames == null


# ---------- 縱深 ----------

## 腳是不是踩在地上(取代 CharacterBody2D 的 is_on_floor:每個人腳下的地面高度不一樣,不靠物理引擎的地板)。
func on_ground() -> bool:
	return _grounded


## 離地多高(站在地上是 0)。
func height() -> float:
	return ground_y - global_position.y


## 和另一個人的縱深差(永遠是正的)。
func lane_gap(other: Fighter) -> float:
	return absf(ground_y - other.ground_y)


## 這一下在縱深上打不打得到 target。lane_reach 是這一招打得到多遠(大範圍的招式可以給大一點);
## from_ground 是招式所在的縱深,不給就是自己現在站的地方。
func lane_hits(target: Fighter, lane_reach: float = LANE_REACH, from_ground: float = NAN) -> bool:
	return absf(target.ground_y - (ground_y if is_nan(from_ground) else from_ground)) <= lane_reach


## 往裡、往外走的速度。跑得快的角色在縱深上也快。
func lane_speed() -> float:
	return LANE_SPEED * move_speed() / MOVE_SPEED


## 在縱深上移動 amount(正的往外);離地的高度不變。回傳實際移動了多少(到場地邊緣會被擋住)。
func lane_step(amount: float) -> float:
	var target := clampf(ground_y + amount, LANE_TOP, LANE_BOTTOM)
	var moved := target - ground_y
	ground_y = target
	global_position.y += moved
	return moved


## 往某個縱深靠過去,一次最多移動 step。被吸過去、被拖著走的時候用。
func lane_toward(target_ground: float, step: float) -> void:
	lane_step(move_toward(ground_y, target_ground, step) - ground_y)


## 直接換到某個縱深,離地的高度不變(瞬身到對手身邊這類)。
func set_lane(target_ground: float) -> void:
	lane_step(target_ground - ground_y)


func join_lane(other: Fighter) -> void:
	if other != null:
		set_lane(other.ground_y)


## 只換腳下的地面,人在畫面上的位置不動(被抓住、被別人擺到某個位置之後用:之後就照新的地面落下)。
func adopt_ground(target_ground: float) -> void:
	ground_y = clampf(target_ground, LANE_TOP, LANE_BOTTOM)


## 每一格移動完之後:落到自己腳下的地面就站住。演出中的位置由演出的一方決定,不管。
func _settle_on_ground() -> void:
	if state == State.SCRIPTED:
		_grounded = global_position.y >= ground_y - 0.5
		return
	if global_position.y >= ground_y and velocity.y >= 0.0:
		global_position.y = ground_y
		velocity.y = 0.0
		_grounded = true
	else:
		_grounded = false


func _build_shadow() -> void:
	_shadow = Polygon2D.new()
	var points := PackedVector2Array()
	for i in 18:
		points.append(Vector2(cos(TAU * i / 18.0) * 33.0, sin(TAU * i / 18.0) * 8.0))
	_shadow.polygon = points
	_shadow.color = Color(0.0, 0.0, 0.02, 0.5)
	_shadow.z_as_relative = false
	_shadow.z_index = -3  # 在所有角色後面、地面的圖(-4)上面
	add_child(_shadow)
	move_child(_shadow, 0)


## 影子留在腳下的地面上:跳得越高越小。人看不見的時候(瞬身、躲起來)影子也不見。
func _update_shadow() -> void:
	# 站得比較外面(靠近鏡頭)的人畫在前面
	if opponent != null and puppet_of == null:
		z_index = 1 if ground_y > opponent.ground_y else 0
	var shown := _sprite.visible if _has_sprite else _body.visible
	_shadow.visible = shown
	if not shown:
		return
	var above := maxf(height(), 0.0)
	_shadow.position = Vector2(0.0, above)
	_shadow.scale = Vector2.ONE * clampf(1.0 - above / 420.0, 0.45, 1.0)


func _apply_friction(delta: float) -> void:
	if on_ground():
		velocity.x = move_toward(velocity.x, 0.0, GROUND_FRICTION * delta)


func _landed() -> bool:
	return on_ground() and velocity.y >= 0.0


func _face_opponent() -> void:
	if opponent == null:
		return
	var diff := opponent.global_position.x - global_position.x
	if absf(diff) > 1.0:
		facing = int(signf(diff))


## 在場景中放一個色塊。接近正方形的會自動畫成點陣的光球(orb_animation 可以改成 "void" 漩渦),
## 長條形的維持色塊(斬擊線、光束)。
func _spawn_rect(rect_size: Vector2, color: Color, center: Vector2, z: int = 1, orb_animation: String = "orb") -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = color
	rect.size = rect_size
	rect.pivot_offset = rect_size / 2.0
	rect.position = center - rect_size / 2.0
	rect.z_index = z
	get_parent().add_child(rect)
	# 接近正方形的色塊都是「一團咒力」:改畫成點陣的光球,色塊本身隱藏
	if rect_size.x >= 14.0 and absf(rect_size.x - rect_size.y) <= rect_size.x * 0.2 and _effect_source(orb_animation) != null:
		_dress_as_orb(rect, color, orb_animation)
	return rect


## 在色塊上貼一顆光球的圖,大小跟著色塊變(招式會改色塊的 size 來表現蓄力變大)。
## animation 是 "orb"(光球)或 "void"(黑洞般的漩渦)。
func _dress_as_orb(rect: ColorRect, color: Color, animation: String) -> void:
	rect.color = Color(color, 0.0)
	var frames := _effect_source(animation)
	# 光球在圖上的直徑:pixelfx 的見 ORB_ART_DIAMETER,自己畫的約 30 像素
	var diameter: float = ORB_ART_DIAMETER.get(animation, 30.0) if frames == _fx_frames else 30.0
	var orb := AnimatedSprite2D.new()
	orb.sprite_frames = frames
	orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# 灰階的圖染色後偏暗,把顏色提亮一點才有發光的感覺
	orb.modulate = Color(color.lightened(0.4), maxf(color.a, 0.9)) if frames == _fx_frames else color
	rect.add_child(orb)
	orb.play(animation)
	var fit := func() -> void:
		orb.position = rect.size / 2.0
		orb.scale = Vector2.ONE * rect.size.x / diameter
	fit.call()
	rect.resized.connect(fit)


## 把染色用的顏色調亮(分量可以超過 1)。灰階的特效圖染色後偏暗,斬擊、爪痕這類要「發亮」的用這個。
func _bright(color: Color, amount: float = 1.5) -> Color:
	return Color(color.r * amount, color.g * amount, color.b * amount, color.a)


## 在色塊上貼一張特效圖(色塊本身隱藏),圖跟著色塊移動、旋轉;判定仍然照色塊的大小算。
## 素材沒載到就維持色塊,回傳 null。
func _dress_rect(rect: ColorRect, animation: String, color: Color, size: float = 1.0, flip: bool = false) -> AnimatedSprite2D:
	var frames := _effect_source(animation)
	if frames == null:
		return null
	rect.color = Color(color, 0.0)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate = color
	sprite.position = rect.size / 2.0
	sprite.scale = Vector2(-1.0 if flip else 1.0, 1.0) * _effect_scale_of(frames) * size
	rect.add_child(sprite)
	sprite.play(animation)
	return sprite


## 召喚物(式神、里香)的點陣圖:回傳一個已經在播 animation 的 Sprite,由呼叫的人放進場景。
## 圖都朝右;原點在圖的對齊點(鷲是身體中心,玉犬與里香是腳底)。素材沒載到時回傳 null。
func _summon_sprite(animation: String) -> AnimatedSprite2D:
	return _sheet_sprite(SUMMONS_FX_DIR, animation)


## 從某一組點陣圖(資料夾裡的 sheet.png + sheet.json)拿一個已經在播 animation 的 Sprite,
## 由呼叫的人放進場景。每一組第一次用到才載入,之後共用。素材沒載到時回傳 null。
func _sheet_sprite(dir: String, animation: String) -> AnimatedSprite2D:
	if not _sheets.has(dir):
		_sheets[dir] = SpriteSheetLoader.load_character(dir)
	var data: Dictionary = _sheets[dir]
	if data.is_empty() or not data.frames.has_animation(animation):
		return null
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = data.frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * data.scale
	sprite.play(animation)
	return sprite


## 從某一組點陣圖拿一個循環播放的小道具(苦無、光球、印記…)放進場景,回傳裝著它的節點;
## 節點的原點就是圖的對齊點。素材沒載到時用一塊 fallback_size 大小的色塊代替。
func _sheet_prop(dir: String, animation: String, fallback_size: Vector2, color: Color) -> Node2D:
	var holder := Node2D.new()
	holder.z_index = 3
	var sprite := _sheet_sprite(dir, animation)
	if sprite != null:
		holder.add_child(sprite)
	else:
		var rect := ColorRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.color = color
		rect.size = fallback_size
		rect.position = -fallback_size / 2.0
		holder.add_child(rect)
	get_parent().add_child(holder)
	return holder


## 播放某一組點陣圖裡的一次性特效(播完自己消失),回傳那個 Sprite。素材沒載到時回傳 null。
func _spawn_sheet_effect(dir: String, animation: String, at: Vector2) -> AnimatedSprite2D:
	var sprite := _sheet_sprite(dir, animation)
	if sprite == null:
		return null
	sprite.z_index = 3
	get_parent().add_child(sprite)
	sprite.global_position = at
	sprite.animation_finished.connect(sprite.queue_free)
	return sprite


## 先把某一組點陣圖載進來,免得招式第一次放出來的那一刻才載入而頓一下。
func _preload_sheet(dir: String) -> void:
	if not _sheets.has(dir):
		_sheets[dir] = SpriteSheetLoader.load_character(dir)


## 畫面正中央在場景裡的座標(鏡頭會跟著角色移動)。領域的背景用這個對齊,才會一直鋪滿畫面。
func _screen_center() -> Vector2:
	var camera := get_viewport().get_camera_2d()
	return camera.get_screen_center_position() if camera != null else global_position + Vector2(0, -250)


## 換召喚物正在播的動畫(已經在播同一個就不動)。figure 是裝著 Sprite 的節點;用色塊暫代的沒有 Sprite,就什麼都不做。
func _summon_play(figure: Node2D, animation: String) -> void:
	if not is_instance_valid(figure):
		return
	var sprite := figure.get_node_or_null("Sprite") as AnimatedSprite2D
	if sprite != null and sprite.animation != animation and sprite.sprite_frames.has_animation(animation):
		sprite.play(animation)


## 招式名稱浮字。sound 是同時要播的音效名稱(見 Sfx.SOUNDS),留空就不播。
func _callout(text: String, color: Color, sound: String = "") -> void:
	if not sound.is_empty():
		Sfx.play(sound)
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", color.lightened(0.4))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	label.size = Vector2(400, 60)
	label.position = global_position + Vector2(-200, -200)
	label.z_index = 2
	get_parent().add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 40.0, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7)
	tween.tween_callback(label.queue_free)


## 黑閃的演出:招式名稱浮字、整個畫面閃過黑白的集中線,接著命中點炸開黑紅色的閃電。
## 沒有點陣特效時,是黑色與紅色交錯的閃電狀線條。
func _black_flash_effect(center: Vector2) -> void:
	_callout("黑閃", BLACK_FLASH_COLOR, "black_flash")
	if _spawn_effect("blackflash", center, Color.WHITE, 1.3, randf() < 0.5) != null:
		_impact_frame()
		return
	for i in 7:
		var bolt := _spawn_rect(Vector2(randf_range(120, 210), 7), Color(0.05, 0.02, 0.04) if i % 2 == 0 else BLACK_FLASH_COLOR, center, 3)
		bolt.rotation = randf_range(-PI, PI)
		var tween := bolt.create_tween()
		tween.tween_property(bolt, "modulate:a", 0.0, 0.28)
		tween.tween_callback(bolt.queue_free)


## 全螢幕的衝擊畫面:黑白的集中線蓋滿整個畫面,閃幾格就散開(介面仍然看得到)。
func _impact_frame() -> void:
	var frame := _spawn_effect("impact", _screen_center())
	if frame == null:
		return
	# 圖是 320x180,放大到蓋得住整個畫面(寬螢幕手機會比 16:9 更寬)
	var view := get_viewport().get_visible_rect().size
	frame.scale = Vector2.ONE * maxf(view.x / 320.0, view.y / 180.0) * 1.06
	frame.z_index = 50


## 進入強化狀態的那一刻,從腳底湧出一陣咒力(之後的狀態只用身體變色表示)。
func _power_burst(color: Color, size: float = 0.85) -> void:
	_spawn_effect("powerup", global_position, _bright(color), size, false, 0.0, true)


## 瞬身:原地留下一道散成光點的人影,出現的位置則是光點聚成人影。
## 在移動之前呼叫 _vanish_effect(),移動之後呼叫 _appear_effect()。素材沒載到時 _vanish_effect() 回傳 false。
func _vanish_effect(color: Color = TELEPORT_FX_COLOR) -> bool:
	return _spawn_effect("vanish", global_position, _bright(color), 1.0, facing < 0) != null


func _appear_effect(color: Color = TELEPORT_FX_COLOR) -> void:
	_spawn_effect("appear", global_position, _bright(color), 1.0, facing < 0)


## 用角色素材的某一格做一個不會動的分身圖,放在場景裡(殘影、影分身用)。沒有素材時回傳 null。
func _copy_of_self(animation: StringName, frame: int) -> Sprite2D:
	var frames := _sprite.sprite_frames
	if frames == null or not frames.has_animation(animation):
		return null
	var copy := Sprite2D.new()
	copy.texture = frames.get_frame_texture(animation, mini(frame, frames.get_frame_count(animation) - 1))
	copy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	copy.centered = false
	copy.scale = _sprite.scale
	copy.offset = _sprite_offset
	get_parent().add_child(copy)
	return copy


## 現在揮出去的攻擊框(場景座標);沒有在出招、或判定還沒出來時,回傳大小是零的矩形。
## 對手放在場上、會被打掉的東西(影分身)用它判斷自己有沒有被掃到。
func swing_rect() -> Rect2:
	if state != State.ATTACK or _hit_shape.disabled or _move == null:
		return Rect2()
	var swing_size := (_hit_shape.shape as RectangleShape2D).size
	return Rect2(global_position + _hit_shape.position - swing_size / 2.0, swing_size)


## 現在這一下普通攻擊打在別的東西上是多少傷害。
func swing_damage() -> int:
	return int(round(_move.damage * damage_scale)) if _move != null else 0


## 對手不走攻擊框的招式(飛行道具、範圍技)掃過這塊矩形。場上有「會被打掉的東西」的角色覆寫(見 naruto.gd 的影分身)。
## from_ground 是這塊矩形所在的縱深(它腳下地面的 y),lane_reach 是它在縱深上打得到多遠。
func swept_by(_center: Vector2, _rect_size: Vector2, _from_ground: float = NAN, _lane_reach: float = LANE_REACH) -> void:
	pass


## 以 center、rect_size 描述的矩形是否碰到對手的身體(對手無敵、或縱深差太多時為 false)。
## from_ground 是這塊矩形所在的縱深:不給就是自己現在站的地方;飛行道具、留在場上的東西要給它自己的
## (放出來那一刻記下來的 ground_y),不然人走開之後判定會跟著跑。lane_reach 是縱深上打得到多遠。
func _rect_hits_opponent(center: Vector2, rect_size: Vector2, from_ground: float = NAN, lane_reach: float = LANE_REACH) -> bool:
	if opponent == null:
		return false
	var from := ground_y if is_nan(from_ground) else from_ground
	opponent.swept_by(center, rect_size, from, lane_reach)
	if opponent.is_invulnerable() or absf(opponent.ground_y - from) > lane_reach:
		return false
	# 高低用「離各自地面的高度」比,不受縱深差影響
	var target_center := opponent.global_position + Vector2(0, -BODY_SIZE.y / 2.0 - (opponent.ground_y - from))
	var reach := (rect_size + BODY_SIZE) / 2.0
	return absf(target_center.x - center.x) <= reach.x and absf(target_center.y - center.y) <= reach.y


func _action(action_name: String) -> String:
	return "p%d_%s" % [player_id, action_name]


func _axis() -> float:
	if not input_enabled:
		return 0.0
	if pad_driven:
		return float(_down("right")) - float(_down("left"))
	return Input.get_axis(_action("left"), _action("right"))


## 上下(縱深)的輸入:往外(畫面下方)是正的。
func _axis_y() -> float:
	if not input_enabled:
		return 0.0
	if pad_driven:
		return float(_down("down")) - float(_down("up"))
	return Input.get_axis(_action("up"), _action("down"))


## 走動的方向:x 是左右、y 是縱深(往外為正)。斜著走時長度還是 1。
func _move_input() -> Vector2:
	var move := Vector2(signf(_axis()), signf(_axis_y()))
	return move.normalized() if move.x != 0.0 and move.y != 0.0 else move


func _pressed(action_name: String) -> bool:
	return input_enabled and (_buffer.has(action_name) or _just_down(action_name))


func _held(action_name: String) -> bool:
	return input_enabled and _down(action_name)


## 連線對戰:設定這一格的按鍵(每個動作一個位元,順序見 GameState.NET_ACTIONS)。每模擬一格之前呼叫一次。
func set_pad(mask: int) -> void:
	_pad_before = _pad
	_pad = mask


## 這個動作現在是不是按著 / 是不是這一格才按下。
## 單機時問引擎的輸入系統;連線對戰時看 set_pad() 給的按鍵:引擎的「剛按下」是照真正經過的影格算的,
## 兩邊等對方按鍵的時機不同,問到的結果就會不一樣,所以不能用。
func _down(action_name: String) -> bool:
	if pad_driven:
		return _pad & GameState.net_bit(action_name) != 0
	return Input.is_action_pressed(_action(action_name))


func _just_down(action_name: String) -> bool:
	if pad_driven:
		var bit := GameState.net_bit(action_name)
		return _pad & bit != 0 and _pad_before & bit == 0
	return Input.is_action_just_pressed(_action(action_name))


## 載入角色素材。成功時改用動畫顯示並隱藏色塊。
func _load_sprite() -> void:
	var loaded := SpriteSheetLoader.load_character(sprite_dir)
	if loaded.is_empty():
		_sprite.visible = false
		return
	var canvas: Vector2 = loaded.canvas
	_sprite.sprite_frames = loaded.frames
	_sprite.scale = Vector2.ONE * float(loaded.scale)
	_sprite_offset = Vector2(-canvas.x / 2.0, -canvas.y + float(loaded.foot_offset))
	_sprite.offset = _sprite_offset
	_sprite.visible = true
	_has_sprite = true
	_body.visible = false
	_eye.visible = false

	if puppet_of != null:
		return  # 替身不另外掛玩家標籤
	# 同角色對戰時靠頭上的標籤分辨玩家。
	var tag := Label.new()
	_tag = tag
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.text = "%dP" % player_id
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 16)
	tag.add_theme_color_override("font_color", body_color.lightened(0.25))
	tag.add_theme_color_override("font_outline_color", Color.BLACK)
	tag.add_theme_constant_override("outline_size", 5)
	tag.size = Vector2(60, 22)
	tag.position = Vector2(-30, -BODY_SIZE.y - 44)
	add_child(tag)


func _resolve_animation(animation: String) -> String:
	var frames := _sprite.sprite_frames
	for attempt in 8:
		if frames.has_animation(animation):
			return animation
		if ANIM_FALLBACKS.has(animation):
			animation = ANIM_FALLBACKS[animation]
		elif animation != "idle":
			animation = "cast"
		else:
			break
	return ""


func _update_sprite() -> void:
	var animation := "idle"
	var duration := 0.0  # 大於 0 時,調整播放速度讓動畫剛好在這段時間內播完
	match state:
		State.MOVE: animation = "walk"
		State.JUMP: animation = "jump"
		State.ATTACK:
			animation = _attack_anim
			duration = _move.startup + _move.active + _move.recovery
		State.CAST:
			animation = _cast_anim
			duration = _cast_duration
		State.BURST: animation = "burst"
		State.HITSTUN: animation = "hit"
		State.STUNNED: animation = "stunned"
		State.LAUNCHED: animation = "launched"
		State.DOWN: animation = "down"
		State.GETUP:
			animation = "getup"
			duration = GETUP_TIME
		State.KO: animation = "ko" if on_ground() else "launched"
		State.SCRIPTED: animation = _scripted_anim

	animation = _resolve_animation(animation)
	if animation != "" and (animation != _current_anim or _anim_restart):
		var frames := _sprite.sprite_frames
		var natural := frames.get_frame_count(animation) / maxf(frames.get_animation_speed(animation), 0.01)
		_sprite.speed_scale = natural / duration if duration > 0.0 else 1.0
		_sprite.stop()
		_sprite.play(animation)
		_current_anim = animation
	_anim_restart = false
	_sprite.flip_h = facing < 0
	if state == State.SCRIPTED and _scripted_frame >= 0 and animation != "":
		_sprite.frame = mini(_scripted_frame, _sprite.sprite_frames.get_frame_count(animation) - 1)

	var tint := Color.WHITE
	match state:
		State.HITSTUN, State.LAUNCHED: tint = Color(1.8, 1.8, 1.8)
		State.GETUP: tint = Color(1, 1, 1, 0.5)
		State.BURST: tint = Color(1.6, 1.6, 1.0)
		State.STUNNED: tint = Color(0.75, 0.55, 1.0)
		State.KO: tint = Color(0.55, 0.55, 0.55)
	_sprite.modulate = tint * look_tint


func _update_visual() -> void:
	if _has_sprite:
		_update_sprite()
		return
	var lying := state == State.DOWN or (state == State.KO and on_ground())
	if lying:
		_body.size = LYING_SIZE
		_body.position = Vector2(-LYING_SIZE.x / 2.0, -LYING_SIZE.y)
	else:
		_body.size = BODY_SIZE
		_body.position = Vector2(-BODY_SIZE.x / 2.0, -BODY_SIZE.y)
	_eye.visible = not lying
	_eye.position = Vector2(facing * 14.0 - _eye.size.x / 2.0, -98.0)

	var color := body_color
	match state:
		State.HITSTUN, State.LAUNCHED: color = body_color.lerp(Color.WHITE, 0.7)
		State.GETUP: color = Color(body_color, 0.5)
		State.BURST: color = body_color.lerp(Color(1, 1, 0.6), 0.8)
		State.CAST: color = body_color.lerp(Color(0.75, 0.9, 1.0), 0.6)
		State.STUNNED: color = body_color.lerp(Color(0.55, 0.3, 0.8), 0.75)
		State.KO: color = body_color.darkened(0.6)
	_body.color = color
