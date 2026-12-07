extends SceneTree
## 電腦對手的模擬訓練:讓電腦對電腦打完整的對戰,邊打邊記「什麼局面用什麼打法,結果好不好」(CpuBrain)。
## 平常不用直接跑這支,用 tools/train_cpu.py(它會同時開好幾個程序、把結果合併、寫出 scripts/cpu_trained.gd)。
##
## 單獨執行(在專案資料夾,headless 會以最快速度模擬):
##   godot --headless --fixed-fps 60 --path . -s tools/train_cpu.gd -- <第幾個工人> <打幾場> <讀入的狀態檔或 -> <寫出的檔> [亂數種子] [對照組]
## 每個工人隨機挑角色互打;結束時把每個角色的表寫成 JSON:{"角色": {"mean": [...], "seen": [...]}}。
## 最後一個參數給另一支控制器的腳本路徑的話,改成「現在的電腦對那一支」的比賽(不訓練,只輸出勝負);
## 給 untrained 則是「有訓練的表」對「沒有訓練的表」(同一支控制器)。

## 參與訓練的角色:[腳本名稱, 角色索引, 型態索引]
const ROSTER := [
	["gojo", 0, 0], ["gojo_young", 0, 1], ["gojo_shibuya", 0, 2], ["sukuna", 1, 0], ["yuta", 2, 0], ["yuji", 3, 0],
	["megumi", 4, 0], ["toji", 5, 0], ["minato", 6, 0], ["sasuke", 7, 0], ["kaneki", 8, 0], ["kakashi", 9, 0],
	["naruto", 10, 0], ["geto", 11, 0], ["geto_young", 11, 1], ["jiraiya", 12, 0], ["frieren", 13, 0], ["jinwoo", 14, 0],
]
const MATCH_SECONDS := 400.0   # 一場最多模擬這麼久(遊戲裡的時間)
const TRAIN_SKILL := 0.75

var _rivals: Script = null     # 對照組:另一支控制器
var _versus := false           # 對照比賽(不訓練)
var _untrained := false        # 對照組是「沒有訓練的表」
var _initial_seen: Dictionary = {}


func _initialize() -> void:
	GameState.intros_enabled = false
	_run()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var worker := int(args[0]) if args.size() > 0 else 0
	var matches := int(args[1]) if args.size() > 1 else 4
	var state_in := str(args[2]) if args.size() > 2 else "-"
	var state_out := str(args[3]) if args.size() > 3 else ""
	var seed_value := int(args[4]) if args.size() > 4 else 1
	if args.size() > 5:
		_versus = true
		_untrained = str(args[5]) == "untrained"
		if not _untrained:
			_rivals = load(str(args[5]))
	Sfx.muted = true  # 只改記憶體裡的設定,不寫進設定檔
	seed(seed_value * 7919 + worker * 104729 + 17)
	# 挑角色用自己的亂數:對戰場景會動到共用的那一個
	var picker := RandomNumberGenerator.new()
	picker.seed = seed_value * 7919 + worker * 104729 + 17
	CpuBrain.training = not _versus
	if CpuBrain.training:
		_load_state(state_in)
	var wins := [0, 0, 0]  # 新版贏、舊版贏、平手(對照比賽用)
	for index in matches:
		var a: Array = ROSTER[picker.randi() % ROSTER.size()]
		var b: Array = ROSTER[picker.randi() % ROSTER.size()]
		var result := await _play_match(a, b, index % 2 == 0)
		if _versus:
			wins[result] += 1
	if _versus:
		print("VERSUS new=%d old=%d draw=%d" % wins)
	elif not state_out.is_empty():
		_save_state(state_out)
	quit()


## 打一場。對照比賽時 new_first 決定新版站哪一邊;回傳 0 新版贏、1 舊版贏、2 平手(訓練時沒有意義)。
func _play_match(first: Array, second: Array, new_first: bool) -> int:
	GameState.story_fight = {}
	GameState.ranked_fight = {}
	GameState.cpu_enabled = true
	GameState.selection = [first[1], second[1]]
	GameState.forms = [first[2], second[2]]
	change_scene_to_file("res://scenes/main.tscn")
	await _frames(5)
	var scene := current_scene
	var p1: Fighter = scene.get_node("Fighter1")
	var builtin: CpuController = scene._cpu
	builtin.skill = TRAIN_SKILL
	if not _versus or new_first:
		# 一號玩家這邊也是新版
		var cpu := CpuController.new()
		cpu.fighter = p1
		cpu.skill = TRAIN_SKILL
		scene.add_child(cpu)
	if _versus:
		# 對照組:其中一邊換成另一支控制器
		var old: Node = CpuController.new() if _untrained else _rivals.new()
		if _untrained:
			old.trained = false
			old.skill = TRAIN_SKILL
		if new_first:
			builtin.set_enabled(false)
			old.fighter = scene.get_node("Fighter2")
		else:
			old.fighter = p1
		scene.add_child(old)
	var frames := 0
	while not scene._match_over and frames < int(MATCH_SECONDS * 60.0):
		await physics_frame
		frames += 1
	var score: Array = scene._wins
	var winner := 2
	if int(score[0]) != int(score[1]):
		var first_won := int(score[0]) > int(score[1])
		winner = 0 if first_won == new_first else 1
	print("MATCH %s %s wins=%s seconds=%.0f%s" % [first[0], second[0], str(score), frames / 60.0,
			"" if not _versus else "  new=%s result=%s" % ["P1" if new_first else "P2", ["new", "old", "draw"][winner]]])
	return winner


func _load_state(path: String) -> void:
	for entry: Array in ROSTER:
		CpuBrain.prior_of(str(entry[0]))  # 先建立每個角色的表(全 0)
	if path != "-" and FileAccess.file_exists(path):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			for key: String in data:
				if not CpuBrain.train_mean.has(key):
					continue
				var mean: PackedFloat32Array = CpuBrain.train_mean[key]
				var seen: PackedFloat32Array = CpuBrain.train_n[key]
				var source: Dictionary = data[key]
				for cell in mini(CpuBrain.CELLS, (source.mean as Array).size()):
					mean[cell] = float(source.mean[cell])
					# 之前看過的次數只帶一部分進來:新的一輪對手也變了,要學得動
					seen[cell] = minf(float(source.seen[cell]), 60.0)
	for key: String in CpuBrain.train_n:
		_initial_seen[key] = (CpuBrain.train_n[key] as PackedFloat32Array).duplicate()


func _save_state(path: String) -> void:
	var data := {}
	for key: String in CpuBrain.train_mean:
		var mean: PackedFloat32Array = CpuBrain.train_mean[key]
		var seen: PackedFloat32Array = CpuBrain.train_n[key]
		var before: PackedFloat32Array = _initial_seen[key]
		var means: Array = []
		var counts: Array = []
		for cell in CpuBrain.CELLS:
			means.append(snappedf(mean[cell], 0.0001))
			counts.append(seen[cell] - before[cell])  # 這一輪新看到的次數
		data[key] = {"mean": means, "seen": counts}
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	print("SAVED %s" % path)
