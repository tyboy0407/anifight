class_name JinwooFighter
extends Fighter
## 以成振宇(我獨自升級)為藍本的角色。
##
## 特殊機制「武器系統」
##   手上的武器決定普通攻擊與招式二。切換鍵(swap)輪流換成 雙匕首 → 長槍 → 雙槍,每次切換後冷卻 5 秒。
##   雙匕首:抬手向前揮擊、踢一腳、繞到對手身後 X 斬(踢中了才繞,擊飛)、雙匕首由下往上挑(把人挑得更高)。
##          拿著雙匕首時移動速度 +10%。
##   長槍:  向前連刺三下,接一記半月形的橫掃(上下也掃得到,擊飛)。
##   雙槍:  向前開兩槍、後跳迴旋轉身再開一槍、跳起來滯空往斜下方連開三槍(最後一槍擊倒)。
##          槍擊只打自己站的那條縱深,打得很遠但每一槍傷害低。
## 「武器連擊」
##   地面的普通攻擊打到一半(有沒有打中都可以)按切換鍵:不是單純換武器,而是邊換邊出一招。之後切換的冷卻是 10 秒。
##   雙匕首 → 長槍:向前衝刺,衝到一半換成長槍刺中對手、挑過頭頂砸在自己身後的地上,對手陷進地面 1 秒動彈不得。
##   長槍 → 雙槍:  長槍由下往上把對手挑到空中,換成雙槍對著空中的他連開五槍。五槍在連段衰減上只算一下,
##                 子彈一路把人壓回低空,打完他還浮在槍口前面,可以接著用雙槍追打。
##   雙槍 → 雙匕首:瞬移到對手身邊(最遠 420;推著搖桿就照搖桿的方向短距離瞬移),換成雙匕首斬擊身邊一圈,
##                 被斬到的人會浮在半空一下子。
## 招式一(skill,1 格)「隱身」
##   3 秒內對手看不到他(走動時地上有淡淡的腳步灰塵),但還是打得到;被打中就現形。
##   隱身中按普通攻擊:瞬身到對手背後出手,同時解除隱身。
## 招式二(skill2,1 格):跟著武器變化
##   雙匕首「迴旋斬」:向前滑步旋轉,斬擊周圍一圈並擊飛。對手浮在半空時刀光往上捲,挑得再高也掃得到。
##   長槍「架式」:  1 秒內不能移動;期間被任何攻擊打中,那一下無效,瞬身到對手背後用長槍把人挑起、砸向地面。
##   雙槍「賦魔」:  5 秒內槍擊命中會讓對手「燒傷」。
## 大招(super,3 格)「升級系統」
##   全場暫停,從還沒拿過的卡牌裡隨機出兩張選一張(10 秒內,時間到就拿游標停著的那張)。
##   一共 12 張,效果維持到整場比賽結束(換回合不會消失),拿過的不會再出現;12 張都拿完就放不出來了。
##
## 故事模式:一開始只有雙匕首的普通攻擊,長槍、雙槍、招式二、隱身、武器連擊、升級系統隨劇情一項一項拿到
## (STORY_ABILITIES;一般對戰全部都有)。
##
## 隱身「看不看得到」只影響畫面:連線對戰時自己這邊看到半透明的他,對手那邊完全看不到;
## 單機時電腦操作的成振宇對玩家是看不到的,玩家自己操作的是半透明。判定、位置兩邊完全一樣。

enum Weapon { DAGGER, SPEAR, GUN }
## 武器連擊:RUSH 雙匕首→長槍、RISE 長槍→雙槍、BLINK 雙槍→雙匕首
enum Link { NONE, RUSH, RISE, BLINK }

const WEAPON_NAMES: Array[String] = ["雙匕首", "長槍", "雙槍"]
const WEAPON_COLORS: Array[Color] = [Color(0.72, 0.6, 1.0), Color(0.6, 0.82, 1.0), Color(1.0, 0.86, 0.5)]
const WEAPON_SPRITES: Array[String] = ["", "res://assets/characters/jinwoo_spear", "res://assets/characters/jinwoo_gun"]
const SYSTEM_COLOR := Color(0.4, 0.65, 1.0)     # 系統視窗的藍
const SHADOW_COLOR := Color(0.5, 0.42, 0.95)    # 隱身、瞬身的紫
const BURN_COLOR := Color(1.0, 0.55, 0.2)

# 武器切換
const SWAP_COOLDOWN := 5.0
const SWAP_COOLDOWN_MASTER := 2.0   # 拿到「武器大師」之後
const SWAP_TIME := 0.14
# 武器連擊
const LINK_COOLDOWN := 10.0         # 觸發武器連擊之後,切換的冷卻
const LINK_COOLDOWN_MASTER := 4.0   # 拿到「武器大師」之後
const DAGGER_SPEED := 1.1           # 拿著雙匕首時的移動速度倍率
# 雙匕首 → 長槍:衝刺、刺中、挑過頭頂砸在身後
const RUSH_SPEED := 880.0
const RUSH_STOP := 105.0            # 衝到離對手這麼近就不再往前(不然會衝過頭)
const RUSH_EQUIP_AT := 0.07         # 衝到這時候換成長槍
const RUSH_HIT_FROM := 0.09
const RUSH_HIT_TO := 0.27
const RUSH_END := 0.50
const RUSH_SIZE := Vector2(170, 190)  # 刺擊的範圍(很高:連段裡被打到半空的人也刺得到)
const RUSH_SLAM := 110              # 砸在地上那一下(刺中那一下的傷害在 _rush_hit)
const RUSH_PIN := 1.0               # 對手陷在地面裡多久
const RUSH_SINK := 36.0
# 長槍 → 雙槍:上挑、換槍、對空連射
const RISE_STEP_TIME := 0.10        # 上挑時往前踏多久
const RISE_STEP_SPEED := 500.0
const RISE_HIT_FROM := 0.10
const RISE_HIT_TO := 0.20
const RISE_SIZE := Vector2(210, 200)
const RISE_EQUIP_AT := 0.26
const RISE_SHOTS: Array[float] = [0.34, 0.43, 0.52, 0.61, 0.70]
# 每一槍打中後,對手到下一槍時該在多高(子彈一路把人壓回低空);最後一槍把人輕輕彈一下,浮在槍口前面
const RISE_HEIGHTS: Array[float] = [135.0, 105.0, 70.0, 30.0]
const RISE_STEER_MAX := 500.0       # 壓低 / 托高時,對手垂直速度的上限
const RISE_FLOAT := Vector2(30.0, -240.0)
const RISE_END := 0.76                # 最後一槍開完很快就能動:對手還浮著,來得及接著開槍
const RISE_MISS_END := 0.50         # 沒挑到人:換好槍就收招,不開槍
const RISE_REACH := 460.0           # 對空的槍擊打得到身前多遠
const RISE_LANE := 60.0
# 雙槍 → 雙匕首:瞬移、斬擊身邊一圈
const BLINK_DISTANCE := 200.0       # 推著搖桿:照方向移這麼遠
const BLINK_AUTO := 420.0           # 沒推搖桿:移到對手身邊,最遠移這麼多(雙槍的射程內都到得了)
const BLINK_BESIDE := 70.0          # 移到離對手多遠的地方
const BLINK_LANE := 65.0            # 搖桿往裡 / 往外推時,縱深上移動多少
const BLINK_HIT_FROM := 0.05
const BLINK_HIT_TO := 0.17
const BLINK_END := 0.38
const BLINK_SIZE := Vector2(250, 130)
# 隱身
const STEALTH_COST := 100
const STEALTH_TIME := 3.0
const STEALTH_TIME_ASSASSIN := 5.0  # 拿到「暗殺者」之後
const STEALTH_ALPHA := 0.42         # 自己看自己的透明度
const STEP_DUST_EVERY := 0.16       # 隱身走動時每隔多久揚起一點灰塵
const AMBUSH_OFFSET: Array[float] = [70.0, 112.0, 150.0]  # 各武器瞬身後離對手多遠
const AMBUSH_BONUS := 1.8           # 「暗殺者」:背刺第一擊的傷害倍率
# 招式二
const SKILL2_COST := 100
const SPIN_LANE := 55.0             # 迴旋斬在縱深上打得到多遠
const SPIN_AIR_FROM := 40.0         # 對手浮得比這個高:刀光往上捲,判定加高
const SPIN_AIR_SIZE := Vector2(230, 330)
const CRESCENT_LANE := 85.0         # 長槍橫掃
const STANCE_TIME := 1.0
const STANCE_TIME_MASTER := 1.6     # 拿到「長槍精通」之後
const STANCE_RECOVER := 0.25        # 架式沒等到攻擊,收招的破綻
const COUNTER_OFFSET := 78.0        # 反擊時瞬身到對手背後多遠
const COUNTER_STAB := 70            # 刺進去那一下
const COUNTER_SLAM := 190           # 砸在地上那一下
const COUNTER_LIFT_AT := 0.10       # 反擊的時間表(秒):開始舉起、舉到最高、開始往下砸、砸到地面、自己收招
const COUNTER_TOP_AT := 0.42
const COUNTER_SLAM_AT := 0.58
const COUNTER_LAND_AT := 0.70
const COUNTER_END := 0.95
const COUNTER_HEIGHT := 150.0
const ENCHANT_CAST := 0.28
const ENCHANT_RELEASE := 0.12
const ENCHANT_TIME := 5.0
const ENCHANT_TIME_MASTER := 9.0    # 拿到「槍械精通」之後
const BURN_TIME := 3.0
const BURN_PER_SECOND := 36.0
# 雙槍
const GUN_RANGE := 400.0            # 槍擊打得到多遠(從身前算起)
const GUN_AIR_RISE := 0.14          # 最後一段:往上跳多久、滯空到第幾秒
const GUN_AIR_HOVER := 0.52
const GUN_AIR_TOTAL := 0.80         # 整段大約多長(動畫照這個長度播;實際上是落地才收招)
const GUN_AIR_SPEED := 620.0
const GUN_AIR_SHOTS: Array[float] = [0.20, 0.32, 0.44]
const GUN_AIR_REACH := 470.0        # 斜下方的槍擊打得到身前多遠(和平射差不多)
const GUN_AIR_MISS := 250.0         # 沒打到人的時候,子彈打在身前多遠的地上
# 升級系統
const CHOICE_TIME := 10.0
const CHOICE_LOCK := 0.35           # 視窗剛跳出來的這段時間不收按鍵(免得連打時誤選)
const CHOICE_CPU := 1.3             # 電腦看多久才選
const MASTERY_SCALE := 1.25
const DRAIN_RATE := 0.08
const CARDS: Array[Dictionary] = [
	{"id": "strength", "name": "力量", "text": "所有攻擊的傷害 +12%", "color": Color(1.0, 0.45, 0.4)},
	{"id": "vitality", "name": "體力", "text": "生命上限 +300\n並立刻回復 300", "color": Color(0.5, 0.95, 0.55)},
	{"id": "agility", "name": "敏捷", "text": "移動速度 +18%", "color": Color(0.55, 0.9, 1.0)},
	{"id": "perception", "name": "感知", "text": "受到的傷害 -12%", "color": Color(0.8, 0.8, 0.9)},
	{"id": "intelligence", "name": "智力", "text": "氣量累積速度 +30%", "color": Color(0.5, 0.65, 1.0)},
	{"id": "mana", "name": "魔力容量", "text": "氣量上限 +1 格\n並立刻獲得 1 格", "color": Color(0.45, 0.55, 1.0)},
	{"id": "assassin", "name": "暗殺者", "text": "隱身延長到 5 秒\n隱身背刺的第一擊傷害 +80%", "color": Color(0.7, 0.5, 1.0)},
	{"id": "arsenal", "name": "武器大師", "text": "切換武器的冷卻\n5 秒 → 2 秒\n武器連擊 10 秒 → 4 秒", "color": Color(0.95, 0.85, 0.55)},
	{"id": "dagger", "name": "短劍精通", "text": "雙匕首的攻擊傷害 +25%", "color": Color(0.72, 0.6, 1.0)},
	{"id": "spear", "name": "長槍精通", "text": "長槍的攻擊傷害 +25%\n架式延長到 1.6 秒", "color": Color(0.6, 0.82, 1.0)},
	{"id": "gun", "name": "槍械精通", "text": "雙槍的攻擊傷害 +25%\n賦魔延長到 9 秒", "color": Color(1.0, 0.8, 0.45)},
	{"id": "drain", "name": "吸血", "text": "造成傷害的 8%\n回復成自己的生命", "color": Color(0.95, 0.35, 0.5)},
]
# 故事模式裡隨劇情拿到的東西(一般對戰全部都有):長槍、雙槍、招式二、隱身、武器連擊、升級系統
const STORY_ABILITIES: Array[String] = ["spear", "gun", "skill2", "stealth", "link", "system"]
# 電腦:每隔一段時間重新決定想拿哪把武器
const AI_WEAPON_TIME_MIN := 7.0
const AI_WEAPON_TIME_MAX := 12.0

