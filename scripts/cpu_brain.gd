class_name CpuBrain
extends RefCounted
## 電腦對手的「戰術腦」:決定現在要用哪一種打法(Intent),並從結果學習。
##
## 電腦不再每零點幾秒丟一次骰子決定要不要往前走,而是先看現在的局面(距離、血量領先或落後、誰被逼到場邊),
## 選一種打法維持一小段時間,打完看這段時間「打掉對手多少血、自己掉多少血」,記下這種打法在這種局面好不好用。
##
##   局面(context):距離 3 種 × 血量 3 種 × 位置 3 種 = 27 種,另外加「對手倒地」與「回合剛開始」。
##   打法(Intent):正面強攻、繞側面接近、保持距離等對手揮空、遠距離牽制、錯開一步引對手出手、拉開重整、跳進去。
##
## 三層資料加起來決定每種打法的分數:
##   1. 模擬對戰訓練出來的表(CpuTrained.TABLE,tools/train_cpu.gd 讓電腦互打產生):每個角色各一張。
##   2. 牌位賽裡對「這位玩家」學到的修正(存在 user://cpu_learn.cfg):同樣的局面、同樣的打法,
##      對這位玩家的結果比訓練時好還是差。每場打完存檔,下一場接著用。
##   3. 對手的風格(猛攻、穩健、游擊、牽制)與玩家的習慣(常在遠處出招、常跳、起身後常馬上出手)給的加減分。
## 選的時候不是永遠挑分數最高的:實力(skill)越高越常挑好的,但一定留一些變化,也不會連續一直用同一招。

enum Intent { RUSH, FLANK, FOOTSIE, ZONE, BAIT, RETREAT, JUMP_IN }

const INTENTS := 7
const CONTEXTS := 29
const CTX_OKI := 27       # 對手倒地、起身中
const CTX_OPENING := 28   # 回合剛開始
const CELLS := CONTEXTS * INTENTS
const INTENT_IDS: Array[String] = ["rush", "flank", "footsie", "zone", "bait", "retreat", "jump_in"]
const INTENT_NAMES: Array[String] = ["正面強攻", "繞側面接近", "保持距離等你揮空", "遠距離牽制", "錯開一步引你出手", "拉開距離重整", "跳進來打"]
## 對手倒地時可以選的打法:貼上去壓起身、站在旁邊一條線等他出手、站遠一點等、遠距離牽制、拉開
const OKI_VALID: Array[bool] = [true, false, true, true, true, true, false]

## 風格給每種打法的加減分(順序同 Intent)。
const STYLES: Dictionary = {
	"balanced": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	"aggressive": [0.6, 0.25, -0.35, -0.5, -0.1, -0.6, 0.35],
	"patient": [-0.45, 0.0, 0.6, 0.2, 0.35, 0.1, -0.35],
	"tricky": [-0.35, 0.55, 0.0, -0.1, 0.6, 0.1, 0.25],
	"zoner": [-0.45, -0.1, 0.2, 0.8, 0.0, 0.3, -0.35],
}
const STYLE_NAMES: Dictionary = {"balanced": "均衡型", "aggressive": "猛攻型", "patient": "穩健型", "tricky": "游擊型", "zoner": "牽制型"}

const REWARD_CAP := 5.0          # 一段打法的得分上限(單位:100 點血)
const RESIDUAL_CAP := 25.0       # 對玩家的修正最多記這麼多次(越新的越重要)
const COARSE_CAP := 40.0
const BONUS_MIN := -0.15
const BONUS_MAX := 0.45
const HABIT_DECAY := 0.8         # 每打完一場,舊的習慣紀錄留下這個比例

## 存檔的位置。測試時可以換成別的檔案。
static var path := "user://cpu_learn.cfg"
## 模擬訓練中(tools/train_cpu.gd):不讀寫玩家的存檔,改成邊打邊更新 train_mean。
static var training := false
static var train_mean: Dictionary = {}   # 角色 -> PackedFloat32Array(CELLS)
static var train_n: Dictionary = {}      # 角色 -> PackedFloat32Array(CELLS):這次訓練裡看過幾次
static var train_explore := 0.15

