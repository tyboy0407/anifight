class_name GameState
extends RefCounted
## 跨場景共用的設定:角色名單、雙方選角結果、P2 是否由電腦操作、輸入對應。

const MENU_SCENE := "res://scenes/menu.tscn"
const STORY_SCENE := "res://scenes/story.tscn"
const SELECT_SCENE := "res://scenes/select.tscn"
const FIGHT_SCENE := "res://scenes/main.tscn"
const PLAYER_COLORS: Array[Color] = [Color(0.95, 0.4, 0.35), Color(0.35, 0.6, 0.95)]
## 真人對戰的連線中繼伺服器:發房間號碼、轉送雙方的訊息。程式與說明在 server/src/index.js,
## 改過之後要重新部署(npm --prefix server run deploy)。開房間連 /create,加入連 /join?code=四位數。
const RELAY_URL := "wss://anifight-relay.dylanworkersdev.workers.dev"

## 作品系列。選角畫面先選系列,再選裡面的角色;還沒有角色的系列不會顯示。
## 新增系列時在這裡加一筆,角色的 "series" 填這裡的 id。
const SERIES: Array[Dictionary] = [
	{"id": "jjk", "name": "咒術迴戰", "color": Color(0.5, 0.42, 0.95)},
	{"id": "naruto", "name": "火影忍者", "color": Color(1.0, 0.6, 0.2)},
	{"id": "tokyo_ghoul", "name": "東京喰種", "color": Color(0.9, 0.2, 0.26)},
	{"id": "frieren", "name": "葬送的芙莉蓮", "color": Color(0.5, 0.82, 0.74)},
]