var weapon := Weapon.DAGGER
var _abilities: Array[String] = STORY_ABILITIES.duplicate()

var _chains: Array = [[], [], []]          # 各武器的地面連段
var _air_moves: Array[AttackData] = []     # 各武器的空中攻擊
var _weapon_frames: Array = [null, null, null]
var _kick_move: AttackData                 # 雙匕首第二下(踢中了,第三下才繞到背後)
var _cross_move: AttackData                # 雙匕首第三下:X 斬
var _upcut_move: AttackData                # 雙匕首第四下:由下往上挑
var _crescent_move: AttackData             # 長槍第四下:半月橫掃
var _spin_move: AttackData                 # 迴旋斬
var _shot_moves: Array[AttackData] = []    # 走攻擊框的槍擊(地面三槍、空中一槍)
var _gun_air_move: AttackData              # 雙槍第四下:整段的時間(判定是自己算的)
var _air_shot: AttackData                  # 斜下方的槍擊
var _air_shot_last: AttackData             # 最後一槍:擊倒
var _scaled_moves: Dictionary = {}         # 套用卡牌加成後的招式複本
# 武器連擊:整段自己管,判定不走攻擊框
var _link_move: AttackData                 # 佔位用(攻擊狀態需要一個招式;startup 是目前這個姿勢要播多久)
var _rush_hit: AttackData                  # 衝刺刺中的那一下
var _rise_hit: AttackData                  # 上挑
var _rise_shot_first: AttackData           # 對空的第一槍
var _rise_shot: AttackData                 # 第二到第四槍(不加深連段衰減)
var _rise_shot_last: AttackData            # 最後一槍:把人彈在槍口前面
var _blink_hit: AttackData                 # 瞬移後的斬擊
var _link := Link.NONE
var _link_stage := 0
var _link_shots := 0
var _link_struck := false                  # 這一段的判定出過了(特效只放一次)

var _swap_cooldown := 0.0
var _stealth_time := 0.0
var _step_dust := 0.0
var _was_hidden := false
var _kick_landed := false
var _ambush_bonus := false                 # 這一下是隱身背刺的第一擊
var _air_shots_fired := 0
var _stance_time := 0.0
var _counter_time := -1.0                  # 反擊演到第幾秒;-1 是沒有在演
var _counter_from := Vector2.ZERO          # 反擊開始時對手的位置
var _counter_hold := Vector2.ZERO          # 舉到最高時對手的位置
var _throw_link := false                   # 這次的挑起是武器連擊(砸向身後、對手陷進地面),不是架式的反擊
var _throw_slam := 0                       # 這次砸在地上那一下的傷害
var _enchant_time := 0.0
# 升級系統
var _deck: Array[String] = []              # 還沒拿過的卡牌
var _cards: Array[String] = []             # 已經拿到的卡牌
var _offer: Array[String] = []             # 這一次出的兩張
var _choice_time := 0.0
var _choice_at := 0                        # 游標停在第幾張
var _choice_ui: CanvasLayer
var _choice_panels: Array[PanelContainer] = []
var _choice_count: Label
var _vital_bonus := 0                      # 「體力」加了多少生命上限(新的一場要還回去)
var _mana_bonus := 0                       # 「魔力容量」加了多少氣量上限
var _story_damage := 1.0                   # 故事 / 牌位設定的倍率(卡牌的加成乘在它上面)
var _story_energy := 1.0
var _foe_health := 0                       # 上一格對手的血量(吸血用)
var _drain_bank := 0.0
var _ai_weapon := Weapon.DAGGER
var _ai_weapon_time := 0.0

var _status_label: Label


func _ready() -> void:
	super()
	if _has_sprite:
		_weapon_frames[Weapon.DAGGER] = _sprite.sprite_frames
		for index in [Weapon.SPEAR, Weapon.GUN]:
			# 當替身時外觀是主人的,換武器不換圖
			var loaded := SpriteSheetLoader.load_character(WEAPON_SPRITES[index] if puppet_of == null else "")
			_weapon_frames[index] = loaded.frames if not loaded.is_empty() else _sprite.sprite_frames
	_status_label = Label.new()
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_status_label.add_theme_constant_override("outline_size", 5)
	_status_label.size = Vector2(360, 20)
	_status_label.position = Vector2(-180, -BODY_SIZE.y - 66)
	add_child(_status_label)
	_refill_deck()