static var _loaded := false
static var _meta: Dictionary = {}
static var _habits: Dictionary = {}
static var _residual: Dictionary = {}    # 玩家的角色 -> {m, n, c, cn}
static var _picked: Dictionary = {}      # 這一場用了哪些打法:Intent -> [次數, 得分合計]

var form_key := ""     # 這個電腦操作的角色
var foe_key := ""      # 對手(牌位賽裡就是玩家)用的角色
var skill := 0.6
var style := "balanced"
var learn := false     # 要不要學這位對手(牌位賽)
var trained := true    # 用不用模擬訓練出來的表(關掉是給訓練工具比較「有訓練」和「沒訓練」用的)

var _prior := PackedFloat32Array()
var _ctx := -1
var _intent := -1
var _my_hp := 0
var _foe_hp := 0
var _recent: Array[int] = []


static func key_of(fighter: Fighter) -> String:
	return (fighter.get_script() as Script).resource_path.get_file().get_basename()


func setup(me: Fighter, foe: Fighter) -> void:
	form_key = key_of(me)
	foe_key = key_of(foe)
	_prior = prior_of(form_key)
	if not trained:
		_prior = PackedFloat32Array()
		_prior.resize(CELLS)
	if learn:
		_load()


## 模擬訓練出來的表;沒有這個角色的資料就全部是 0(每種打法機會一樣)。
static func prior_of(key: String) -> PackedFloat32Array:
	if training and train_mean.has(key):
		return train_mean[key]
	var table := PackedFloat32Array()
	table.resize(CELLS)
	var source: Variant = CpuTrained.TABLE.get(key)
	if source is Array and (source as Array).size() == CELLS:
		for i in CELLS:
			table[i] = float(source[i])
	if training:
		train_mean[key] = table
		var seen := PackedFloat32Array()
		seen.resize(CELLS)
		train_n[key] = seen
	return table


## 現在是哪一種局面。fractions 是雙方剩下的血量比例;x 是左右位置,min_x / max_x 是場地兩端。
static func context(distance: float, my_fraction: float, foe_fraction: float, my_x: float, foe_x: float, min_x: float, max_x: float) -> int:
	var reach := 0 if distance > 380.0 else (1 if distance > 170.0 else 2)
	var difference := my_fraction - foe_fraction
	var lead := 0 if difference < -0.15 else (2 if difference > 0.15 else 1)
	var spot := 0
	var my_edge := minf(my_x - min_x, max_x - my_x)
	var foe_edge := minf(foe_x - min_x, max_x - foe_x)
	if my_edge < 220.0 and my_edge < foe_edge:
		spot = 1   # 自己被逼到場邊
	elif foe_edge < 220.0 and foe_edge < my_edge:
		spot = 2   # 對手被逼到場邊
	return (reach * 3 + lead) * 3 + spot


## 結算上一段打法(這段時間打掉多少、被打多少),再選下一段要用的打法。valid 是每種打法現在能不能用。
func pick(ctx: int, valid: Array[bool], my_hp: int, foe_hp: int) -> int:
	settle(my_hp, foe_hp)
	var scores := PackedFloat32Array()
	scores.resize(INTENTS)
	var temperature := lerpf(0.6, 0.16, clampf(skill, 0.0, 1.0))
	var bias: Array = STYLES.get(style, STYLES.balanced)
	var best := -INF
	for intent in INTENTS:
		if not valid[intent]:
			scores[intent] = -INF
			continue
		var score := _value(ctx, intent) / temperature + float(bias[intent]) + _habit_bias(ctx, intent)
		# 剛用過的打法扣一點:不要一直重複同一招
		for back in _recent.size():
			if _recent[_recent.size() - 1 - back] == intent:
				score -= 0.7 if back == 0 else 0.3
		scores[intent] = score
		best = maxf(best, score)
	# 再差的打法也留一點機會:對手才猜不透,用不好的打法也才有機會翻案
	var floor_gap := lerpf(2.2, 3.4, clampf(skill, 0.0, 1.0))
	var total := 0.0
	for intent in INTENTS:
		if valid[intent]:
			scores[intent] = exp(maxf(scores[intent] - best, -floor_gap))
			total += scores[intent]
		else:
			scores[intent] = 0.0
	var chosen := -1
	if training and randf() < train_explore:
		# 訓練時偶爾亂選,每種打法才都試得到
		var options: Array[int] = []
		for intent in INTENTS:
			if valid[intent]:
				options.append(intent)
		chosen = options[randi() % options.size()]
	else:
		var roll := randf() * total
		for intent in INTENTS:
			if not valid[intent]:
				continue
			chosen = intent
			roll -= scores[intent]
			if roll <= 0.0:
				break
	_ctx = ctx
	_intent = chosen
	_my_hp = my_hp
	_foe_hp = foe_hp
	_recent.append(chosen)
	if _recent.size() > 3:
		_recent.pop_front()
	return chosen


