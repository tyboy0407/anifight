extends SceneTree
## 用程式畫出臨時的點陣角色,輸出成 assets/characters/<id>/sheet.png 與 sheet.json。
## 找到正式素材後,直接用新的 sheet.png / sheet.json 取代即可。
##
## 執行方式(在專案資料夾):
##   godot --headless --path . --script tools/generate_placeholder_sprites.gd
##   godot --headless --path . --script tools/generate_placeholder_sprites.gd -- toji toji_dagger
## 第二種只重畫指定的角色,不會動到其他已經換成正式素材的角色。
##
## 角色面向右。每個姿勢用幾個關節點描述,再用粗線連成四肢與軀幹。

const CELL := Vector2i(48, 48)
const OUTLINE := Color(0.07, 0.06, 0.09)
const SKIN := Color(0.97, 0.84, 0.74)
const SHOE := Color(0.1, 0.1, 0.13)
const BACK_SHADE := 0.72  # 遠側手腳的明暗

## 角色外觀
const STYLES := [
	{
		"id": "gojo",
		"hair": Color(0.96, 0.97, 1.0), "spiky": true, "blindfold": true, "marks": false,
		"top": Color(0.13, 0.14, 0.24), "sleeve": Color(0.13, 0.14, 0.24),
		"pants": Color(0.11, 0.12, 0.2), "sash": Color(0, 0, 0, 0),
		"moves": "gojo",
	},
	{
		"id": "sukuna",
		"hair": Color(0.96, 0.58, 0.64), "spiky": true, "blindfold": false, "marks": true,
		"top": Color(0.93, 0.91, 0.88), "sleeve": Color(0.93, 0.91, 0.88),
		"pants": Color(0.16, 0.15, 0.2), "sash": Color(0.2, 0.18, 0.26),
	},
	{
		"id": "yuta",
		"hair": Color(0.14, 0.14, 0.19), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.94, 0.94, 0.96), "sleeve": Color(0.94, 0.94, 0.96),
		"pants": Color(0.14, 0.15, 0.22), "sash": Color(0, 0, 0, 0),
		"sword": true,
		"moves": "yuta",
	},
	{
		"id": "yuji",
		"hair": Color(0.98, 0.68, 0.6), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.14, 0.15, 0.26), "sleeve": Color(0.14, 0.15, 0.26),
		"pants": Color(0.12, 0.13, 0.22), "sash": Color(0, 0, 0, 0),
		"hood": Color(0.85, 0.16, 0.18),
	},
	{
		"id": "megumi",
		"hair": Color(0.1, 0.11, 0.17), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.15, 0.17, 0.3), "sleeve": Color(0.15, 0.17, 0.3),
		"pants": Color(0.12, 0.13, 0.23), "sash": Color(0, 0, 0, 0),
		"tall_hair": true,
	},
	{
		"id": "gojo_young",
		"hair": Color(0.96, 0.97, 1.0), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.16, 0.18, 0.32), "sleeve": Color(0.16, 0.18, 0.32),
		"pants": Color(0.13, 0.14, 0.24), "sash": Color(0, 0, 0, 0),
		"eye": Color(0.2, 0.62, 1.0),  # 六眼的蒼藍色,不戴眼罩也不戴墨鏡
	},
	# 伏黑甚爾:黑色緊身上衣、露出手臂、淺色寬褲、嘴角有疤。兩把武器各一套圖。
	{
		"id": "toji",
		"hair": Color(0.09, 0.09, 0.12), "spiky": false, "blindfold": false, "marks": false,
		"top": Color(0.1, 0.1, 0.13), "sleeve": Color(0.9, 0.76, 0.66),
		"pants": Color(0.84, 0.83, 0.79), "sash": Color(0, 0, 0, 0),
		"scar": true,
		# 狼牙刀:又長又寬的大砍刀
		"sword": true, "blade_length": 17, "blade_width": 4, "blade_color": Color(0.72, 0.76, 0.84),
	},
	{
		"id": "toji_dagger",
		"hair": Color(0.09, 0.09, 0.12), "spiky": false, "blindfold": false, "marks": false,
		"top": Color(0.1, 0.1, 0.13), "sleeve": Color(0.9, 0.76, 0.66),
		"pants": Color(0.84, 0.83, 0.79), "sash": Color(0, 0, 0, 0),
		"scar": true,
		# 天逆牟:短刀
		"sword": true, "blade_length": 7, "blade_width": 2, "blade_color": Color(0.96, 0.88, 0.55),
	},
	# 波風湊:金色刺蝟頭與兩側長鬢角、木葉護額、白色長袍(下襬是紅色火焰)披在綠色背心外、
	# 藍色的袖子與褲子,腰間收著三叉苦無(出招時才抽出來)。有自己的出招動作(見 _minato_animations)。
	{
		"id": "minato",
		"hair": Color(0.99, 0.84, 0.24), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.95, 0.95, 0.93), "sleeve": Color(0.17, 0.25, 0.5),
		"pants": Color(0.15, 0.21, 0.44), "sash": Color(0, 0, 0, 0),
		"eye": Color(0.25, 0.55, 0.98),
		"headband": Color(0.17, 0.25, 0.5), "bangs": true,
		"vest": Color(0.32, 0.5, 0.33), "coat_hem": Color(0.88, 0.2, 0.16),
		"sword": true, "blade_length": 6, "blade_width": 2, "blade_color": Color(0.82, 0.87, 0.95),
		"guard_color": Color(0.6, 0.66, 0.78),
		"holstered": true,  # 苦無平常收在腰間,出招的那幾格才拿在手上
		"moves": "minato",
	},
	# 宇智波佐助:往後翹的黑髮、寫輪眼、敞開的淺色上衣、紫色腰繩、深色褲子,
	# 腰後橫插著一把草薙劍(平常收在鞘裡,出招時才拔出來)。有自己的出招動作(見 _sasuke_animations)。
	{
		"id": "sasuke",
		"hair": Color(0.1, 0.11, 0.18), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.84, 0.85, 0.91), "sleeve": Color(0.84, 0.85, 0.91),
		"pants": Color(0.17, 0.18, 0.3), "sash": Color(0.5, 0.35, 0.68),
		"eye": Color(0.93, 0.16, 0.16), "back_hair": true,
		"sword": true, "sheathed": true, "blade_length": 12, "blade_width": 2, "blade_color": Color(0.85, 0.9, 0.98),
		"guard_color": Color(0.2, 0.2, 0.27),
		"moves": "sasuke",
	},
	# 五條悟(澀谷事變):和平常一樣的黑色高領制服與眼罩,但平常雙手插在口袋裡;
	# 開領域時把眼罩拉到脖子上、露出六眼。有自己的出招動作(見 _gojo_shibuya_animations)。
	{
		"id": "gojo_shibuya",
		"hair": Color(0.96, 0.97, 1.0), "spiky": true, "blindfold": true, "marks": false,
		"top": Color(0.12, 0.13, 0.23), "sleeve": Color(0.12, 0.13, 0.23),
		"pants": Color(0.1, 0.11, 0.19), "sash": Color(0, 0, 0, 0),
		"eye": Color(0.2, 0.62, 1.0), "collar": true,
		"moves": "gojo_shibuya",
	},
	# 金木研:凌亂的白髮、黑色戰鬥服、遮住下半張臉的黑色面具(一排拉鍊似的牙齒),露出來的那隻眼是紅色的赫眼。
	# 背後的赫子尾巴不在圖裡,由遊戲另外畫(scripts/kagune_tails.gd)。有自己的出招動作(見 _kaneki_animations)。
	{
		"id": "kaneki",
		"hair": Color(0.93, 0.93, 0.96), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.17, 0.17, 0.22), "sleeve": Color(0.17, 0.17, 0.22),
		"pants": Color(0.14, 0.14, 0.18), "sash": Color(0, 0, 0, 0),
		"eye": Color(0.92, 0.1, 0.14), "mask": true, "collar": true,
		"moves": "kaneki",
	},
	# 卡卡西:往上翹的銀髮、木葉護額、遮住下半張臉的深藍面罩、綠色背心、深藍衣褲。有自己的出招動作(見 _kakashi_animations)。
	# 平常那一套圖眼睛是黑的;開寫輪眼時換成另一套(kakashi_sharingan):露出紅色的寫輪眼。
	{
		"id": "kakashi",
		"hair": Color(0.83, 0.85, 0.91), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.37, 0.48, 0.36), "sleeve": Color(0.17, 0.21, 0.38),
		"pants": Color(0.15, 0.19, 0.34), "sash": Color(0, 0, 0, 0),
		"headband": Color(0.17, 0.21, 0.38), "face_mask": Color(0.13, 0.16, 0.29), "tall_hair": true,
		"moves": "kakashi",
	},
	{
		"id": "kakashi_sharingan",
		"hair": Color(0.83, 0.85, 0.91), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.37, 0.48, 0.36), "sleeve": Color(0.17, 0.21, 0.38),
		"pants": Color(0.15, 0.19, 0.34), "sash": Color(0, 0, 0, 0),
		"headband": Color(0.17, 0.21, 0.38), "face_mask": Color(0.13, 0.16, 0.29), "tall_hair": true,
		"eye": Color(0.95, 0.12, 0.14),
		"moves": "kakashi",
	},
	# 漩渦鳴人(疾風傳的造型):金色刺蝟頭、黑色的木葉護額(兩條長長的帶子垂在腦後)、臉頰上有鬍鬚紋。
	# 橘黑兩色的外套:肩膀、上胸和上臂是黑的,下半截和前臂是橘的,黑色高領、正面一條黑色拉鍊;
	# 橘色褲子,右腿綁著繃帶與忍具包,腳上是露趾的黑色涼鞋。有自己的出招動作(見 _naruto_animations)。
	# 尾獸爆走時換成另一套(naruto_kyuubi):紅色的眼睛、壓低身體的站姿,全身包著一層紅色的查克拉外衣(頭上兩隻狐耳)。
	# 背後的尾巴不在圖裡,由遊戲另外畫(scripts/kagune_tails.gd)。
	{
		"id": "naruto",
		"hair": Color(0.99, 0.82, 0.2), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.97, 0.52, 0.1), "sleeve": Color(0.97, 0.52, 0.1),
		"pants": Color(0.94, 0.47, 0.09), "sash": Color(0, 0, 0, 0),
		"eye": Color(0.25, 0.55, 0.98), "headband": Color(0.1, 0.1, 0.14), "tall_hair": true,
		"whiskers": Color(0.5, 0.32, 0.28),
		"jacket_top": Color(0.12, 0.12, 0.16), "band_tails": true, "holster": true, "sandals": true,
		"moves": "naruto",
	},
	{
		"id": "naruto_kyuubi",
		"hair": Color(0.99, 0.78, 0.18), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.97, 0.52, 0.1), "sleeve": Color(0.97, 0.52, 0.1),
		"pants": Color(0.94, 0.47, 0.09), "sash": Color(0, 0, 0, 0),
		"eye": Color(0.96, 0.12, 0.1), "headband": Color(0.1, 0.1, 0.14), "tall_hair": true,
		"whiskers": Color(0.2, 0.08, 0.08), "thick_whiskers": true,
		"jacket_top": Color(0.12, 0.12, 0.16), "band_tails": true, "holster": true, "sandals": true,
		"cloak": Color(0.9, 0.2, 0.08), "cloak_glow": Color(1.0, 0.5, 0.16, 0.6), "hunched": true,
		"moves": "naruto",
	},
	# 低級咒靈(只在故事模式出現的對手):灰紫色的皮膚、光禿禿的頭上兩支角、一隻黃色的大眼、裂到耳邊的嘴。
	{
		"id": "curse",
		"skin": Color(0.58, 0.48, 0.68),
		"hair": Color(0.46, 0.37, 0.57), "spiky": false, "blindfold": false, "marks": false,
		"top": Color(0.42, 0.34, 0.53), "sleeve": Color(0.52, 0.43, 0.62),
		"pants": Color(0.34, 0.28, 0.45), "sash": Color(0, 0, 0, 0),
		"eye": Color(0.98, 0.85, 0.25), "maw": true, "horns": Color(0.88, 0.85, 0.76),
	},
	# 災病咒靈(故事 4-3 的對手):又高又瘦、駝著背的老婆婆模樣。蒼白發青的皮膚、披頭散髮蓋住眼睛、
	# 下顎兩支往上翹的獠牙、手臂上長滿膿疱,身上一件破爛的暗紅色長袍,打赤腳。
	{
		"id": "curse_pox",
		"skin": Color(0.74, 0.79, 0.7),
		"hair": Color(0.09, 0.08, 0.12), "spiky": false, "blindfold": false, "marks": false,
		"top": Color(0.4, 0.14, 0.18), "sleeve": Color(0.74, 0.79, 0.7),
		"pants": Color(0.66, 0.71, 0.63), "sash": Color(0, 0, 0, 0),
		"hag_hair": true, "tusks": Color(0.96, 0.94, 0.82), "pox": Color(0.8, 0.2, 0.42),
		"robe": Color(0.4, 0.14, 0.18), "barefoot": true, "hunched": true,
	},
	# 寶箱怪(夏油傑故事 1-1 的對手):一口長了牙的寶箱。木頭箱身、金色的包邊與鎖頭,
	# 蓋子掀開是上下兩排白牙和一條舌頭。不照人形畫(見 _draw_chest)。
	{
		"id": "mimic",
		"hair": Color(0.56, 0.36, 0.2), "spiky": false, "blindfold": false, "marks": false,
		"top": Color(0.56, 0.36, 0.2), "sleeve": Color(0.56, 0.36, 0.2),
		"pants": Color(0.36, 0.22, 0.13), "sash": Color(0, 0, 0, 0),
		"chest": true,
	},
	# 夏油傑:黑色長髮在腦後綁成丸子頭、額前垂下一綹瀏海,黑色的僧袍斜披著金色的袈裟,
	# 手上拿著紅色的三節棍「游雲」。有自己的出招動作(見 _geto_animations)。
	{
		"id": "geto",
		"hair": Color(0.09, 0.09, 0.12), "spiky": false, "blindfold": false, "marks": false,
		"top": Color(0.14, 0.14, 0.18), "sleeve": Color(0.14, 0.14, 0.18),
		"pants": Color(0.11, 0.11, 0.15), "sash": Color(0, 0, 0, 0),
		"long_hair": true, "bun": true, "bangs": true,
		"robe": Color(0.14, 0.14, 0.18), "kesa": Color(0.8, 0.68, 0.3),
		"sword": true, "staff": true, "blade_length": 15, "blade_width": 2, "blade_color": Color(0.82, 0.2, 0.22),
		"guard_color": Color(0.34, 0.09, 0.12),
		"moves": "geto",
	},
	# 夏油傑(青年):高專時期。深色的高專制服,黑髮在腦後綁成丸子頭、額前垂下一綹瀏海,赤手空拳。
	# 有自己的出招動作(見 _geto_young_animations)。
	{
		"id": "geto_young",
		"hair": Color(0.09, 0.09, 0.12), "spiky": false, "blindfold": false, "marks": false,
		"top": Color(0.15, 0.16, 0.28), "sleeve": Color(0.15, 0.16, 0.28),
		"pants": Color(0.12, 0.13, 0.23), "sash": Color(0, 0, 0, 0),
		"bun": true, "bangs": true,
		"moves": "geto_young",
	},
	# 夜蛾正道(只在故事的對話裡出現):黑色短髮、墨鏡、一身深色的高專教師制服。
	{
		"id": "yaga",
		"hair": Color(0.1, 0.09, 0.1), "spiky": true, "blindfold": true, "marks": false,
		"top": Color(0.11, 0.11, 0.15), "sleeve": Color(0.11, 0.11, 0.15),
		"pants": Color(0.1, 0.1, 0.13), "sash": Color(0, 0, 0, 0),
	},
	# 自來也:又長又刺的白髮、護額、灰綠色的衣服外面罩一件紅色的外衣。仙人模式多了臉上的隈取和黃色的眼睛。
	{
		"id": "jiraiya",
		"hair": Color(0.94, 0.94, 0.9), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.42, 0.5, 0.4), "sleeve": Color(0.42, 0.5, 0.4),
		"pants": Color(0.36, 0.44, 0.35), "sash": Color(0, 0, 0, 0),
		"long_hair": true, "tall_hair": true, "headband": Color(0.74, 0.75, 0.8), "yoke": Color(0.76, 0.16, 0.14),
		"moves": "naruto",
	},
	{
		"id": "jiraiya_sage",
		"hair": Color(0.94, 0.94, 0.9), "spiky": true, "blindfold": false, "marks": true,
		"top": Color(0.42, 0.5, 0.4), "sleeve": Color(0.42, 0.5, 0.4),
		"pants": Color(0.36, 0.44, 0.35), "sash": Color(0, 0, 0, 0),
		"long_hair": true, "tall_hair": true, "headband": Color(0.74, 0.75, 0.8), "yoke": Color(0.76, 0.16, 0.14),
		"eye": Color(1.0, 0.82, 0.2), "shoulder_toad": Color(0.45, 0.62, 0.3),
		"moves": "naruto",
	},
	# 芙莉蓮(照使用者給的參考圖):淡紫白色的雙馬尾、尖耳朵、綠色的眼睛;白色的短外套與裙子都滾金邊,
	# 外套正面一排深色的釦子、腰上一條深色的腰帶;深色的褲襪、棕色的靴子。法杖是紅色的杖身,頂端一彎金色的月牙托著紅寶石。
	{
		"id": "frieren",
		"hair": Color(0.93, 0.92, 0.98), "spiky": false, "blindfold": false, "marks": false,
		"top": Color(0.97, 0.97, 0.98), "sleeve": Color(0.97, 0.97, 0.98),
		"pants": Color(0.24, 0.24, 0.29), "sash": Color(0, 0, 0, 0),
		"bangs": true, "eye": Color(0.16, 0.68, 0.46),
		"twin_tails": true, "elf_ears": true, "trim": Color(0.9, 0.74, 0.3),
		"skirt": Color(0.97, 0.97, 0.98), "boots": Color(0.6, 0.4, 0.27),
		"sword": true, "wand": true, "blade_color": Color(0.66, 0.2, 0.22), "guard_color": Color(0.8, 0.22, 0.26),
		"moves": "frieren",
	},
	# 成振宇(《我獨自升級》):黑色的短刺蝟頭、蒼白的皮膚、發著藍紫色光的眼睛;黑色的高領長大衣(下襬到膝蓋,
	# 滾一道暗紫色的邊)敞開著、露出裡面的深色上衣,黑色長褲與深色靴子。平常站得直挺挺的,雙手垂在身側。
	# 同一個人三套圖,只差在武器("weapon"):雙短刀(jinwoo)、長槍(jinwoo_spear)、雙槍(jinwoo_gun)。
	# "dual" 是兩隻手都拿;各有自己的出招動作(見 _jinwoo_animations 那三個函式)。
	{
		"id": "jinwoo",
		"skin": Color(0.99, 0.91, 0.86),
		"hair": Color(0.08, 0.08, 0.11), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.1, 0.1, 0.14), "sleeve": Color(0.1, 0.1, 0.14),
		"pants": Color(0.14, 0.14, 0.19), "sash": Color(0, 0, 0, 0),
		"eye": Color(0.47, 0.44, 1.0), "eye_glow": Color(0.76, 0.64, 1.0), "shaggy": true,
		"vest": Color(0.25, 0.25, 0.34), "long_coat": Color(0.3, 0.27, 0.46), "boots": Color(0.19, 0.18, 0.25),
		# 雙短刀:深色的刀身,刀刃一道紫光
		"sword": true, "weapon": "daggers", "dual": true, "blade_length": 9,
		"blade_color": Color(0.36, 0.3, 0.6), "guard_color": Color(0.82, 0.72, 1.0),
		"moves": "jinwoo",
	},
	{
		"id": "jinwoo_spear",
		"skin": Color(0.99, 0.91, 0.86),
		"hair": Color(0.08, 0.08, 0.11), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.1, 0.1, 0.14), "sleeve": Color(0.1, 0.1, 0.14),
		"pants": Color(0.14, 0.14, 0.19), "sash": Color(0, 0, 0, 0),
		"eye": Color(0.47, 0.44, 1.0), "eye_glow": Color(0.76, 0.64, 1.0), "shaggy": true,
		"vest": Color(0.25, 0.25, 0.34), "long_coat": Color(0.3, 0.27, 0.46), "boots": Color(0.19, 0.18, 0.25),
		# 長槍:單手拿,深色的槍桿、帶紫光的槍頭("blade_length" 是整把槍的長度)
		"sword": true, "weapon": "spear", "blade_length": 36,
		"blade_color": Color(0.4, 0.36, 0.58), "guard_color": Color(0.76, 0.64, 1.0),
		"moves": "jinwoo_spear",
	},
	{
		"id": "jinwoo_gun",
		"skin": Color(0.99, 0.91, 0.86),
		"hair": Color(0.08, 0.08, 0.11), "spiky": true, "blindfold": false, "marks": false,
		"top": Color(0.1, 0.1, 0.14), "sleeve": Color(0.1, 0.1, 0.14),
		"pants": Color(0.14, 0.14, 0.19), "sash": Color(0, 0, 0, 0),
		"eye": Color(0.47, 0.44, 1.0), "eye_glow": Color(0.76, 0.64, 1.0), "shaggy": true,
		"vest": Color(0.25, 0.25, 0.34), "long_coat": Color(0.3, 0.27, 0.46), "boots": Color(0.19, 0.18, 0.25),
		# 雙槍:兩隻手各一把深色的手槍
		"sword": true, "weapon": "pistols", "dual": true,
		"blade_color": Color(0.33, 0.34, 0.45), "guard_color": Color(0.72, 0.74, 0.88),
		"moves": "jinwoo_gun",
	},
]

## 站姿(格鬥架式)。其他姿勢只寫和它不同的關節。
const BASE := {
	"head": Vector2i(25, 13), "neck": Vector2i(24, 19), "hip": Vector2i(24, 31),
	"hand_b": Vector2i(28, 25), "elbow_b": Vector2i(22, 27),
	"hand_f": Vector2i(32, 23), "elbow_f": Vector2i(27, 27),
	"foot_b": Vector2i(19, 46), "knee_b": Vector2i(21, 39),
	"foot_f": Vector2i(30, 46), "knee_f": Vector2i(28, 39),
}

var _image: Image
var _origin := Vector2i.ZERO
var _style: Dictionary
var _unmasked := false  # 正在畫的這一格:眼罩是不是拉下來了
var _pose: Dictionary  # 正在畫的這一格的姿勢(畫武器時要查它指定的方向)


func _initialize() -> void:
	# 只想重畫某幾個角色時,把 id 接在 -- 後面;不指定就全部重畫
	var only := OS.get_cmdline_user_args()
	for style: Dictionary in STYLES:
		if only.is_empty() or only.has(style.id):
			_generate(style)
	quit()


static func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)


## 以站姿為底,套用差異。值為 null 代表拿掉該關節(手肘 / 膝蓋變成直線)。
static func pose(changes: Dictionary = {}) -> Dictionary:
	var result := BASE.duplicate()
	for key: String in changes:
		if changes[key] == null:
			result.erase(key)
		else:
			result[key] = changes[key]
	return result