func _build_moves() -> void:
	super()
	var dagger := WEAPON_COLORS[Weapon.DAGGER]
	var spear := WEAPON_COLORS[Weapon.SPEAR]
	var gun := WEAPON_COLORS[Weapon.GUN]
	# 雙匕首:又快又短。揮擊、踢、(踢中了就繞到背後)X 斬擊飛
	_kick_move = _tint(AttackData.make(40, 0.06, 0.10, 0.18, Vector2(66, -52), Vector2(92, 44), Vector2(150, 0), 0.36, false, 130.0), dagger)
	_cross_move = _tint(AttackData.make(74, 0.10, 0.12, 0.28, Vector2(64, -62), Vector2(118, 84), Vector2(160, -560), 0.0, true, 60.0), dagger)
	# 第四下:雙匕首由下往上挑,把剛被 X 斬打起來的人挑得更高(攻擊框很高,人在半空也挑得到)
	_upcut_move = _tint(AttackData.make(52, 0.07, 0.12, 0.28, Vector2(72, -112), Vector2(124, 184), Vector2(50, -820), 0.0, true, 160.0), dagger)
	_chains[Weapon.DAGGER] = [
		_tint(AttackData.make(34, 0.05, 0.10, 0.16, Vector2(62, -66), Vector2(88, 46), Vector2(130, 0), 0.32, false, 120.0), dagger),
		_kick_move,
		_cross_move,
		_upcut_move,
	]
	# 長槍:打得遠、比較慢。連刺三下,接半月橫掃
	_crescent_move = _tint(AttackData.make(82, 0.12, 0.14, 0.32, Vector2(80, -58), Vector2(190, 80), Vector2(330, -600), 0.0, true, 80.0), spear)
	_chains[Weapon.SPEAR] = [
		_tint(AttackData.make(36, 0.07, 0.10, 0.18, Vector2(96, -62), Vector2(150, 34), Vector2(150, 0), 0.32, false, 110.0), spear),
		_tint(AttackData.make(38, 0.06, 0.10, 0.18, Vector2(98, -70), Vector2(150, 34), Vector2(150, 0), 0.32, false, 110.0), spear),
		_tint(AttackData.make(40, 0.06, 0.10, 0.20, Vector2(100, -54), Vector2(154, 34), Vector2(170, 0), 0.34, false, 110.0), spear),
		_crescent_move,
	]
	# 雙槍:攻擊框是一條很長的線(槍擊一開火就到)。兩槍、後跳轉身一槍、跳起來斜下三槍
	var line_offset := Vector2(40.0 + GUN_RANGE / 2.0, -66.0)
	var line_size := Vector2(GUN_RANGE, 30.0)
	_shot_moves = [
		_tint(AttackData.make(18, 0.06, 0.06, 0.16, line_offset, line_size, Vector2(60, 0), 0.30, false, 0.0), gun),
		_tint(AttackData.make(18, 0.06, 0.06, 0.16, line_offset, line_size, Vector2(60, 0), 0.30, false, 0.0), gun),
		_tint(AttackData.make(26, 0.16, 0.06, 0.18, line_offset, line_size, Vector2(90, 0), 0.36, false, -600.0), gun),
		# 空中的槍擊:稍微往下打,站著的人也打得到
		_tint(AttackData.make(22, 0.06, 0.08, 0.14, Vector2(40.0 + 170.0, -10.0), Vector2(340.0, 96.0), Vector2(120, 0), 0.30, false, 0.0), gun),
	]
	_gun_air_move = _tint(AttackData.make(0, GUN_AIR_TOTAL, 0.0, 0.0, Vector2(60, -60), Vector2(10, 10), Vector2.ZERO, 0.0, false, 0.0), gun)
	_air_shot = _tint(AttackData.make(20, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ONE, Vector2(40, 0), 0.34, false, 0.0), gun)
	_air_shot_last = _tint(AttackData.make(40, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ONE, Vector2(200, -420), 0.0, true, 0.0), gun)
	_chains[Weapon.GUN] = [_shot_moves[0], _shot_moves[1], _shot_moves[2], _gun_air_move]
	_air_moves = [
		_tint(AttackData.make(46, 0.04, 0.20, 0.10, Vector2(50, -40), Vector2(90, 62), Vector2(220, 0), 0.30, false, 0.0), dagger),
		_tint(AttackData.make(52, 0.07, 0.20, 0.12, Vector2(70, -30), Vector2(130, 60), Vector2(240, 0), 0.32, false, 0.0), spear),
		_shot_moves[3],
	]
	# 迴旋斬:邊滑步邊轉,前後都掃得到
	_spin_move = _tint(AttackData.make(120, 0.08, 0.22, 0.28, Vector2(10, -58), Vector2(230, 96), Vector2(380, -560), 0.0, true, 900.0), dagger)
	_spin_move.builds_energy = false
	# 武器連擊的每一下(判定自己算,這裡只有傷害與擊退)
	_link_move = AttackData.make(0, 1.0, 0.0, 0.0, Vector2(60, -60), Vector2(10, 10), Vector2.ZERO, 0.0, false, 0.0)
	_rush_hit = _tint(AttackData.make(40, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ONE, Vector2.ZERO, 0.5, false, 0.0), spear)
	_rise_hit = _tint(AttackData.make(46, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ONE, Vector2(30, -880), 0.0, true, 0.0), spear)
	_rise_shot_first = _tint(AttackData.make(16, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ONE, Vector2(30, 0), 0.30, false, 0.0), gun)
	# 五槍在連段衰減上只算一下:第二槍以後不再加深
	_rise_shot = _rise_shot_first.duplicate()
	_rise_shot.light_combo = true
	_rise_shot_last = _tint(AttackData.make(30, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ONE, RISE_FLOAT, 0.0, true, 0.0), gun)
	_rise_shot_last.light_combo = true
	_blink_hit = _tint(AttackData.make(56, 0.0, 0.0, 0.0, Vector2.ZERO, Vector2.ONE, Vector2(20, -560), 0.0, true, 0.0), dagger)
	_equip(weapon)


func _tint(move: AttackData, color: Color) -> AttackData:
	move.color = Color(color, 0.75)
	return move


func _slash_effect() -> String:
	return "slash"


# ---------- 回合與整場 ----------

func apply_story(setup: Dictionary) -> void:
	super(setup)
	_story_damage = damage_scale
	_story_energy = energy_gain_scale
	if setup.has("abilities"):
		_abilities.assign(setup.abilities)


func _knows(ability: String) -> bool:
	return _abilities.has(ability)


## 這把武器拿到了沒有(雙匕首一開始就有)。
func _has_weapon(which: Weapon) -> bool:
	match which:
		Weapon.SPEAR: return _knows("spear")
		Weapon.GUN: return _knows("gun")
	return true


## 切換鍵會換成哪一把:照 雙匕首 → 長槍 → 雙槍 的順序找下一把已經拿到的;只有一把就是手上這把。
func _next_weapon() -> Weapon:
	for step in range(1, Weapon.size()):
		var candidate: Weapon = ((int(weapon) + step) % Weapon.size()) as Weapon
		if _has_weapon(candidate):
			return candidate
	return weapon


func action_available(key: String) -> bool:
	match key:
		"skill": return _knows("stealth")
		"skill2": return _knows("skill2")
		"super": return _knows("system")
		"swap": return _next_weapon() != weapon
	return true


## 新的一場:卡牌全部還回去。
func new_match() -> void:
	super()
	max_health -= _vital_bonus
	max_energy -= _mana_bonus
	_vital_bonus = 0
	_mana_bonus = 0
	_cards.clear()
	_scaled_moves.clear()
	_refill_deck()
	_apply_card_scales()


func _refill_deck() -> void:
	_deck.clear()
	for card in CARDS:
		_deck.append(card.id)


func reset(spawn_position: Vector2, spawn_facing: int) -> void:
	_end_choice()
	_drop_counter()
	_swap_cooldown = 0.0
	_stealth_time = 0.0
	_stance_time = 0.0
	_enchant_time = 0.0
	_kick_landed = false
	_ambush_bonus = false
	_link = Link.NONE
	_throw_link = false
	_drain_bank = 0.0
	_ai_weapon_time = 0.0
	_equip(Weapon.DAGGER)
	super(spawn_position, spawn_facing)
	_foe_health = opponent.health if opponent != null else 0


func _physics_process(delta: float) -> void:
	super(delta)
	if _hitstop > 0.0:
		return
	_swap_cooldown = maxf(_swap_cooldown - delta, 0.0)
	_enchant_time = maxf(_enchant_time - delta, 0.0)
	_tick_stealth(delta)
	_tick_stance(delta)
	_tick_counter(delta)
	_tick_drain()
	_tick_ai_weapon(delta)
	_update_status()


# ---------- 武器 ----------

## 換上指定武器的連段、空中攻擊與外觀(不含換武器的動作)。
func _equip(new_weapon: Weapon) -> void:
	weapon = new_weapon
	if _air_moves.is_empty():
		return  # 招式還沒建立
	_ground_moves.assign(_chains[weapon])
	_air_move = _air_moves[weapon]
	if _has_sprite and _weapon_frames[weapon] != null and _sprite.sprite_frames != _weapon_frames[weapon]:
		_sprite.sprite_frames = _weapon_frames[weapon]
		_current_anim = ""
		_anim_restart = true


