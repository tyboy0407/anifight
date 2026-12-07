class_name Ranked
extends RefCounted
## 牌位模式的規則與存檔:選一位角色,隨機配一位電腦對手,贏了加積分、輸了扣積分。
## 牌位是全部角色共用的一個;存在 user://(網頁版是瀏覽器裡這個網站的儲存空間),清掉瀏覽器資料就會不見。
##
## 八個牌位(TIERS),每個牌位再分三個小階(III → II → I),每個小階 100 分,一共 24 階。
## 存的是一個總積分 rating:第幾階 = rating / 100;最高的「傳說 I」沒有上限,積分可以一直往上加。
##   贏:加 GAIN(牌位越高加得越少);連勝第 3 場起每場多 5 分,最多多 10 分。
##   輸:扣 LOSS(牌位越高扣得越多),連勝中斷。同一個牌位裡會掉小階;扣到牌位的底還不夠就掉回上一個牌位。
##   保護:剛升上新的牌位後的 3 場(SHIELD_MATCHES),輸了最多扣到這個牌位的底,不會掉下去。
##   中途離開:對戰開始時先記一筆「進行中」(pending);沒打完就離開,下次回來算一敗。
## 電腦的強度看現在第幾階(difficulty):反應一路變快、越來越少發呆、戰術越來越精(skill);大師以上生命與傷害還會逐步提高。
## 另外電腦會從和你打過的每一場學習(CpuBrain):你贏越多它整體越強,連輸的時候稍微放鬆;也會記住你的習慣。
## 每一場的對手有一個隨機的暱稱、和你差不多的牌位、一種打法風格(foe_profile),配對畫面與對戰中會顯示。

const TIERS: Array[Dictionary] = [
	{"id": "bronze", "name": "青銅", "color": Color(0.82, 0.54, 0.32)},
	{"id": "silver", "name": "白銀", "color": Color(0.8, 0.84, 0.9)},
	{"id": "gold", "name": "黃金", "color": Color(1.0, 0.82, 0.3)},
	{"id": "platinum", "name": "白金", "color": Color(0.5, 0.9, 0.84)},
	{"id": "diamond", "name": "鑽石", "color": Color(0.48, 0.72, 1.0)},
	{"id": "master", "name": "大師", "color": Color(0.76, 0.54, 1.0)},
	{"id": "epic", "name": "史詩", "color": Color(1.0, 0.44, 0.6)},
	{"id": "legend", "name": "傳說", "color": Color(1.0, 0.62, 0.2)},
]
const DIVISIONS := 3
const DIVISION_NAMES: Array[String] = ["III", "II", "I"]
const STEP_POINTS := 100
## 每個牌位贏一場加幾分、輸一場扣幾分。打平要的勝率:青銅 25%、鑽石 50%、傳說 58%。
const GAIN: Array[int] = [30, 28, 26, 24, 22, 20, 20, 20]
const LOSS: Array[int] = [10, 14, 18, 20, 22, 24, 26, 28]
const STREAK_FROM := 3
const STREAK_BONUS := 5
const STREAK_BONUS_MAX := 10
const SHIELD_MATCHES := 3
## 每個牌位第一階的電腦:think 是反應時間的倍率(越小越快,1 = 一般電腦對戰)、idle 是該出手時發呆的機率。
## 同一個牌位裡的三個小階,往下一個牌位的數字平均靠過去;最後多一筆是傳說 I 之後的極限。
const THINK: Array[float] = [1.45, 1.28, 1.14, 1.02, 0.92, 0.82, 0.72, 0.63, 0.55]
const IDLE: Array[float] = [0.2, 0.14, 0.08, 0.04, 0.01, 0.0, 0.0, 0.0, 0.0]
## 戰術的精準度(CpuController.skill,0..1):越高越常選對的打法、連段打得越完整、越會閃、越會抓破綻。
const SKILL: Array[float] = [0.34, 0.45, 0.56, 0.66, 0.75, 0.84, 0.92, 1.0, 1.0]
## 對手的打法風格(CpuBrain.STYLES 的 id);均衡型出現的機會多一點。
const FOE_STYLES: Array[String] = ["balanced", "balanced", "aggressive", "patient", "tricky", "zoner"]
## 對手暱稱的前半與後半,隨機各挑一個湊起來(都是編的)。
const NAME_HEADS: Array[String] = ["夜貓", "阿哲", "小黑", "肝帝", "路過的", "佛系", "暴躁", "摸魚", "熬夜", "社畜",
		"無敵", "隔壁", "半夜", "懶懶", "嘴砲", "低調", "手殘", "認真", "隨便", "神秘"]
const NAME_TAILS: Array[String] = ["老王", "劍客", "咒術師", "忍者", "法師", "玩家", "高手", "新手", "路人", "阿伯",
		"學長", "學妹", "貓貓", "熊熊", "企鵝", "拉麵", "布丁", "珍奶", "便當", "飯糰"]