func _animations() -> Array:
	var straight := {"elbow_b": null, "elbow_f": null}
	return [
		{"name": "idle", "fps": 6, "loop": true, "frames": [
			# 呼吸:身體微微下沉再回來,前手跟著上下晃
			pose(),
			pose({"head": v(25, 14), "neck": v(24, 20), "hand_b": v(28, 26), "hand_f": v(32, 24)}),
			pose({"head": v(25, 14), "neck": v(24, 20), "hand_b": v(28, 26), "hand_f": v(33, 24), "elbow_f": v(27, 28)}),
			pose({"hand_f": v(33, 22), "elbow_f": v(28, 27)}),
		]},
		{"name": "walk", "fps": 10, "loop": true, "frames": [
			pose({"foot_b": v(17, 46), "knee_b": v(20, 39), "foot_f": v(31, 46), "knee_f": v(28, 39)}),
			pose({"foot_b": v(21, 45), "knee_b": v(23, 39), "foot_f": v(28, 46), "knee_f": v(27, 39), "head": v(25, 14), "neck": v(24, 20)}),
			pose({"foot_b": v(27, 43), "knee_b": v(27, 37), "foot_f": v(23, 46), "knee_f": v(24, 39)}),
			pose({"foot_b": v(31, 46), "knee_b": v(28, 39), "foot_f": v(17, 46), "knee_f": v(20, 39)}),
			pose({"foot_b": v(28, 46), "knee_b": v(27, 39), "foot_f": v(21, 45), "knee_f": v(23, 39), "head": v(25, 14), "neck": v(24, 20)}),
			pose({"foot_b": v(23, 46), "knee_b": v(24, 39), "foot_f": v(27, 43), "knee_f": v(27, 37)}),
		]},
		{"name": "jump", "fps": 8, "loop": false, "frames": [
			pose({"head": v(25, 11), "neck": v(24, 17), "hip": v(24, 29),
				"foot_b": v(20, 41), "knee_b": v(18, 35), "foot_f": v(29, 39), "knee_f": v(31, 33),
				"hand_b": v(17, 15), "elbow_b": v(19, 21), "hand_f": v(32, 13), "elbow_f": v(30, 20)}),
		]},
		{"name": "dash", "fps": 12, "loop": true, "frames": [
			pose({"head": v(34, 18), "neck": v(30, 22), "hip": v(22, 32),
				"hand_b": v(15, 27), "elbow_b": null, "hand_f": v(37, 28), "elbow_f": null,
				"foot_b": v(10, 44), "knee_b": v(16, 38), "foot_f": v(27, 46), "knee_f": v(28, 39)}),
			pose({"head": v(34, 18), "neck": v(30, 22), "hip": v(22, 32),
				"hand_b": v(17, 29), "elbow_b": null, "hand_f": v(36, 26), "elbow_f": null,
				"foot_b": v(13, 45), "knee_b": v(18, 38), "foot_f": v(30, 45), "knee_f": v(30, 38)}),
		]},
		{"name": "guard", "fps": 8, "loop": false, "frames": [
			pose({"head": v(23, 15), "neck": v(23, 21), "hip": v(23, 32),
				"hand_f": v(29, 15), "elbow_f": v(31, 23), "hand_b": v(28, 20), "elbow_b": v(27, 26)}),
		]},
		{"name": "attack1", "fps": 12, "loop": false, "frames": [
			pose({"hand_f": v(27, 22), "elbow_f": v(22, 25)}),
			pose({"head": v(27, 13), "neck": v(26, 19), "hand_f": v(42, 21), "elbow_f": null}),
			pose({"hand_f": v(36, 22), "elbow_f": v(30, 24)}),
		]},
		{"name": "attack2", "fps": 12, "loop": false, "frames": [
			pose({"neck": v(25, 19), "hand_b": v(23, 24), "elbow_b": v(19, 26)}),
			pose({"head": v(29, 14), "neck": v(27, 20), "hip": v(25, 31),
				"hand_b": v(43, 24), "elbow_b": null, "hand_f": v(26, 24), "elbow_f": v(22, 27)}),
			pose({"head": v(27, 13), "neck": v(26, 19), "hand_b": v(36, 25), "elbow_b": v(30, 26)}),
		]},
		{"name": "attack3", "fps": 12, "loop": false, "frames": [
			pose({"hip": v(23, 31), "foot_f": v(27, 40), "knee_f": v(31, 34)}),
			pose({"head": v(20, 14), "neck": v(21, 20), "hip": v(23, 31),
				"foot_f": v(43, 26), "knee_f": v(33, 29), "hand_f": v(24, 27), "hand_b": v(15, 24), "elbow_b": null}),
			pose({"head": v(20, 14), "neck": v(21, 20), "hip": v(23, 31),
				"foot_f": v(43, 27), "knee_f": v(33, 30), "hand_f": v(24, 27), "hand_b": v(15, 25), "elbow_b": null}),
			pose({"foot_f": v(32, 42), "knee_f": v(31, 36)}),
		]},
		{"name": "air_attack", "fps": 8, "loop": false, "frames": [
			pose({"head": v(22, 12), "neck": v(22, 18), "hip": v(24, 29),
				"foot_f": v(41, 38), "knee_f": v(33, 33), "foot_b": v(22, 39), "knee_b": v(18, 35),
				"hand_f": v(30, 22), "hand_b": v(15, 20), "elbow_b": null}),
		]},
		{"name": "special", "fps": 12, "loop": false, "frames": [
			pose({"hip": v(23, 31), "hand_f": v(21, 24), "elbow_f": v(25, 27), "hand_b": v(20, 27), "elbow_b": v(23, 29)}),
			pose({"head": v(29, 14), "neck": v(27, 20), "hip": v(25, 31), "foot_b": v(15, 46), "knee_b": v(19, 39),
				"hand_f": v(42, 21), "hand_b": v(42, 25), "elbow_f": null, "elbow_b": null}),
			pose({"head": v(29, 14), "neck": v(27, 20), "hip": v(25, 31), "foot_b": v(15, 46), "knee_b": v(19, 39),
				"hand_f": v(43, 21), "hand_b": v(43, 25), "elbow_f": null, "elbow_b": null}),
			pose({"hand_f": v(36, 22), "hand_b": v(35, 25)}),
		]},
		{"name": "cast", "fps": 8, "loop": false, "frames": [
			pose({"hand_f": v(30, 18), "elbow_f": v(27, 23)}),
			pose({"hand_f": v(37, 16), "elbow_f": v(30, 20), "hand_b": v(21, 29), "elbow_b": null}),
			pose({"hand_f": v(38, 15), "elbow_f": v(30, 19), "hand_b": v(21, 30), "elbow_b": null}),
		]},
		{"name": "burst", "fps": 8, "loop": false, "frames": [
			pose({"head": v(24, 12), "hand_b": v(10, 17), "hand_f": v(39, 17), "elbow_b": null, "elbow_f": null}),
		]},
		{"name": "hit", "fps": 10, "loop": false, "frames": [
			pose({"head": v(19, 14), "neck": v(21, 20), "hand_f": v(26, 27), "hand_b": v(14, 24), "elbow_b": null, "elbow_f": null}),
			pose({"head": v(20, 15), "neck": v(22, 20), "hand_f": v(27, 28), "hand_b": v(15, 25), "elbow_b": null, "elbow_f": null}),
		]},
		{"name": "stunned", "fps": 5, "loop": true, "frames": [
			# 定身:雙手垂下,頭左右晃
			pose({"head": v(23, 15), "neck": v(23, 20), "hand_f": v(29, 31), "hand_b": v(21, 31)}.merged(straight)),
			pose({"head": v(26, 15), "neck": v(24, 20), "hand_f": v(30, 31), "hand_b": v(22, 31)}.merged(straight)),
		]},
		{"name": "launched", "fps": 8, "loop": true, "frames": [
			pose({"head": v(13, 23), "neck": v(18, 26), "hip": v(27, 30), "hand_b": v(10, 31), "hand_f": v(22, 35),
				"foot_f": v(40, 27), "knee_f": v(34, 29), "foot_b": v(39, 33), "knee_b": v(33, 33)}.merged(straight)),
			pose({"head": v(13, 24), "neck": v(18, 27), "hip": v(27, 30), "hand_b": v(9, 30), "hand_f": v(22, 36),
				"foot_f": v(40, 29), "knee_f": v(34, 30), "foot_b": v(39, 35), "knee_b": v(33, 34)}.merged(straight)),
		]},
		{"name": "down", "fps": 8, "loop": false, "frames": [
			pose({"head": v(9, 42), "neck": v(15, 43), "hip": v(28, 43), "hand_b": v(18, 46), "hand_f": v(23, 46),
				"foot_b": v(41, 46), "knee_b": null, "foot_f": v(42, 44), "knee_f": null}.merged(straight)),
		]},
		{"name": "getup", "fps": 8, "loop": false, "frames": [
			pose({"head": v(28, 22), "neck": v(26, 28), "hip": v(24, 37), "hand_f": v(31, 41), "hand_b": v(20, 41),
				"foot_b": v(18, 46), "knee_b": v(17, 40), "foot_f": v(31, 46), "knee_f": v(33, 40)}.merged(straight)),
			pose({"head": v(26, 17), "neck": v(25, 23), "hip": v(24, 33)}),
		]},
	]


## 五條悟專用的動作:普通攻擊的第三下往上踢,第四下伸手抓住落下來的人、再一拳打飛。
func _gojo_animations() -> Array:
	# 高高往上踢的那一腳:身體往後仰
	var kick_up := {"head": v(19, 15), "neck": v(20, 21), "hip": v(23, 31), "foot_f": v(37, 12), "knee_f": v(31, 22),
		"hand_f": v(25, 28), "hand_b": v(14, 25), "elbow_b": null}
	# 前手舉高,抓住半空中的人
	var reach := {"head": v(26, 13), "neck": v(25, 19), "hand_f": v(41, 12), "elbow_f": null,
		"hand_b": v(24, 26), "elbow_b": v(20, 27)}
	# 抓著人,另一隻手往後拉滿
	var wind := {"head": v(24, 13), "neck": v(24, 19), "hand_f": v(41, 13), "elbow_f": null,
		"hand_b": v(13, 23), "elbow_b": v(18, 26)}
	# 重拳打到底:整個人往前踏出去
	var heavy := {"head": v(30, 14), "neck": v(28, 20), "hip": v(25, 31), "foot_b": v(14, 46), "knee_b": v(19, 39),
		"hand_b": v(44, 21), "elbow_b": null, "hand_f": v(27, 25), "elbow_f": v(23, 27)}
	return [
		{"name": "attack3", "fps": 12, "loop": false, "frames": [
			pose({"hip": v(23, 31), "foot_f": v(28, 40), "knee_f": v(32, 34)}),
			pose(kick_up),
			pose(kick_up.merged({"foot_f": v(37, 13)}, true)),
			pose({"foot_f": v(32, 42), "knee_f": v(31, 36)}),
		]},
		# 六格平均分在整招的時間裡:第一格伸手、二三格抓著人蓄力、第四格拳頭打到
		{"name": "attack4", "fps": 10, "loop": false, "frames": [
			pose(reach),
			pose(wind),
			pose(wind.merged({"hand_b": v(12, 23)}, true)),
			pose(heavy),
			pose(heavy.merged({"hand_b": v(44, 22)}, true)),
			pose({"head": v(27, 13), "neck": v(26, 19), "hand_b": v(36, 25), "elbow_b": v(30, 26)}),
		]},
	]


## 波風湊專用的動作:同名的取代通用動作,其餘的加在後面。
## 他的苦無平常收在腰間,姿勢裡寫了 "blade": true 的那一格才拿在手上;
## "blade_b": true 是另一隻手也拿一把(第五段的雙苦無)。
func _minato_animations() -> Array:
	var empty := {"blade": false}
	var drawn := {"blade": true}
	var both := {"blade": true, "blade_b": true}
	# 丟苦無的瞬間:人往後跳起,手臂往前甩直
	var throwing := {"head": v(23, 11), "neck": v(23, 17), "hip": v(23, 28),
		"foot_b": v(16, 40), "knee_b": v(18, 35), "foot_f": v(27, 41), "knee_f": v(29, 35),
		"hand_f": v(41, 19), "elbow_f": null, "hand_b": v(14, 21), "elbow_b": null}
	# 由上往下的一刀、由下往上的反手一刀:揮到底的那一格
	var cut_down := {"head": v(27, 13), "neck": v(26, 19), "hand_f": v(41, 24), "elbow_f": null, "blade": true}
	var cut_up := {"head": v(28, 13), "neck": v(27, 19), "hip": v(25, 31), "hand_f": v(41, 17), "elbow_f": null, "blade": true}
	# 迴旋踢踢到底:身體往後仰,腿橫著掃出去
	var roundhouse := {"head": v(18, 15), "neck": v(20, 21), "hip": v(23, 30), "foot_f": v(43, 24), "knee_f": v(33, 27),
		"hand_f": v(14, 27), "elbow_f": null, "hand_b": v(26, 26), "blade": true}
	return [
		# 第一段:手伸到腰間抽出苦無,由上往下揮
		{"name": "attack1", "fps": 12, "loop": false, "frames": [
			pose({"neck": v(25, 19), "hand_f": v(24, 30), "elbow_f": v(28, 27)}),
			pose(cut_down),
			pose({"hand_f": v(35, 28), "elbow_f": v(30, 26)}.merged(drawn)),
		]},
		# 第二段:反手由下往上揮
		{"name": "attack2", "fps": 12, "loop": false, "frames": [
			pose({"neck": v(25, 19), "hand_f": v(26, 29), "elbow_f": v(23, 26)}.merged(drawn)),
			pose(cut_up),
			pose({"hand_f": v(37, 15), "elbow_f": v(31, 19)}.merged(drawn)),
		]},
		# 第三段:轉過身去,迴旋踢掃向對手
		{"name": "attack3", "fps": 12, "loop": false, "frames": [
			pose({"head": v(23, 13), "neck": v(23, 19), "hand_f": v(19, 24), "elbow_f": v(24, 26), "hand_b": v(27, 24),
				"foot_f": v(25, 45), "knee_f": v(26, 39), "foot_b": v(21, 46), "knee_b": v(22, 39)}.merged(drawn)),
			pose(roundhouse),
			pose(roundhouse.merged({"foot_f": v(43, 25), "knee_f": v(33, 28)})),
			pose({"foot_f": v(33, 41), "knee_f": v(32, 35), "hand_f": v(28, 26)}.merged(drawn)),
		]},
		# 第四段:往後轉身跳開,同時把苦無往前丟
		{"name": "attack4", "fps": 12, "loop": false, "frames": [
			pose({"head": v(22, 14), "neck": v(22, 20), "hip": v(23, 32), "hand_f": v(17, 22), "elbow_f": v(21, 25),
				"hand_b": v(27, 26), "foot_f": v(28, 45), "knee_f": v(29, 39), "foot_b": v(18, 46), "knee_b": v(19, 40)}.merged(drawn)),
			pose(throwing.merged(empty)),
			pose(throwing.merged(empty).merged({"hand_f": v(40, 22)})),
			pose({"head": v(25, 14), "neck": v(24, 20), "hip": v(24, 32), "hand_f": v(34, 25)}.merged(empty)),
		]},
		# 第四段按住後退:往後跳開時把苦無往腳邊的地面甩下去
		{"name": "plant", "fps": 12, "loop": false, "frames": [
			pose(throwing.merged(empty).merged({"hand_f": v(37, 31), "elbow_f": v(31, 25)})),
			pose(throwing.merged(empty).merged({"hand_f": v(36, 32), "elbow_f": v(31, 26)})),
			pose({"head": v(25, 14), "neck": v(24, 20), "hip": v(24, 32), "hand_f": v(33, 28)}.merged(empty)),
		]},
		# 瞬身到地上的苦無旁:蹲下去撿起來、壓低身體往前滑著砍、收勢
		{"name": "slide", "fps": 14, "loop": false, "frames": [
			pose({"head": v(28, 24), "neck": v(26, 29), "hip": v(22, 36), "foot_f": v(31, 46), "knee_f": v(32, 41),
				"foot_b": v(14, 46), "knee_b": v(17, 41), "hand_f": v(34, 42), "elbow_f": v(30, 36),
				"hand_b": v(17, 33), "elbow_b": null}.merged(drawn)),
			pose({"head": v(32, 23), "neck": v(29, 27), "hip": v(21, 35), "foot_f": v(35, 46), "knee_f": v(31, 40),
				"foot_b": v(7, 45), "knee_b": v(14, 41), "hand_f": v(44, 28), "elbow_f": null,
				"hand_b": v(14, 31), "elbow_b": null}.merged(drawn)),
			pose({"head": v(32, 23), "neck": v(29, 27), "hip": v(21, 35), "foot_f": v(35, 46), "knee_f": v(31, 40),
				"foot_b": v(8, 45), "knee_b": v(14, 41), "hand_f": v(44, 29), "elbow_f": null,
				"hand_b": v(14, 32), "elbow_b": null}.merged(drawn)),
			pose({"head": v(32, 23), "neck": v(29, 27), "hip": v(21, 35), "foot_f": v(35, 46), "knee_f": v(31, 40),
				"foot_b": v(8, 45), "knee_b": v(14, 41), "hand_f": v(43, 24), "elbow_f": v(37, 28),
				"hand_b": v(14, 32), "elbow_b": null}.merged(drawn)),
			pose({"head": v(28, 17), "neck": v(26, 23), "hip": v(23, 33), "hand_f": v(37, 22), "elbow_f": v(31, 25)}.merged(drawn)),
		]},
		# 第五段:雙手各一把苦無交叉在胸前、往外斬開、收勢
		{"name": "attack5", "fps": 12, "loop": false, "frames": [
			pose({"head": v(26, 15), "neck": v(25, 21), "hip": v(24, 33), "knee_f": v(29, 40), "knee_b": v(21, 40),
				"hand_f": v(22, 22), "elbow_f": v(28, 26), "hand_b": v(30, 22), "elbow_b": v(23, 26)}.merged(both)),
			pose({"head": v(28, 13), "neck": v(27, 19), "hip": v(25, 31), "foot_b": v(15, 46), "knee_b": v(19, 39),
				"hand_f": v(41, 28), "elbow_f": null, "hand_b": v(40, 13), "elbow_b": null}.merged(both)),
			pose({"head": v(27, 13), "neck": v(26, 19), "hand_f": v(37, 32), "elbow_f": v(31, 28),
				"hand_b": v(36, 11), "elbow_b": v(30, 16)}.merged(both)),
		]},
		# 招式一:蹲低後往正上方踢
		{"name": "upkick", "fps": 12, "loop": false, "frames": [
			pose({"head": v(25, 15), "neck": v(24, 21), "hip": v(24, 33), "knee_f": v(29, 40), "knee_b": v(21, 40)}),
			pose({"head": v(19, 15), "neck": v(20, 21), "hip": v(23, 31), "foot_f": v(36, 13), "knee_f": v(30, 23),
				"hand_f": v(25, 28), "elbow_f": null, "hand_b": v(14, 25), "elbow_b": null}),
			pose({"head": v(19, 15), "neck": v(20, 21), "hip": v(23, 31), "foot_f": v(36, 14), "knee_f": v(30, 24),
				"hand_f": v(25, 28), "elbow_f": null, "hand_b": v(14, 26), "elbow_b": null}),
			pose({"foot_f": v(33, 37), "knee_f": v(31, 31)}),
		]},
		# 以下都只有一格,由遊戲依招式的階段切換
		{"name": "throw", "fps": 8, "loop": false, "frames": [pose(throwing.merged(empty))]},
		{"name": "strike1", "fps": 8, "loop": false, "frames": [pose(cut_down)]},
		{"name": "strike2", "fps": 8, "loop": false, "frames": [pose(cut_up)]},
		# 螺旋丸:在腰側凝聚、往前推出、從上方往下砸
		{"name": "rasengan_charge", "fps": 8, "loop": false, "frames": [
			pose({"head": v(25, 14), "neck": v(24, 20), "hip": v(24, 32), "hand_f": v(30, 27), "elbow_f": v(25, 28),
				"hand_b": v(29, 23), "elbow_b": v(23, 25)}.merged(empty)),
		]},
		{"name": "rasengan_push", "fps": 8, "loop": false, "frames": [
			pose({"head": v(29, 14), "neck": v(27, 20), "hip": v(25, 31), "foot_b": v(15, 46), "knee_b": v(19, 39),
				"hand_f": v(42, 22), "elbow_f": null, "hand_b": v(20, 27), "elbow_b": v(22, 24)}.merged(empty)),
		]},
		{"name": "slam", "fps": 8, "loop": false, "frames": [
			pose({"head": v(29, 17), "neck": v(26, 21), "hip": v(20, 27), "hand_f": v(33, 33), "elbow_f": null,
				"hand_b": v(17, 16), "elbow_b": null, "knee_f": v(26, 31), "foot_f": v(20, 36),
				"knee_b": v(14, 30), "foot_b": v(10, 34)}.merged(empty)),
		]},
	]