func _swap_weapon() -> void:
	var next := _next_weapon()
	_equip(next)
	_swap_cooldown = SWAP_COOLDOWN_MASTER if has_card("arsenal") else SWAP_COOLDOWN
	_callout(WEAPON_NAMES[next], WEAPON_COLORS[next], "weapon_swap")
	# 手上一閃:新武器從道具欄拿出來(隱身中、對手看不到的時候不閃,免得洩漏位置)
	if not (stealthed() and _hidden_from_viewer()):
		_spawn_effect("flash", global_position + Vector2(facing * 34.0, -62.0), _bright(WEAPON_COLORS[next]), 1.0, false, 0.0, true)
	_start_cast(SWAP_TIME, SWAP_TIME + 1.0, func() -> void: pass, "guard")


func swap_info() -> Dictionary:
	if not action_available("swap"):
		return {}  # 故事模式:還只有一把武器,不顯示切換鍵
	return {"text": "切換\n%s" % WEAPON_NAMES[weapon]}


func skill_cooldown(key: String) -> float:
	return _swap_cooldown if key == "swap" else 0.0


## 當替身:招式二是哪一招看手上的武器,替身一律拿雙匕首(迴旋斬)。
func prepare_copy(_skill: int) -> void:
	_equip(Weapon.DAGGER)


func _try_character_actions() -> bool:
	if _pressed("swap"):
		if _swap_cooldown <= 0.0 and on_ground() and puppet_of == null and action_available("swap"):
			_swap_weapon()
			return true
		return false
	if _skill2_pressed():
		if not on_ground() or energy < SKILL2_COST or not _knows("skill2"):
			return false
		_spend_energy(SKILL2_COST)
		_end_stealth()
		match weapon:
			Weapon.DAGGER:
				_start_attack(_spin_move, SPECIAL_STEP)
			Weapon.SPEAR:
				_start_stance()
			Weapon.GUN:
				_start_cast(ENCHANT_CAST, ENCHANT_RELEASE, _enter_enchant)
		return true
	if _skill1_pressed():
		if stealthed() or not _knows("stealth") or not _spend_energy(STEALTH_COST):
			return false
		if puppet_of != null and opponent != null:
			# 當替身:沒有時間慢慢隱身,直接瞬身到背後斬一刀
			_slip_behind(AMBUSH_OFFSET[Weapon.DAGGER])
			_start_attack(_cross_move, SPECIAL_STEP)
		else:
			_enter_stealth()
		return true
	return false


# ---------- 普通攻擊 ----------

func _start_attack(move: AttackData, combo_step: int) -> void:
	if move != _link_move:
		_link = Link.NONE
	var opening := combo_step == 0 or combo_step == -1
	if stealthed() and opening and opponent != null and puppet_of == null:
		# 隱身中出手:瞬身到對手背後(人在空中也一樣,落到地上打),解除隱身
		_ambush()
		move = _ground_moves[0]
		combo_step = 0
	else:
		_ambush_bonus = false  # 背刺的加成只給第一擊
		if move == _cross_move and combo_step == 2 and _kick_landed and opponent != null:
			# 雙匕首第三下:踢中了就順勢繞到對手身後
			_slip_behind(AMBUSH_OFFSET[Weapon.DAGGER])
	_kick_landed = false
	super(move, combo_step)
	if move == _spin_move:
		_attack_anim = "spin"
	elif move == _gun_air_move:
		_air_shots_fired = 0
		velocity.x = 0.0


func _end_attack() -> void:
	_ambush_bonus = false
	super()


func _on_attack_hit(target: Fighter, move: AttackData) -> void:
	_ambush_bonus = false
	if target != opponent:
		return
	if move == _kick_move:
		_kick_landed = true
	if weapon == Weapon.GUN and move in _shot_moves:
		_burn(target)


func _tick_attack(delta: float) -> void:
	if _link != Link.NONE:
		_tick_link(delta)
		return
	if _can_link() and _pressed("swap"):
		_start_link()
		return
	if _move == _gun_air_move:
		_tick_gun_air()  # 整段自己管:跳起、滯空、開槍、落地才收招
	else:
		super(delta)


## 這一下在縱深上打得到多遠:迴旋斬與長槍的橫掃比一般的招式寬。
func _lane_reach_of(move: AttackData) -> float:
	if move == _spin_move:
		return SPIN_LANE
	if move == _crescent_move:
		return CRESCENT_LANE
	return LANE_REACH


func _check_hits() -> void:
	var reach := _lane_reach_of(_move)
	if is_equal_approx(reach, LANE_REACH):
		super()
		return
	if opponent != null:
		_hit_shape.position.y = _hit_base_y + clampf(opponent.ground_y - ground_y, -reach, reach)
	for area in _hitbox.get_overlapping_areas():
		var target := area.get_parent() as Fighter
		if target == null or target == self or target == puppet_of or _hit_targets.has(target):
			continue
		if not lane_hits(target, reach):
			continue
		_hit_targets.append(target)
		target.take_hit(_effective_move(_move), self)
		_on_attack_hit(target, _move)
	if _move == _spin_move:
		_spin_reach_up()


## 迴旋斬對浮空的對手:刀光往上捲,判定加高(雙匕首第四下把人挑得很高,平常的高度會從腳底下掃過去)。
func _spin_reach_up() -> void:
	if opponent == null or _hit_targets.has(opponent) or opponent.height() < SPIN_AIR_FROM:
		return
	var center := global_position + Vector2(facing * _spin_move.hitbox_offset.x, -SPIN_AIR_SIZE.y / 2.0)
	if not _rect_hits_opponent(center, SPIN_AIR_SIZE, NAN, SPIN_LANE):
		return
	_hit_targets.append(opponent)
	_spawn_effect("uppercut", Vector2(opponent.global_position.x, ground_y), _bright(Color(_spin_move.color, 1.0), 1.3), 1.3, facing < 0, 0.0, true)
	opponent.take_hit(_effective_move(_spin_move), self)
	_on_attack_hit(opponent, _spin_move)


func _show_slash() -> void:
	if _move in _shot_moves:
		_gun_fire(_move != _shot_moves[3])
		return
	super()
	if _move == _cross_move:
		# X 斬:再補一道反方向的刀光
		_spawn_effect("slash", global_position + Vector2(0.0, -BODY_SIZE.y * 0.9), Color(_move.color, 1.0).lightened(0.45), 1.0, facing < 0, facing * PI / 2.0, true)
	elif _move == _upcut_move:
		# 上挑:由下往上的一道
		_spawn_effect("uppercut", global_position + Vector2(facing * 30.0, 0.0), _bright(Color(_move.color, 1.0), 1.3), 1.2, facing < 0, 0.0, true)
	elif _move == _crescent_move:
		_spawn_effect("ring", global_position + Vector2(facing * 70.0, -40.0), Color(WEAPON_COLORS[Weapon.SPEAR], 0.8), 1.6)


## 卡牌的傷害加成:手上武器的精通、隱身背刺的第一擊。
func _effective_move(move: AttackData) -> AttackData:
	var scale_factor := 1.0
	if has_card(["dagger", "spear", "gun"][weapon]):
		scale_factor *= MASTERY_SCALE
	if _ambush_bonus and has_card("assassin"):
		scale_factor *= AMBUSH_BONUS
	if is_equal_approx(scale_factor, 1.0):
		return move
	var key := "%d:%.2f" % [move.get_instance_id(), scale_factor]
	if not _scaled_moves.has(key):
		var copy: AttackData = move.duplicate()
		copy.damage = int(round(move.damage * scale_factor))
		_scaled_moves[key] = copy
	return _scaled_moves[key]


# ---------- 武器連擊 ----------

## 現在按切換鍵會不會變成武器連擊:地面的普通攻擊打到一半(雙槍跳起來的那一段也算),切換沒有在冷卻。
func _can_link() -> bool:
	return puppet_of == null and _link == Link.NONE and _swap_cooldown <= 0.0 and state == State.ATTACK \
			and _combo_step >= 0 and _combo_step < _ground_moves.size() \
			and _knows("link") and _has_weapon(((int(weapon) + 1) % Weapon.size()) as Weapon)


func _start_link() -> void:
	var kind: Link = [Link.RUSH, Link.RISE, Link.BLINK][weapon]
	var next: Weapon = ((int(weapon) + 1) % Weapon.size()) as Weapon
	_end_stealth()
	_swap_cooldown = LINK_COOLDOWN_MASTER if has_card("arsenal") else LINK_COOLDOWN
	_start_attack(_link_move, SPECIAL_STEP)
	_link = kind
	_link_stage = 0
	_link_shots = 0
	_link_struck = false
	_callout("武器連擊", WEAPON_COLORS[next], "weapon_swap")
	match kind:
		Link.RUSH:
			_face_opponent()
			_link_pose("special", 0.33)
			_spawn_dust(global_position, 4, 0.7)
		Link.RISE:
			_face_opponent()
			_link_pose("lift", RISE_EQUIP_AT + 0.14)
		Link.BLINK:
			_blink()