## 新增角色時在這裡加一筆。series 是所屬系列的 id(見 SERIES);skills 依序是:技能、上+技能、超必殺。
const CHARACTERS: Array[Dictionary] = [
	{
		"name": "五條悟",
		"series": "jjk",
		"scene": "res://scenes/characters/gojo.tscn",
		"sprites": "res://assets/characters/gojo",
		"hair": Color(0.95, 0.96, 1.0),
		"skills": ["蒼", "赫(1格)", "無量空處(4格)"],
		"summary": "氣量上限 5 格\n蒼:吸引對手\n赫:長按蓄力,遠程擊飛\n無量空處:定身 5 秒\n受傷 1.5 倍、氣閉 20 秒",
		# 同一個角色的其他時期 / 型態。選角畫面長按角色卡片可以切換。
		"forms": [
			{
				"name": "青年五條悟",
				"scene": "res://scenes/characters/gojo_young.tscn",
				"sprites": "res://assets/characters/gojo_young",
				"hair": Color(0.95, 0.96, 1.0),
				"skills": ["蒼放(1格)", "無下限(2格)", "順轉「蒼」(3格)"],
				"summary": "氣量上限 5 格\n開場 10 秒無下限\n蒼放:閃到背後甩出蒼球\n無下限:10 秒攻擊無效\n順轉「蒼」:吸入後甩出",
			},
			{
				"name": "五條悟(澀谷事變)",
				"scene": "res://scenes/characters/gojo_shibuya.tscn",
				"sprites": "res://assets/characters/gojo_shibuya",
				"hair": Color(0.95, 0.96, 1.0),
				"skills": ["蒼迫(1格)", "塵殺(1格)", "0.2秒領域展開(4格)"],
				"summary": "氣量上限 5 格\n普攻:瞬身連打、踢遠吸回\n蒼迫:壓制 2 秒,可接普攻\n塵殺:來回兩擊,破防 10 秒\n破防:受到的傷害 +50%\n領域:僵直 2 秒、氣閉 15 秒\n接 15 連打後扔出",
			},
		],
	},
	{
		"name": "兩面宿儺",
		"series": "jjk",
		"scene": "res://scenes/characters/sukuna.tscn",
		"sprites": "res://assets/characters/sukuna",
		"hair": Color(0.95, 0.6, 0.65),
		"skills": ["解", "捌(1格,需近身)", "伏魔御廚子(4格)"],
		"summary": "氣量上限 5 格\n普攻:兩拳、抓起上拋、空中兩斬\n解:遠距離斬擊,跳躍中往斜下砍\n捌:近身多段斬,裂傷 2 層\n伏魔御廚子:10 秒內每 0.3 秒\n直接砍在對手身上\n裂傷:招式砍中 +1 層,最多 5 層\n每層各 10 秒,每秒 -10 血",
	},
	{
		"name": "乙骨憂太",
		"series": "jjk",
		"scene": "res://scenes/characters/yuta.tscn",
		"sprites": "res://assets/characters/yuta",
		"hair": Color(0.13, 0.13, 0.17),
		"skills": ["一刀斬(1格)/飛走吧!", "我也可以!(1格)/黑閃拳", "來吧,里香!(5格)/純愛砲"],
		"summary": "氣量上限 8 格\n普攻:兩刀、一踢、衝刺斬\n一刀斬:閃身斬擊,浮空可追打\n我也可以!:普攻強化 10 秒\n來吧,里香!:里香狀態 60 秒\n里香在場即咒力滿盈:緩慢回氣\n招式一變飛走吧!,招式二變黑閃拳\n這兩招耗氣加倍(各 2 格)",
	},
	{
		"name": "虎杖悠仁",
		"series": "jjk",
		"scene": "res://scenes/characters/yuji.tscn",
		"sprites": "res://assets/characters/yuji",
		"hair": Color(0.98, 0.7, 0.62),
		"skills": ["逕庭拳(1格)", "格檔(1格)", "黑閃(3格)"],
		"summary": "被動:攻擊 1% 機率黑閃\n逕庭拳:延遲的衝擊波\n格檔:擋下近身攻擊並反擊\n黑閃:必定黑閃的一拳",
	},
	{
		"name": "伏黑惠",
		"series": "jjk",
		"scene": "res://scenes/characters/megumi.tscn",
		"sprites": "res://assets/characters/megumi",
		"hair": Color(0.1, 0.11, 0.16),
		"skills": ["鷲(2格)", "玉犬(2格)", "式神合擊(需兩隻式神)"],
		"summary": "氣量上限 4 格\n式神在場時持續回氣\n鷲:式神定期俯衝\n玉犬:式神定期撲咬\n式神合擊:進入咒力高漲",
	},
	{
		"name": "伏黑甚爾",
		"series": "jjk",
		"scene": "res://scenes/characters/toji.tscn",
		"sprites": "res://assets/characters/toji",
		"hair": Color(0.08, 0.08, 0.1),
		"skills": ["狼牙刀", "天逆牟", "咒縛狀態(冷卻30秒)"],
		"summary": "沒有氣格,招式不耗氣\n跑得快,緩慢回血\n狼牙刀:兩刀後踢飛\n天逆牟:四刀後閃到背後\n再按一次:旋斬 / 破防背刺\n咒縛狀態:10 秒強化",
	},
	{
		"name": "波風湊",
		"series": "naruto",
		"scene": "res://scenes/characters/minato.tscn",
		"sprites": "res://assets/characters/minato",
		"hair": Color(0.99, 0.84, 0.24),
		"skills": ["瞬身踢(1格)", "螺旋丸(1格)", "飛光連擊閃身二式(4格)"],
		"summary": "氣量上限 5 格\n普攻四段丟苦無:飛雷神\n按住後退:苦無留在地上\n再按普攻:瞬身滑行斬\n瞬身踢命中:可接螺旋丸\n有飛雷神:五段與招式強化",
	},
	{
		"name": "宇智波佐助",
		"series": "naruto",
		"scene": "res://scenes/characters/sasuke.tscn",
		"sprites": "res://assets/characters/sasuke",
		"hair": Color(0.1, 0.11, 0.18),
		"skills": ["千鳥(1格)/連段中:千鳥雷槍", "豪火球之術(1格)", "麒麟(5格)"],
		"summary": "氣量上限 5 格\n千鳥:蓄力後衝刺\n普攻中按招式一:千鳥雷槍\n豪火球:命中後燃燒 5 秒\n麒麟:出拳、雷槍、落雷\n大蛇之力滿:蛇咬 / 蛇籠",
	},
	{
		"name": "金木研",
		"series": "tokyo_ghoul",
		"scene": "res://scenes/characters/kaneki.tscn",
		"sprites": "res://assets/characters/kaneki",
		"hair": Color(0.93, 0.93, 0.96),
		"skills": ["跳擊(1格)", "尾殺(2格)", "獵殺本能(3格)"],
		"summary": "氣量上限 5 格\n赫胞:攻擊與挨打都累積\n每滿一層多一條尾巴\n最多四條,整場保留\n跳擊尾殺:尾巴越多越強\n獵殺本能:撕咬回血\n亢奮:速度傷害 +30%",
	},
	{
		"name": "卡卡西",
		"series": "naruto",
		"scene": "res://scenes/characters/kakashi.tscn",
		"sprites": "res://assets/characters/kakashi",
		"hair": Color(0.83, 0.85, 0.91),
		"skills": ["雷切(1格)", "水遁.水龍波(2格)", "寫輪眼(滿3格)"],
		"summary": "氣量上限 5 格\n普攻:兩拳、下踢、土流壁\n雷切:蓄力後往前貫穿\n水龍波命中:按普攻接\n土流壁與雷流引\n寫輪眼:持續耗氣,再按關閉\n出招快 50%、傷害 +20%\n拷貝:對手用 5 次招式後\n招式換成對手的(1格)",
	},
	{
		"name": "漩渦鳴人",
		"series": "naruto",
		"scene": "res://scenes/characters/naruto.tscn",
		"sprites": "res://assets/characters/naruto",
		"hair": Color(0.99, 0.82, 0.2),
		"skills": ["影分身之術(2格)", "螺旋丸(1格)", "鳴人連擊(3格)"],
		"summary": "氣量上限 5 格\n普攻:拳腳、拳、上踢\n第四下:分身下打接重拳\n影分身:最多兩個,自己出拳\n螺旋丸:有分身變大玉\n鳴人連擊:八個分身圍毆\n瀕死:尾獸爆走 30 秒\n回血 30%,速度傷害 +30%\n招式變爪擊、尾獸螺旋丸\n結束後虛脫,只剩普攻",
	},
	{
		"name": "夏油傑",
		"series": "jjk",
		"scene": "res://scenes/characters/geto.tscn",
		"sprites": "res://assets/characters/geto",
		"hair": Color(0.09, 0.09, 0.12),
		"skills": ["蜈蚣咒靈(1格)", "鯊魚咒靈(2格)", "極之番「漩渦」(3格)"],
		"summary": "氣量上限 5 格\n咒靈:開場 3 顆,每 20 秒 +1\n最多 5 顆,整場延續\n氣多普攻更痛,最多 +30%\n普攻:兩棍、打飛拉回、踢\n蜈蚣(1 顆):定期啃咬\n鯊魚(1 顆):流血與緩速 8 秒\n漩渦(3 顆):咒靈衝擊波\n放完咒力滿盈 30 秒",
		"forms": [
			{
				"name": "夏油傑(青年)",
				"scene": "res://scenes/characters/geto_young.tscn",
				"sprites": "res://assets/characters/geto_young",
				"hair": Color(0.09, 0.09, 0.12),
				"skills": ["蠕蟲咒靈(1格)", "魟魚咒靈(3格)", "來吧!虹龍(4格)"],
				"summary": "氣量上限 5 格\n咒靈:開場 3 顆,每 20 秒 +1\n最多 5 顆,整場延續\n氣多普攻更痛,最多 +30%\n普攻:拳踢拳、重拳接飛魚\n蠕蟲(1 顆):範圍,流血 5 秒\n魟魚(1 顆):騎上飛行 10 秒\n跳上、防禦下,普攻射飛魚\n虹龍(1 顆):撕咬後砸落地面",
			},
		],
	},
	{
		"name": "自來也",
		"series": "naruto",
		"scene": "res://scenes/characters/jiraiya.tscn",
		"sprites": "res://assets/characters/jiraiya",
		"hair": Color(0.94, 0.94, 0.9),
		"skills": ["螺旋丸(1格)/大玉螺旋丸", "毛蝟(2格)/蛤蟆油炎彈", "仙人模式(3格)/超大玉螺旋丸(4格)"],
		"summary": "氣量上限 5 格\n仙人能量:按住大招集氣\n6 秒集滿,被打到會中斷\n滿了放大招(3 格):仙人模式\n持續 40 秒,速攻跳 +20%\n螺旋丸:可按住邊走邊凝聚\n最多 3 秒,傷害距離 2 倍\n毛蝟:2 秒無敵,尖刺反擊\n蛤蟆油:再按一次點火燒傷\n超大玉:擋不住、必定破壁\n仙人模式破壁:文太追擊",
	},
	{
		"name": "芙莉蓮",
		"series": "frieren",
		"scene": "res://scenes/characters/frieren.tscn",
		"sprites": "res://assets/characters/frieren",
		"hair": Color(0.9, 0.92, 0.96),
		"skills": ["連續光束魔法(1~5格)", "魔力解放(冷卻25秒)", "元素轟炸(6格)"],
		"summary": "氣量上限 10 格
防禦魔法:自動擋下攻擊
開場 3 個,每 12 秒 +1
最多 8 個,整場延續
普攻:魔力彈接光束
連續光束:按住連射 5 道
魔力解放:恢復 5 格氣
下一招傷害 +30%
元素轟炸:詠唱 3 秒
轟炸 8 秒,擋不住
飛行:空中再按一次跳躍
每 3 秒 1 格氣,衝刺解除
飛行自動瞄準,不能放大招",
	},
]