## 宇智波佐助專用的動作:同名的取代通用動作,其餘的加在後面。
## 他的劍平常收在鞘裡,姿勢裡寫了 "blade": true 的那一格才拿在手上。
func _sasuke_animations() -> Array:
	var drawn := {"blade": true}
	# 高高往上踢的那一腳(千鳥雷槍的起手)
	var kick_up := {"head": v(19, 15), "neck": v(20, 21), "hip": v(23, 31), "foot_f": v(36, 13), "knee_f": v(30, 23),
		"hand_f": v(25, 28), "elbow_f": null, "hand_b": v(14, 25), "elbow_b": null}
	# 往後跳到空中,後手往斜下方甩出苦無,劍收在身側
	var air_throw := {"head": v(22, 11), "neck": v(22, 17), "hip": v(23, 28),
		"foot_b": v(17, 40), "knee_b": v(18, 35), "foot_f": v(28, 40), "knee_f": v(29, 34),
		"hand_b": v(36, 29), "elbow_b": null, "hand_f": v(15, 21), "elbow_f": v(19, 20)}
	return [
		# 第一段:手按劍柄,拔刀往前揮
		{"name": "attack1", "fps": 12, "loop": false, "frames": [
			pose({"neck": v(25, 19), "hand_f": v(23, 29), "elbow_f": v(28, 27)}),
			pose({"head": v(27, 13), "neck": v(26, 19), "hand_f": v(41, 22), "elbow_f": null}.merged(drawn)),
			pose({"hand_f": v(38, 27), "elbow_f": v(31, 25)}.merged(drawn)),
		]},
		# 第二段:往前踢,劍收在身後
		{"name": "attack2", "fps": 12, "loop": false, "frames": [
			pose({"hip": v(23, 31), "foot_f": v(27, 40), "knee_f": v(31, 34), "hand_f": v(18, 27), "elbow_f": v(21, 23)}.merged(drawn)),
			pose({"head": v(20, 14), "neck": v(21, 20), "hip": v(23, 31), "foot_f": v(43, 26), "knee_f": v(33, 29),
				"hand_f": v(16, 28), "elbow_f": v(20, 24), "hand_b": v(26, 24)}.merged(drawn)),
			pose({"foot_f": v(32, 42), "knee_f": v(31, 36), "hand_f": v(20, 28), "elbow_f": v(22, 24)}.merged(drawn)),
		]},
		# 第三段:轉過身,劍從背後橫著掃到身前
		{"name": "attack3", "fps": 12, "loop": false, "frames": [
			pose({"head": v(23, 13), "neck": v(23, 19), "hand_f": v(13, 21), "elbow_f": v(19, 22), "hand_b": v(26, 25)}.merged(drawn)),
			pose({"head": v(28, 13), "neck": v(27, 19), "hip": v(25, 31), "foot_b": v(15, 46), "knee_b": v(19, 39),
				"hand_f": v(42, 24), "elbow_f": null}.merged(drawn)),
			pose({"head": v(27, 13), "neck": v(26, 19), "hand_f": v(39, 29), "elbow_f": v(32, 26)}.merged(drawn)),
		]},
		# 第四段:蹲低,由下往上挑
		{"name": "attack4", "fps": 12, "loop": false, "frames": [
			pose({"head": v(26, 15), "neck": v(25, 21), "hip": v(24, 33), "knee_f": v(29, 40), "knee_b": v(21, 40),
				"hand_f": v(31, 37), "elbow_f": v(27, 32)}.merged(drawn)),
			pose({"head": v(27, 12), "neck": v(26, 18), "hip": v(25, 30), "hand_f": v(36, 10), "elbow_f": null}.merged(drawn)),
			pose({"head": v(26, 12), "neck": v(25, 18), "hip": v(24, 30), "hand_f": v(33, 9), "elbow_f": v(31, 15)}.merged(drawn)),
		]},
		# 第五段:往後跳、在空中往斜下方丟苦無、落地、收刀
		{"name": "attack5", "fps": 12, "loop": false, "frames": [
			pose({"head": v(23, 15), "neck": v(23, 21), "hip": v(23, 33), "knee_f": v(29, 40), "knee_b": v(20, 40),
				"hand_f": v(27, 30), "elbow_f": v(25, 27)}.merged(drawn)),
			pose(air_throw.merged(drawn)),
			pose(air_throw.merged(drawn).merged({"hand_b": v(35, 31)})),
			pose({"head": v(25, 15), "neck": v(24, 21), "hip": v(24, 33), "knee_f": v(29, 40), "knee_b": v(20, 40),
				"hand_f": v(28, 29), "elbow_f": v(26, 26)}.merged(drawn)),
			pose({"hand_f": v(23, 29), "elbow_f": v(28, 27), "hand_b": v(21, 30), "elbow_b": v(20, 26)}),
		]},
		# 第六段:壓低身體手按劍柄、拔刀衝過去、停在對手身後、收刀、站直
		{"name": "attack6", "fps": 12, "loop": false, "frames": [
			pose({"head": v(26, 16), "neck": v(25, 21), "hip": v(23, 33), "knee_f": v(29, 40), "knee_b": v(20, 40),
				"hand_f": v(23, 30), "elbow_f": v(28, 28)}),
			pose({"head": v(33, 18), "neck": v(30, 22), "hip": v(23, 32), "hand_b": v(16, 27), "elbow_b": null,
				"hand_f": v(43, 25), "elbow_f": null, "foot_b": v(10, 44), "knee_b": v(16, 38), "foot_f": v(27, 46), "knee_f": v(28, 39)}.merged(drawn)),
			pose({"head": v(26, 14), "neck": v(25, 20), "hand_f": v(38, 32), "elbow_f": v(31, 28)}.merged(drawn)),
			pose({"hand_f": v(24, 29), "elbow_f": v(29, 27), "hand_b": v(21, 30), "elbow_b": v(20, 26)}),
			pose({"hand_f": v(26, 27), "elbow_f": v(28, 26)}),
		]},
		# 麒麟的起手:一拳把對手打飛
		{"name": "punch", "fps": 12, "loop": false, "frames": [
			pose({"neck": v(25, 19), "hand_b": v(23, 24), "elbow_b": v(19, 26)}),
			pose({"head": v(29, 14), "neck": v(27, 20), "hip": v(25, 31),
				"hand_b": v(43, 23), "elbow_b": null, "hand_f": v(26, 24), "elbow_f": v(22, 27)}),
			pose({"head": v(27, 13), "neck": v(26, 19), "hand_b": v(36, 25), "elbow_b": v(30, 26)}),
		]},
		# 千鳥雷槍的起手:蹲低後往正上方踢
		{"name": "spear_kick", "fps": 12, "loop": false, "frames": [
			pose({"head": v(25, 15), "neck": v(24, 21), "hip": v(24, 33), "knee_f": v(29, 40), "knee_b": v(21, 40)}),
			pose(kick_up),
			pose(kick_up.merged({"foot_f": v(36, 14), "knee_f": v(30, 24)})),
		]},
		# 以下都只有一格,由遊戲依招式的階段切換
		# 千鳥:壓低身體,一手握住另一手的手腕,雷電聚在朝下的手掌
		{"name": "chidori_charge", "fps": 8, "loop": false, "frames": [
			pose({"head": v(27, 16), "neck": v(25, 21), "hip": v(23, 33), "knee_f": v(29, 40), "knee_b": v(20, 40),
				"hand_f": v(31, 37), "elbow_f": null, "hand_b": v(29, 31), "elbow_b": v(24, 28)}),
		]},
		# 千鳥:壓低身體往前衝,手往前推
		{"name": "chidori_rush", "fps": 8, "loop": false, "frames": [
			pose({"head": v(34, 18), "neck": v(30, 22), "hip": v(22, 32), "hand_b": v(15, 27), "elbow_b": null,
				"hand_f": v(43, 24), "elbow_f": null, "foot_b": v(10, 44), "knee_b": v(16, 38), "foot_f": v(27, 46), "knee_f": v(28, 39)}),
		]},
		# 千鳥雷槍:手指向斜上方
		{"name": "spear", "fps": 8, "loop": false, "frames": [
			pose({"head": v(24, 13), "neck": v(24, 19), "hand_f": v(36, 10), "elbow_f": null, "hand_b": v(22, 28), "elbow_b": v(20, 24)}),
		]},
		# 手往正前方伸直:麒麟的雷槍、蛇咬
		{"name": "reach", "fps": 8, "loop": false, "frames": [
			pose({"head": v(27, 14), "neck": v(26, 20), "hand_f": v(42, 21), "elbow_f": null, "hand_b": v(21, 27), "elbow_b": v(20, 24)}),
		]},
		# 蛇咬拉近之後的那一刀:橫掃到底
		{"name": "slash_pose", "fps": 8, "loop": false, "frames": [
			pose({"head": v(28, 13), "neck": v(27, 19), "hip": v(25, 31), "foot_b": v(15, 46), "knee_b": v(19, 39),
				"hand_f": v(42, 24), "elbow_f": null}.merged(drawn)),
		]},
		# 豪火球:身體前傾,手在嘴邊結印
		{"name": "fire", "fps": 8, "loop": false, "frames": [
			pose({"head": v(28, 14), "neck": v(26, 20), "hip": v(24, 31), "hand_f": v(32, 18), "elbow_f": v(29, 23),
				"hand_b": v(30, 19), "elbow_b": v(26, 24)}),
		]},
		# 麒麟:一手高舉指向天空;雷落下時把手揮下來
		{"name": "kirin", "fps": 8, "loop": false, "frames": [
			pose({"head": v(24, 13), "neck": v(24, 19), "hand_f": v(27, 4), "elbow_f": null, "hand_b": v(21, 28), "elbow_b": v(20, 24)}),
		]},
		{"name": "kirin_down", "fps": 8, "loop": false, "frames": [
			pose({"head": v(27, 14), "neck": v(26, 20), "hand_f": v(40, 27), "elbow_f": null, "hand_b": v(20, 27), "elbow_b": v(19, 23)}),
		]},
	]


## 五條悟(澀谷事變)專用的動作:同名的取代通用動作,其餘的加在後面。
## 姿勢裡的 "pocket_f" / "pocket_b" 是那隻手插在口袋裡(不畫手掌);
## "unmasked" 是眼罩拉下來、露出六眼的樣子(開領域之後的那幾個動作)。
func _gojo_shibuya_animations() -> Array:
	var eyes := {"unmasked": true}
	# 站得直挺挺的,雙手插在口袋裡
	var relaxed := {"head": v(25, 12), "neck": v(24, 18), "hip": v(24, 31),
		"hand_f": v(26, 31), "elbow_f": v(29, 25), "hand_b": v(21, 31), "elbow_b": v(19, 25),
		"foot_b": v(21, 46), "knee_b": v(22, 39), "foot_f": v(28, 46), "knee_f": v(27, 39),
		"pocket_f": true, "pocket_b": true}
	# 只有後面那隻手插在口袋裡(前手出招)
	var back_pocket := {"hand_b": v(21, 31), "elbow_b": v(19, 25), "pocket_b": true}
	# 連打:前手、後手各打出去的那一格,以及兩拳之間收在胸前的那一格
	var jab_f := {"head": v(27, 13), "neck": v(26, 19), "hand_f": v(42, 21), "elbow_f": null,
		"hand_b": v(27, 24), "elbow_b": v(22, 26)}
	var jab_b := {"head": v(28, 14), "neck": v(27, 20), "hip": v(25, 31), "hand_b": v(42, 24), "elbow_b": null,
		"hand_f": v(27, 23), "elbow_f": v(23, 26)}
	var tucked := {"head": v(26, 13), "neck": v(25, 19), "hand_f": v(31, 22), "elbow_f": v(26, 25),
		"hand_b": v(30, 24), "elbow_b": v(23, 26)}
	# 側踢踢到底:身體往後仰,手還插在口袋裡
	var side_kick := {"head": v(18, 15), "neck": v(20, 21), "hip": v(23, 31), "foot_f": v(43, 25), "knee_f": v(33, 28),
		"hand_f": v(25, 31), "elbow_f": v(26, 26), "hand_b": v(20, 32), "elbow_b": v(16, 27),
		"pocket_f": true, "pocket_b": true}
	# 重拳打到底:整個人往前踏出去
	var heavy := {"head": v(30, 14), "neck": v(28, 20), "hip": v(25, 31), "foot_b": v(14, 46), "knee_b": v(19, 39),
		"hand_f": v(44, 20), "elbow_f": null, "hand_b": v(23, 31), "elbow_b": v(22, 26), "pocket_b": true}
	# 走路:腳照常走,手一樣插在口袋裡
	var steps := [
		{"foot_b": v(17, 46), "knee_b": v(20, 39), "foot_f": v(31, 46), "knee_f": v(28, 39)},
		{"foot_b": v(21, 45), "knee_b": v(23, 39), "foot_f": v(28, 46), "knee_f": v(27, 39), "head": v(25, 13), "neck": v(24, 19)},
		{"foot_b": v(27, 43), "knee_b": v(27, 37), "foot_f": v(23, 46), "knee_f": v(24, 39)},
		{"foot_b": v(31, 46), "knee_b": v(28, 39), "foot_f": v(17, 46), "knee_f": v(20, 39)},
		{"foot_b": v(28, 46), "knee_b": v(27, 39), "foot_f": v(21, 45), "knee_f": v(23, 39), "head": v(25, 13), "neck": v(24, 19)},
		{"foot_b": v(23, 46), "knee_b": v(24, 39), "foot_f": v(27, 43), "knee_f": v(27, 37)},
	]
	var walk: Array = []
	for step: Dictionary in steps:
		walk.append(pose(relaxed.merged(step, true)))
	return [
		{"name": "idle", "fps": 5, "loop": true, "frames": [
			pose(relaxed),
			pose(relaxed.merged({"head": v(25, 13), "neck": v(24, 19)}, true)),
			pose(relaxed.merged({"head": v(25, 13), "neck": v(24, 19), "elbow_f": v(29, 26), "elbow_b": v(19, 26)}, true)),
			pose(relaxed),
		]},
		{"name": "walk", "fps": 10, "loop": true, "frames": walk},
		# 第一段:左右開弓連打四拳(四拳打出去的那幾格對上四次命中)
		{"name": "attack1", "fps": 14, "loop": false, "frames": [
			pose(jab_f), pose(tucked), pose(jab_b), pose(jab_f), pose(jab_b), pose(tucked),
			pose({"hand_f": v(33, 23), "elbow_f": v(28, 26)}), pose(relaxed),
		]},
		# 瞬身過去的第一段:先以插口袋的樣子出現在對手面前,再開始連打
		{"name": "blink_flurry", "fps": 14, "loop": false, "frames": [
			pose(relaxed), pose(tucked), pose(jab_f), pose(jab_b), pose(tucked), pose(jab_f), pose(jab_b), pose(tucked),
			pose({"hand_f": v(33, 23), "elbow_f": v(28, 26)}), pose(relaxed),
		]},
		# 第二段:手插在口袋裡,一腳側踢把人踢出去
		{"name": "attack2", "fps": 12, "loop": false, "frames": [
			pose(relaxed.merged({"head": v(22, 12), "neck": v(22, 18), "hip": v(23, 31), "foot_f": v(28, 40), "knee_f": v(32, 34)}, true)),
			pose(side_kick),
			pose(side_kick.merged({"foot_f": v(43, 26), "knee_f": v(33, 29)}, true)),
			pose(relaxed.merged({"head": v(22, 12), "neck": v(22, 18), "foot_f": v(33, 41), "knee_f": v(32, 35)}, true)),
			pose(relaxed),
		]},
		# 第三段:抬起前手、掌心朝前,用「蒼」把人吸過來;另一隻手還在口袋裡
		{"name": "attack3", "fps": 8, "loop": false, "frames": [
			pose(relaxed.merged({"hand_f": v(33, 20), "elbow_f": v(29, 24), "pocket_f": false}, true)),
			pose(relaxed.merged({"hand_f": v(41, 18), "elbow_f": null, "pocket_f": false}, true)),
			pose(relaxed.merged({"hand_f": v(40, 19), "elbow_f": v(33, 22), "pocket_f": false}, true)),
		]},
		# 第四段:手往後拉滿、整個人踏出去的單手重拳
		{"name": "attack4", "fps": 9, "loop": false, "frames": [
			pose({"head": v(23, 13), "neck": v(23, 19), "hand_f": v(17, 22), "elbow_f": v(21, 26)}.merged(back_pocket, true)),
			pose(heavy),
			pose(heavy.merged({"hand_f": v(44, 21)}, true)),
			pose({"head": v(28, 13), "neck": v(27, 19), "hand_f": v(38, 22), "elbow_f": v(32, 24)}.merged(back_pocket, true)),
			pose(relaxed),
		]},
		# 以下都只有一格,由遊戲依招式的階段切換
		# 蒼迫:浮在對手上方,前手掌心往下壓
		{"name": "press", "fps": 8, "loop": false, "frames": [
			pose({"head": v(26, 14), "neck": v(24, 19), "hip": v(22, 29), "hand_f": v(33, 33), "elbow_f": null,
				"hand_b": v(15, 22), "elbow_b": null, "knee_f": v(28, 35), "foot_f": v(24, 41),
				"knee_b": v(18, 34), "foot_b": v(14, 39)}),
		]},
		# 塵殺:壓低身體起手、往前衝的那一下
		{"name": "dust_ready", "fps": 8, "loop": false, "frames": [
			pose({"head": v(27, 17), "neck": v(25, 23), "hip": v(23, 34), "knee_f": v(30, 40), "knee_b": v(19, 41),
				"hand_f": v(26, 34), "elbow_f": v(29, 29), "hand_b": v(20, 34), "elbow_b": v(18, 29),
				"pocket_f": true, "pocket_b": true}),
		]},
		{"name": "dust", "fps": 8, "loop": false, "frames": [
			pose({"head": v(34, 18), "neck": v(30, 22), "hip": v(22, 32), "hand_b": v(15, 27), "elbow_b": null,
				"hand_f": v(42, 24), "elbow_f": null, "foot_b": v(10, 44), "knee_b": v(16, 38),
				"foot_f": v(27, 46), "knee_f": v(28, 39)}),
		]},
		# 領域展開:眼罩拉下來,前手在面前結印
		{"name": "domain", "fps": 8, "loop": false, "frames": [
			pose(relaxed.merged({"hand_f": v(32, 15), "elbow_f": v(33, 22), "pocket_f": false}, true).merged(eyes)),
		]},
		# 領域之後的連打、把人抓起來、扔出去
		{"name": "jab1", "fps": 8, "loop": false, "frames": [pose(jab_f.merged(eyes))]},
		{"name": "jab2", "fps": 8, "loop": false, "frames": [pose(jab_b.merged(eyes))]},
		{"name": "grab", "fps": 8, "loop": false, "frames": [
			pose({"head": v(27, 13), "neck": v(26, 19), "hand_f": v(42, 13), "elbow_f": null}.merged(back_pocket, true).merged(eyes)),
		]},
		{"name": "toss", "fps": 8, "loop": false, "frames": [
			pose({"head": v(31, 15), "neck": v(29, 20), "hip": v(25, 31), "foot_b": v(14, 46), "knee_b": v(19, 39),
				"hand_f": v(42, 28), "elbow_f": null, "hand_b": v(17, 24), "elbow_b": null}.merged(eyes)),
		]},
	]


## 金木研專用的動作:同名的取代通用動作,其餘的加在後面。
## 尾巴由遊戲另外畫,這裡只畫身體:尾巴出擊的那幾個動作是壓低身體、雙手往後甩。
func _kaneki_animations() -> Array:
	# 微微駝背的站姿,前手抬在臉旁
	var stance := {"head": v(26, 14), "neck": v(24, 20), "hand_f": v(31, 22), "elbow_f": v(28, 27),
		"hand_b": v(26, 28), "elbow_b": v(21, 28)}
	# 尾巴出擊:身體往前壓,雙手往後甩開
	var lunge := {"head": v(30, 16), "neck": v(27, 21), "hip": v(23, 32), "hand_f": v(22, 30), "elbow_f": null,
		"hand_b": v(16, 27), "elbow_b": null, "foot_b": v(16, 46), "knee_b": v(19, 39)}
	var front_kick := {"head": v(20, 14), "neck": v(21, 20), "hip": v(23, 31), "foot_f": v(43, 27), "knee_f": v(33, 30),
		"hand_f": v(24, 27), "hand_b": v(15, 24), "elbow_b": null}
	# 往後跳開:雙腳離地縮起來
	var hop := {"head": v(23, 12), "neck": v(23, 18), "hip": v(23, 29), "foot_b": v(16, 41), "knee_b": v(18, 35),
		"foot_f": v(28, 42), "knee_f": v(29, 36), "hand_f": v(33, 22), "elbow_f": v(28, 25), "hand_b": v(17, 24), "elbow_b": null}
	var crouch := {"head": v(25, 15), "neck": v(24, 21), "hip": v(24, 33), "knee_f": v(29, 40), "knee_b": v(21, 40)}
	# 四條尾巴一起刺出去:整個人壓得更低
	var pierce := {"head": v(31, 18), "neck": v(28, 23), "hip": v(22, 33), "hand_f": v(20, 31), "elbow_f": null,
		"hand_b": v(14, 27), "elbow_b": null, "foot_b": v(13, 46), "knee_b": v(17, 40), "foot_f": v(31, 46), "knee_f": v(30, 40)}
	# 撲過去:身體打斜,雙手往前抓
	var pounce := {"head": v(33, 17), "neck": v(29, 21), "hip": v(20, 28), "hand_f": v(41, 25), "elbow_f": null,
		"hand_b": v(38, 29), "elbow_b": null, "foot_b": v(8, 36), "knee_b": v(13, 31), "foot_f": v(13, 40), "knee_f": v(19, 35)}
	# 抓住對手的肩膀咬下去
	var bite := {"head": v(33, 15), "neck": v(29, 20), "hip": v(24, 32), "hand_f": v(39, 22), "elbow_f": v(33, 25),
		"hand_b": v(38, 26), "elbow_b": v(31, 28), "foot_b": v(15, 46), "knee_b": v(19, 39)}
	return [
		{"name": "idle", "fps": 6, "loop": true, "frames": [
			pose(stance),
			pose(stance.merged({"head": v(26, 15), "neck": v(24, 21), "hand_f": v(31, 23)}, true)),
			pose(stance.merged({"head": v(26, 15), "neck": v(24, 21), "hand_f": v(32, 23), "hand_b": v(26, 29)}, true)),
			pose(stance.merged({"hand_f": v(32, 21)}, true)),
		]},
		# 第二段:尾巴追擊
		{"name": "attack2", "fps": 12, "loop": false, "frames": [
			pose(crouch),
			pose(lunge),
			pose(lunge.merged({"head": v(30, 17), "hand_b": v(16, 28)}, true)),
		]},
		# 第三段:換另一隻手出拳
		{"name": "attack3", "fps": 12, "loop": false, "frames": [
			pose({"neck": v(25, 19), "hand_b": v(23, 24), "elbow_b": v(19, 26)}),
			pose({"head": v(29, 14), "neck": v(27, 20), "hip": v(25, 31),
				"hand_b": v(43, 24), "elbow_b": null, "hand_f": v(26, 24), "elbow_f": v(22, 27)}),
			pose({"head": v(27, 13), "neck": v(26, 19), "hand_b": v(36, 25), "elbow_b": v(30, 26)}),
		]},
		# 第四段:往前踢一腳,接著往後跳開
		{"name": "attack4", "fps": 10, "loop": false, "frames": [
			pose({"hip": v(23, 31), "foot_f": v(27, 40), "knee_f": v(31, 34)}),
			pose(front_kick),
			pose(hop),
			pose(hop.merged({"head": v(23, 13), "foot_f": v(28, 43), "foot_b": v(16, 42)}, true)),
			pose(crouch),
		]},
		# 第五段:四條尾巴一起往前穿刺
		{"name": "attack5", "fps": 10, "loop": false, "frames": [
			pose(crouch),
			pose(pierce),
			pose(pierce.merged({"head": v(31, 19), "hand_b": v(14, 28)}, true)),
			pose(lunge),
		]},
		# 跳擊:撲過去、落地
		{"name": "leap", "fps": 8, "loop": false, "frames": [
			pose(pounce),
			pose(pounce.merged({"hand_f": v(41, 27), "hand_b": v(38, 31)}, true)),
			pose(pounce),
			pose(crouch),
		]},
		# 尾殺:扭身蓄力、整個人甩出去、收勢
		{"name": "sweep", "fps": 8, "loop": false, "frames": [
			pose({"head": v(22, 14), "neck": v(22, 20), "hand_f": v(18, 24), "elbow_f": v(23, 26), "hand_b": v(15, 22), "elbow_b": null}),
			pose({"head": v(30, 15), "neck": v(27, 20), "hip": v(24, 32), "hand_f": v(38, 30), "elbow_f": null,
				"hand_b": v(16, 24), "elbow_b": null, "foot_b": v(15, 46), "knee_b": v(19, 39)}),
			pose(crouch),
		]},
		# 以下都只有一格,由遊戲依招式的階段切換
		{"name": "leap_tails", "fps": 8, "loop": false, "frames": [pose(lunge)]},
		{"name": "hunt_ready", "fps": 8, "loop": false, "frames": [
			pose({"head": v(28, 18), "neck": v(26, 23), "hip": v(23, 34), "knee_f": v(30, 40), "knee_b": v(19, 41),
				"hand_f": v(32, 36), "elbow_f": null, "hand_b": v(18, 32), "elbow_b": null}),
		]},
		{"name": "hunt", "fps": 8, "loop": false, "frames": [
			pose({"head": v(35, 19), "neck": v(31, 23), "hip": v(22, 32), "hand_b": v(12, 26), "elbow_b": null,
				"hand_f": v(16, 30), "elbow_f": null, "foot_b": v(10, 44), "knee_b": v(16, 38),
				"foot_f": v(27, 46), "knee_f": v(28, 39)}),
		]},
		{"name": "bite1", "fps": 8, "loop": false, "frames": [pose(bite)]},
		{"name": "bite2", "fps": 8, "loop": false, "frames": [pose(bite.merged({"head": v(30, 13), "neck": v(27, 19)}, true))]},
	]