## 換姿勢:播哪個動畫、大約播多久(循環的動畫是一圈多久)。
func _link_pose(animation: String, duration: float) -> void:
	_attack_anim = animation
	_link_move.startup = duration
	_anim_restart = true


## 連擊途中換上下一把武器:手上一閃。
func _link_equip(new_weapon: Weapon) -> void:
	_equip(new_weapon)
	_spawn_effect("flash", global_position + Vector2(facing * 34.0, -62.0), _bright(WEAPON_COLORS[new_weapon]), 1.0, false, 0.0, true)


func _tick_link(delta: float) -> void:
	_set_hitbox(false)
	match _link:
		Link.RUSH:
			_tick_rush(delta)
		Link.RISE:
			_tick_rise(delta)
		Link.BLINK:
			_tick_blink(delta)


func _end_link() -> void:
	_link = Link.NONE
	_end_attack()


## 雙匕首 → 長槍:向前衝,衝到一半換成長槍;刺中了就把人挑過頭頂砸在身後(見 _begin_throw)。
func _tick_rush(delta: float) -> void:
	var dashing := _link_stage == 0 and _state_time < RUSH_HIT_TO
	if dashing and opponent != null and lane_hits(opponent, LANE_REACH + 10.0):
		var ahead := (opponent.global_position.x - global_position.x) * facing
		dashing = ahead < 0.0 or ahead > RUSH_STOP
	if dashing:
		velocity.x = facing * RUSH_SPEED
	else:
		_apply_friction(delta)
	if weapon == Weapon.DAGGER and _state_time >= RUSH_EQUIP_AT:
		_link_equip(Weapon.SPEAR)
		_link_pose("special", RUSH_END - RUSH_EQUIP_AT)
	if _link_stage == 0 and weapon == Weapon.SPEAR and _state_time >= RUSH_HIT_FROM:
		if not _link_struck:
			_link_struck = true
			Sfx.play("swing")
			_spawn_effect("swish", global_position + Vector2(facing * 100.0, -62.0), _bright(WEAPON_COLORS[Weapon.SPEAR]), 1.3, facing < 0, 0.0, true)
		if _state_time >= RUSH_HIT_TO:
			_link_stage = 1
		elif _rect_hits_opponent(global_position + Vector2(facing * 95.0, -RUSH_SIZE.y / 2.0), RUSH_SIZE, NAN, LANE_REACH + 10.0):
			_link_stage = 1
			velocity.x = 0.0
			var landed := _land(_effective_move(_rush_hit))
			if state != State.ATTACK:
				return  # 這一下被對手反制了
			if landed and opponent.state != State.KO and not opponent.is_invulnerable():
				_link = Link.NONE
				_begin_throw(0, RUSH_SLAM, true)
				return
	if _state_time >= RUSH_END:
		_end_link()


## 長槍 → 雙槍:長槍由下往上挑,挑到了就換成雙槍,對著空中的對手連開五槍。
func _tick_rise(delta: float) -> void:
	if _state_time < RISE_STEP_TIME:
		velocity.x = facing * RISE_STEP_SPEED
	else:
		_apply_friction(delta)
	if _link_stage == 0 and _state_time >= RISE_HIT_FROM:
		if not _link_struck:
			_link_struck = true
			Sfx.play("swing")
			_spawn_effect("uppercut", global_position + Vector2(facing * 40.0, 0.0), _bright(WEAPON_COLORS[Weapon.SPEAR], 1.3), 1.3, facing < 0, 0.0, true)
		if _state_time >= RISE_HIT_TO:
			_link_stage = 1  # 沒挑到
		elif _rect_hits_opponent(global_position + Vector2(facing * 100.0, -RISE_SIZE.y / 2.0), RISE_SIZE, NAN, LANE_REACH + 15.0):
			var landed := _land(_effective_move(_rise_hit))
			if state != State.ATTACK:
				return
			_link_stage = 2 if landed and opponent.state != State.KO else 1
	if weapon == Weapon.SPEAR and _state_time >= RISE_EQUIP_AT:
		_link_equip(Weapon.GUN)
		if _link_stage == 2:
			_link_pose("volley", 0.18)  # 兩格循環,一格開一槍
		else:
			_link_pose("cast", RISE_MISS_END - RISE_EQUIP_AT)
	if _link_stage == 2 and weapon == Weapon.GUN:
		while _link_shots < RISE_SHOTS.size() and _state_time >= RISE_SHOTS[_link_shots]:
			_link_shots += 1
			_fire_rise_shot(_link_shots == RISE_SHOTS.size())
			if state != State.ATTACK:
				return
	if _state_time >= (RISE_END if _link_stage == 2 else RISE_MISS_END):
		_end_link()


## 對空的一槍:朝對手現在的位置打;打不到(太遠、已經倒地)就朝斜上方打空。
## 打中了就順便決定他接下來往哪飄:前四槍把人一路壓回低空,最後一槍輕輕彈一下,讓他浮在槍口前面。
func _fire_rise_shot(last: bool) -> void:
	var muzzle := global_position + Vector2(facing * 34.0, -96.0)
	var end := muzzle + Vector2(facing * 150.0, -250.0)
	var hits := false
	if opponent != null and not opponent.is_invulnerable() and lane_hits(opponent, RISE_LANE):
		var ahead := (opponent.global_position.x - global_position.x) * facing
		hits = ahead >= -40.0 and ahead <= RISE_REACH
	if hits:
		end = opponent.global_position + Vector2(0.0, -BODY_SIZE.y * 0.5)
	_tracer(muzzle, end)
	if not hits:
		return
	var shot := _rise_shot_last if last else (_rise_shot_first if _link_shots == 1 else _rise_shot)
	if not _land(_effective_move(shot)):
		return
	_burn(opponent)
	if last or opponent.state != State.LAUNCHED:
		return
	# 到下一槍為止要掉(或升)到指定的高度:算出需要的垂直速度(往下為正)
	var wait := RISE_SHOTS[_link_shots] - RISE_SHOTS[_link_shots - 1]
	var drop := opponent.height() - RISE_HEIGHTS[_link_shots - 1]
	opponent.velocity = Vector2(facing * 20.0, clampf(drop / wait - GRAVITY * wait / 2.0, -RISE_STEER_MAX, RISE_STEER_MAX))


## 雙槍 → 雙匕首:照搖桿的方向瞬移一小段(人在半空也會落到地上),換成雙匕首。
func _blink() -> void:
	var step := _blink_step()
	_vanish_effect(SHADOW_COLOR)
	global_position.x = clampf(global_position.x + step.x, arena_min_x, arena_max_x)
	lane_step(step.y)
	global_position.y = ground_y
	velocity = Vector2.ZERO
	_link_equip(Weapon.DAGGER)
	_face_opponent()
	_appear_effect(SHADOW_COLOR)
	Sfx.play("teleport")
	_link_pose("spin", BLINK_END)


## 瞬移多遠:x 是左右、y 是縱深。推著搖桿就照搖桿的方向;沒推(電腦一律算沒推)就移到對手身邊。
## 對手隱身、看不到人的時候沒有目標,往前移一小段。
func _blink_step() -> Vector2:
	var push := Vector2.ZERO if cpu_driven else _move_input()
	if push != Vector2.ZERO:
		return Vector2(push.x * BLINK_DISTANCE, push.y * BLINK_LANE)
	if opponent == null or opponent.ai_hidden():
		return Vector2(facing * BLINK_DISTANCE, 0.0)
	var gap := opponent.global_position.x - global_position.x
	var beside := gap - signf(gap) * BLINK_BESIDE if absf(gap) > BLINK_BESIDE else 0.0
	return Vector2(clampf(beside, -BLINK_AUTO, BLINK_AUTO), clampf(opponent.ground_y - ground_y, -BLINK_LANE, BLINK_LANE))


func _tick_blink(_delta: float) -> void:
	velocity.x = 0.0
	if _link_stage == 0 and _state_time >= BLINK_HIT_FROM:
		if not _link_struck:
			_link_struck = true
			Sfx.play("swing")
			var color := Color(WEAPON_COLORS[Weapon.DAGGER], 1.0).lightened(0.3)
			_spawn_effect("slash", global_position, color, 1.2, facing < 0, 0.0, true)
			_spawn_effect("slash", global_position, color, 1.2, facing > 0, 0.0, true)
			_spawn_effect("ring", global_position + Vector2(0.0, -BODY_SIZE.y / 2.0), Color(SHADOW_COLOR, 0.8), 1.5)
		if _state_time >= BLINK_HIT_TO:
			_link_stage = 1
		elif _rect_hits_opponent(global_position + Vector2(0.0, -BLINK_SIZE.y / 2.0), BLINK_SIZE, NAN, SPIN_LANE):
			_link_stage = 1
			_land(_effective_move(_blink_hit))
			if state != State.ATTACK:
				return
	if _state_time >= BLINK_END:
		_end_link()