## 雙方選到的角色索引。直接執行對戰場景時使用這組預設值。
static var selection: Array[int] = [0, 1]
## 雙方選到的型態:0 是角色原本的樣子,1 以後是該角色 "forms" 裡的第幾個。
static var forms: Array[int] = [0, 0]
## 選角畫面上次看的是哪個系列(SERIES 的索引);-1 代表還沒選過,進選角畫面先看到系列清單。
static var series: int = -1
static var cpu_enabled: bool = true
## 是否顯示觸控按鈕。網頁版在觸控裝置上自動開啟;
## 測試時可在網址加上 ?touch=1,或在桌面版加上啟動參數 -- --touch。
static var touch_enabled: bool = false

## 回到主選單時要在畫面下方顯示一次的提示(例如「對手已離線」);主選單顯示完就清掉。
static var menu_notice := ""
## 故事模式正在打的那一場;空的就是一般對戰。內容由 StoryData.fight_setup() 產生:
##   story(哪一篇故事)、stage(第幾關)、fighters(雙方的角色資料,格式同 CHARACTERS 的一筆)、
##   setups(雙方交給 Fighter.apply_story 的設定)、rounds(要贏幾回合)、cpu(電腦對手的強度)、tip(開場提示)。
static var story_fight: Dictionary = {}
## 故事模式那一場打完的結果:"win"、"lose"(輸了或中途離開);故事畫面讀完就清掉。
static var story_result := ""