## 卡卡西專用的動作:同名的取代通用動作,其餘的加在後面。
func _kakashi_animations() -> Array:
	var crouch := {"head": v(25, 17), "neck": v(24, 23), "hip": v(23, 34), "knee_f": v(30, 40), "knee_b": v(20, 40)}
	# 俯身下踢:一手撐地,腿貼著地面掃出去
	var sweep := {"head": v(20, 23), "neck": v(21, 28), "hip": v(23, 37), "foot_f": v(44, 44), "knee_f": v(34, 42),
		"foot_b": v(15, 46), "knee_b": v(17, 41), "hand_f": v(28, 44), "elbow_f": null, "hand_b": v(14, 33), "elbow_b": null}
	# 土流壁:單膝跪下,雙手按在地上
	var slam := {"head": v(31, 25), "neck": v(28, 29), "hip": v(21, 36), "hand_f": v(37, 45), "elbow_f": null,
		"hand_b": v(33, 45), "elbow_b": null, "foot_f": v(31, 46), "knee_f": v(31, 40), "foot_b": v(14, 46), "knee_b": v(17, 42)}
	# 結印:雙手在胸前交疊,每一格手勢稍微不同
	var seal_a := {"hand_f": v(30, 24), "elbow_f": v(27, 28), "hand_b": v(30, 25), "elbow_b": v(24, 28)}
	var seal_b := {"hand_f": v(31, 22), "elbow_f": v(28, 27), "hand_b": v(29, 25), "elbow_b": v(24, 28)}
	var palms := {"head": v(27, 14), "neck": v(26, 20), "hand_f": v(41, 22), "elbow_f": null, "hand_b": v(40, 26), "elbow_b": null}
	# 雷切:壓低身體,一手握住另一隻手的手腕在腰側蓄力;接著整個人往前刺出去
	var charge := {"head": v(27, 17), "neck": v(25, 23), "hip": v(23, 34), "knee_f": v(30, 40), "knee_b": v(19, 40),
		"hand_f": v(22, 36), "elbow_f": v(27, 31), "hand_b": v(24, 33), "elbow_b": v(21, 29)}
	var thrust := {"head": v(33, 17), "neck": v(29, 21), "hip": v(22, 31), "hand_f": v(44, 24), "elbow_f": null,
		"hand_b": v(16, 27), "elbow_b": null, "foot_b": v(11, 45), "knee_b": v(16, 38), "foot_f": v(30, 46), "knee_f": v(30, 39)}
	return [
		# 第二段:俯身下踢
		{"name": "attack3", "fps": 12, "loop": false, "frames": [
			pose(crouch),
			pose(sweep),
			pose(sweep.merged({"foot_f": v(44, 43), "hand_b": v(14, 34)}, true)),
			pose(crouch),
		]},
		# 第三段:土遁.土流壁
		{"name": "attack4", "fps": 10, "loop": false, "frames": [
			pose(seal_a),
			pose(slam),
			pose(slam.merged({"head": v(31, 26)}, true)),
			pose(slam),
			pose(crouch),
		]},
		# 雷切:蓄力兩格、刺出去兩格、收勢
		{"name": "raikiri", "fps": 8, "loop": false, "frames": [
			pose(charge),
			pose(charge.merged({"head": v(27, 18), "hand_f": v(22, 37)}, true)),
			pose(thrust),
			pose(thrust.merged({"hand_f": v(45, 24)}, true)),
			pose(crouch),
		]},
		# 水龍波:結印三格,雙掌往前推兩格
		{"name": "water", "fps": 8, "loop": false, "frames": [
			pose(seal_a),
			pose(seal_b),
			pose(seal_a),
			pose(palms),
			pose(palms.merged({"hand_f": v(42, 22), "hand_b": v(41, 26)}, true)),
		]},
		# 雷流引:一手往斜上方指著空中的對手
		{"name": "raiton", "fps": 10, "loop": true, "frames": [
			pose({"head": v(26, 13), "hand_f": v(40, 11), "elbow_f": v(32, 17), "hand_b": v(31, 20), "elbow_b": v(25, 24)}),
			pose({"head": v(26, 13), "hand_f": v(40, 12), "elbow_f": v(32, 18), "hand_b": v(31, 21), "elbow_b": v(25, 24)}),
		]},
		# 開 / 關寫輪眼:手伸到護額上
		{"name": "sharingan", "fps": 8, "loop": false, "frames": [
			pose({"hand_f": v(30, 18), "elbow_f": v(31, 24)}),
			pose({"hand_f": v(29, 10), "elbow_f": v(33, 17)}),
			pose({"hand_f": v(29, 10), "elbow_f": v(33, 17)}),
		]},
		# 結印(拷貝來的招式出手前)
		{"name": "seal", "fps": 10, "loop": true, "frames": [pose(seal_a), pose(seal_b)]},
	]


## 漩渦鳴人專用的動作:同名的取代通用動作,其餘的加在後面。
func _naruto_animations() -> Array:
	var generic := {}
	for animation: Dictionary in _animations():
		generic[animation.name] = animation.frames
	# 結印(影分身之術的十字印):雙手在胸前交叉
	var seal_a := {"hand_f": v(30, 23), "elbow_f": v(27, 28), "hand_b": v(30, 21), "elbow_b": v(24, 27)}
	var seal_b := {"hand_f": v(31, 22), "elbow_f": v(28, 27), "hand_b": v(29, 20), "elbow_b": v(24, 26)}
	# 上踢:身體後仰,前腳筆直往上踢
	var high_kick := {"head": v(19, 15), "neck": v(20, 21), "hip": v(23, 31), "foot_f": v(33, 13), "knee_f": v(29, 22),
		"hand_f": v(24, 28), "hand_b": v(13, 25), "elbow_b": null}
	# 最後一拳:拳頭先拉到身後,再整個人往前揮出去
	var wind := {"head": v(23, 14), "neck": v(23, 20), "hand_f": v(17, 24), "elbow_f": v(22, 27), "hand_b": v(30, 22), "elbow_b": v(26, 25)}
	var haymaker := {"head": v(30, 14), "neck": v(28, 20), "hip": v(25, 31), "hand_f": v(44, 20), "elbow_f": null,
		"hand_b": v(20, 26), "elbow_b": v(22, 28), "foot_b": v(14, 46), "knee_b": v(19, 39)}
	# 螺旋丸:一手掌心朝上托在腰前、另一手在上面攪動;凝聚好了整個人往前把手推出去
	var gather := {"head": v(26, 15), "neck": v(24, 21), "hip": v(23, 32), "hand_f": v(31, 31), "elbow_f": v(27, 28),
		"hand_b": v(31, 26), "elbow_b": v(25, 27)}
	var push := {"head": v(31, 15), "neck": v(28, 20), "hip": v(24, 31), "hand_f": v(43, 23), "elbow_f": null,
		"hand_b": v(17, 27), "elbow_b": null, "foot_b": v(13, 46), "knee_b": v(18, 39), "foot_f": v(31, 46), "knee_f": v(31, 39)}
	# 爪擊:壓低身體往前撲,一隻手的爪子伸在最前面
	var crouch := {"head": v(27, 19), "neck": v(25, 24), "hip": v(22, 34), "knee_f": v(30, 40), "knee_b": v(19, 40),
		"hand_f": v(33, 34), "elbow_f": v(29, 29), "hand_b": v(28, 36), "elbow_b": v(24, 30)}
	var pounce := {"head": v(35, 22), "neck": v(31, 25), "hip": v(22, 33), "hand_f": v(45, 26), "elbow_f": null,
		"hand_b": v(40, 32), "elbow_b": null, "foot_b": v(9, 44), "knee_b": v(15, 39), "foot_f": v(26, 46), "knee_f": v(28, 40)}
	# 空中的爪擊:人在半空,兩隻手輪流往下抓
	var air := {"head": v(26, 12), "neck": v(24, 18), "hip": v(23, 30), "foot_b": v(18, 41), "knee_b": v(17, 35),
		"foot_f": v(28, 41), "knee_f": v(30, 35)}
	var swipe_a := air.merged({"hand_f": v(40, 25), "elbow_f": null, "hand_b": v(17, 13), "elbow_b": v(19, 20)})
	var swipe_b := air.merged({"hand_f": v(33, 9), "elbow_f": v(31, 16), "hand_b": v(38, 27), "elbow_b": null})
	# 大招:一手把螺旋丸舉過頭頂往上跳,再整個人頭下腳上地往下砸
	var raise := air.merged({"hand_f": v(31, 6), "elbow_f": v(31, 14), "hand_b": v(27, 9), "elbow_b": v(24, 15)})
	var dive := {"head": v(30, 19), "neck": v(27, 22), "hip": v(20, 28), "hand_f": v(40, 34), "elbow_f": null,
		"hand_b": v(17, 20), "elbow_b": null, "foot_b": v(10, 25), "knee_b": v(14, 29), "foot_f": v(13, 36), "knee_f": v(20, 34)}
	return [
		# 普通攻擊:拳(attack1,通用的)、踢、另一隻手的拳、上踢、結印後的最後一拳
		{"name": "attack2", "fps": 12, "loop": false, "frames": generic.attack3},
		{"name": "attack3", "fps": 12, "loop": false, "frames": generic.attack2},
		{"name": "attack4", "fps": 12, "loop": false, "frames": [
			pose({"hip": v(23, 31), "foot_f": v(29, 40), "knee_f": v(32, 35)}),
			pose(high_kick),
			pose(high_kick.merged({"foot_f": v(33, 14)}, true)),
			pose({"foot_f": v(32, 42), "knee_f": v(31, 36)}),
		]},
		{"name": "attack5", "fps": 10, "loop": false, "frames": [
			pose(seal_a),
			pose(seal_b),
			pose(wind),
			pose(haymaker),
			pose(haymaker.merged({"hand_f": v(45, 20)}, true)),
			pose({"hand_f": v(36, 22), "elbow_f": v(30, 24)}),
		]},
		{"name": "seal", "fps": 10, "loop": true, "frames": [pose(seal_a), pose(seal_b)]},
		{"name": "rasengan_charge", "fps": 10, "loop": true, "frames": [
			pose(gather),
			pose(gather.merged({"hand_b": v(32, 27), "elbow_b": v(26, 28)}, true)),
		]},
		{"name": "rasengan_push", "fps": 10, "loop": false, "frames": [
			pose(push),
			pose(push.merged({"hand_f": v(44, 23)}, true)),
		]},
		{"name": "claw_dash", "fps": 10, "loop": false, "frames": [
			pose(crouch),
			pose(pounce),
			pose(pounce.merged({"hand_f": v(45, 27), "hand_b": v(41, 31)}, true)),
			pose(crouch),
		]},
		{"name": "air_claw", "fps": 9, "loop": true, "frames": [pose(swipe_a), pose(swipe_b)]},
		{"name": "raise", "fps": 8, "loop": true, "frames": [pose(raise), pose(raise.merged({"hand_f": v(31, 7)}, true))]},
		{"name": "dive", "fps": 8, "loop": true, "frames": [pose(dive), pose(dive.merged({"hand_f": v(40, 35)}, true))]},
	]


## 乙骨憂太專用的動作:同名的取代通用動作,其餘的加在後面。刀一直拿在近側的手上,順著前臂的方向伸出去。
func _yuta_animations() -> Array:
	# 由上往下的一刀、反手由下往上的一刀:揮到底的那一格
	var cut_down := {"head": v(27, 13), "neck": v(26, 19), "hand_f": v(40, 26), "elbow_f": null}
	var cut_up := {"head": v(28, 13), "neck": v(27, 19), "hip": v(25, 31), "hand_f": v(40, 16), "elbow_f": null}
	# 衝刺斬:雙手把刀舉過頭頂、壓低身體衝出去(刀平舉在身前)、斬完刀垂在身側
	var raise := {"head": v(26, 13), "neck": v(25, 19), "hand_f": v(27, 8), "elbow_f": v(30, 15),
		"hand_b": v(25, 9), "elbow_b": v(21, 15), "foot_b": v(17, 46), "knee_b": v(20, 39)}
	var rush := {"head": v(34, 18), "neck": v(30, 22), "hip": v(22, 32), "hand_f": v(33, 23), "elbow_f": null,
		"hand_b": v(30, 25), "elbow_b": null, "foot_b": v(10, 44), "knee_b": v(16, 38), "foot_f": v(27, 46), "knee_f": v(28, 39)}
	var swept := {"head": v(31, 15), "neck": v(28, 20), "hip": v(23, 31), "hand_f": v(36, 36), "elbow_f": v(32, 29),
		"hand_b": v(19, 27), "elbow_b": null, "foot_b": v(12, 46), "knee_b": v(18, 39), "foot_f": v(31, 46), "knee_f": v(31, 39)}
	# 一刀斬:壓低身體把刀收在腰後、貼地閃出去、一刀由下往上斬
	var sheath := {"head": v(27, 17), "neck": v(25, 22), "hip": v(23, 33), "knee_f": v(30, 40), "knee_b": v(19, 40),
		"hand_f": v(20, 32), "elbow_f": v(26, 29), "hand_b": v(22, 29), "elbow_b": v(24, 27)}
	var flash := {"head": v(34, 20), "neck": v(30, 23), "hip": v(22, 33), "hand_f": v(19, 32), "elbow_f": v(26, 28),
		"hand_b": v(24, 29), "elbow_b": null, "foot_b": v(10, 44), "knee_b": v(16, 39), "foot_f": v(28, 46), "knee_f": v(29, 40)}
	var rising := {"head": v(30, 14), "neck": v(28, 20), "hip": v(25, 31), "hand_f": v(39, 11), "elbow_f": null,
		"hand_b": v(21, 28), "elbow_b": null, "foot_b": v(13, 46), "knee_b": v(18, 39)}
	return [
		{"name": "attack1", "fps": 12, "loop": false, "frames": [
			pose({"neck": v(25, 19), "hand_f": v(29, 11), "elbow_f": v(27, 18)}),
			pose(cut_down),
			pose({"hand_f": v(35, 29), "elbow_f": v(30, 26)}),
		]},
		{"name": "attack2", "fps": 12, "loop": false, "frames": [
			pose({"neck": v(25, 19), "hand_f": v(28, 31), "elbow_f": v(24, 27)}),
			pose(cut_up),
			pose({"hand_f": v(34, 14), "elbow_f": v(30, 20)}),
		]},
		{"name": "dash_slash", "fps": 12, "loop": false, "frames": [
			pose(raise),
			pose(raise.merged({"head": v(27, 13), "neck": v(26, 19), "hand_f": v(26, 7), "hand_b": v(24, 8)}, true)),
			pose(rush),
			pose(rush.merged({"hand_f": v(34, 24)}, true)),
			pose(swept),
			pose(swept.merged({"hand_f": v(36, 37)}, true)),
			pose({"hand_f": v(34, 30), "elbow_f": v(29, 27)}),
		]},
		{"name": "iai", "fps": 10, "loop": false, "frames": [
			pose(sheath),
			pose(flash),
			pose(rising),
			pose(rising.merged({"hand_f": v(37, 9)}, true)),
			pose({"hand_f": v(34, 16), "elbow_f": v(30, 21)}),
		]},
	]


## 夏油傑專用的動作:同名的取代通用動作,其餘的加在後面。游雲一直拿在近側的手上,順著前臂的方向伸出去。
func _geto_animations() -> Array:
	var generic := {}
	for animation: Dictionary in _animations():
		generic[animation.name] = animation.frames
	# 前兩下:由上往下、再反手由下往上各揮一棍
	var swing_down := {"head": v(27, 13), "neck": v(26, 19), "hand_f": v(39, 26), "elbow_f": null}
	var swing_up := {"head": v(28, 13), "neck": v(27, 19), "hip": v(25, 31), "hand_f": v(39, 16), "elbow_f": null}
	# 第三下:把游雲甩出去打飛對手,再整個人往後一扯把人拉回來
	var fling := {"head": v(29, 14), "neck": v(27, 20), "hip": v(25, 31), "hand_f": v(32, 21), "elbow_f": null,
		"hand_b": v(18, 26), "elbow_b": null, "foot_b": v(14, 46), "knee_b": v(19, 39)}
	var yank := {"head": v(21, 14), "neck": v(22, 20), "hip": v(23, 31), "hand_f": v(27, 25), "elbow_f": v(21, 27),
		"hand_b": v(29, 21), "elbow_b": v(25, 25), "foot_f": v(32, 46), "knee_f": v(29, 39)}
	return [
		{"name": "attack1", "fps": 12, "loop": false, "frames": [
			pose({"neck": v(25, 19), "hand_f": v(29, 11), "elbow_f": v(27, 18)}),
			pose(swing_down),
			pose({"hand_f": v(34, 29), "elbow_f": v(30, 26)}),
		]},
		{"name": "attack2", "fps": 12, "loop": false, "frames": [
			pose({"neck": v(25, 19), "hand_f": v(28, 31), "elbow_f": v(24, 27)}),
			pose(swing_up),
			pose({"hand_f": v(33, 14), "elbow_f": v(30, 20)}),
		]},
		{"name": "attack3", "fps": 10, "loop": false, "frames": [
			pose({"neck": v(24, 19), "hand_f": v(20, 22), "elbow_f": v(24, 25)}),
			pose(fling),
			pose(fling.merged({"hand_f": v(33, 22)}, true)),
			pose(yank),
			pose(yank.merged({"hand_f": v(26, 25)}, true)),
		]},
		{"name": "attack4", "fps": 12, "loop": false, "frames": generic.attack3},
	]


## 夏油傑(青年)專用的動作:同名的取代通用動作,其餘的加在後面。
func _geto_young_animations() -> Array:
	var generic := {}
	for animation: Dictionary in _animations():
		generic[animation.name] = animation.frames
	# 第四下的重拳:拳頭先拉到身後,整個人往前揮出去;接著手往前一指,叫飛魚咒靈出來
	var wind := {"head": v(23, 14), "neck": v(23, 20), "hand_f": v(17, 24), "elbow_f": v(22, 27), "hand_b": v(30, 22), "elbow_b": v(26, 25)}
	var haymaker := {"head": v(30, 14), "neck": v(28, 20), "hip": v(25, 31), "hand_f": v(44, 20), "elbow_f": null,
		"hand_b": v(20, 26), "elbow_b": v(22, 28), "foot_b": v(14, 46), "knee_b": v(19, 39)}
	var point := {"head": v(26, 13), "neck": v(25, 19), "hand_f": v(39, 19), "elbow_f": null, "hand_b": v(20, 27), "elbow_b": v(21, 24)}
	# 站在魟魚背上:身體打直,雙手抱在胸前
	var ride := {"head": v(24, 12), "neck": v(24, 18), "hip": v(24, 31), "hand_f": v(22, 24), "elbow_f": v(28, 25),
		"hand_b": v(27, 23), "elbow_b": v(20, 25), "foot_b": v(21, 46), "knee_b": v(22, 39), "foot_f": v(28, 46), "knee_f": v(27, 39)}
	return [
		# 普通攻擊:拳(attack1,通用的)、踢、另一隻手的拳、重拳接著指揮飛魚
		{"name": "attack2", "fps": 12, "loop": false, "frames": generic.attack3},
		{"name": "attack3", "fps": 12, "loop": false, "frames": generic.attack2},
		{"name": "attack4", "fps": 10, "loop": false, "frames": [
			pose(wind),
			pose(haymaker),
			pose(haymaker.merged({"hand_f": v(45, 20)}, true)),
			pose(point),
			pose(point.merged({"hand_f": v(40, 19)}, true)),
			pose(point),
		]},
		{"name": "ride", "fps": 3, "loop": true, "frames": [pose(ride), pose(ride.merged({"head": v(24, 13), "neck": v(24, 19)}, true))]},
	]


## 芙莉蓮專用的動作:魔法使的站姿(站直、法杖立在身前),普通攻擊與招式都是舉著法杖施法。
func _frieren_animations() -> Array:
	var generic := {}
	for animation: Dictionary in _animations():
		generic[animation.name] = animation
	# 站直:法杖立在身前,另一隻手垂在身側
	var upper := {"head": v(24, 12), "neck": v(24, 18), "hip": v(24, 31),
		"hand_f": v(31, 23), "elbow_f": v(30, 27), "hand_b": v(21, 30), "elbow_b": v(21, 25)}
	var stand := upper.merged({"foot_b": v(22, 46), "knee_b": v(22, 39), "foot_f": v(27, 46), "knee_f": v(27, 39)})
	var idle: Array = [pose(stand), pose(stand.merged({"head": v(24, 13), "neck": v(24, 19), "hand_f": v(31, 24), "elbow_f": v(30, 28)}, true)),
		pose(stand.merged({"head": v(24, 13), "neck": v(24, 19), "hand_f": v(31, 24), "elbow_f": v(30, 28), "hand_b": v(21, 31)}, true)), pose(stand)]
	var walk: Array = []
	for frame: Dictionary in generic.walk.frames:
		# 腳步照舊但跨得小一點,上半身換成拿法杖的樣子
		var step := frame.duplicate()
		for joint: String in ["foot_b", "knee_b", "foot_f", "knee_f"]:
			var at: Vector2i = step[joint]
			step[joint] = Vector2i(24 + int(round((at.x - 24) * 0.6)), at.y)
		walk.append(step.merged(upper, true))
	# 普通攻擊第一下:法杖往前一指,在杖尖前面畫出魔法陣
	var ready := stand.merged({"hand_f": v(29, 20), "elbow_f": v(27, 25)}, true)
	var point := stand.merged({"head": v(25, 12), "neck": v(25, 18), "hand_f": v(30, 21), "elbow_f": v(27, 24), "hand_b": v(20, 28), "elbow_b": v(20, 24)}, true)
	# 第二下:雙手握著法杖往前推,整個人往前壓,射出光束
	var brace := {"head": v(26, 13), "neck": v(25, 19), "hip": v(24, 31), "hand_f": v(30, 22), "elbow_f": v(26, 23),
		"hand_b": v(25, 24), "elbow_b": v(22, 26), "foot_b": v(17, 46), "knee_b": v(20, 39), "foot_f": v(29, 46), "knee_f": v(28, 39)}
	# 施法:法杖斜斜舉向前上方
	var chant := stand.merged({"hand_f": v(33, 16), "elbow_f": v(29, 21), "hand_b": v(19, 27), "elbow_b": v(20, 23)}, true)
	# 魔力解放:仰頭,法杖直直舉高,另一隻手張開
	var release := stand.merged({"head": v(24, 11), "neck": v(24, 18), "hand_f": v(30, 20), "elbow_f": v(30, 25),
		"hand_b": v(14, 24), "elbow_b": v(18, 23)}, true)
	# 飄在半空:腳尖垂下來,法杖高舉
	var hover := {"head": v(24, 12), "neck": v(24, 18), "hip": v(24, 31), "hand_f": v(31, 20), "elbow_f": v(31, 25),
		"hand_b": v(15, 22), "elbow_b": v(19, 22), "foot_b": v(22, 45), "knee_b": v(23, 39), "foot_f": v(26, 46), "knee_f": v(27, 40)}
	return [
		{"name": "idle", "fps": 4, "loop": true, "frames": idle},
		{"name": "walk", "fps": 10, "loop": true, "frames": walk},
		{"name": "guard", "fps": 8, "loop": false, "frames": [
			pose(stand.merged({"head": v(23, 14), "neck": v(23, 20), "hip": v(23, 32), "hand_f": v(31, 20), "elbow_f": v(30, 25), "hand_b": v(27, 24), "elbow_b": v(24, 27)}, true)),
		]},
		{"name": "attack1", "fps": 10, "loop": false, "frames": [pose(ready), pose(point), pose(point.merged({"hand_f": v(31, 21)}, true)), pose(point)]},
		{"name": "attack2", "fps": 10, "loop": false, "frames": [pose(point), pose(brace), pose(brace.merged({"hand_f": v(31, 22), "hand_b": v(26, 24)}, true)), pose(brace)]},
		{"name": "air_attack", "fps": 8, "loop": false, "frames": [
			pose({"head": v(23, 12), "neck": v(23, 18), "hip": v(24, 29), "foot_f": v(28, 40), "knee_f": v(29, 35), "foot_b": v(21, 41), "knee_b": v(20, 36),
				"hand_f": v(35, 27), "elbow_f": v(30, 23), "hand_b": v(17, 22), "elbow_b": null}),
		]},
		{"name": "cast", "fps": 8, "loop": false, "frames": [pose(ready), pose(chant), pose(chant.merged({"hand_f": v(34, 15)}, true))]},
		{"name": "special", "fps": 12, "loop": false, "frames": [pose(point), pose(brace), pose(brace), pose(point)]},
		{"name": "release", "fps": 8, "loop": false, "frames": [pose(chant), pose(release), pose(release.merged({"hand_f": v(30, 19)}, true))]},
		# 連續光束魔法:詠唱的姿勢、射出光束的姿勢(施法中會停在第一格)
		{"name": "chant", "fps": 4, "loop": true, "frames": [pose(chant), pose(chant.merged({"hand_f": v(34, 15)}, true))]},
		{"name": "beam", "fps": 8, "loop": true, "frames": [pose(brace), pose(brace.merged({"hand_f": v(31, 22), "hand_b": v(26, 24)}, true))]},
		{"name": "float", "fps": 3, "loop": true, "frames": [pose(hover), pose(hover.merged({"hand_f": v(31, 19), "hand_b": v(15, 21)}, true))]},
	]