# ---------- 雙槍 ----------

## 走攻擊框的槍擊:槍口的火光、一條彈道、槍聲。level 為 true 是平射。
func _gun_fire(level: bool) -> void:
	var muzzle := global_position + Vector2(facing * 46.0, -68.0 if level else -44.0)
	var reach := GUN_RANGE + 40.0 if level else 380.0
	var end := muzzle + Vector2(facing * reach, 0.0 if level else 40.0)
	if opponent != null and lane_hits(opponent) and not opponent.is_invulnerable():
		var ahead := (opponent.global_position.x - global_position.x) * facing
		if ahead > 0.0 and ahead <= reach + BODY_SIZE.x:
			end.x = opponent.global_position.x
	_tracer(muzzle, end)


## 一條很快就消失的彈道。賦魔中是橘色的。
func _tracer(from: Vector2, to: Vector2) -> void:
	Sfx.play("gunshot")
	var color := BURN_COLOR if enchanted() else Color(1.0, 0.96, 0.75)
	_spawn_effect("spark", from, _bright(color), 0.8)
	var line := Line2D.new()
	line.points = PackedVector2Array([from, to])
	line.width = 4.0
	line.default_color = _bright(color, 1.3)
	line.z_index = 2
	get_parent().add_child(line)
	var tween := line.create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.1)
	tween.parallel().tween_property(line, "width", 1.0, 0.1)
	tween.tween_callback(line.queue_free)


## 雙槍第四下:先往上跳、滯空,往斜下方連開三槍。判定不走攻擊框,每一槍自己算。
func _tick_gun_air() -> void:
	_set_hitbox(false)
	velocity.x = 0.0
	if _state_time < GUN_AIR_RISE:
		velocity.y = -GUN_AIR_SPEED
	elif _state_time < GUN_AIR_HOVER:
		velocity.y = 0.0
	while _air_shots_fired < GUN_AIR_SHOTS.size() and _state_time >= GUN_AIR_SHOTS[_air_shots_fired]:
		_air_shots_fired += 1
		_fire_air_shot(_air_shots_fired == GUN_AIR_SHOTS.size())
		if state != State.ATTACK:
			return
	if _state_time >= GUN_AIR_HOVER and on_ground():
		Sfx.play("land")
		_spawn_dust(global_position, 3, 0.5)
		_end_attack()


func _fire_air_shot(last: bool) -> void:
	var muzzle := global_position + Vector2(facing * 30.0, -56.0)
	var end := Vector2(global_position.x + facing * GUN_AIR_MISS, ground_y)
	var hits := false
	if opponent != null and not opponent.is_invulnerable() and lane_hits(opponent):
		var ahead := (opponent.global_position.x - global_position.x) * facing
		hits = ahead >= -20.0 and ahead <= GUN_AIR_REACH + 40.0 and opponent.height() <= height() + 60.0
	if hits:
		end = opponent.global_position + Vector2(0.0, -BODY_SIZE.y * 0.5)
	_tracer(muzzle, end)
	if not hits:
		_spawn_dust(Vector2(end.x, ground_y), 2, 0.4)
		return
	if not _hit_targets.has(opponent):
		_hit_targets.append(opponent)
	if _land(_effective_move(_air_shot_last if last else _air_shot)):
		_burn(opponent)


func enchanted() -> bool:
	return _enchant_time > 0.0


func _enter_enchant() -> void:
	_enchant_time = ENCHANT_TIME_MASTER if has_card("gun") else ENCHANT_TIME
	_callout("賦魔", BURN_COLOR, "fireball")
	_power_burst(BURN_COLOR)


func _burn(target: Fighter) -> void:
	if enchanted():
		target.scorch(BURN_TIME, BURN_PER_SECOND)


# ---------- 隱身 ----------

func stealthed() -> bool:
	return _stealth_time > 0.0


func _enter_stealth() -> void:
	_stealth_time = STEALTH_TIME_ASSASSIN if has_card("assassin") else STEALTH_TIME
	_step_dust = 0.0
	Sfx.play("stealth")
	if not _vanish_effect(SHADOW_COLOR):
		_spawn_effect("ring", global_position + Vector2(0, -BODY_SIZE.y / 2.0), SHADOW_COLOR, 1.2)


func _end_stealth() -> void:
	_stealth_time = 0.0


func _tick_stealth(delta: float) -> void:
	if not stealthed():
		return
	_stealth_time = maxf(_stealth_time - delta, 0.0)
	if state in [State.KO, State.SCRIPTED]:
		_stealth_time = 0.0
	if not stealthed():
		if _hidden_from_viewer():
			_appear_effect(SHADOW_COLOR)
		return
	# 走動時地上淡淡的腳步:對手唯一的線索
	_step_dust -= delta
	if _step_dust <= 0.0 and on_ground() and state == State.MOVE:
		_step_dust = STEP_DUST_EVERY
		_spawn_dust(global_position, 1, 0.3)


## 看畫面的人看不看得到隱身中的他。連線:只有自己這邊看得到;單機:電腦操作的那一位對玩家是看不到的。
func _hidden_from_viewer() -> bool:
	if puppet_of != null:
		return false
	if GameState.net_active():
		return player_id - 1 != GameState.local_player()
	return player_id == 2 and cpu_driven


## 對手看不到自己的時候,頭上不跳招式名稱(只留聲音),免得洩漏位置。
func _callout(text: String, color: Color, sound: String = "") -> void:
	if stealthed() and _hidden_from_viewer():
		if not sound.is_empty():
			Sfx.play(sound)
		return
	super(text, color, sound)


## 隱身中出手:瞬身到對手背後。
func _ambush() -> void:
	_end_stealth()
	_ambush_bonus = true
	_slip_behind(AMBUSH_OFFSET[weapon])
	global_position.y = ground_y


func _slip_behind(offset: float) -> void:
	_vanish_effect(SHADOW_COLOR)
	_move_behind_opponent(offset)
	_appear_effect(SHADOW_COLOR)
	Sfx.play("teleport")


## 反擊演出中不會被打斷。
func is_invulnerable() -> bool:
	return _counter_time >= 0.0 or super()


func take_hit(move: AttackData, attacker: Fighter) -> void:
	if puppet_of == null and stance_ready() and attacker != null:
		_begin_counter()
		return
	var before := health
	super(move, attacker)
	if health < before:
		_end_stealth()  # 被打中就現形


# ---------- 長槍:架式與反擊 ----------

## 架式擺好了、還在等對手出手。
func stance_ready() -> bool:
	return _stance_time > 0.0 and state == State.CAST


func _start_stance() -> void:
	_stance_time = STANCE_TIME_MASTER if has_card("spear") else STANCE_TIME
	velocity.x = 0.0
	_callout("架式", WEAPON_COLORS[Weapon.SPEAR], "guard")
	_start_cast(_stance_time + STANCE_RECOVER, _stance_time + STANCE_RECOVER + 1.0, func() -> void: pass, "stance")


func _tick_stance(delta: float) -> void:
	if _stance_time <= 0.0:
		return
	_stance_time = maxf(_stance_time - delta, 0.0)
	if state != State.CAST:
		_stance_time = 0.0


## 架式中被打到:那一下無效,瞬身到對手背後。對手抓得到(不是無敵、不在演出中)就把他挑起來砸在地上。
func _begin_counter() -> void:
	_stance_time = 0.0
	Sfx.play("parry")
	_spawn_effect("parry", global_position, _bright(WEAPON_COLORS[Weapon.SPEAR]), 1.0, facing < 0)
	if opponent == null:
		return
	_slip_behind(COUNTER_OFFSET)
	if opponent.is_invulnerable():
		_start_cast(0.2, 1.0, func() -> void: pass, "attack1")  # 抓不到人:只有閃開
		return
	_callout("反擊", WEAPON_COLORS[Weapon.SPEAR])
	_begin_throw(COUNTER_STAB, COUNTER_SLAM, false)


## 用長槍把對手挑起來再砸在地上。stab 是刺進去那一下(0 就是已經另外打過了)、slam 是砸在地上那一下。
## link 為 true 是武器連擊的版本:挑過頭頂砸在自己身後,對手陷進地面動彈不得,傷害照連段衰減。
func _begin_throw(stab: int, slam: int, link: bool) -> void:
	_throw_link = link
	_throw_slam = slam
	opponent.begin_scripted()
	opponent.adopt_ground(ground_y)
	opponent.scripted_pose("hit", -1, -facing if link else facing)
	if stab > 0:
		opponent.scripted_impact(-facing, false)
		opponent.scripted_damage(int(round(stab * _counter_scale())), self, false)
	_counter_time = 0.0
	_counter_from = opponent.global_position
	_counter_hold = Vector2(global_position.x + facing * (4.0 if link else 26.0), ground_y - COUNTER_HEIGHT)
	_start_cast(COUNTER_SLAM_AT + 0.2, INF, func() -> void: pass, "lift")