## 結算目前這一段打法(回合結束、或要選下一段之前呼叫)。
func settle(my_hp: int, foe_hp: int) -> void:
	if _intent < 0:
		return
	var intent := _intent
	_intent = -1
	# 血量比記下來的多:中間換過回合了,這一段不算
	if my_hp > _my_hp or foe_hp > _foe_hp:
		return
	var reward := clampf(float((_foe_hp - foe_hp) - (_my_hp - my_hp)) / 100.0, -REWARD_CAP, REWARD_CAP)
	var cell := _ctx * INTENTS + intent
	if training:
		var mean: PackedFloat32Array = train_mean[form_key]
		var seen: PackedFloat32Array = train_n[form_key]
		seen[cell] += 1.0
		# 前面幾次直接平均,之後變成慢慢跟上的移動平均(對手的打法也一直在變)
		mean[cell] += (reward - mean[cell]) / minf(seen[cell] + 6.0, 240.0)
		return
	if not learn:
		return
	var entry: Array = _picked.get(intent, [0, 0.0])
	_picked[intent] = [int(entry[0]) + 1, float(entry[1]) + reward]
	var table := _residual_of(foe_key)
	var m: PackedFloat32Array = table.m
	var n: PackedFloat32Array = table.n
	var surprise := reward - _prior[cell]
	n[cell] = minf(n[cell] + 1.0, RESIDUAL_CAP)
	m[cell] += (surprise - m[cell]) / n[cell]
	# 粗的一層:只分距離(或倒地、開場),學得快,細的還沒資料的時候先靠它
	var c: PackedFloat32Array = table.c
	var cn: PackedFloat32Array = table.cn
	var coarse := _coarse_cell(_ctx, intent)
	cn[coarse] = minf(cn[coarse] + 1.0, COARSE_CAP)
	c[coarse] += (surprise - c[coarse]) / cn[coarse]


## 不結算就丟掉目前這一段(例如換回合)。
func forget() -> void:
	_intent = -1


func current() -> int:
	return _intent


func _value(ctx: int, intent: int) -> float:
	var cell := ctx * INTENTS + intent
	var value := _prior[cell]
	if training:
		var seen: PackedFloat32Array = train_n[form_key]
		return value * seen[cell] / (seen[cell] + 4.0) if seen[cell] < 30.0 else value
	if learn and _residual.has(foe_key):
		var table: Dictionary = _residual[foe_key]
		var n: float = table.n[cell]
		value += float(table.m[cell]) * n / (n + 4.0)
		var coarse := _coarse_cell(ctx, intent)
		var cn: float = table.cn[coarse]
		value += 0.6 * float(table.c[coarse]) * cn / (cn + 6.0)
	return value


static func _coarse_cell(ctx: int, intent: int) -> int:
	@warning_ignore("integer_division")
	var group := ctx / 9 if ctx < 27 else ctx - 24   # 0..2 距離、3 倒地、4 開場
	return group * INTENTS + intent