## 成振宇三套圖共用的身體:站得直挺挺的,兩腳自然分開。
func _jinwoo_stand() -> Dictionary:
	return {"head": v(25, 12), "neck": v(24, 18), "hip": v(24, 31),
		"foot_b": v(21, 46), "knee_b": v(22, 39), "foot_f": v(28, 46), "knee_f": v(27, 39)}


## 成振宇跳在半空中的身體:雙腳縮起來。
func _jinwoo_air() -> Dictionary:
	return {"head": v(24, 11), "neck": v(24, 17), "hip": v(24, 29),
		"foot_b": v(20, 41), "knee_b": v(18, 35), "foot_f": v(29, 39), "knee_f": v(31, 33)}


## 通用動作 name 的每一格再加上 changes 裡對應的那一份(格數比 changes 多的話,後面的沿用最後一份)。
## 成振宇的武器在倒地、起身、被打飛這些姿勢要另外指定方向,才不會插進地面或伸出格子。
func _generic_with(name: String, changes: Array) -> Dictionary:
	for animation: Dictionary in _animations():
		if animation.name != name:
			continue
		var frames: Array = []
		for index in (animation.frames as Array).size():
			frames.append((animation.frames[index] as Dictionary).merged(changes[mini(index, changes.size() - 1)], true))
		return {"name": name, "fps": animation.fps, "loop": animation.loop, "frames": frames}
	return {}


## 成振宇的站立與走路:腳步照通用的走,上半身換成 upper(每套武器自己的拿法)。
func _jinwoo_idle_walk(upper: Dictionary) -> Array:
	var stand := _jinwoo_stand().merged(upper, true)
	var breathe := {"head": v(25, 13), "neck": v(24, 19)}
	var sunk := breathe.merged({"hand_f": (upper.hand_f as Vector2i) + Vector2i(0, 1), "hand_b": (upper.hand_b as Vector2i) + Vector2i(0, 1)})
	var walk: Array = []
	for animation: Dictionary in _animations():
		if animation.name != "walk":
			continue
		for frame: Dictionary in animation.frames:
			var step := stand.duplicate()
			for joint: String in ["foot_b", "knee_b", "foot_f", "knee_f"]:
				step[joint] = frame[joint]
			if (frame.head as Vector2i).y > 13:
				step.merge(breathe, true)
			walk.append(pose(step))
	return [
		{"name": "idle", "fps": 5, "loop": true, "frames": [pose(stand), pose(stand.merged(breathe, true)), pose(stand.merged(sunk, true)), pose(stand)]},
		{"name": "walk", "fps": 10, "loop": true, "frames": walk},
	]


## 成振宇(雙短刀)專用的動作:同名的取代通用動作,其餘的加在後面。
## 兩把刀一直拿在手上;姿勢裡的 "aim_f" / "aim_b" 是那隻手的刀尖朝哪裡(沒寫就順著前臂)。
func _jinwoo_animations() -> Array:
	var stand := _jinwoo_stand()
	var air := _jinwoo_air()
	# 雙手垂在身側,刀尖朝下、微微往外張
	var down_f := {"hand_f": v(30, 31), "elbow_f": v(28, 25), "aim_f": Vector2(0.6, 0.8)}
	var down_b := {"hand_b": v(19, 31), "elbow_b": v(21, 25), "aim_b": Vector2(-0.6, 0.8)}
	var relaxed := stand.merged(down_f).merged(down_b)
	# 第一段:前手舉高、往前劈下去的那一格
	var slash := {"head": v(27, 13), "neck": v(26, 19), "hand_f": v(37, 25), "elbow_f": null, "aim_f": Vector2(1.0, 0.25)}
	# 第二段:前踢踢到底,身體往後仰,前手的刀護在胸前、後手往後甩開
	var kick := {"head": v(20, 14), "neck": v(21, 20), "hip": v(23, 31), "foot_f": v(43, 26), "knee_f": v(33, 29),
		"hand_f": v(27, 25), "elbow_f": v(24, 27), "aim_f": Vector2(0.5, -0.85), "hand_b": v(14, 24), "elbow_b": null, "aim_b": Vector2(-0.9, 0.4)}
	# 第三段:兩把刀舉過頭頂、交叉著往下斬(兩把刀在身前疊成一個 X)
	var raised := {"hand_f": v(31, 12), "elbow_f": v(31, 18), "aim_f": Vector2(0.4, -0.9),
		"hand_b": v(21, 12), "elbow_b": v(20, 17), "aim_b": Vector2(-0.45, -0.9)}
	var crossed := {"head": v(28, 15), "neck": v(27, 21), "hip": v(25, 32), "knee_f": v(30, 40), "foot_b": v(17, 46), "knee_b": v(20, 40),
		"hand_f": v(35, 30), "elbow_f": null, "aim_f": Vector2(0.8, -0.6), "hand_b": v(35, 24), "elbow_b": null, "aim_b": Vector2(0.8, 0.6)}
	# 迴旋斬:壓低身體、兩腳前後跨開滑出去,雙手往兩邊張開;轉到一半的那一格手收在身前
	var slide := {"head": v(25, 15), "neck": v(24, 21), "hip": v(24, 33),
		"foot_b": v(14, 46), "knee_b": v(18, 41), "foot_f": v(34, 46), "knee_f": v(30, 40)}
	var spread := slide.merged({"hand_f": v(37, 23), "elbow_f": null, "aim_f": Vector2(1.0, 0.0), "hand_b": v(10, 23), "elbow_b": null, "aim_b": Vector2(-1.0, 0.0)})
	var tucked := {"head": v(24, 15), "neck": v(24, 21), "hip": v(24, 33),
		"foot_b": v(20, 46), "knee_b": v(20, 41), "foot_f": v(29, 46), "knee_f": v(29, 41),
		"hand_f": v(30, 27), "elbow_f": v(30, 23), "aim_f": Vector2(0.75, 0.65), "hand_b": v(19, 27), "elbow_b": v(18, 23), "aim_b": Vector2(-0.75, 0.65)}
	# 招式:雙刀收在腰後、整個人踏出去雙刀一起刺
	var lunge := {"head": v(29, 14), "neck": v(27, 20), "hip": v(25, 31), "foot_b": v(15, 46), "knee_b": v(19, 39),
		"hand_f": v(36, 21), "elbow_f": null, "aim_f": Vector2(1.0, -0.1), "hand_b": v(36, 26), "elbow_b": null, "aim_b": Vector2(1.0, 0.1)}
	var animations := _jinwoo_idle_walk(down_f.merged(down_b))
	animations.append_array([
		# 雙刀交叉護在面前
		{"name": "guard", "fps": 8, "loop": false, "frames": [
			pose(stand.merged({"head": v(24, 14), "neck": v(23, 20), "hip": v(23, 32),
				"hand_f": v(32, 17), "elbow_f": v(31, 24), "aim_f": Vector2(-0.45, -0.9),
				"hand_b": v(30, 21), "elbow_b": v(27, 26), "aim_b": Vector2(0.55, -0.85)}, true)),
		]},
		# 第一段:前手舉高、往前劈下去、收勢
		{"name": "attack1", "fps": 12, "loop": false, "frames": [
			pose(relaxed.merged({"hand_f": v(31, 11), "elbow_f": v(29, 17), "aim_f": Vector2(-0.3, -0.95)}, true)),
			pose(relaxed.merged(slash, true)),
			pose(relaxed.merged({"hand_f": v(34, 30), "elbow_f": v(30, 26), "aim_f": Vector2(0.75, 0.65)}, true)),
		]},
		# 第二段:往前踢一腳
		{"name": "attack2", "fps": 12, "loop": false, "frames": [
			pose(relaxed.merged({"hip": v(23, 31), "foot_f": v(27, 40), "knee_f": v(31, 34),
				"hand_f": v(29, 24), "elbow_f": v(25, 26), "aim_f": Vector2(0.5, -0.85)}, true)),
			pose(relaxed.merged(kick, true)),
			pose(relaxed.merged(kick, true).merged({"foot_f": v(43, 27), "knee_f": v(33, 30), "hand_b": v(14, 25)}, true)),
			pose(relaxed.merged({"foot_f": v(32, 42), "knee_f": v(31, 36), "hand_f": v(29, 26), "elbow_f": v(26, 26), "aim_f": Vector2(0.6, -0.8)}, true)),
		]},
		# 第三段:雙刀舉過頭頂(兩格)、交叉往下斬(第 2 格斬到)、斬到底、收勢
		{"name": "attack3", "fps": 12, "loop": false, "frames": [
			pose(stand.merged(raised, true)),
			pose(stand.merged(raised, true).merged({"head": v(24, 11), "neck": v(24, 17), "hip": v(24, 30),
				"hand_f": v(30, 12), "hand_b": v(20, 12)}, true)),
			pose(stand.merged(crossed, true)),
			pose(stand.merged(crossed, true).merged({"head": v(28, 16), "hand_f": v(34, 33), "aim_f": Vector2(0.85, -0.5),
				"hand_b": v(34, 27), "aim_b": Vector2(0.85, 0.5)}, true)),
			pose(relaxed.merged({"head": v(26, 13), "neck": v(25, 19), "hand_f": v(32, 29), "elbow_f": v(29, 25), "aim_f": Vector2(0.7, 0.7),
				"hand_b": v(26, 30), "elbow_b": v(23, 25), "aim_b": Vector2(0.5, 0.85)}, true)),
		]},
		# 第四段:蹲低、雙刀收在身前下方,由下往上挑(第 1 格挑到)、整個人挺直雙刀舉過頭頂、穩住
		{"name": "attack4", "fps": 12, "loop": false, "frames": [
			pose(stand.merged({"head": v(27, 17), "neck": v(26, 23), "hip": v(24, 33), "knee_f": v(30, 40), "knee_b": v(19, 40), "foot_b": v(16, 46),
				"hand_f": v(33, 34), "elbow_f": v(29, 30), "aim_f": Vector2(0.85, 0.5), "hand_b": v(29, 36), "elbow_b": v(24, 31), "aim_b": Vector2(0.85, 0.5)}, true)),
			pose(stand.merged({"head": v(27, 13), "neck": v(26, 19), "hand_f": v(37, 21), "elbow_f": null, "aim_f": Vector2(0.6, -0.8),
				"hand_b": v(35, 25), "elbow_b": null, "aim_b": Vector2(0.7, -0.7)}, true)),
			pose(stand.merged({"head": v(25, 11), "neck": v(25, 17), "hip": v(25, 30), "hand_f": v(34, 9), "elbow_f": v(33, 15), "aim_f": Vector2(0.2, -1.0),
				"hand_b": v(28, 9), "elbow_b": v(27, 15), "aim_b": Vector2(-0.15, -1.0)}, true)),
			pose(stand.merged({"head": v(25, 12), "neck": v(25, 18), "hand_f": v(33, 10), "elbow_f": v(32, 16), "aim_f": Vector2(0.25, -0.97),
				"hand_b": v(27, 10), "elbow_b": v(26, 16), "aim_b": Vector2(-0.2, -0.98)}, true)),
		]},
		# 空中攻擊:刀舉高、往斜下方劈、劈到底(停在最後一格)
		{"name": "air_attack", "fps": 12, "loop": false, "frames": [
			pose(air.merged({"hand_f": v(32, 11), "elbow_f": v(31, 17), "aim_f": Vector2(-0.2, -1.0),
				"hand_b": v(16, 22), "elbow_b": null, "aim_b": Vector2(-0.9, -0.3)}, true)),
			pose(air.merged({"head": v(26, 12), "neck": v(25, 18), "hand_f": v(36, 27), "elbow_f": null, "aim_f": Vector2(0.6, 0.8),
				"hand_b": v(15, 20), "elbow_b": null, "aim_b": Vector2(-0.9, -0.3)}, true)),
			pose(air.merged({"head": v(26, 12), "neck": v(25, 18), "hand_f": v(33, 32), "elbow_f": v(31, 26), "aim_f": Vector2(0.3, 0.95),
				"hand_b": v(15, 19), "elbow_b": null, "aim_b": Vector2(-0.9, -0.3)}, true)),
		]},
		# 迴旋斬(一邊滑行一邊轉,四格循環):面向前張開雙刀、轉成背對鏡頭、面向後張開雙刀、轉回來
		{"name": "spin", "fps": 14, "loop": true, "frames": [
			pose(spread),
			pose(tucked.merged({"back_head": true})),
			pose(spread.merged({"hand_f": v(37, 22), "hand_b": v(10, 24), "mirror": true}, true)),
			pose(tucked.merged({"head": v(25, 15), "aim_f": Vector2(0.75, -0.65), "aim_b": Vector2(-0.75, -0.65),
				"hand_f": v(30, 25), "hand_b": v(19, 25), "elbow_f": v(31, 27), "elbow_b": v(17, 27)}, true)),
		]},
		{"name": "special", "fps": 12, "loop": false, "frames": [
			pose(relaxed.merged({"hip": v(23, 31), "hand_f": v(21, 25), "elbow_f": v(25, 27), "aim_f": Vector2(-0.9, -0.4),
				"hand_b": v(19, 28), "elbow_b": v(22, 29), "aim_b": Vector2(-0.9, 0.15)}, true)),
			pose(stand.merged(lunge, true)),
			pose(stand.merged(lunge, true).merged({"hand_f": v(37, 21), "hand_b": v(37, 26)}, true)),
			pose(relaxed.merged({"hand_f": v(33, 25), "elbow_f": v(29, 26), "aim_f": Vector2(0.9, 0.4),
				"hand_b": v(30, 28), "elbow_b": v(25, 27), "aim_b": Vector2(0.9, 0.4)}, true)),
		]},
		# 施法:前手往前上方伸出去(刀尖朝上),另一隻手垂著
		{"name": "cast", "fps": 8, "loop": false, "frames": [
			pose(relaxed.merged({"hand_f": v(30, 19), "elbow_f": v(28, 24), "aim_f": Vector2(0.2, -1.0)}, true)),
			pose(relaxed.merged({"hand_f": v(36, 17), "elbow_f": v(30, 21), "aim_f": Vector2(0.2, -1.0)}, true)),
			pose(relaxed.merged({"hand_f": v(37, 16), "elbow_f": v(30, 20), "aim_f": Vector2(0.2, -1.0)}, true)),
		]},
		{"name": "burst", "fps": 8, "loop": false, "frames": [
			pose(stand.merged({"head": v(24, 11), "hand_b": v(11, 18), "hand_f": v(37, 18), "elbow_b": null, "elbow_f": null}, true)),
		]},
		# 倒地、起身、被打飛:刀貼著身體或地面
		_generic_with("down", [{"hand_f": v(24, 44), "aim_f": Vector2(1.0, 0.0), "hand_b": v(17, 44), "aim_b": Vector2(1.0, 0.0)}]),
		_generic_with("getup", [{"aim_f": Vector2(0.95, 0.3), "aim_b": Vector2(-0.95, 0.3)}, {}]),
		_generic_with("launched", [{"aim_b": Vector2(-0.5, 0.85)}]),
	])
	return animations


## 成振宇(長槍)專用的動作:同名的取代通用動作,其餘的加在後面。槍一直拿在近側的手上。
## 姿勢裡的 "aim_f" 是槍尖朝哪裡,"grip" 是手到槍尖留多長(槍在手裡前後滑);"spear_len" 見 _draw_spear。
func _jinwoo_spear_animations() -> Array:
	var stand := _jinwoo_stand()
	var air := _jinwoo_air()
	# 槍豎在身前,另一隻手垂在身側
	var carry := {"hand_f": v(32, 25), "elbow_f": v(29, 27), "aim_f": Vector2(0.08, -1.0), "grip": 20,
		"hand_b": v(20, 31), "elbow_b": v(21, 25)}
	var relaxed := stand.merged(carry)
	# 突刺:槍收到身後(起手)、整個人踏出去刺到底
	var draw_back := {"head": v(22, 13), "neck": v(22, 19), "hip": v(23, 31), "hand_f": v(21, 25), "elbow_f": v(17, 23),
		"aim_f": Vector2(1.0, 0.0), "grip": 16, "hand_b": v(31, 22), "elbow_b": v(27, 24)}
	var thrust := {"head": v(28, 14), "neck": v(27, 20), "hip": v(25, 31), "foot_b": v(15, 46), "knee_b": v(19, 39),
		"hand_f": v(37, 23), "elbow_f": null, "aim_f": Vector2(1.0, 0.0), "grip": 8, "hand_b": v(18, 26), "elbow_b": null}
	# 壓低身體的下段突刺
	var crouch := {"head": v(27, 17), "neck": v(26, 23), "hip": v(24, 33), "knee_f": v(30, 40), "knee_b": v(19, 40), "foot_b": v(16, 46)}
	var thrust_low := {"head": v(30, 18), "neck": v(28, 23), "hip": v(24, 33), "foot_b": v(13, 46), "knee_b": v(18, 41),
		"foot_f": v(31, 46), "knee_f": v(31, 40), "hand_f": v(37, 31), "elbow_f": null, "aim_f": Vector2(0.92, 0.38), "grip": 8,
		"hand_b": v(17, 27), "elbow_b": null}
	# 架槍:兩腳前後跨開、膝蓋微彎,雙手握槍斜斜橫在身前(槍尖朝前上方)
	var brace := {"head": v(25, 15), "neck": v(24, 21), "hip": v(23, 33),
		"foot_b": v(15, 46), "knee_b": v(18, 40), "foot_f": v(32, 46), "knee_f": v(30, 40),
		"hand_f": v(30, 24), "elbow_f": v(27, 28), "aim_f": Vector2(0.55, -0.83), "grip": 17, "hand_b": v(25, 31), "elbow_b": v(21, 28)}
	# 挑起:槍往上刺、高高舉著(槍尖上挑著東西)
	var hoist := {"head": v(24, 12), "neck": v(24, 18), "hand_f": v(31, 14), "elbow_f": v(31, 20), "aim_f": Vector2(0.28, -0.96), "grip": 11,
		"hand_b": v(28, 22), "elbow_b": v(26, 25)}
	# 砸下:槍尖砸在身前的地面,整個人往前彎
	var ground := {"head": v(30, 17), "neck": v(28, 22), "hip": v(24, 32), "foot_b": v(14, 46), "knee_b": v(18, 40),
		"foot_f": v(31, 46), "knee_f": v(30, 40), "hand_f": v(32, 29), "elbow_f": null, "aim_f": Vector2(0.66, 0.75), "grip": 22, "spear_len": 30,
		"hand_b": v(29, 28), "elbow_b": v(25, 28)}
	var animations := _jinwoo_idle_walk(carry)
	animations.append_array([
		# 槍豎在面前擋
		{"name": "guard", "fps": 8, "loop": false, "frames": [
			pose(stand.merged({"head": v(24, 14), "neck": v(23, 20), "hip": v(23, 32), "hand_f": v(31, 19), "elbow_f": v(31, 25),
				"aim_f": Vector2(0.05, -1.0), "grip": 14, "hand_b": v(30, 28), "elbow_b": v(25, 28)}, true)),
		]},
		# 第一段:中段突刺
		{"name": "attack1", "fps": 12, "loop": false, "frames": [
			pose(stand.merged(draw_back, true)),
			pose(stand.merged(thrust, true)),
			pose(stand.merged({"head": v(26, 13), "neck": v(25, 19), "hand_f": v(33, 24), "elbow_f": v(28, 25), "aim_f": Vector2(1.0, 0.0), "grip": 12,
				"hand_b": v(20, 28), "elbow_b": v(21, 24)}, true)),
		]},
		# 第二段:往前上方的上段突刺
		{"name": "attack2", "fps": 12, "loop": false, "frames": [
			pose(stand.merged(draw_back, true).merged({"hand_f": v(21, 23), "elbow_f": v(17, 22), "aim_f": Vector2(0.95, -0.3)}, true)),
			pose(stand.merged(thrust, true).merged({"head": v(28, 13), "neck": v(27, 19), "hand_f": v(36, 17), "aim_f": Vector2(0.92, -0.38), "grip": 9}, true)),
			pose(stand.merged({"head": v(26, 13), "neck": v(25, 19), "hand_f": v(32, 21), "elbow_f": v(28, 24), "aim_f": Vector2(0.95, -0.3), "grip": 13,
				"hand_b": v(20, 28), "elbow_b": v(21, 24)}, true)),
		]},
		# 第三段:蹲低的下段突刺
		{"name": "attack3", "fps": 12, "loop": false, "frames": [
			pose(stand.merged(crouch, true).merged({"hand_f": v(21, 28), "elbow_f": v(18, 25), "aim_f": Vector2(0.95, 0.3), "grip": 15,
				"hand_b": v(32, 26), "elbow_b": v(28, 28)}, true)),
			pose(stand.merged(thrust_low, true)),
			pose(stand.merged(crouch, true).merged({"hand_f": v(33, 30), "elbow_f": v(28, 29), "aim_f": Vector2(0.95, 0.3), "grip": 12,
				"hand_b": v(20, 30), "elbow_b": v(22, 27)}, true)),
		]},
		# 第四段:整把槍橫掃半圈。槍先甩到身後、槍尖朝鏡頭掃過來(那一格槍變短)、掃到正前方(第 2 格掃到)、掃過頭、收勢
		{"name": "attack4", "fps": 12, "loop": false, "frames": [
			pose(stand.merged({"head": v(23, 13), "neck": v(23, 19), "hand_f": v(17, 23), "elbow_f": v(21, 25),
				"aim_f": Vector2(-1.0, -0.2), "grip": 14, "hand_b": v(30, 23), "elbow_b": v(27, 25)}, true)),
			pose(stand.merged({"head": v(25, 13), "neck": v(24, 19), "hand_f": v(29, 26), "elbow_f": v(26, 25),
				"aim_f": Vector2(0.45, 0.9), "grip": 11, "spear_len": 17, "hand_b": v(22, 27), "elbow_b": v(21, 24)}, true)),
			pose(stand.merged(thrust, true).merged({"hand_f": v(36, 23), "aim_f": Vector2(1.0, -0.05), "grip": 9, "hand_b": v(16, 24)}, true)),
			pose(stand.merged(thrust, true).merged({"head": v(27, 13), "neck": v(26, 19), "hand_f": v(34, 19), "aim_f": Vector2(0.85, -0.52), "grip": 12,
				"hand_b": v(17, 26)}, true)),
			pose(stand.merged({"head": v(25, 13), "neck": v(24, 19), "hand_f": v(32, 22), "elbow_f": v(28, 25), "aim_f": Vector2(0.45, -0.9), "grip": 17,
				"hand_b": v(20, 29), "elbow_b": v(21, 25)}, true)),
		]},
		# 空中攻擊:槍尖朝下舉高、往斜下方戳、戳到底(停在最後一格)
		{"name": "air_attack", "fps": 12, "loop": false, "frames": [
			pose(air.merged({"hand_f": v(34, 14), "elbow_f": v(31, 19), "aim_f": Vector2(0.15, 1.0), "grip": 22,
				"hand_b": v(17, 21), "elbow_b": null}, true)),
			pose(air.merged({"head": v(25, 12), "neck": v(25, 18), "hand_f": v(36, 25), "elbow_f": null, "aim_f": Vector2(0.3, 0.95), "grip": 20,
				"hand_b": v(16, 19), "elbow_b": null}, true)),
			pose(air.merged({"head": v(25, 12), "neck": v(25, 18), "hand_f": v(36, 26), "elbow_f": null, "aim_f": Vector2(0.3, 0.95), "grip": 20,
				"hand_b": v(16, 18), "elbow_b": null}, true)),
		]},
		# 架槍(兩格循環)
		{"name": "stance", "fps": 4, "loop": true, "frames": [
			pose(brace),
			pose(brace.merged({"head": v(25, 16), "neck": v(24, 22), "hand_f": v(30, 25), "hand_b": v(25, 32)}, true)),
		]},
		# 挑起:蹲低槍尖朝前上方、往上刺、舉到最高、穩住(停在最後一格)
		{"name": "lift", "fps": 10, "loop": false, "frames": [
			pose(stand.merged(crouch, true).merged({"head": v(26, 16), "neck": v(25, 22), "hand_f": v(31, 31), "elbow_f": v(27, 29),
				"aim_f": Vector2(0.6, -0.8), "grip": 15, "hand_b": v(25, 33), "elbow_b": v(22, 29)}, true)),
			pose(stand.merged({"head": v(25, 13), "neck": v(24, 19), "hand_f": v(33, 21), "elbow_f": v(30, 25), "aim_f": Vector2(0.4, -0.92), "grip": 15,
				"hand_b": v(28, 28), "elbow_b": v(24, 27)}, true)),
			pose(stand.merged(hoist, true).merged({"head": v(24, 11), "neck": v(24, 17), "hip": v(24, 30), "hand_f": v(31, 13)}, true)),
			pose(stand.merged(hoist, true)),
		]},
		# 砸下:槍舉在頭頂、往前揮、槍尖砸到地面(第 2 格砸到)、壓住
		{"name": "slam", "fps": 12, "loop": false, "frames": [
			pose(stand.merged(hoist, true).merged({"aim_f": Vector2(-0.15, -1.0), "grip": 10}, true)),
			pose(stand.merged({"head": v(27, 13), "neck": v(26, 19), "hand_f": v(35, 17), "elbow_f": null, "aim_f": Vector2(0.75, -0.66), "grip": 12,
				"hand_b": v(30, 22), "elbow_b": v(27, 24)}, true)),
			pose(stand.merged(ground, true)),
			pose(stand.merged(ground, true).merged({"head": v(30, 18), "hand_f": v(32, 30)}, true)),
		]},
		# 招式:槍收到身後、整個人撲出去一槍刺到底
		{"name": "special", "fps": 12, "loop": false, "frames": [
			pose(stand.merged(draw_back, true).merged({"head": v(22, 14), "neck": v(22, 20), "hip": v(23, 32)}, true)),
			pose(stand.merged(thrust, true).merged({"head": v(31, 15), "neck": v(29, 21), "hip": v(25, 32), "foot_b": v(12, 46), "knee_b": v(18, 40),
				"foot_f": v(32, 46), "knee_f": v(31, 39), "hand_f": v(38, 24), "grip": 7}, true)),
			pose(stand.merged(thrust, true).merged({"head": v(31, 15), "neck": v(29, 21), "hip": v(25, 32), "foot_b": v(12, 46), "knee_b": v(18, 40),
				"foot_f": v(32, 46), "knee_f": v(31, 39), "hand_f": v(38, 25), "grip": 7}, true)),
			pose(stand.merged({"head": v(26, 13), "neck": v(25, 19), "hand_f": v(33, 24), "elbow_f": v(28, 25), "aim_f": Vector2(1.0, 0.0), "grip": 12,
				"hand_b": v(20, 28), "elbow_b": v(21, 24)}, true)),
		]},
		# 施法:槍豎在身旁,另一隻手往前伸出去
		{"name": "cast", "fps": 8, "loop": false, "frames": [
			pose(relaxed.merged({"hand_b": v(30, 21), "elbow_b": v(26, 24)}, true)),
			pose(relaxed.merged({"hand_b": v(38, 18), "elbow_b": null}, true)),
			pose(relaxed.merged({"hand_b": v(39, 17), "elbow_b": null}, true)),
		]},
		{"name": "burst", "fps": 8, "loop": false, "frames": [
			pose(stand.merged({"head": v(24, 11), "hand_b": v(11, 18), "hand_f": v(36, 19), "elbow_b": null, "elbow_f": null,
				"aim_f": Vector2(0.12, -1.0), "grip": 16}, true)),
		]},
		# 倒地:槍橫在身上
		_generic_with("down", [{"hand_f": v(24, 44), "aim_f": Vector2(1.0, 0.0), "grip": 20, "spear_len": 28}]),
	])
	return animations