## 大師(第 5 個牌位)起,電腦的生命與傷害倍率:從 BOOST_FROM 階開始每一階照比例加,到傳說 I 是 HEALTH_TOP / DAMAGE_TOP。
const BOOST_TIER := 5
const HEALTH_TOP := 1.5
const DAMAGE_TOP := 1.25

## 存檔的位置。測試時可以換成別的檔案,免得動到真的牌位。
static var path := "user://rank.cfg"


static func step_count() -> int:
	return TIERS.size() * DIVISIONS


## 這個積分在第幾階(0 = 青銅 III,23 = 傳說 I)。
static func step_of(rating: int) -> int:
	@warning_ignore("integer_division")
	return clampi(rating / STEP_POINTS, 0, step_count() - 1)


static func tier_of(rating: int) -> int:
	@warning_ignore("integer_division")
	return step_of(rating) / DIVISIONS


static func tier_info(rating: int) -> Dictionary:
	return TIERS[tier_of(rating)]


## 這一階裡拿了幾分(傳說 I 沒有上限,會超過 100)。
static func points_of(rating: int) -> int:
	return maxi(rating, 0) - step_of(rating) * STEP_POINTS


## 是不是已經在最高的那一階。
static func at_top(rating: int) -> bool:
	return step_of(rating) >= step_count() - 1


## 例如「白銀 II」。
static func rank_name(rating: int) -> String:
	return "%s %s" % [tier_info(rating).name, DIVISION_NAMES[step_of(rating) % DIVISIONS]]


## 例如「白銀 II  45 / 100」;傳說 I 是「傳說 I  230 分」。
static func rank_text(rating: int) -> String:
	if at_top(rating):
		return "%s  %d 分" % [rank_name(rating), points_of(rating)]
	return "%s  %d / %d" % [rank_name(rating), points_of(rating), STEP_POINTS]


## 這個牌位最低的積分(掉到這裡以下就是掉回上一個牌位)。
static func tier_floor(rating: int) -> int:
	return tier_of(rating) * DIVISIONS * STEP_POINTS


## 這個積分會遇到多強的電腦:{think, idle, skill, health, damage}。
## learned 是電腦從和你交手學到的整體實力加成(CpuBrain.bonus(),可以是負的):只影響反應、發呆與戰術,不加血也不加傷害。
static func difficulty(rating: int, learned: float = 0.0) -> Dictionary:
	var step := step_of(rating)
	@warning_ignore("integer_division")
	var tier := step / DIVISIONS
	var within := float(step % DIVISIONS) / DIVISIONS
	var result := {
		"think": lerpf(THINK[tier], THINK[tier + 1], within),
		"idle": lerpf(IDLE[tier], IDLE[tier + 1], within),
		"skill": lerpf(SKILL[tier], SKILL[tier + 1], within),
		"health": 1.0,
		"damage": 1.0,
	}
	var first := BOOST_TIER * DIVISIONS
	if step >= first:
		var boost := float(step - first + 1) / float(step_count() - first)
		result.health = snappedf(lerpf(1.0, HEALTH_TOP, boost), 0.01)
		result.damage = snappedf(lerpf(1.0, DAMAGE_TOP, boost), 0.01)
	result.skill = clampf(float(result.skill) + learned, 0.0, 1.15)
	if learned > 0.0:
		result.think = float(result.think) * (1.0 - 0.6 * learned)
		result.idle = maxf(float(result.idle) - 0.5 * learned, 0.0)
	elif learned < 0.0:
		result.think = float(result.think) * (1.0 - 0.8 * learned)
		result.idle = float(result.idle) - 0.4 * learned
	return result


## 全新的牌位紀錄。
static func fresh() -> Dictionary:
	return {"rating": 0, "shield": 0, "streak": 0, "wins": 0, "losses": 0, "best": 0, "pending": false, "last_foe": [-1, 0]}


static func load_state() -> Dictionary:
	var state := fresh()
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return state
	state.rating = maxi(int(config.get_value("rank", "rating", 0)), 0)
	state.shield = clampi(int(config.get_value("rank", "shield", 0)), 0, SHIELD_MATCHES)
	state.streak = maxi(int(config.get_value("rank", "streak", 0)), 0)
	state.wins = maxi(int(config.get_value("rank", "wins", 0)), 0)
	state.losses = maxi(int(config.get_value("rank", "losses", 0)), 0)
	state.best = maxi(int(config.get_value("rank", "best", 0)), state.rating)
	state.pending = bool(config.get_value("rank", "pending", false))
	var foe: Variant = config.get_value("rank", "last_foe", [-1, 0])
	if foe is Array and (foe as Array).size() == 2:
		state.last_foe = [int(foe[0]), int(foe[1])]
	return state


static func save_state(state: Dictionary) -> void:
	var config := ConfigFile.new()
	for key: String in state:
		config.set_value("rank", key, state[key])
	config.save(path)