## 反擊的傷害倍率:演出中的傷害不走一般的受擊流程,加成要自己乘(卡牌、故事的強度、長槍精通)。
func _counter_scale() -> float:
	return damage_scale * (MASTERY_SCALE if has_card("spear") else 1.0)


func _tick_counter(delta: float) -> void:
	if _counter_time < 0.0:
		return
	if opponent == null or not opponent.is_scripted() or state != State.CAST:
		_drop_counter()  # 自己被打斷了、或對手已經不在手上
		return
	_counter_time += delta
	var grip := Vector2(global_position.x + facing * 100.0, ground_y)
	if _counter_time < COUNTER_LIFT_AT:
		opponent.global_position = _counter_from
	elif _counter_time < COUNTER_TOP_AT:
		var lift := (_counter_time - COUNTER_LIFT_AT) / (COUNTER_TOP_AT - COUNTER_LIFT_AT)
		opponent.global_position = _counter_from.lerp(_counter_hold, ease(lift, 0.5))
		opponent.scripted_pose("launched")
	elif _counter_time < COUNTER_SLAM_AT:
		opponent.global_position = _counter_hold
	elif _counter_time < COUNTER_LAND_AT:
		if _cast_anim != "slam":
			if _throw_link:
				facing = -facing  # 轉身,往身後砸
				grip = Vector2(global_position.x + facing * 100.0, ground_y)
			_start_cast(COUNTER_END - COUNTER_SLAM_AT, INF, func() -> void: pass, "slam")
			Sfx.play("swing")
		var fall := (_counter_time - COUNTER_SLAM_AT) / (COUNTER_LAND_AT - COUNTER_SLAM_AT)
		opponent.global_position = _counter_hold.lerp(grip, fall * fall)
	else:
		_counter_time = -1.0
		opponent.global_position = grip
		opponent.scripted_pose("down")
		opponent.scripted_impact(-facing, true)
		_spawn_dust(grip, 10, 1.3)
		_spawn_effect("ring", grip + Vector2(0, -10.0), WEAPON_COLORS[Weapon.SPEAR], 1.5)
		if _throw_link:
			# 武器連擊:算進連段(傷害照連段衰減),砸完陷在地面裡動彈不得
			var mastery := MASTERY_SCALE if has_card("spear") else 1.0
			if not opponent.scripted_combo_damage(int(round(_throw_slam * mastery)), self, true):
				opponent.end_scripted_pinned(RUSH_PIN, RUSH_SINK)
				_spawn_crater(grip, RUSH_PIN)
		elif not opponent.scripted_damage(int(round(_throw_slam * _counter_scale())), self, true):
			opponent.end_scripted_launched(Vector2(facing * 140.0, -300.0))


## 地面被砸出一個坑:後面是黑黑的洞、前面是一圈碎石,蓋住陷在裡面的人的小腿。過 duration 秒淡掉。只有畫面。
func _spawn_crater(at: Vector2, duration: float) -> void:
	var hole := Polygon2D.new()
	hole.polygon = _blob(Vector2(0.0, 16.0), Vector2(60.0, 25.0), 14)
	hole.color = Color(0.04, 0.04, 0.07, 0.92)
	hole.z_index = -2  # 在角色後面、影子前面
	var rim := Node2D.new()
	rim.z_index = 2    # 在角色前面
	var rocks: Array[Vector3] = [Vector3(-62, 9, 9), Vector3(-48, 22, 15), Vector3(-28, 34, 16), Vector3(-5, 40, 17),
		Vector3(20, 37, 16), Vector3(42, 27, 15), Vector3(59, 13, 10)]
	for rock in rocks:
		var piece := Polygon2D.new()
		piece.polygon = _blob(Vector2(rock.x, rock.y), Vector2(rock.z, rock.z * 0.8), 6)
		piece.color = DEBRIS_COLORS[rim.get_child_count() % 2].lightened(0.08 * (rim.get_child_count() % 3))
		rim.add_child(piece)
	for node: Node2D in [hole, rim]:
		node.position = at
		get_parent().add_child(node)
		var tween := node.create_tween()
		tween.tween_interval(duration)
		tween.tween_property(node, "modulate:a", 0.0, 0.25)
		tween.tween_callback(node.queue_free)


## 一塊不太圓的多邊形(坑、碎石)。
func _blob(center: Vector2, radius: Vector2, points: int) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for index in points:
		var angle := TAU * index / points
		var wobble := 1.0 if index % 2 == 0 else 0.82
		outline.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y) * wobble)
	return outline


## 反擊演到一半中斷:把對手放下來。
func _drop_counter() -> void:
	if _counter_time < 0.0:
		return
	_counter_time = -1.0
	if opponent != null and opponent.is_scripted():
		opponent.end_scripted()


# ---------- 升級系統 ----------

func has_card(id: String) -> bool:
	return _cards.has(id)


## 3 格氣;12 張都拿完就放不出來。
func super_cost() -> int:
	return SUPER_COST if not _deck.is_empty() and puppet_of == null and _knows("system") else max_energy + 1


func _start_super() -> void:
	_set_hitbox(false)
	velocity.x = 0.0
	# 從還沒拿過的卡牌裡抽兩張(連線時雙方用同一顆亂數,抽到的一樣)
	var pool := _deck.duplicate()
	_offer.clear()
	for i in mini(2, pool.size()):
		var pick := GameState.rng.randi_range(0, pool.size() - 1)
		_offer.append(pool[pick])
		pool.remove_at(pick)
	_choice_time = 0.0
	_choice_at = 0
	world_freeze = true
	Sfx.play("level_up")
	_build_choice_ui()
	_start_cast(0.3, 1.0, func() -> void: pass)


func freeze_tick(delta: float) -> void:
	_choice_time += delta
	var picked := -1
	if _choice_time >= CHOICE_TIME:
		picked = _choice_at
	elif cpu_driven:
		if _choice_time >= CHOICE_CPU:
			picked = randi() % _offer.size()
	elif _choice_time >= CHOICE_LOCK:
		if _just_down("left") and _choice_at != 0:
			_choice_at = 0
			Sfx.play("ui_move")
		elif _just_down("right") and _offer.size() > 1 and _choice_at != 1:
			_choice_at = 1
			Sfx.play("ui_move")
		if _just_down("skill"):
			picked = 0
		elif _just_down("skill2") and _offer.size() > 1:
			picked = 1
		elif _just_down("attack") or _just_down("jump"):
			picked = _choice_at
	if picked < 0:
		_update_choice_ui()
		return
	_take_card(_offer[clampi(picked, 0, _offer.size() - 1)])


func _take_card(id: String) -> void:
	_deck.erase(id)
	_cards.append(id)
	var card := card_info(id)
	match id:
		"vitality":
			_vital_bonus += 300
			max_health += 300
			_set_health(health + 300)
		"mana":
			_mana_bonus += 100
			max_energy += 100
			_set_energy(energy + 100)
	_apply_card_scales()
	_end_choice()
	_callout(str(card.name), card.color, "powerup")
	_power_burst(card.color)


## 卡牌裡「直接改倍率」的那幾張:傷害、氣量累積。乘在故事 / 牌位給的倍率上。
func _apply_card_scales() -> void:
	damage_scale = _story_damage * (1.12 if has_card("strength") else 1.0)
	energy_gain_scale = _story_energy * (1.3 if has_card("intelligence") else 1.0)


func _end_choice() -> void:
	world_freeze = false
	_offer.clear()
	if is_instance_valid(_choice_ui):
		_choice_ui.queue_free()
	_choice_ui = null
	_choice_panels.clear()


static func card_info(id: String) -> Dictionary:
	for card in CARDS:
		if card.id == id:
			return card
	return {}


func move_speed() -> float:
	return MOVE_SPEED * (1.18 if has_card("agility") else 1.0) * (DAGGER_SPEED if weapon == Weapon.DAGGER else 1.0)


func _damage_taken_scale() -> float:
	return 0.88 if has_card("perception") else 1.0


## 吸血:對手這一格少了多少血,就回復其中一部分。
func _tick_drain() -> void:
	if opponent == null:
		return
	var lost := _foe_health - opponent.health
	_foe_health = opponent.health
	if lost <= 0 or not has_card("drain") or state == State.KO or not input_enabled:
		return
	_drain_bank += lost * DRAIN_RATE
	var whole := int(_drain_bank)
	if whole > 0:
		_drain_bank -= whole
		_set_health(health + whole)