## 成振宇(雙槍)專用的動作:同名的取代通用動作,其餘的加在後面。兩把槍一直拿在手上,槍口順著前臂的方向;
## 姿勢裡的 "aim_f" / "aim_b" 是那把槍另外指定的方向,"flash_f" / "flash_b" 是那把槍正在開火(槍口有火光)。
func _jinwoo_gun_animations() -> Array:
	var stand := _jinwoo_stand()
	var air := _jinwoo_air()
	# 雙手垂在身側,槍口朝下
	var down_f := {"hand_f": v(30, 30), "elbow_f": v(28, 25), "aim_f": Vector2(0.6, 0.8)}
	var down_b := {"hand_b": v(19, 30), "elbow_b": v(21, 25), "aim_b": Vector2(-0.2, 1.0)}
	var relaxed := stand.merged(down_f).merged(down_b)
	# 前手的槍平舉開火、後座力把槍口往上頂的那一格
	var aim := {"head": v(26, 12), "neck": v(25, 18), "hand_f": v(34, 20), "elbow_f": null, "aim_f": Vector2(1.0, 0.0)}
	var kick_up := {"head": v(25, 12), "neck": v(24, 18), "hand_f": v(33, 18), "elbow_f": v(29, 22), "aim_f": Vector2(0.9, -0.45)}
	# 後手的槍平舉開火;前手的槍收在胸前
	var aim_b := {"head": v(27, 13), "neck": v(26, 19), "hip": v(25, 31), "hand_b": v(34, 23), "elbow_b": null, "aim_b": Vector2(1.0, 0.0),
		"hand_f": v(27, 26), "elbow_f": v(23, 27), "aim_f": Vector2(0.85, -0.5)}
	# 跳在半空中、身體往後仰,兩把槍朝斜下方
	var lean := air.merged({"head": v(21, 12), "neck": v(21, 18), "hip": v(23, 29), "foot_b": v(16, 39), "knee_b": v(17, 33), "foot_f": v(24, 41), "knee_f": v(27, 35),
		"hand_f": v(31, 30), "elbow_f": null, "aim_f": Vector2(0.66, 0.75), "hand_b": v(34, 24), "elbow_b": null, "aim_b": Vector2(0.8, 0.6)}, true)
	# 轉身:手收在身前,槍口朝下
	var tucked := {"hand_f": v(28, 27), "elbow_f": v(30, 24), "aim_f": Vector2(0.3, 1.0), "hand_b": v(20, 27), "elbow_b": v(18, 24), "aim_b": Vector2(-0.3, 1.0)}
	# 往後跳在半空中:雙腳縮起來,雙手張開
	var hop := {"head": v(24, 10), "neck": v(24, 16), "hip": v(24, 27), "foot_b": v(19, 39), "knee_b": v(18, 33), "foot_f": v(28, 40), "knee_f": v(30, 34)}
	# 落地:兩腳跨開壓低,前手的槍指向前方
	var landed := {"head": v(25, 14), "neck": v(24, 20), "hip": v(23, 32), "foot_b": v(16, 46), "knee_b": v(19, 40), "knee_f": v(29, 40),
		"hand_f": v(34, 21), "elbow_f": null, "aim_f": Vector2(1.0, 0.0), "hand_b": v(18, 28), "elbow_b": v(19, 24), "aim_b": Vector2(-0.3, 1.0)}
	# 站著往後仰,兩把槍朝斜上方
	var skyward := stand.merged({"head": v(22, 12), "neck": v(23, 18), "hip": v(24, 31), "foot_b": v(18, 46), "knee_b": v(20, 39),
		"hand_f": v(34, 14), "elbow_f": null, "aim_f": Vector2(0.62, -0.78), "hand_b": v(30, 11), "elbow_b": null, "aim_b": Vector2(0.5, -0.87)}, true)
	var animations := _jinwoo_idle_walk(down_f.merged(down_b))
	animations.append_array([
		# 兩把槍交叉舉在面前擋
		{"name": "guard", "fps": 8, "loop": false, "frames": [
			pose(stand.merged({"head": v(24, 14), "neck": v(23, 20), "hip": v(23, 32),
				"hand_f": v(32, 18), "elbow_f": v(31, 25), "aim_f": Vector2(-0.3, -0.95),
				"hand_b": v(29, 21), "elbow_b": v(27, 26), "aim_b": Vector2(0.45, -0.9)}, true)),
		]},
		# 第一段:前手的槍往前開火(第 0 格開火)、後座力、放平
		{"name": "attack1", "fps": 12, "loop": false, "frames": [
			pose(relaxed.merged(aim, true).merged({"flash_f": true})),
			pose(relaxed.merged(kick_up, true)),
			pose(relaxed.merged(aim, true)),
		]},
		# 第二段:後手的槍往前開火(第 0 格開火)、後座力、放平
		{"name": "attack2", "fps": 12, "loop": false, "frames": [
			pose(relaxed.merged(aim_b, true).merged({"flash_b": true})),
			pose(relaxed.merged(aim_b, true).merged({"head": v(26, 13), "neck": v(25, 19), "hand_b": v(33, 21), "elbow_b": v(29, 24), "aim_b": Vector2(0.9, -0.45)}, true)),
			pose(relaxed.merged(aim_b, true)),
		]},
		# 第三段:一邊轉身一邊往後跳,落地時前手的槍指向前方開火(第 3 格開火),最後一格槍口指著前方
		{"name": "attack3", "fps": 12, "loop": false, "frames": [
			pose(stand.merged({"head": v(24, 15), "neck": v(24, 21), "hip": v(24, 33), "knee_f": v(29, 40), "knee_b": v(20, 40), "back_head": true}, true).merged(tucked)),
			pose(hop.merged({"hand_f": v(35, 21), "elbow_f": null, "hand_b": v(13, 22), "elbow_b": null, "mirror": true})),
			pose(hop.merged({"head": v(24, 11), "neck": v(24, 17), "hip": v(24, 28), "foot_b": v(20, 42), "knee_b": v(19, 36),
				"foot_f": v(28, 43), "knee_f": v(30, 37), "back_head": true}, true).merged(tucked)),
			pose(stand.merged(landed, true).merged({"flash_f": true})),
			pose(stand.merged(landed, true).merged({"head": v(25, 13), "neck": v(24, 19), "hip": v(23, 31), "hand_f": v(34, 20)}, true)),
		]},
		# 第四段(空中,三格循環):兩把槍朝斜下方輪流開火
		{"name": "attack4", "fps": 12, "loop": true, "frames": [
			pose(lean.merged({"flash_f": true})),
			pose(lean.merged({"hand_f": v(30, 28), "flash_b": true}, true)),
			pose(lean.merged({"hand_b": v(33, 22)}, true)),
		]},
		# 對空連射(武器連擊,兩格循環):身體往後仰,兩把槍朝斜上方輪流開火
		{"name": "volley", "fps": 12, "loop": true, "frames": [
			pose(skyward.merged({"flash_f": true})),
			pose(skyward.merged({"hand_f": v(33, 15), "hand_b": v(31, 10), "flash_b": true}, true)),
		]},
		# 空中攻擊:在半空中前手的槍往前開火(第 0 格開火)、後座力、放平(停在最後一格)
		{"name": "air_attack", "fps": 12, "loop": false, "frames": [
			pose(air.merged({"hand_f": v(34, 19), "elbow_f": null, "aim_f": Vector2(1.0, 0.0), "flash_f": true,
				"hand_b": v(19, 26), "elbow_b": v(18, 22), "aim_b": Vector2(-0.3, 1.0)}, true)),
			pose(air.merged({"hand_f": v(33, 17), "elbow_f": v(29, 21), "aim_f": Vector2(0.9, -0.45),
				"hand_b": v(19, 26), "elbow_b": v(18, 22), "aim_b": Vector2(-0.3, 1.0)}, true)),
			pose(air.merged({"hand_f": v(34, 19), "elbow_f": null, "aim_f": Vector2(1.0, 0.0),
				"hand_b": v(19, 26), "elbow_b": v(18, 22), "aim_b": Vector2(-0.3, 1.0)}, true)),
		]},
		# 招式:雙槍收在胸前、一起平舉開火(第 1 格開火)、後座力、放下
		{"name": "special", "fps": 12, "loop": false, "frames": [
			pose(relaxed.merged({"hand_f": v(29, 22), "elbow_f": v(27, 27), "aim_f": Vector2(0.3, -0.95),
				"hand_b": v(26, 23), "elbow_b": v(22, 27), "aim_b": Vector2(0.3, -0.95)}, true)),
			pose(relaxed.merged({"head": v(27, 13), "neck": v(26, 19), "hip": v(25, 31), "foot_b": v(17, 46), "knee_b": v(20, 39),
				"hand_f": v(34, 20), "elbow_f": null, "aim_f": Vector2(1.0, 0.0), "flash_f": true,
				"hand_b": v(33, 26), "elbow_b": null, "aim_b": Vector2(1.0, 0.0), "flash_b": true}, true)),
			pose(relaxed.merged({"head": v(26, 13), "neck": v(25, 19), "foot_b": v(17, 46), "knee_b": v(20, 39),
				"hand_f": v(33, 18), "elbow_f": v(29, 22), "aim_f": Vector2(0.9, -0.45),
				"hand_b": v(32, 24), "elbow_b": v(28, 26), "aim_b": Vector2(0.9, -0.45)}, true)),
			pose(relaxed.merged({"hand_f": v(33, 24), "elbow_f": v(28, 25), "aim_f": Vector2(0.95, 0.3),
				"hand_b": v(30, 27), "elbow_b": v(25, 27), "aim_b": Vector2(0.95, 0.3)}, true)),
		]},
		# 施法:前手往前上方伸出去(槍口朝上),另一隻手垂著
		{"name": "cast", "fps": 8, "loop": false, "frames": [
			pose(relaxed.merged({"hand_f": v(30, 19), "elbow_f": v(28, 24), "aim_f": Vector2(0.3, -0.95)}, true)),
			pose(relaxed.merged({"hand_f": v(36, 17), "elbow_f": v(30, 21), "aim_f": Vector2(0.3, -0.95)}, true)),
			pose(relaxed.merged({"hand_f": v(37, 16), "elbow_f": v(30, 20), "aim_f": Vector2(0.3, -0.95)}, true)),
		]},
		{"name": "burst", "fps": 8, "loop": false, "frames": [
			pose(stand.merged({"head": v(24, 11), "hand_b": v(11, 18), "hand_f": v(37, 18), "elbow_b": null, "elbow_f": null}, true)),
		]},
		# 倒地、起身:槍貼著身體或地面
		_generic_with("down", [{"hand_f": v(24, 43), "aim_f": Vector2(1.0, 0.0), "hand_b": v(17, 43), "aim_b": Vector2(1.0, 0.0)}]),
		_generic_with("getup", [{"aim_f": Vector2(0.95, 0.3), "hand_b": v(20, 39), "aim_b": Vector2(0.9, 0.45)}, {}]),
	])
	return animations


## 壓低身體、雙手垂在身前的站姿(尾獸爆走):把通用的站立與走路換成這個上半身,腳的動作照舊。
func _hunch(animations: Array) -> void:
	var upper := {"head": v(29, 17), "neck": v(27, 22), "hip": v(23, 32),
		"hand_f": v(36, 33), "elbow_f": v(31, 28), "hand_b": v(31, 35), "elbow_b": v(26, 29)}
	for index in animations.size():
		var animation: Dictionary = animations[index]
		if animation.name != "idle" and animation.name != "walk":
			continue
		var frames: Array = []
		for number in (animation.frames as Array).size():
			var frame: Dictionary = (animation.frames[number] as Dictionary).merged(upper, true)
			if number % 2 == 1:
				# 喘氣:肩膀與手跟著起伏
				frame["head"] = v(29, 18)
				frame["hand_f"] = v(36, 34)
				frame["hand_b"] = v(31, 36)
			frames.append(frame)
		animations[index] = {"name": animation.name, "fps": animation.fps, "loop": animation.loop, "frames": frames}


## 這個角色實際要畫的動作:通用動作,加上(或換成)角色自己的。
func _animations_for(style: Dictionary) -> Array:
	var animations := _animations()
	var extras: Array = []
	match style.get("moves", ""):
		"gojo": extras = _gojo_animations()
		"minato": extras = _minato_animations()
		"sasuke": extras = _sasuke_animations()
		"gojo_shibuya": extras = _gojo_shibuya_animations()
		"kaneki": extras = _kaneki_animations()
		"kakashi": extras = _kakashi_animations()
		"naruto": extras = _naruto_animations()
		"yuta": extras = _yuta_animations()
		"geto": extras = _geto_animations()
		"geto_young": extras = _geto_young_animations()
		"frieren": extras = _frieren_animations()
		"jinwoo": extras = _jinwoo_animations()
		"jinwoo_spear": extras = _jinwoo_spear_animations()
		"jinwoo_gun": extras = _jinwoo_gun_animations()
	for extra: Dictionary in extras:
		var replaced := false
		for index in animations.size():
			if animations[index].name == extra.name:
				animations[index] = extra
				replaced = true
		if not replaced:
			animations.append(extra)
	if style.get("hunched", false):
		_hunch(animations)
	return animations