## 玩家的習慣給的加減分(只有牌位賽在學的時候才有)。
func _habit_bias(ctx: int, intent: int) -> float:
	if not learn:
		return 0.0
	var bias := 0.0
	var ranged := ranged_rate()
	if ranged > 0.25 and ctx < 18:
		# 常在中遠距離出招:正面走過去容易吃招,繞開比較好
		if intent == Intent.FLANK or intent == Intent.BAIT:
			bias += 0.9 * ranged
		elif intent == Intent.RUSH:
			bias -= 0.9 * ranged
	if ctx == CTX_OKI:
		var wake := wake_attack_rate()
		if intent == Intent.BAIT or intent == Intent.FOOTSIE:
			bias += 1.2 * (wake - 0.4)
		elif intent == Intent.RUSH:
			bias -= 1.2 * (wake - 0.4)
	return bias


# ---------- 存檔:對這位玩家學到的東西 ----------

static func _fresh_meta() -> Dictionary:
	return {"bonus": 0.0, "matches": 0, "win_run": 0, "loss_run": 0}


static func _fresh_habits() -> Dictionary:
	return {"attack_close": 0.0, "attack_mid": 0.0, "attack_far": 0.0, "jumps": 0.0, "seconds": 0.0,
			"wake_attack": 0.0, "wake_other": 0.0, "lane_up": 0.0, "lane_down": 0.0}


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_meta = _fresh_meta()
	_habits = _fresh_habits()
	_residual = {}
	_picked = {}
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	for key: String in _meta.keys():
		_meta[key] = config.get_value("meta", key, _meta[key])
	_meta.bonus = clampf(float(_meta.bonus), BONUS_MIN, BONUS_MAX)
	for key: String in _habits.keys():
		_habits[key] = maxf(float(config.get_value("habits", key, 0.0)), 0.0)
	if config.has_section("residual"):
		for key in config.get_section_keys("residual"):
			var stored: Variant = config.get_value("residual", key)
			if stored is Dictionary and _table_ok(stored):
				_residual[key] = stored


static func _table_ok(table: Dictionary) -> bool:
	for field in ["m", "n"]:
		if not (table.get(field) is PackedFloat32Array) or (table[field] as PackedFloat32Array).size() != CELLS:
			return false
	for field in ["c", "cn"]:
		if not (table.get(field) is PackedFloat32Array) or (table[field] as PackedFloat32Array).size() != 5 * INTENTS:
			return false
	return true


static func _save() -> void:
	var config := ConfigFile.new()
	for key: String in _meta:
		config.set_value("meta", key, _meta[key])
	for key: String in _habits:
		config.set_value("habits", key, _habits[key])
	for key: String in _residual:
		config.set_value("residual", key, _residual[key])
	config.save(path)


## 重新從檔案讀(測試換了 path 之後用)。
static func reload_save() -> void:
	_loaded = false
	_load()


static func _residual_of(key: String) -> Dictionary:
	if not _residual.has(key):
		var table := {}
		for field in ["m", "n"]:
			var cells := PackedFloat32Array()
			cells.resize(CELLS)
			table[field] = cells
		for field in ["c", "cn"]:
			var cells := PackedFloat32Array()
			cells.resize(5 * INTENTS)
			table[field] = cells
		_residual[key] = table
	return _residual[key]


## 電腦因為和這位玩家交手而多出來(或放掉)的整體實力,加在牌位本身的強度上。
static func bonus() -> float:
	_load()
	return float(_meta.bonus)


static func matches() -> int:
	_load()
	return int(_meta.matches)


## 給玩家看的「電腦熟悉你的程度」:從 1 開始,交手越多、你贏越多就越高。
static func level() -> int:
	_load()
	@warning_ignore("integer_division")
	return 1 + int(_meta.matches) / 2 + roundi(maxf(float(_meta.bonus), 0.0) * 40.0)


## 記一筆玩家的習慣(key 見 _fresh_habits)。
static func note(key: String, amount: float = 1.0) -> void:
	if training:
		return
	_load()
	_habits[key] = float(_habits.get(key, 0.0)) + amount