## 選卡牌的畫面:蓋住整個對戰畫面。輪到自己選的人可以點卡牌或用按鍵;另一邊只看得到對方正在選。
func _build_choice_ui() -> void:
	_choice_ui = CanvasLayer.new()
	_choice_ui.layer = 30
	add_child(_choice_ui)
	var mine := not _hidden_from_viewer() and not cpu_driven
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choice_ui.add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.color = Color(0.02, 0.05, 0.14, 0.78)
	root.add_child(dim)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 14)
	root.add_child(column)
	column.add_child(_choice_label("升級系統", 44, SYSTEM_COLOR.lightened(0.45)))
	var who := "%dP 成振宇" % player_id
	column.add_child(_choice_label("選一張卡牌,效果維持到整場比賽結束" if mine else "%s 正在選擇卡牌…" % who, 20, Color(0.82, 0.88, 1.0)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 44)
	column.add_child(row)
	_choice_panels.clear()
	for index in _offer.size():
		row.add_child(_build_card(index, card_info(_offer[index]), mine))
	_choice_count = _choice_label("", 26, Color(1.0, 0.9, 0.6))
	column.add_child(_choice_count)
	if mine:
		var hint := "點卡牌選擇" if GameState.touch_enabled else "← → 移動,攻擊鍵確定(或直接按招式一 / 招式二)"
		column.add_child(_choice_label(hint, 16, Color(0.7, 0.76, 0.9)))
	_update_choice_ui()


func _choice_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	return label


func _build_card(index: int, card: Dictionary, mine: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(290, 300)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.11, 0.24, 0.96)
	style.set_corner_radius_all(12)
	style.set_border_width_all(3)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var color: Color = card.color
	box.add_child(_choice_label("[ 能力提升 ]", 16, SYSTEM_COLOR.lightened(0.3)))
	box.add_child(_choice_label(str(card.name), 40, color.lightened(0.25)))
	var bar := ColorRect.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.color = Color(color, 0.8)
	bar.custom_minimum_size = Vector2(0, 3)
	box.add_child(bar)
	var text := _choice_label(str(card.text), 22, Color(0.92, 0.95, 1.0))
	text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	text.custom_minimum_size = Vector2(250, 96)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(text)
	if mine:
		# 整張卡牌都可以點:點下去等於按一下招式一(左邊那張)或招式二(右邊那張),連線對戰也走同一條按鍵的路
		var button := Button.new()
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button.pressed.connect(_tap_card.bind(index))
		panel.add_child(button)
	_choice_panels.append(panel)
	return panel


func _tap_card(index: int) -> void:
	if _choice_time < CHOICE_LOCK:
		return
	var action := GameState.action(0 if GameState.net_active() else player_id, "skill" if index == 0 else "skill2")
	Input.action_press(action)
	get_tree().create_timer(0.12).timeout.connect(func() -> void: Input.action_release(action))


func _update_choice_ui() -> void:
	if not is_instance_valid(_choice_ui):
		return
	_choice_count.text = "剩下 %d 秒" % ceili(maxf(CHOICE_TIME - _choice_time, 0.0))
	for index in _choice_panels.size():
		var style := _choice_panels[index].get_theme_stylebox("panel") as StyleBoxFlat
		var color: Color = card_info(_offer[index]).color
		var chosen := index == _choice_at and not cpu_driven
		style.border_color = color.lightened(0.35) if chosen else Color(color, 0.35)
		style.bg_color = Color(0.1, 0.16, 0.34, 0.97) if chosen else Color(0.07, 0.11, 0.24, 0.96)
		_choice_panels[index].scale = Vector2.ONE


# ---------- 電腦操作 ----------

## 電腦每隔幾秒重新決定想拿哪把武器,不然會一直換來換去。
func _tick_ai_weapon(delta: float) -> void:
	_ai_weapon_time -= delta
	if _ai_weapon_time <= 0.0:
		_ai_weapon_time = randf_range(AI_WEAPON_TIME_MIN, AI_WEAPON_TIME_MAX)
		_ai_weapon = (randi() % Weapon.size()) as Weapon
		if not _has_weapon(_ai_weapon):
			_ai_weapon = weapon


func ai_wants_swap() -> bool:
	if _swap_cooldown > 0.0:
		return false
	if state == State.ATTACK:
		# 武器連擊:普通攻擊打中了才接;雙槍的瞬移要移過去斬得到人才用
		if not _can_link() or _hit_targets.is_empty() or opponent == null:
			return false
		return weapon != Weapon.GUN or absf(opponent.global_position.x - global_position.x) <= BLINK_AUTO + 100.0
	return weapon != _ai_weapon and state in [State.IDLE, State.MOVE]


func ai_hidden() -> bool:
	return stealthed()


func ai_counter_ready() -> bool:
	return stance_ready()


## 架式落空、還在收招:有破綻。
func ai_open() -> bool:
	return state == State.CAST and _cast_anim == "stance" and _stance_time <= 0.0


## 隱身一陣子之後就出手(瞬身到背後)。
func ai_wants_attack() -> bool:
	return stealthed() and _stealth_time < (STEALTH_TIME_ASSASSIN if has_card("assassin") else STEALTH_TIME) - 0.5


func ai_saving_energy() -> bool:
	return ai_saves_this_round and energy < SUPER_COST and not _deck.is_empty() and _knows("system")


## 隱身:不在隱身中、不是在存氣才用;太遠也不用(白白浪費時間)。
func ai_skill_range() -> float:
	return 520.0 if not stealthed() and not ai_saving_energy() and energy >= STEALTH_COST and _knows("stealth") else 0.0


func ai_skill_lane() -> float:
	return INF


## 招式二:迴旋斬要夠近;架式是看對手正在近身出手才擺;賦魔是還沒賦魔就用。
func ai_skill2_range() -> float:
	if not _knows("skill2"):
		return 0.0
	match weapon:
		Weapon.DAGGER:
			return 230.0
		Weapon.SPEAR:
			return 190.0 if opponent != null and opponent.state == State.ATTACK and not opponent.ai_open() else 0.0
	return 0.0 if enchanted() else INF


func ai_skill2_lane() -> float:
	match weapon:
		Weapon.DAGGER:
			return SPIN_LANE - 8.0
		Weapon.SPEAR:
			return LANE_REACH
	return INF


func ai_skill2_ready() -> bool:
	return energy >= SKILL2_COST and on_ground()


func ai_super_lane() -> float:
	return INF


## 氣夠、還有卡牌可以拿就升級(瞬間就開,不會被打斷)。
func ai_wants_super() -> bool:
	return energy >= SUPER_COST and not _deck.is_empty() and _knows("system")


## 拿著雙槍、站得遠的時候不放近身的通用重擊。
func ai_energy_reserve() -> int:
	if weapon == Weapon.GUN and opponent != null and absf(opponent.global_position.x - global_position.x) > 160.0:
		return max_energy
	return 0


# ---------- 顯示 ----------

func _update_status() -> void:
	var parts: PackedStringArray = [WEAPON_NAMES[weapon]]
	if not _cards.is_empty():
		parts.append("Lv.%d" % (_cards.size() + 1))
	if stealthed():
		parts.append("隱身 %d" % ceili(_stealth_time))
	if enchanted():
		parts.append("賦魔 %d" % ceili(_enchant_time))
	_status_label.text = "   ".join(parts)
	_status_label.add_theme_color_override("font_color", WEAPON_COLORS[weapon].lightened(0.3))


func _update_visual() -> void:
	super()
	var hidden := stealthed() and _hidden_from_viewer()
	if _has_sprite:
		if hidden:
			_sprite.visible = false
		elif _was_hidden:
			_sprite.visible = true
		if stealthed() and not hidden:
			_sprite.modulate = Color(0.75, 0.7, 1.0, STEALTH_ALPHA)
		elif stance_ready():
			_sprite.modulate = Color(0.8, 0.95, 1.5)
		elif enchanted() and weapon == Weapon.GUN and state in [State.IDLE, State.MOVE, State.JUMP, State.ATTACK]:
			_sprite.modulate = Color(1.3, 1.0, 0.8)
	_was_hidden = hidden
	# 看不到人的時候,頭上的標籤也不能洩漏位置
	if _status_label != null:
		_status_label.visible = not hidden
	if _tag != null:
		_tag.visible = not hidden
	if _seal_label != null:
		_seal_label.visible = not hidden


# ---------- 開場演出 ----------

## 開場:系統視窗的提示音,雙匕首一揮。
func intro_length() -> float:
	return 1.8


func _intro_step(_time: float) -> void:
	if _intro_at(0.1):
		scripted_pose("cast")
		Sfx.play("level_up")
	if _intro_at(0.7):
		scripted_pose("attack1")
		Sfx.play("swing")
	if _intro_at(1.0):
		scripted_pose("idle")
		_intro_line("起來吧", SHADOW_COLOR)