func _generate(style: Dictionary) -> void:
	_style = style
	var animations := _animations_for(style)
	var columns := 0
	for animation: Dictionary in animations:
		columns = maxi(columns, animation.frames.size())
	_image = Image.create(CELL.x * columns, CELL.y * animations.size(), false, Image.FORMAT_RGBA8)

	var sheet_animations := {}
	for row in animations.size():
		var animation: Dictionary = animations[row]
		var rects: Array = []
		for column in animation.frames.size():
			_origin = Vector2i(column * CELL.x, row * CELL.y)
			_draw_figure(animation.frames[column])
			if animation.frames[column].get("mirror", false):
				_mirror_cell()  # 整格左右翻過來:轉身面向後面的那一格
			_draw_outline()
			if style.has("cloak"):
				# 查克拉外衣:頭上兩隻狐耳,整個人外面再包一圈紅色與一圈半透明的橘色
				_draw_fox_ears(animation.frames[column].head, style.cloak)
				_draw_outline(style.cloak)
				_draw_outline(style.cloak_glow)
			rects.append([_origin.x, _origin.y, CELL.x, CELL.y])
		sheet_animations[animation.name] = {"fps": animation.fps, "loop": animation.loop, "frames": rects}

	var dir := "res://assets/characters/%s" % style.id
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_image.save_png(ProjectSettings.globalize_path(dir.path_join("sheet.png")))
	var data := {"scale": 3.0, "foot_offset": 1, "animations": sheet_animations}
	var file := FileAccess.open(dir.path_join("sheet.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	print("generated %s: %dx%d, %d animations" % [dir, _image.get_width(), _image.get_height(), animations.size()])


# ---------- 繪圖 ----------

## 這個角色的膚色(咒靈這類不是人的角色會指定自己的)。
func _skin() -> Color:
	return _style.get("skin", SKIN)


## 寶箱怪:不照人形畫。箱子的位置跟著腰走(跳起來、被打飛都跟著動);鉸鏈在背後,
## 前手伸得越出去蓋子掀得越開;身體打橫(被打飛、倒地)的時候蓋子整個掀開。
func _draw_chest(p: Dictionary) -> void:
	var wood: Color = _style.top
	var dark: Color = _style.pants
	var gold := Color(0.92, 0.76, 0.3)
	var inside := Color(0.3, 0.05, 0.1)
	var tooth := Color(0.97, 0.96, 0.9)
	var tongue := Color(0.92, 0.38, 0.48)
	var open := clampf(float(p.hand_f.x - 32) / 8.0, 0.0, 1.0)
	if absi(p.neck.y - p.hip.y) < 6:
		open = 1.0
	var gap := 1 + roundi(open * 8.0)
	var width := 28
	var body := 13
	var lid := 8
	var left: int = clampi(p.hip.x - 14, 2, CELL.x - width - 4)
	# 走路時抬起腳的那幾格,箱子跟著往上蹦一下
	var hop: int = clampi((CELL.y - 2) * 2 - p.foot_b.y - p.foot_f.y, 0, 6) / 2
	var bottom: int = mini(p.hip.y + 15, CELL.y - 2) - hop
	var body_top := bottom - body + 1
	# 箱身:木板、底下一道陰影、兩側與箱口的金色包邊、正面一個鎖頭
	_fill(Vector2i(left, body_top), Vector2i(width, body), wood)
	_fill(Vector2i(left + 2, body_top + 6), Vector2i(width - 4, 1), dark)
	_fill(Vector2i(left, bottom - 1), Vector2i(width, 2), dark)
	_fill(Vector2i(left, body_top), Vector2i(2, body), gold)
	_fill(Vector2i(left + width - 2, body_top), Vector2i(2, body), gold)
	_fill(Vector2i(left, body_top), Vector2i(width, 1), gold)
	_fill(Vector2i(left + width / 2 - 2, body_top + 2), Vector2i(4, 4), gold)
	_fill(Vector2i(left + width / 2 - 1, body_top + 3), Vector2i(2, 2), dark)
	# 蓋子:靠背後(左邊)的鉸鏈往上掀,越前面抬得越高;蓋子和箱身之間是嘴
	for column in width:
		var x := left + column
		var lift := roundi(gap * float(column) / float(width - 1))
		var lid_bottom := body_top - lift - 1
		var rounded := 1 if column < 2 or column >= width - 2 else 0
		for row in range(rounded, lid):
			var color := wood.lightened(0.12)
			if row == lid - 1 or column < 2 or column >= width - 2:
				color = gold
			elif row == rounded:
				color = wood.lightened(0.28)
			elif row == 4:
				color = dark
			_plot(Vector2i(x, lid_bottom - (lid - 1 - row)), color)
		for row in lift:
			_plot(Vector2i(x, body_top - 1 - row), inside)
		if lift >= 3:
			if column % 4 == 1:
				_plot(Vector2i(x, body_top - lift), tooth)
				_plot(Vector2i(x, body_top - lift + 1), tooth)
			elif column % 4 == 3:
				_plot(Vector2i(x, body_top - 1), tooth)
				_plot(Vector2i(x, body_top - 2), tooth)
	# 舌頭:嘴張得夠大才伸出來,垂在箱子前面
	if gap >= 5:
		var root := Vector2i(left + width - 9, body_top - 2)
		_draw_line(root, Vector2i(left + width + 1, body_top - 1), tongue, 2)
		_draw_line(Vector2i(left + width + 1, body_top - 1), Vector2i(left + width + 2, body_top + 3), tongue, 2)


func _draw_figure(p: Dictionary) -> void:
	if _style.get("chest", false):
		_draw_chest(p)
		return
	_pose = p
	var shoulder: Vector2i = p.neck + Vector2i(0, 2)
	var sleeve: Color = _style.sleeve
	var pants: Color = _style.pants

	# 遠側的手腳先畫,顏色較暗
	_draw_limb(shoulder, p.get("elbow_b"), p.hand_b, sleeve.darkened(1.0 - BACK_SHADE), 3)
	if _style.has("jacket_top"):
		_draw_upper_arm(shoulder, p.get("elbow_b"), p.hand_b, (_style.jacket_top as Color).darkened(1.0 - BACK_SHADE))
	if not p.get("pocket_b", false):  # 插在口袋裡的手不畫手掌
		_fill(p.hand_b + Vector2i(-1, -1), Vector2i(3, 3), _skin().darkened(1.0 - BACK_SHADE))
	if _style.has("pox"):
		_draw_pox(shoulder, p.get("elbow_b"), p.hand_b, (_style.pox as Color).darkened(1.0 - BACK_SHADE))
	if _style.get("hag_hair", false) or _style.get("long_hair", false):
		_draw_long_hair(shoulder, p.hip, _style.hair)
	_draw_limb(p.hip + Vector2i(-1, 0), p.get("knee_b"), p.foot_b, pants.darkened(1.0 - BACK_SHADE), 3)
	_fill(p.foot_b + Vector2i(-1, -1), Vector2i(4, 2), _foot_color().darkened(1.0 - BACK_SHADE) if _style.get("barefoot", false) else SHOE)
	if _style.get("sandals", false):
		_fill(p.foot_b + Vector2i(2, -1), Vector2i(1, 2), _skin().darkened(1.0 - BACK_SHADE))
	if _style.has("boots"):
		_draw_boot(p.hip, p.get("knee_b"), p.foot_b, (_style.boots as Color).darkened(1.0 - BACK_SHADE))

	# 軀幹:背側一條陰影、胸前一條受光,看起來才有厚度
	var top: Color = _style.top
	if _style.has("coat_hem"):
		_draw_coat_tail(shoulder, p.hip, top, _style.coat_hem)
	if _style.has("long_coat"):
		_draw_long_coat_tail(shoulder, p.hip, top, _style.long_coat)
	var sheathed: bool = _style.get("sheathed", false)
	var blade_in_hand: bool = _style.get("sword", false) and p.get("blade", not (sheathed or _style.get("holstered", false)))
	if _style.get("sword", false) and p.get("blade_b", _style.get("dual", false)):
		# 遠側的手也拿著一把(先畫,會被身體擋住一部分)
		_draw_sword(p.get("elbow_b", shoulder), p.hand_b, "b")
		_fill(p.hand_b + Vector2i(-1, -1), Vector2i(3, 3), _skin().darkened(1.0 - BACK_SHADE))
	if sheathed:
		_draw_scabbard(shoulder, p.hip, not blade_in_hand)
	_draw_line(shoulder, p.hip, top, 6)
	_draw_line(shoulder + Vector2i(-3, 1), p.hip + Vector2i(-3, -1), top.darkened(0.3), 1)
	if _style.has("vest"):
		# 敞開的外袍底下露出的背心
		_draw_line(shoulder + Vector2i(1, 1), p.hip + Vector2i(1, -3), _style.vest, 2)
	else:
		_draw_line(shoulder + Vector2i(2, 1), p.hip + Vector2i(2, -3), top.lightened(0.16), 1)
	if _style.has("kesa"):
		# 袈裟:從近側的肩膀斜披到另一側的腰
		_draw_line(shoulder + Vector2i(2, 0), p.hip + Vector2i(-2, -3), _style.kesa, 2)
		_plot(shoulder + Vector2i(3, 1), (_style.kesa as Color).lightened(0.25))
	var sash: Color = _style.sash
	if sash.a > 0.0:
		_fill(p.hip + Vector2i(-3, -3), Vector2i(7, 2), sash)
	else:
		# 腰帶
		_fill(p.hip + Vector2i(-3, -2), Vector2i(7, 1), pants.darkened(0.35))
	if _style.has("yoke"):
		# 外套的肩膀是另一個顏色
		_fill(shoulder + Vector2i(-3, -1), Vector2i(6, 3), _style.yoke)
	if _style.has("jacket_top"):
		# 兩色的外套:肩膀到上胸是另一個顏色,正面一條同色的拉鍊一路到下襬,領子也是同一個顏色
		var dark: Color = _style.jacket_top
		var chest := Vector2i(Vector2(shoulder).lerp(Vector2(p.hip), 0.2).round())
		_draw_line(shoulder, chest, dark, 6)
		_draw_line(shoulder + Vector2i(2, 1), chest + Vector2i(2, 0), dark.lightened(0.14), 1)
		_draw_line(chest + Vector2i(1, 0), p.hip + Vector2i(1, -3), dark, 1)
		_fill(p.hip + Vector2i(-3, -2), Vector2i(7, 1), dark)
	if _style.has("shoulder_toad"):
		# 仙人模式:蹲在後肩上的小蛤蟆(一團綠色、兩顆凸出來的眼睛)
		var toad: Color = _style.shoulder_toad
		_fill(shoulder + Vector2i(-5, -4), Vector2i(4, 3), toad)
		_fill(shoulder + Vector2i(-5, -5), Vector2i(1, 1), toad.lightened(0.5))
		_fill(shoulder + Vector2i(-2, -5), Vector2i(1, 1), toad.lightened(0.5))
		_fill(shoulder + Vector2i(-5, -2), Vector2i(4, 1), toad.darkened(0.3))
	_fill(p.neck + Vector2i(-1, -1), Vector2i(3, 2), _skin())
	if _style.has("jacket_top"):
		_fill(p.neck + Vector2i(-2, 0), Vector2i(5, 1), _style.jacket_top)
	if _style.has("trim"):
		# 滾金邊的短外套:領口一圈金色、正面一條金色的門襟上兩顆深色的釦子、下襬一道金邊,底下是深色的腰帶
		var gold: Color = _style.trim
		var dark := Color(0.2, 0.2, 0.24)
		_fill(p.neck + Vector2i(-2, 1), Vector2i(5, 1), gold)
		var placket_from := Vector2(shoulder + Vector2i(2, 2))
		var placket_to := Vector2(p.hip + Vector2i(2, -5))
		_draw_line(Vector2i(placket_from), Vector2i(placket_to), gold, 1)
		_plot(Vector2i(placket_from.lerp(placket_to, 0.3).round()), dark)
		_plot(Vector2i(placket_from.lerp(placket_to, 0.75).round()), dark)
		_fill(p.hip + Vector2i(-3, -4), Vector2i(7, 1), gold)
		_fill(p.hip + Vector2i(-3, -3), Vector2i(7, 2), dark)
		_plot(p.hip + Vector2i(1, -3), Color(0.62, 0.62, 0.66))
	if _style.get("collar", false):
		# 制服的高領,遮住脖子的下半截
		_fill(p.neck + Vector2i(-2, 0), Vector2i(5, 1), top.lightened(0.12))
	if _style.has("long_coat"):
		# 大衣立起來的高領:包住後頸與脖子兩側,只在正面露出一點脖子;領口一點紫色的滾邊
		_fill(p.neck + Vector2i(-3, -1), Vector2i(4, 2), top.lightened(0.1))
		_fill(p.neck + Vector2i(-2, 1), Vector2i(5, 1), top.lightened(0.1))
		_plot(p.neck + Vector2i(1, 0), _style.long_coat)
	_unmasked = p.get("unmasked", false)
	if _unmasked and _style.blindfold:
		# 拉下來的眼罩掛在脖子上
		_fill(p.neck + Vector2i(-2, -1), Vector2i(5, 1), Color(0.08, 0.08, 0.11))
	if _style.has("hood"):
		# 制服的連帽:披在肩膀與後頸
		_fill(p.neck + Vector2i(-5, 0), Vector2i(9, 3), _style.hood)
		_fill(p.neck + Vector2i(-6, -2), Vector2i(3, 4), _style.hood)

	if _style.get("band_tails", false):
		# 護額的兩條長帶子:從後腦順著軀幹的方向往後垂(倒地時跟著攤開),一長一短
		var down := Vector2(p.hip - shoulder)
		down = down.normalized() if down.length() > 0.5 else Vector2.DOWN
		var back := Vector2(-down.y, down.x)
		var cloth: Color = _style.headband
		var knot: Vector2i = p.head + Vector2i((back * 5.0 - down * 3.0).round())
		_draw_line(knot, knot + Vector2i((back * 2.0 + down * 8.0).round()), cloth, 1)
		_draw_line(knot + Vector2i((back * 1.0).round()), knot + Vector2i((back * 6.0 + down * 3.0).round()), cloth, 1)
	_draw_head(p.head)
	if p.get("back_head", false):
		_draw_back_of_head(p.head)
	if _style.get("twin_tails", false):
		# 雙馬尾:從頭頂後側一路垂到腰,方向跟著軀幹(倒地時跟著攤開);髮根在頭頂鼓起一小團。
		# 另一側的馬尾只從後面露出一道比較暗的邊
		var along := Vector2(p.hip - shoulder)
		along = along.normalized() if along.length() > 0.5 else Vector2.DOWN
		var behind := Vector2(-along.y, along.x)
		var hair: Color = _style.hair
		var root: Vector2i = p.head + Vector2i((behind * 5.0 - along * 3.0).round())
		var tip: Vector2i = p.head + Vector2i((behind * 6.0 + along * 15.0).round())
		_draw_line(root + Vector2i((behind * 2.0 + along * 2.0).round()), tip + Vector2i((behind * 2.0 - along * 1.0).round()), hair.darkened(0.2), 1)
		_draw_line(root, tip, hair, 3)
		_draw_line(root + Vector2i((behind * 1.0 + along * 2.0).round()), tip + Vector2i((behind * 1.0).round()), hair.darkened(0.1), 1)
		_fill(p.head + Vector2i((behind * 4.0 - along * 6.0).round()) + Vector2i(-1, 0), Vector2i(3, 2), hair)
		_plot(tip + Vector2i((along * 2.0).round()), hair)
	if _style.get("elf_ears", false):
		# 精靈的尖耳朵:從臉頰旁往後伸出去,蓋在頭髮上;耳垂掛著一顆金色的耳環
		var ear := _skin().darkened(0.07)
		for point: Vector2i in [Vector2i(-1, 0), Vector2i(-2, 0), Vector2i(-3, 0), Vector2i(-2, -1), Vector2i(-3, -1), Vector2i(-4, -1), Vector2i(-5, -1),
				Vector2i(-5, -2), Vector2i(-6, -2), Vector2i(-7, -2), Vector2i(-7, -3)]:
			_plot(p.head + point, ear)
		_plot(p.head + Vector2i(-2, 1), _skin().darkened(0.2))
		_plot(p.head + Vector2i(-4, 0), _skin().darkened(0.2))
		_plot(p.head + Vector2i(-1, 2), Color(0.9, 0.74, 0.3))

	# 近側的手腳
	_draw_limb(p.hip + Vector2i(1, 0), p.get("knee_f"), p.foot_f, pants, 3)
	_fill(p.foot_f + Vector2i(-1, -1), Vector2i(4, 2), _foot_color())
	_plot(p.foot_f + Vector2i(1, -1), _foot_color().lightened(0.3))  # 鞋尖的反光
	if _style.get("sandals", false):
		# 露趾的涼鞋:鞋尖露出腳趾,腳踝纏著一圈繃帶
		_fill(p.foot_f + Vector2i(2, -1), Vector2i(1, 2), _skin())
		_plot(p.foot_f + Vector2i(1, -1), _foot_color())
	if _style.get("holster", false):
		# 大腿上的繃帶與忍具包
		var thigh_to: Vector2i = p.get("knee_f", p.foot_f)
		var thigh := Vector2i(Vector2(p.hip + Vector2i(1, 0)).lerp(Vector2(thigh_to), 0.55 if p.has("knee_f") else 0.3).round())
		_fill(thigh + Vector2i(-1, -1), Vector2i(3, 2), Color(0.93, 0.92, 0.88))
		_fill(thigh + Vector2i(-1, 1), Vector2i(2, 2), Color(0.16, 0.16, 0.2))
	if _style.has("boots"):
		_draw_boot(p.hip, p.get("knee_f"), p.foot_f, _style.boots)
	if _style.has("robe"):
		_draw_robe(p, _style.robe)
	if _style.has("skirt"):
		_draw_skirt(p, _style.skirt, _style.get("trim", (_style.skirt as Color).darkened(0.3)))
	if _style.has("long_coat"):
		_draw_long_coat(p, _style.top, _style.long_coat)
	_draw_limb(shoulder, p.get("elbow_f"), p.hand_f, sleeve, 3)
	# 近側手臂下緣的陰影
	_draw_limb(shoulder + Vector2i(0, 1), _below(p.get("elbow_f")), p.hand_f + Vector2i(0, 1), sleeve.darkened(0.22), 1)
	if _style.has("jacket_top"):
		_draw_upper_arm(shoulder, p.get("elbow_f"), p.hand_f, _style.jacket_top)
	if _style.has("trim"):
		# 袖口的金邊
		var arm_from: Vector2i = p.get("elbow_f", shoulder)
		var cuff := Vector2i(Vector2(arm_from).lerp(Vector2(p.hand_f), 0.62).round())
		_fill(cuff + Vector2i(-1, -1), Vector2i(2, 3), _style.trim)
	if blade_in_hand:
		_draw_sword(p.get("elbow_f", shoulder), p.hand_f)
	if not p.get("pocket_f", false):
		_fill(p.hand_f + Vector2i(-1, -1), Vector2i(3, 3), _skin())
	if _style.has("pox"):
		_draw_pox(shoulder, p.get("elbow_f"), p.hand_f, _style.pox)
		# 又長又尖的指甲,順著前臂的方向伸出去
		var reach := Vector2(p.hand_f - (p.get("elbow_f", shoulder) as Vector2i))
		reach = reach.normalized() if reach.length() > 0.5 else Vector2.RIGHT
		for nail: Vector2 in [reach * 2.0, reach * 3.0, reach * 2.0 + reach.orthogonal() * 1.4]:
			_plot(p.hand_f + Vector2i(nail.round()), _style.get("tusks", Color.WHITE))


## 腳的顏色:穿鞋的是鞋子的顏色,打赤腳的是膚色。
func _foot_color() -> Color:
	return _skin().darkened(0.12) if _style.get("barefoot", false) else SHOE


## 垂到腰的亂髮:從後頸順著軀幹的方向披在背後(倒地時跟著攤開,不會插進地面),髮尾參差不齊。
func _draw_long_hair(shoulder: Vector2i, hip: Vector2i, hair: Color) -> void:
	var along := Vector2(hip - shoulder)
	if along.length() < 0.5:
		along = Vector2.DOWN
	along = along.normalized()
	var behind := Vector2(-along.y, along.x)  # 站著的時候是往背後(左)
	var from := shoulder + Vector2i((behind * 3.0 - along * 3.0).round())
	var to := shoulder + Vector2i((behind * 5.0 + along * 9.0).round())
	_draw_line(from, to, hair, 3)
	_draw_line(shoulder + Vector2i((behind * 1.0 - along * 2.0).round()), shoulder + Vector2i((behind * 2.0 + along * 5.0).round()), hair, 2)
	for tip: Vector2 in [along * 2.0 + behind * 1.0, along * 3.0 + behind * 2.0, along * 2.0 - behind * 1.0]:
		_plot(to + Vector2i(tip.round()), hair)


## 破爛的長袍下襬:從腰蓋到兩邊的膝蓋,底下露出小腿;下緣缺了幾塊。
func _draw_robe(p: Dictionary, robe: Color) -> void:
	for side: String in ["b", "f"]:
		var foot: Vector2i = p["foot_" + side]
		var knee: Variant = p.get("knee_" + side)
		var end: Vector2i = knee if knee != null else Vector2i(((Vector2(p.hip) + Vector2(foot)) / 2.0).round())
		var color := robe.darkened(0.28) if side == "b" else robe
		_draw_line(p.hip, end, color, 5)
		var down := Vector2(end - p.hip)
		down = down.normalized() if down.length() > 0.5 else Vector2.DOWN
		var across := Vector2(-down.y, down.x)
		for tatter: Vector2 in [down * 3.0 + across * 2.0, down * 3.0 - across * 1.0, down * 4.0 + across * 2.0]:
			_plot(end + Vector2i(tatter.round()), color)
	# 腰上繫著的繩子
	_fill(p.hip + Vector2i(-3, -3), Vector2i(7, 1), robe.darkened(0.5))


## 靴子:蓋住小腿的下半截與腳掌,靴口一道比較亮的邊。
func _draw_boot(hip: Vector2i, knee: Variant, foot: Vector2i, color: Color) -> void:
	var top: Vector2i = knee if knee != null else Vector2i(((Vector2(hip) + Vector2(foot)) / 2.0).round())
	var cuff := Vector2i(Vector2(top).lerp(Vector2(foot), 0.5).round())
	_draw_line(cuff, foot + Vector2i(0, -1), color, 3)
	_fill(foot + Vector2i(-1, -1), Vector2i(4, 2), color.darkened(0.15))
	_fill(cuff + Vector2i(-1, -1), Vector2i(3, 1), color.lightened(0.18))


## 短裙:從腰蓋到兩邊大腿的一半多,下襬一道滾邊。
func _draw_skirt(p: Dictionary, cloth: Color, hem: Color) -> void:
	for side: String in ["b", "f"]:
		var foot: Vector2i = p["foot_" + side]
		var knee: Variant = p.get("knee_" + side)
		var thigh: Vector2i = knee if knee != null else Vector2i(((Vector2(p.hip) + Vector2(foot)) / 2.0).round())
		var end := Vector2i(Vector2(p.hip).lerp(Vector2(thigh), 0.5).round())
		var shade := 0.2 if side == "b" else 0.0
		_draw_line(p.hip, end, cloth.darkened(shade), 5)
		var down := Vector2(end - p.hip)
		down = down.normalized() if down.length() > 0.5 else Vector2.DOWN
		var across := Vector2(-down.y, down.x)
		_draw_line(end + Vector2i((down * 2.0 - across * 2.0).round()), end + Vector2i((down * 2.0 + across * 2.0).round()), hem.darkened(shade), 1)
	_fill(p.hip + Vector2i(-2, -1), Vector2i(5, 2), cloth)


## 手臂上的膿疱:上臂一顆、前臂兩顆。
func _draw_pox(shoulder: Vector2i, elbow: Variant, hand: Vector2i, color: Color) -> void:
	var joint: Vector2i = elbow if elbow != null else Vector2i(((Vector2(shoulder) + Vector2(hand)) / 2.0).round())
	_plot(Vector2i(((Vector2(shoulder) + Vector2(joint)) / 2.0).round()) + Vector2i(0, -1), color)
	_plot(Vector2i(Vector2(joint).lerp(Vector2(hand), 0.35).round()), color)
	_plot(Vector2i(Vector2(joint).lerp(Vector2(hand), 0.7).round()) + Vector2i(0, 1), color.lightened(0.25))


## 橫插在腰後的劍鞘:從腰帶往背後斜斜伸出去。with_sword 為 true 時劍還在鞘裡,腰前露出劍柄。
## 方向跟著軀幹走(和長袍下襬一樣),倒地時不會插進地面。
func _draw_scabbard(shoulder: Vector2i, hip: Vector2i, with_sword: bool) -> void:
	var along := Vector2(hip - shoulder)
	if along.length() < 0.5:
		along = Vector2.DOWN
	along = along.normalized()
	var behind := Vector2(-along.y, along.x)  # 站著的時候是往背後(左)
	var scabbard := Color(0.14, 0.13, 0.22)
	_draw_line(hip + Vector2i((behind * 1.0 - along * 3.0).round()), hip + Vector2i((behind * 11.0 + along * 1.0).round()), scabbard, 2)
	if with_sword:
		var grip_from := hip + Vector2i((-behind * 1.0 - along * 3.0).round())
		var grip_to := hip + Vector2i((-behind * 5.0 - along * 5.0).round())
		_draw_line(grip_from, grip_to, Color(0.3, 0.28, 0.42), 1)
		_plot(grip_to, Color(0.8, 0.8, 0.88))


## 長袍的下襬:從腰往下垂在身後,最底下是一圈火焰花紋。方向跟著軀幹走,
## 所以倒地時下襬是順著腿的方向攤開,不會插進地面。
func _draw_coat_tail(shoulder: Vector2i, hip: Vector2i, coat: Color, hem: Color) -> void:
	var along := Vector2(hip - shoulder)
	if along.length() < 0.5:
		along = Vector2.DOWN
	along = along.normalized()
	var behind := Vector2(-along.y, along.x)  # 站著的時候是往背後(左)
	var from := hip + Vector2i((behind * 2.0).round())
	var to := hip + Vector2i((along * 9.0 + behind * 4.0).round())
	_draw_line(from, to, coat.darkened(0.12), 4)
	var hem_from := hip + Vector2i((along * 8.0 + behind * 4.0).round())
	_draw_line(hem_from, to, hem, 4)
	# 火焰的尖端往上竄兩個像素
	_plot(hem_from + Vector2i((-along * 1.0 - behind * 1.0).round()), hem)
	_plot(hem_from + Vector2i((-along * 1.0 + behind * 1.0).round()), hem)


## 長大衣垂在身後的那一片下襬:從腰往下、往後飄到膝蓋的高度,尾端一道滾邊。方向跟著軀幹走(和長袍一樣)。
func _draw_long_coat_tail(shoulder: Vector2i, hip: Vector2i, coat: Color, lining: Color) -> void:
	var along := Vector2(hip - shoulder)
	if along.length() < 0.5:
		along = Vector2.DOWN
	along = along.normalized()
	var behind := Vector2(-along.y, along.x)  # 站著的時候是往背後(左)
	var from := hip + Vector2i((behind * 2.0).round())
	var to := hip + Vector2i((along * 9.0 + behind * 5.0).round())
	_draw_line(from, to, coat.darkened(0.18), 3)
	_draw_line(to + Vector2i((along * 2.0 - behind * 1.0).round()), to + Vector2i((along * 2.0 + behind * 1.0).round()), lining.darkened(0.3), 1)


## 長大衣蓋在腿上的兩片下襬:從腰蓋到兩邊的膝蓋上緣(踢腿時跟著腿掀起來),底下露出褲管與靴子;下緣一道滾邊。
func _draw_long_coat(p: Dictionary, coat: Color, lining: Color) -> void:
	for side: String in ["b", "f"]:
		var foot: Vector2i = p["foot_" + side]
		var knee: Variant = p.get("knee_" + side)
		var thigh: Vector2i = knee if knee != null else Vector2i(((Vector2(p.hip) + Vector2(foot)) / 2.0).round())
		var end := Vector2i(Vector2(p.hip).lerp(Vector2(thigh), 0.8).round())
		var shade := 0.3 if side == "b" else 0.0
		_draw_line(p.hip, end, coat.darkened(shade), 5)
		var down := Vector2(end - p.hip)
		down = down.normalized() if down.length() > 0.5 else Vector2.DOWN
		var across := Vector2(-down.y, down.x)
		_draw_line(end + Vector2i((down * 2.0 - across * 2.0).round()), end + Vector2i((down * 2.0 + across * 2.0).round()), lining.darkened(shade), 1)
	# 腰帶的位置補回大衣的顏色,正面留一條敞開的縫
	_fill(p.hip + Vector2i(-3, -2), Vector2i(4, 3), coat)
	_fill(p.hip + Vector2i(2, -2), Vector2i(2, 3), coat)


## 後腦勺:轉身背對鏡頭的那一格,把臉整個蓋成頭髮。
func _draw_back_of_head(center: Vector2i) -> void:
	var hair: Color = _style.hair
	for y in range(-4, 5):
		for x in range(-4, 5):
			if absi(x) == 4 and absi(y) == 4:
				continue
			_plot(center + Vector2i(x, y), hair)
	_fill(center + Vector2i(-1, -3), Vector2i(2, 1), hair.lightened(0.14))
	for point: Vector2i in [Vector2i(-3, 5), Vector2i(0, 5), Vector2i(2, 5)]:
		_plot(center + point, hair)


## 把目前這一格左右翻過來。
func _mirror_cell() -> void:
	for y in CELL.y:
		for x in CELL.x / 2:
			var left := _origin + Vector2i(x, y)
			var right := _origin + Vector2i(CELL.x - 1 - x, y)
			var kept := _image.get_pixelv(left)
			_image.set_pixelv(left, _image.get_pixelv(right))
			_image.set_pixelv(right, kept)


## 從 from 朝 direction 還能走多遠才會碰到格子的邊(留一個像素給外框)。
func _room(from: Vector2i, direction: Vector2) -> float:
	var limit := 99.0
	if direction.x > 0.001:
		limit = minf(limit, (float(CELL.x) - 3.0 - from.x) / direction.x)
	elif direction.x < -0.001:
		limit = minf(limit, (2.0 - from.x) / direction.x)
	if direction.y > 0.001:
		limit = minf(limit, (float(CELL.y) - 3.0 - from.y) / direction.y)
	elif direction.y < -0.001:
		limit = minf(limit, (2.0 - from.y) / direction.y)
	return maxf(limit, 0.0)


## 兩個像素寬的一條:中線是 color,朝 side_toward 那一側的另一排是 edge。
func _draw_band(from: Vector2, to: Vector2, color: Color, edge: Color, side_toward: Vector2) -> void:
	var offset := Vector2i(signi(roundi(side_toward.x)), 0) if absf(side_toward.x) > absf(side_toward.y) else Vector2i(0, signi(roundi(side_toward.y)))
	var steps := maxi(absi(roundi(to.x - from.x)), absi(roundi(to.y - from.y)))
	for i in steps + 1:
		var point := Vector2i(from.lerp(to, float(i) / maxf(steps, 1)).round())
		_plot(point + offset, edge)
		_plot(point, color)


## 成振宇的短刀:深色的刀身,刀刃那一側一道紫光,刀尖最亮;握把處一小段護手。
func _draw_dagger(hand: Vector2i, direction: Vector2, which: String) -> void:
	var steel: Color = _style.get("blade_color", Color(0.27, 0.23, 0.44))
	var glint: Color = _style.get("guard_color", Color(0.76, 0.64, 1.0))
	if which == "b":
		steel = steel.darkened(0.15)
		glint = glint.darkened(0.15)
	var length := float(_style.get("blade_length", 8))
	var edge := Vector2(-direction.y, direction.x)
	var tip := Vector2(hand) + direction * length
	_draw_band(Vector2(hand), tip - direction, steel, glint, edge)
	_plot(Vector2i(tip.round()), glint.lightened(0.45))
	var guard := Vector2i((edge * 2.0).round())
	_draw_line(hand - guard, hand + guard, steel.lightened(0.12), 1)


## 成振宇的長槍:握在手上的位置往槍尖方向留 "grip" 個像素(姿勢沒寫就握在中段偏後),其餘的在手後面。
## 槍會自己前後滑,整把都留在格子裡;"spear_len" 可以讓某一格的槍變短(槍尖朝鏡頭掃過來的那一瞬間)。
## 沒有指定方向的姿勢(被打、跳躍這些通用動作)槍就順著軀幹豎著拿、稍微往前傾。
func _draw_spear(hand: Vector2i, direction: Vector2, aimed: bool) -> void:
	if not aimed:
		var up := Vector2((_pose.neck as Vector2i) + Vector2i(0, 2) - (_pose.hip as Vector2i))
		up = up.normalized() if up.length() > 0.5 else Vector2.UP
		direction = (up + Vector2(-up.y, up.x) * 0.16).normalized()
	var shaft: Color = _style.get("blade_color", Color(0.4, 0.36, 0.58))
	var glint: Color = _style.get("guard_color", Color(0.76, 0.64, 1.0))
	var total := float(_pose.get("spear_len", _style.get("blade_length", 32)))
	var fore_room := _room(hand, direction)
	var aft_room := _room(hand, -direction)
	var fore := minf(float(_pose.get("grip", total * 0.56)), fore_room)
	var aft := minf(total - fore, aft_room)
	fore = minf(total - aft, fore_room)
	var tip := Vector2(hand) + direction * fore
	var butt := Vector2(hand) - direction * aft
	var head_from := tip - direction * minf(7.0, fore + aft)
	_draw_line(Vector2i(butt.round()), Vector2i(head_from.round()), shaft, 1)
	_plot(Vector2i(butt.round()), shaft.lightened(0.3))
	# 槍頭:根部寬、往槍尖收窄,中間一道紫光;根部一圈亮色的箍
	var blade := shaft.darkened(0.25)
	_draw_line(Vector2i((head_from + direction).round()), Vector2i((tip - direction * 2.0).round()), blade, 3)
	_draw_line(Vector2i((head_from + direction).round()), Vector2i(tip.round()), glint, 1)
	_plot(Vector2i(tip.round()), glint.lightened(0.5))
	_plot(Vector2i(head_from.round()), glint.darkened(0.2))


## 成振宇的手槍:槍身架在拳頭上緣、順著瞄準的方向伸出去(上緣一道反光),握把從手掌底下露出一截,扳機護弓在拳頭前面。
## 姿勢裡寫了 "flash_f" / "flash_b" 的那一格,那把槍的槍口多畫一團開火的火光。
func _draw_pistol(hand: Vector2i, direction: Vector2, which: String) -> void:
	var metal: Color = _style.get("blade_color", Color(0.33, 0.34, 0.45))
	var shine: Color = _style.get("guard_color", Color(0.72, 0.74, 0.88))
	if which == "b":
		metal = metal.darkened(0.15)
		shine = shine.darkened(0.2)
	var below := Vector2(-direction.y, direction.x)  # 槍口朝右的時候是往下
	var at := Vector2(hand)
	var muzzle := at + direction * 7.0 - below
	_draw_band(at - direction - below, muzzle, metal, shine, -below)
	_plot(Vector2i(muzzle.round()), metal.darkened(0.3))
	for part: Vector2 in [direction * 2.0, direction * 2.0 + below, below * 2.0, below * 2.0 - direction, below * 3.0 - direction]:
		_plot(Vector2i((at + part).round()), metal.darkened(0.2))
	if _pose.get("flash_" + which, false):
		# 十字形的火光:中心最亮
		var fire := Color(1.0, 0.8, 0.32)
		var burst := Vector2i((muzzle + direction * 3.0).round())
		for spark: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			_plot(burst + spark, fire)
		_plot(burst, Color(1.0, 0.97, 0.8))
		_plot(Vector2i((muzzle + direction * 2.0).round()), Color(1.0, 0.97, 0.8))


## 關節往下一個像素的位置;沒有這個關節(手臂打直)就回傳 null。
func _below(joint: Variant) -> Variant:
	if joint == null:
		return null
	return (joint as Vector2i) + Vector2i(0, 1)


## 刀:從近側的手沿著前臂方向往外延伸。
## which 是哪一隻手("f" 近側、"b" 遠側)。姿勢裡寫了 "aim_f" / "aim_b"(Vector2)的那一格,
## 那隻手的武器改朝指定的方向,不跟著前臂走。
func _draw_sword(arm_from: Vector2i, hand: Vector2i, which: String = "f") -> void:
	var direction := Vector2(hand - arm_from)
	if direction.length() < 0.5:
		direction = Vector2.RIGHT
	direction = direction.normalized()
	var aim: Variant = _pose.get("aim_" + which)
	if aim != null:
		direction = (aim as Vector2).normalized()
	match _style.get("weapon", ""):
		"daggers":
			_draw_dagger(hand, direction, which)
			return
		"spear":
			_draw_spear(hand, direction, aim != null)
			return
		"pistols":
			_draw_pistol(hand, direction, which)
			return
	if _style.get("wand", false):
		# 法杖:長長的杖身握在中段偏下;頂端一彎金色的月牙,開口朝前,中間托著一顆紅寶石
		var shaft: Color = _style.get("blade_color", Color(0.66, 0.2, 0.22))
		var gold := Color(0.95, 0.82, 0.4)
		var gem: Color = _style.get("guard_color", Color(0.8, 0.22, 0.26))
		var side := direction.orthogonal()
		var tip := Vector2(hand) + direction * 13.0
		_draw_line(hand - Vector2i((direction * 8.0).round()), Vector2i(tip.round()), shaft, 1)
		_plot(hand - Vector2i((direction * 9.0).round()), gold)
		for arc: Vector2 in [side * 1.0, side * 2.0 + direction * 1.0, side * 3.0 + direction * 2.0, side * 3.0 + direction * 3.0, side * 2.0 + direction * 5.0,
				-side * 1.0, -side * 2.0 + direction * 1.0, -side * 3.0 + direction * 2.0, -side * 3.0 + direction * 3.0, -side * 2.0 + direction * 5.0, Vector2.ZERO]:
			_plot(Vector2i((tip + arc).round()), gold)
		var heart := Vector2i((tip + direction * 3.0).round())
		_fill(heart + Vector2i(-1, -1), Vector2i(3, 3), gem)
		_plot(heart + Vector2i(-1, -1), gem.lightened(0.45))
		_plot(heart + Vector2i(1, 1), gem.darkened(0.25))
		return
	if _style.get("staff", false):
		# 三節棍:握著中間那一節,三節之間用深色的環扣連著;後面那一節往手肘的方向垂
		var wood: Color = _style.get("blade_color", Color(0.8, 0.2, 0.2))
		var ring: Color = _style.get("guard_color", Color(0.3, 0.1, 0.1))
		for segment: Array in [[-6.0, -2.0], [-1.0, 4.0], [5.0, 10.0], [11.0, 16.0]]:
			_draw_line(hand + Vector2i((direction * float(segment[0])).round()), hand + Vector2i((direction * float(segment[1])).round()), wood, 2)
		for joint: float in [4.5, 10.5]:
			_plot(hand + Vector2i((direction * joint).round()), ring)
		return
	var tip := hand + Vector2i((direction * float(_style.get("blade_length", 13))).round())
	_draw_line(hand, tip, _style.get("blade_color", Color(0.86, 0.92, 0.98)), _style.get("blade_width", 2))
	# 護手
	var guard := Vector2i((direction.orthogonal() * 2.0).round())
	_draw_line(hand - guard, hand + guard, _style.get("guard_color", Color(0.5, 0.42, 0.2)), 1)


func _draw_head(center: Vector2i) -> void:
	var hair: Color = _style.hair
	# 臉:9x9,四個角削掉
	_fill(center + Vector2i(-4, -4), Vector2i(9, 9), _skin())
	for corner: Vector2i in [Vector2i(-4, -4), Vector2i(4, -4), Vector2i(-4, 4), Vector2i(4, 4)]:
		_clear(center + corner)
	# 頭髮:頭頂與後腦
	_fill(center + Vector2i(-4, -5), Vector2i(9, 4), hair)
	_fill(center + Vector2i(-5, -3), Vector2i(3, 6), hair)
	_clear(center + Vector2i(-4, -5))
	_clear(center + Vector2i(4, -5))
	# 頭髮的高光,以及下巴後側的陰影
	_fill(center + Vector2i(1, -4), Vector2i(2, 1), hair.lightened(0.14))
	_plot(center + Vector2i(-2, 2), _skin().darkened(0.14))
	_plot(center + Vector2i(-2, 3), _skin().darkened(0.14))
	if _style.spiky:
		for dx: int in [-3, -1, 1, 3]:
			_plot(center + Vector2i(dx, -6), hair)
		_plot(center + Vector2i(-5, -4), hair)
	if _style.get("tall_hair", false):
		# 往上、往後炸開的刺蝟頭
		for dx: int in [-4, -2, 0, 2, 4]:
			_fill(center + Vector2i(dx, -7), Vector2i(1, 2), hair)
		_plot(center + Vector2i(-3, -8), hair)
		_plot(center + Vector2i(1, -8), hair)
		_fill(center + Vector2i(-6, -5), Vector2i(2, 3), hair)
	if _style.get("shaggy", false):
		# 亂翹的短髮:頭頂兩撮比較高的、後頸幾根往外翹,耳前一綹垂到臉頰
		for point: Vector2i in [Vector2i(-2, -6), Vector2i(-2, -7), Vector2i(2, -6), Vector2i(2, -7), Vector2i(4, -5),
				Vector2i(-6, -3), Vector2i(-6, -1), Vector2i(-5, 3), Vector2i(-2, -1), Vector2i(-2, 0), Vector2i(-2, 1)]:
			_plot(center + point, hair)
	if _style.get("back_hair", false):
		# 後腦往後、往上翹的頭髮
		for point: Vector2i in [Vector2i(-6, -4), Vector2i(-7, -5), Vector2i(-6, -2), Vector2i(-7, -3), Vector2i(-8, -6),
				Vector2i(-6, 0), Vector2i(-7, -1), Vector2i(-5, -6), Vector2i(-6, -6)]:
			_plot(center + point, hair)
		# 垂在臉頰旁的鬢角
		_fill(center + Vector2i(0, -1), Vector2i(1, 4), hair)
	if _style.get("bangs", false):
		# 垂到下巴的長鬢角,後腦的頭髮也比較長
		_fill(center + Vector2i(0, -1), Vector2i(1, 5), hair)
		_fill(center + Vector2i(-5, 3), Vector2i(2, 2), hair)
		_plot(center + Vector2i(-6, -2), hair)
	if _style.get("bun", false):
		# 腦後綁起來的丸子頭
		_fill(center + Vector2i(-6, -7), Vector2i(3, 3), hair)
		_plot(center + Vector2i(-5, -8), hair)
		_plot(center + Vector2i(-5, -6), hair.lightened(0.18))
	if _style.has("headband"):
		# 護額:額頭上一條布,正面一塊金屬片;瀏海蓋在它下緣
		_fill(center + Vector2i(-4, -3), Vector2i(9, 1), _style.headband)
		_fill(center + Vector2i(0, -3), Vector2i(4, 1), Color(0.78, 0.83, 0.9))

	if _style.blindfold and not _unmasked:
		_fill(center + Vector2i(-4, -1), Vector2i(9, 2), Color(0.08, 0.08, 0.11))
	elif _style.has("eye"):
		# 指定顏色的大眼睛:2x2,上緣一點白色高光,上方一道深色眼線
		var eye: Color = _style.eye
		_fill(center + Vector2i(2, -1), Vector2i(2, 2), eye)
		_plot(center + Vector2i(3, -1), eye.lightened(0.6))
		_fill(center + Vector2i(1, -2), Vector2i(3, 1), Color(0.16, 0.18, 0.26))
		if _style.has("eye_glow"):
			# 發光的眼睛:眼角往後拖出一小道光
			var glow: Color = _style.eye_glow
			_fill(center + Vector2i(1, -2), Vector2i(3, 1), hair)  # 眉毛藏在瀏海底下
			_plot(center + Vector2i(1, -1), glow)
			_plot(center + Vector2i(0, -2), glow.darkened(0.25))
			_plot(center + Vector2i(3, -1), glow.lightened(0.6))
	else:
		_plot(center + Vector2i(2, 0), Color(0.3, 0.05, 0.08))
		_plot(center + Vector2i(3, 0), Color(0.3, 0.05, 0.08))
	if _style.has("face_mask"):
		# 面罩:布料蓋住鼻子以下,沒有花紋
		var cloth: Color = _style.face_mask
		_fill(center + Vector2i(-2, 1), Vector2i(7, 4), cloth)
		_clear(center + Vector2i(4, 4))
		_fill(center + Vector2i(1, 2), Vector2i(3, 1), cloth.lightened(0.12))
	if _style.get("mask", false):
		# 面具:蓋住下半張臉,嘴的位置一排牙齒;眼睛周圍是黑的(赫眼)
		var leather := Color(0.09, 0.09, 0.12)
		_fill(center + Vector2i(-1, 1), Vector2i(6, 4), leather)
		_clear(center + Vector2i(4, 4))
		_plot(center + Vector2i(1, 3), Color(0.92, 0.92, 0.88))
		_plot(center + Vector2i(3, 3), Color(0.92, 0.92, 0.88))
		_plot(center + Vector2i(1, 0), leather)
		_plot(center + Vector2i(4, 0), leather)
	if _style.has("horns"):
		# 頭頂往上翹的兩支角
		var horn: Color = _style.horns
		for point: Vector2i in [Vector2i(-3, -6), Vector2i(-4, -7), Vector2i(-4, -8), Vector2i(2, -6), Vector2i(3, -7), Vector2i(3, -8)]:
			_plot(center + point, horn)
	if _style.get("maw", false):
		# 裂到耳邊的嘴:深色的口腔裡上下兩排交錯的牙
		_fill(center + Vector2i(-1, 2), Vector2i(6, 2), Color(0.2, 0.05, 0.1))
		for dx: int in [0, 2, 4]:
			_plot(center + Vector2i(dx, 2), Color(0.95, 0.94, 0.88))
		for dx: int in [1, 3]:
			_plot(center + Vector2i(dx, 3), Color(0.95, 0.94, 0.88))
	if _style.has("whiskers"):
		# 臉頰上的鬍鬚紋:兩道短短的橫線(尾獸爆走時變粗)
		var whisker: Color = _style.whiskers
		_fill(center + Vector2i(0, 1), Vector2i(2, 1), whisker)
		_fill(center + Vector2i(0, 3), Vector2i(2, 1), whisker)
		if _style.get("thick_whiskers", false):
			_plot(center + Vector2i(-1, 2), whisker)
			_plot(center + Vector2i(1, 2), whisker)
	if _style.marks:
		var mark := Color(0.12, 0.1, 0.14)
		_plot(center + Vector2i(1, 2), mark)
		_plot(center + Vector2i(3, 2), mark)
		_plot(center + Vector2i(2, -2), mark)
	# 嘴(戴面具的看不到;咒靈的大嘴上面畫過了)
	if not _style.get("mask", false) and not _style.get("maw", false) and not _style.has("face_mask"):
		_plot(center + Vector2i(3, 3), Color(0.55, 0.3, 0.3))
	if _style.get("scar", false):
		# 嘴角往下的一道疤
		_plot(center + Vector2i(2, 2), Color(0.62, 0.36, 0.34))
		_plot(center + Vector2i(2, 3), Color(0.62, 0.36, 0.34))
		_plot(center + Vector2i(2, 4), Color(0.62, 0.36, 0.34))
	if _style.has("tusks"):
		# 咧開的嘴,下顎兩支往上翹的獠牙
		var tusk: Color = _style.tusks
		_fill(center + Vector2i(-1, 3), Vector2i(6, 1), Color(0.2, 0.05, 0.1))
		_fill(center + Vector2i(0, 4), Vector2i(4, 1), Color(0.2, 0.05, 0.1))
		for point: Vector2i in [Vector2i(1, 3), Vector2i(1, 2), Vector2i(1, 1), Vector2i(4, 3), Vector2i(4, 2), Vector2i(4, 1)]:
			_plot(center + point, tusk)
	if _style.has("pox"):
		_plot(center + Vector2i(3, 1), _style.pox)
	if _style.get("hag_hair", false):
		# 披頭散髮:瀏海整片蓋住眼睛,只從髮絲間露出一點紅光;幾綹垂到下巴,頭頂亂翹
		_fill(center + Vector2i(-4, -2), Vector2i(9, 2), hair)
		_fill(center + Vector2i(-4, 0), Vector2i(7, 1), hair)
		_plot(center + Vector2i(3, 0), Color(1.0, 0.3, 0.22))
		for strand: Vector2i in [Vector2i(-1, 1), Vector2i(-1, 2), Vector2i(-2, 1), Vector2i(-2, 2), Vector2i(-2, 3), Vector2i(-2, 4),
				Vector2i(-4, 1), Vector2i(-4, 2), Vector2i(-4, 3), Vector2i(-5, 3), Vector2i(-5, 4), Vector2i(-3, 4),
				Vector2i(-3, -6), Vector2i(-1, -7), Vector2i(0, -6), Vector2i(2, -6), Vector2i(3, -7), Vector2i(-5, -5), Vector2i(-6, -6),
				Vector2i(-6, -3), Vector2i(-6, -1), Vector2i(4, 0), Vector2i(5, -2)]:
			_plot(center + strand, hair)


## 兩色外套的上臂:從肩膀到手肘(沒有手肘的姿勢就到手臂的一半)換成另一個顏色。
func _draw_upper_arm(shoulder: Vector2i, elbow: Variant, hand: Vector2i, color: Color) -> void:
	var to := Vector2(elbow as Vector2i) if elbow != null else Vector2(shoulder).lerp(Vector2(hand), 0.5)
	_draw_line(shoulder, Vector2i(Vector2(shoulder).lerp(to, 0.45).round()), color, 3)


func _draw_limb(from: Vector2i, joint: Variant, to: Vector2i, color: Color, thickness: int) -> void:
	if joint == null:
		_draw_line(from, to, color, thickness)
	else:
		_draw_line(from, joint, color, thickness)
		_draw_line(joint, to, color, thickness)


func _draw_line(from: Vector2i, to: Vector2i, color: Color, thickness: int) -> void:
	var steps := maxi(absi(to.x - from.x), absi(to.y - from.y))
	var half := thickness / 2
	for i in steps + 1:
		var t := float(i) / maxf(steps, 1)
		var point := Vector2i(roundi(lerpf(from.x, to.x, t)), roundi(lerpf(from.y, to.y, t)))
		_fill(point - Vector2i(half, half), Vector2i(thickness, thickness), color)


func _fill(top_left: Vector2i, rect_size: Vector2i, color: Color) -> void:
	for y in rect_size.y:
		for x in rect_size.x:
			_plot(top_left + Vector2i(x, y), color)


## 在目前格子內畫一個像素;超出格子的部分忽略。
func _plot(local: Vector2i, color: Color) -> void:
	if local.x < 1 or local.y < 1 or local.x >= CELL.x - 1 or local.y >= CELL.y - 1:
		return
	_image.set_pixelv(_origin + local, color)


func _clear(local: Vector2i) -> void:
	_plot(local, Color(0, 0, 0, 0))


## 查克拉外衣的狐耳:頭頂上方兩個往上尖的小三角。
func _draw_fox_ears(head: Vector2i, color: Color) -> void:
	for point: Vector2i in [Vector2i(-4, -9), Vector2i(-3, -9), Vector2i(-4, -10), Vector2i(2, -9), Vector2i(3, -9), Vector2i(3, -10)]:
		_plot(head + point, color)


## 替目前格子裡的圖形描一圈外框(預設是深色),讓角色在任何背景上都看得清楚。
func _draw_outline(color: Color = OUTLINE) -> void:
	var edge: Array[Vector2i] = []
	for y in CELL.y:
		for x in CELL.x:
			var local := Vector2i(x, y)
			if _image.get_pixelv(_origin + local).a > 0.0:
				continue
			for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var neighbor := local + offset
				if neighbor.x < 0 or neighbor.y < 0 or neighbor.x >= CELL.x or neighbor.y >= CELL.y:
					continue
				if _image.get_pixelv(_origin + neighbor).a > 0.0:
					edge.append(local)
					break
	for local in edge:
		_image.set_pixelv(_origin + local, color)