## 牌位模式:從主選單進了牌位模式(選角畫面只選自己的角色,對手隨機配)。回到主選單就關掉。
static var ranked := false
## 牌位模式正在打的那一場(Ranked.fight_setup() 產生:rating、cpu、foe_setup);空的就是不在牌位賽裡。
static var ranked_fight: Dictionary = {}

## 只有觸控按鈕會用到的動作:一顆按鈕直接放出鍵盤上要搭配方向鍵的招式。
const DIRECT_ACTIONS: Array[String] = ["skill2", "super", "teleport"]
static var _initialized: bool = false

# ---------- 真人對戰(連線) ----------
## 連線對戰時每一格要同步的按鍵,順序就是傳輸時的位元順序(改了順序,雙方的版本就不相容)。
const NET_ACTIONS: Array[String] = ["left", "right", "up", "down", "attack", "jump", "dash", "special", "escape", "skill",
		"skill2", "super", "teleport"]
## 連線雙方的遊戲內容要一樣才能同步。改了會影響對戰結果的東西(招式數值、角色、同步的做法)就把這個數字加一,
## 版本不同的兩個人會在房間裡被擋下來,不會打到一半才不同步。
const NET_VERSION := 13
const P1_KEYS := {
	"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S,
	"attack": KEY_J, "jump": KEY_K, "dash": KEY_L,
	"special": KEY_I, "escape": KEY_O, "skill": KEY_U,
}
const P2_KEYS := {
	"left": KEY_LEFT, "right": KEY_RIGHT, "up": KEY_UP, "down": KEY_DOWN,
	"attack": KEY_KP_1, "jump": KEY_KP_2, "dash": KEY_KP_3,
	"special": KEY_KP_5, "escape": KEY_KP_6, "skill": KEY_KP_4,
}
const PAD_BUTTONS := {
	"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
	"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN,
	"attack": JOY_BUTTON_X, "jump": JOY_BUTTON_A, "dash": JOY_BUTTON_B,
	"special": JOY_BUTTON_Y, "escape": JOY_BUTTON_RIGHT_SHOULDER, "skill": JOY_BUTTON_LEFT_SHOULDER,
}
## 0 = 單機;1 = 連線對戰的房主(操作 P1);2 = 加入的人(操作 P2)。
static var net_role: int = 0
## 連線雙方是不是用觸控按鈕(觸控的招式不看方向鍵,兩邊模擬時要一致)。
static var net_touch: Array[bool] = [false, false]
## 連線對戰時雙方共用的亂數種子,以及按鍵延後幾格才生效(由房主決定)。
static var net_seed: int = 0
static var net_delay: int = 3
## 會影響勝負的亂數(黑閃的機率這類)都從這裡取。連線時雙方用同一顆種子,結果才會一樣;
## 特效、電腦對手用的亂數不要從這裡取,不然兩邊取的次數會不一樣。
static var rng := RandomNumberGenerator.new()