## 把一場的勝負算進 state(直接改它),回傳這一場的結算:
##   won、before / after(前後的積分)、delta(這一場加減幾分)、bonus(其中連勝多加的)、
##   promoted / demoted(牌位或小階有沒有升降:0 沒有、1 小階、2 大牌位)、
##   shielded(保護擋掉了這次掉牌位)、shield(還剩幾場保護)、streak(現在幾連勝)、
##   wins / losses / best(到目前為止的戰績與到過最高的積分)。
static func apply_result(state: Dictionary, won: bool) -> Dictionary:
	var before: int = state.rating
	var tier := tier_of(before)
	var after := before
	var bonus := 0
	var shielded := false
	if won:
		state.streak = int(state.streak) + 1
		state.wins = int(state.wins) + 1
		if int(state.streak) >= STREAK_FROM:
			bonus = mini(STREAK_BONUS * (int(state.streak) - STREAK_FROM + 1), STREAK_BONUS_MAX)
		after = before + GAIN[tier] + bonus
	else:
		state.streak = 0
		state.losses = int(state.losses) + 1
		after = maxi(before - LOSS[tier], 0)
		if after < tier_floor(before) and int(state.shield) > 0:
			after = tier_floor(before)
			shielded = true
	# 保護是算場數的:打一場少一場;剛升上新的牌位就重新給滿
	state.shield = maxi(int(state.shield) - 1, 0)
	if tier_of(after) > tier:
		state.shield = SHIELD_MATCHES
	state.rating = after
	state.best = maxi(int(state.best), after)
	state.pending = false
	return {
		"won": won, "before": before, "after": after, "delta": after - before, "bonus": bonus,
		"promoted": _moved(before, after) if after > before else 0,
		"demoted": _moved(before, after) if after < before else 0,
		"shielded": shielded, "shield": int(state.shield), "streak": int(state.streak),
		"wins": int(state.wins), "losses": int(state.losses), "best": int(state.best),
	}


## 前後差了一個大牌位回傳 2,只差小階回傳 1,同一階回傳 0。
static func _moved(before: int, after: int) -> int:
	if tier_of(before) != tier_of(after):
		return 2
	return 1 if step_of(before) != step_of(after) else 0


## 讀檔、算進這一場、存檔,回傳結算(同 apply_result)。
static func record(won: bool) -> Dictionary:
	var state := load_state()
	var summary := apply_result(state, won)
	save_state(state)
	return summary


## 對戰開始:記下「這一場進行中」和這次的對手。沒打完就離開的話,下次 settle_abandoned 會算成一敗。
static func begin_match(foe: Array) -> void:
	var state := load_state()
	state.pending = true
	state.last_foe = [int(foe[0]), int(foe[1])]
	save_state(state)


## 上一場沒打完就離開了(關掉網頁、重新整理):算一敗,回傳結算;沒有這種事就回傳空字典。
static func settle_abandoned() -> Dictionary:
	var state := load_state()
	if not bool(state.pending):
		return {}
	var summary := apply_result(state, false)
	save_state(state)
	return summary


## 隨機挑一位電腦對手:[角色, 型態]。所有角色的所有型態機會一樣,只是不會連續兩場遇到同一個。
static func pick_foe(last: Array = [-1, 0]) -> Array:
	var pool: Array = []
	for character_index in GameState.CHARACTERS.size():
		for form_index in GameState.form_count(character_index):
			if character_index != int(last[0]) or form_index != int(last[1]):
				pool.append([character_index, form_index])
	return pool[randi() % pool.size()]


## 這一場對手的樣子:{name 暱稱, rating 對手的積分(和你差不多), style 打法風格的 id, style_name 風格的名字}。
static func foe_profile(rating: int) -> Dictionary:
	var foe_name := NAME_HEADS[randi() % NAME_HEADS.size()] + NAME_TAILS[randi() % NAME_TAILS.size()]
	if randf() < 0.35:
		foe_name += str(randi_range(1, 99))
	var style := FOE_STYLES[randi() % FOE_STYLES.size()]
	return {
		"name": foe_name,
		"rating": maxi(rating + randi_range(-45, 60), 0),
		"style": style,
		"style_name": str(CpuBrain.STYLE_NAMES.get(style, "")),
	}


## 準備好一場牌位賽的設定,交給 GameState.ranked_fight:
##   rating(開打時的積分)、cpu(電腦的反應、戰術精準度、風格、要不要學這位玩家)、
##   foe_setup(交給對手 Fighter.apply_story 的生命與傷害倍率)、foe(對手的暱稱、牌位、風格,見 foe_profile)。
static func fight_setup(rating: int) -> Dictionary:
	var level := difficulty(rating, CpuBrain.bonus())
	var foe := foe_profile(rating)
	return {
		"rating": rating,
		"cpu": {"think": level.think, "idle": level.idle, "skill": level.skill, "style": foe.style, "learn": true},
		"foe_setup": {"health": level.health, "damage": level.damage},
		"foe": foe,
	}