## 玩家出手的時候有多常不是貼身(0..1):越高代表越常在中遠距離放招。
static func ranged_rate() -> float:
	var close := float(_habits.get("attack_close", 0.0))
	var mid := float(_habits.get("attack_mid", 0.0))
	var far := float(_habits.get("attack_far", 0.0))
	return (mid * 0.5 + far) / (close + mid + far + 8.0)


## 玩家多常跳(0..1):每 10 秒跳 2 次以上就是 1。
static func jump_rate() -> float:
	var seconds := float(_habits.get("seconds", 0.0))
	if seconds < 20.0:
		return 0.0
	return clampf(float(_habits.get("jumps", 0.0)) / (seconds / 10.0) / 2.0, 0.0, 1.0)


## 玩家起身之後馬上出手的比例(0..1);資料還不多的時候靠近 0.4。
static func wake_attack_rate() -> float:
	var attack := float(_habits.get("wake_attack", 0.0))
	var other := float(_habits.get("wake_other", 0.0))
	return (attack + 1.2) / (attack + other + 3.0)


## 玩家閃的時候比較常往哪邊走:正的是往外(下)、負的是往裡(上),-1..1。
static func side_bias() -> float:
	var up := float(_habits.get("lane_up", 0.0))
	var down := float(_habits.get("lane_down", 0.0))
	return (down - up) / (down + up + 6.0)


## 一場牌位賽打完:調整整體實力、讓舊的習慣紀錄淡掉一些、存檔。
## 回傳給結算畫面看的幾句話(電腦這一場學到什麼)。
static func end_match(player_won: bool) -> Array[String]:
	_load()
	var before := float(_meta.bonus)
	_meta.matches = int(_meta.matches) + 1
	if player_won:
		_meta.win_run = int(_meta.win_run) + 1
		_meta.loss_run = 0
		_meta.bonus = before + 0.045 + (0.015 if int(_meta.win_run) >= 3 else 0.0)
	else:
		_meta.loss_run = int(_meta.loss_run) + 1
		_meta.win_run = 0
		_meta.bonus = before - (0.02 if int(_meta.loss_run) == 1 else 0.05)
	_meta.bonus = clampf(float(_meta.bonus), BONUS_MIN, BONUS_MAX)
	var lessons := _lessons(float(_meta.bonus) - before)
	for key: String in _habits.keys():
		_habits[key] = float(_habits[key]) * HABIT_DECAY
	_picked = {}
	_save()
	return lessons


static func _lessons(bonus_change: float) -> Array[String]:
	var lines: Array[String] = []
	# 這一場對你最有用、最沒用的打法(至少用過三次才算)
	var best := -1
	var worst := -1
	var best_value := 0.35
	var worst_value := -0.35
	for intent: int in _picked:
		var entry: Array = _picked[intent]
		if int(entry[0]) < 3:
			continue
		var average := float(entry[1]) / float(entry[0])
		if average > best_value:
			best_value = average
			best = intent
		if average < worst_value:
			worst_value = average
			worst = intent
	if best >= 0:
		lines.append("發現「%s」對你有效,之後會更常用" % INTENT_NAMES[best])
	if worst >= 0:
		lines.append("「%s」被你看穿了,之後會少用" % INTENT_NAMES[worst])
	if ranged_rate() > 0.3:
		lines.append("記住你常在遠處出招,之後會繞開正面")
	elif jump_rate() > 0.5:
		lines.append("記住你喜歡跳進來,之後會等你落地")
	elif float(_habits.get("wake_attack", 0.0)) + float(_habits.get("wake_other", 0.0)) >= 4.0:
		if wake_attack_rate() > 0.55:
			lines.append("記住你起身後常馬上出手,之後會先等你揮空")
		elif wake_attack_rate() < 0.3:
			lines.append("記住你起身後很少出手,之後會貼著你壓制")
	if bonus_change > 0.001:
		lines.append("整體實力提升了(熟悉度 Lv.%d)" % level())
	elif bonus_change < -0.03:
		lines.append("稍微放鬆了一點(熟悉度 Lv.%d)" % level())
	if lines.size() > 3:
		lines.resize(3)
	return lines