## 某個系列裡的角色(CHARACTERS 的索引),依名單順序。
static func characters_in(series_index: int) -> Array[int]:
	var found: Array[int] = []
	if series_index < 0 or series_index >= SERIES.size():
		return found
	for index in CHARACTERS.size():
		if CHARACTERS[index].get("series", "") == SERIES[series_index].id:
			found.append(index)
	return found


## 有角色的系列(SERIES 的索引),依清單順序。還沒有角色的系列不算。
static func playable_series() -> Array[int]:
	var found: Array[int] = []
	for index in SERIES.size():
		if not characters_in(index).is_empty():
			found.append(index)
	return found


## 某位玩家實際出戰的角色資料(已套用選到的型態)。
static func character(player_index: int) -> Dictionary:
	if in_story():
		return story_fight.fighters[player_index]
	return form_info(selection[player_index], forms[player_index])


static func in_story() -> bool:
	return not story_fight.is_empty()


## 用名字找角色(CHARACTERS 的索引);找不到回傳 -1。故事的資料用名字指定角色,名單順序變了也不受影響。
static func find_character(character_name: String) -> int:
	for index in CHARACTERS.size():
		if CHARACTERS[index].name == character_name:
			return index
	return -1


## 這個角色共有幾種型態(含原本的樣子)。
static func form_count(character_index: int) -> int:
	return 1 + (CHARACTERS[character_index].get("forms", []) as Array).size()


## 取得某個角色指定型態的資料;型態編號超出範圍時回到原本的樣子。
static func form_info(character_index: int, form_index: int) -> Dictionary:
	var base: Dictionary = CHARACTERS[character_index]
	var alternates: Array = base.get("forms", [])
	if form_index <= 0 or form_index > alternates.size():
		return base
	return alternates[form_index - 1]


static func action(player_id: int, action_name: String) -> String:
	return "p%d_%s" % [player_id, action_name]


## 註冊雙方的輸入動作。可重複呼叫。
static func setup_input() -> void:
	if _initialized:
		return
	_initialized = true
	_detect_touch()
	rng.randomize()
	# 0 號玩家是「這台裝置上的人」:連線對戰時鍵盤和觸控按鈕都改按 p0_ 開頭的動作,
	# 再由對戰場景照格數把雙方的按鍵交給角色(見 main.gd 的 _net_frame 與 Fighter.set_pad)。
	for player_id in [0, 1, 2]:
		for action_name in NET_ACTIONS:
			_ensure_action(player_id, action_name)
	_bind_devices()


## 某個動作在連線按鍵裡是哪一個位元;不在同步清單裡的動作回傳 0(永遠沒按)。
static func net_bit(action_name: String) -> int:
	var index := NET_ACTIONS.find(action_name)
	return 1 << index if index >= 0 else 0


static func net_active() -> bool:
	return net_role != 0


## 這台裝置上的人操作的是第幾位玩家(0 或 1)。單機時是 0。
static func local_player() -> int:
	return maxi(net_role - 1, 0)


## 進入或離開連線對戰:換掉鍵盤的對應,並放開所有還按著的動作。
static func set_net_role(role: int) -> void:
	net_role = role
	setup_input()
	for player_id in [0, 1, 2]:
		for action_name in NET_ACTIONS:
			Input.action_release(action(player_id, action_name))
	_bind_devices()


## 把鍵盤與手把接到動作上。單機:兩組按鍵分別操作 P1、P2。
## 連線:這台裝置上只有一個人,P1 那組按鍵(和手把)接到 0 號玩家,P1 / P2 的動作不直接接任何按鍵。
static func _bind_devices() -> void:
	for player_id in [0, 1, 2]:
		for action_name in NET_ACTIONS:
			InputMap.action_erase_events(action(player_id, action_name))
	if net_active():
		_bind_keys(0, P1_KEYS)
		_bind_pad(0, PAD_BUTTONS)
	else:
		_bind_keys(1, P1_KEYS)
		_bind_keys(2, P2_KEYS)
		# 沒有數字鍵盤時,P2 可以改用第一支手把。
		_bind_pad(2, PAD_BUTTONS)


## 測試用:直接指定安全區內縮量(邏輯像素),格式同 safe_area() 的回傳值。
static var safe_area_override: Variant = null


## 網頁版的裝置資訊,由 web/shell.html 提供:
## insets(安全區,上右下左,CSS 像素)、width(畫布的 CSS 寬度)、
## fullscreen(瀏覽器是否支援全螢幕)、ios、standalone(是否從主畫面開啟)。
## 不是網頁版時回傳空字典。
static func web_platform() -> Dictionary:
	if not OS.has_feature("web"):
		return {}
	var raw: Variant = JavaScriptBridge.eval("window.anifightPlatform ? window.anifightPlatform() : ''")
	if raw is String and not (raw as String).is_empty():
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			return parsed
	return {}


## 螢幕安全區的內縮量,單位是遊戲的邏輯像素:Vector4(左, 上, 右, 下)。
## 手機的瀏海、圓角與底部橫條會佔用這些區域,介面要往內縮才不會被擋住。
static func safe_area(viewport: Viewport) -> Vector4:
	if safe_area_override != null:
		return safe_area_override
	var info := web_platform()
	var css_width := float(info.get("width", 0.0))
	var insets: Array = info.get("insets", [])
	if css_width <= 0.0 or insets.size() < 4:
		return Vector4.ZERO
	var to_logical := viewport.get_visible_rect().size.x / css_width
	return Vector4(float(insets[3]), float(insets[0]), float(insets[1]), float(insets[2])) * to_logical


## 把鋪滿畫面的 Control 往內縮到安全區內。
static func fit_to_safe_area(control: Control) -> void:
	var area := safe_area(control.get_viewport())
	control.offset_left = area.x
	control.offset_top = area.y
	control.offset_right = -area.z
	control.offset_bottom = -area.w


static func _detect_touch() -> void:
	if OS.get_cmdline_user_args().has("--touch"):
		touch_enabled = true
	elif OS.has_feature("web"):
		var query: Variant = JavaScriptBridge.eval("window.location.search")
		var forced := query is String and (query as String).contains("touch=1")
		touch_enabled = forced or DisplayServer.is_touchscreen_available()
	if touch_enabled:
		cpu_enabled = true  # 觸控只有一組按鈕,對手固定由電腦操作


static func _bind_keys(player_id: int, bindings: Dictionary) -> void:
	for action_name: String in bindings:
		var event := InputEventKey.new()
		event.physical_keycode = bindings[action_name]
		InputMap.action_add_event(_ensure_action(player_id, action_name), event)


static func _bind_pad(player_id: int, bindings: Dictionary) -> void:
	for action_name: String in bindings:
		var event := InputEventJoypadButton.new()
		event.device = 0
		event.button_index = bindings[action_name]
		InputMap.action_add_event(_ensure_action(player_id, action_name), event)


static func _ensure_action(player_id: int, action_name: String) -> String:
	var action_id := action(player_id, action_name)
	if not InputMap.has_action(action_id):
		InputMap.add_action(action_id)
	return action_id
