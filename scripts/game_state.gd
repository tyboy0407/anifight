class_name GameState
extends RefCounted
## 跨場景共用的設定:角色名單、雙方選角結果、P2 是否由電腦操作、輸入對應。

const MENU_SCENE := "res://scenes/menu.tscn"
const STORY_SCENE := "res://scenes/story.tscn"
const SELECT_SCENE := "res://scenes/select.tscn"
const FIGHT_SCENE := "res://scenes/main.tscn"
const MATCH_SCENE := "res://scenes/matchmaking.tscn"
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
	{"id": "solo_leveling", "name": "我獨自升級", "color": Color(0.45, 0.5, 1.0)},
]

## 新增角色時在這裡加一筆。series 是所屬系列的 id(見 SERIES);skills 依序是:招式一、招式二、大招(超必殺)。
## info 是選角畫面說明視窗的文字(招式一、招式二、大招、特殊機制各一段);視窗左邊的立繪是 sprites 資料夾裡的 portrait.png
## (tools/make_portraits.py 畫的,沒有的話改用對戰的像素角色)。
const CHARACTERS: Array[Dictionary] = [
	{
		"name": "五條悟",
		"series": "jjk",
		"scene": "res://scenes/characters/gojo.tscn",
		"sprites": "res://assets/characters/gojo",
		"hair": Color(0.95, 0.96, 1.0),
		"skills": ["蒼", "赫(1格)", "無量空處(4格)"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"在前方生成吸引點,把附近的對手拉過去(往上或往下走得掉),最多造成 5 下小傷害。不耗氣,有冷卻時間。",
			"向前射出排斥彈,命中造成大傷害並擊飛。按住可以凝聚最多 2.5 秒,球越大傷害越高,放開就射出。凝聚時可以上下挪動瞄準。",
			"展開領域,定身對手 5 秒。期間對手受到的傷害變成 1.5 倍,並且「氣閉」20 秒,無法累積氣量。",
			"氣量上限 5 格。無下限:平常一直開著,對手的攻擊全部無效。自己一出手就解除,之後 10 秒內不出手、也沒被打中才會恢復。普攻四段:兩拳、上踢、抓住落下來的人、一拳打飛。",
		],
		"summary": "氣量上限 5 格\n無下限:不出手時攻擊無效\n出手解除,10 秒後恢復\n普攻:兩拳、上踢、抓住打飛\n蒼:吸引對手,最多 5 下\n赫:長按蓄力,遠程擊飛\n無量空處:定身 5 秒",
		# 同一個角色的其他時期 / 型態。選角畫面點角色跳出的說明視窗上方可以切換。
		"forms": [
			{
				"name": "青年五條悟",
				"scene": "res://scenes/characters/gojo_young.tscn",
				"sprites": "res://assets/characters/gojo_young",
				"hair": Color(0.95, 0.96, 1.0),
				"skills": ["蒼放(1格)", "無下限(2格)", "順轉「蒼」(3格)"],
				# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
				"info": [
					"閃身到對手背後,凝聚一顆小蒼球向前甩出,命中擊飛。",
					"進入「無下限」10 秒:對手的攻擊全部無效。每被打中一下,剩餘時間少 0.5 秒。",
					"在前方凝聚巨大的吸引球,把對手吸進去(上下也逃不掉)持續扣血,3 秒後往身後甩出,造成大量傷害。施放期間自己不能行動。",
					"氣量上限 5 格。每回合開場自動有 10 秒「無下限」,可以放心搶攻。",
				],
				"summary": "氣量上限 5 格\n開場 10 秒無下限\n蒼放:閃到背後甩出蒼球\n無下限:10 秒攻擊無效\n順轉「蒼」:吸入後甩出",
			},
			{
				"name": "五條悟(澀谷事變)",
				"scene": "res://scenes/characters/gojo_shibuya.tscn",
				"sprites": "res://assets/characters/gojo_shibuya",
				"hair": Color(0.95, 0.96, 1.0),
				"skills": ["蒼迫(1格)", "塵殺(1格)", "0.2秒領域展開(4格)"],
				# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
				"info": [
					"瞬身到對手上方,往四周壓下蒼的力量,把範圍內的對手壓進地面 2 秒(往上或往下走開可以躲)。收招後馬上按普攻,直接把人吸過來接連段。",
					"往前衝一段再折回原位,去程、回程各打一下。打中讓對手「破防」10 秒:受到的傷害 +50%。",
					"領域只展開 0.2 秒:對手僵直 2 秒、氣閉 15 秒。接著衝上去連打 15 下,最後抓起來扔出去。",
					"氣量上限 5 格。普攻四段:瞬身到面前連打四拳、一腳踢遠、用「蒼」吸回來、重拳打到場邊。只吸得動正在挨打的對手。",
				],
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
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"遠距離斬擊,判定高、飛得遠、傷害低,往上或往下走開就躲得掉。不耗氣,有冷卻時間。跳躍中也能放,往斜下方砍。",
			"只有貼近對手才能發動的多段斬擊,傷害高,最後一擊擊飛,一次給對手 2 層裂傷。",
			"展開開放型領域,10 秒內每 0.3 秒就有一道斬擊直接落在對手身上,躲到哪裡都一樣。",
			"氣量上限 5 格。裂傷:招式的斬擊砍中就讓對手多一層,最多 5 層;每層各持續 10 秒,每秒扣 10 血。普攻:兩拳、抓起上拋、空中補兩斬。",
		],
		"summary": "氣量上限 5 格\n普攻:兩拳、抓起上拋、空中兩斬\n解:遠距離斬擊,跳躍中往斜下砍\n捌:近身多段斬,裂傷 2 層\n伏魔御廚子:10 秒內每 0.3 秒\n直接砍在對手身上\n裂傷:招式砍中 +1 層,最多 5 層\n每層各 10 秒,每秒 -10 血",
	},
	{
		"name": "乙骨憂太",
		"series": "jjk",
		"scene": "res://scenes/characters/yuta.tscn",
		"sprites": "res://assets/characters/yuta",
		"hair": Color(0.13, 0.13, 0.17),
		"skills": ["一刀斬(1格)/飛走吧!", "我也可以!(1格)/黑閃拳", "來吧,里香!(5格)/純愛砲"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"閃身到對手面前一刀往上斬,對手浮空,可以接普攻。里香狀態變成咒言「飛走吧!」:前方大範圍擊飛。",
			"咒力附刀,10 秒內普攻傷害提升。里香狀態變成黑閃拳:蓄力後揮拳,必定黑閃(傷害 2 倍),蓄力時會慢慢對準上下錯開的對手。",
			"召喚里香,進入里香狀態 60 秒。狀態中再按一次:里香蓄力 3 秒後射出大範圍的純愛砲(很粗,上下也掃得到),放完里香離場。",
			"氣量上限 8 格。里香狀態:普攻變 5 段,每次命中里香追加一擊;挨打時 10% 機率里香把對手拍飛;氣量緩慢回復,但招式一、招式二耗氣加倍。",
		],
		"summary": "氣量上限 8 格\n普攻:兩刀、一踢、突進斬\n一刀斬:閃身斬擊,浮空可追打\n我也可以!:普攻強化 10 秒\n來吧,里香!:里香狀態 60 秒\n里香在場即咒力滿盈:緩慢回氣\n招式一變飛走吧!,招式二變黑閃拳\n這兩招耗氣加倍(各 2 格)",
	},
	{
		"name": "虎杖悠仁",
		"series": "jjk",
		"scene": "res://scenes/characters/yuji.tscn",
		"sprites": "res://assets/characters/yuji",
		"hair": Color(0.98, 0.7, 0.62),
		"skills": ["逕庭拳(1格)", "格檔(1格)", "黑閃(3格)"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"揮拳命中時不造成傷害,約 1 秒後在對手身上爆出咒力衝擊波並擊退。",
			"舉手格檔 1 秒,期間被近身攻擊會抵銷那一下的傷害,並反擊兩拳。",
			"向前揮出一拳,命中必定觸發黑閃(傷害 2 倍),並進入心流。",
			"黑閃:所有攻擊命中時有 1% 機率觸發,傷害 2 倍。心流:觸發黑閃後持續 30 秒,期間持續回氣,黑閃機率提高到 10%。",
		],
		"summary": "被動:攻擊 1% 機率黑閃\n逕庭拳:延遲的衝擊波\n格檔:擋下近身攻擊並反擊\n黑閃:必定黑閃的一拳",
	},
	{
		"name": "伏黑惠",
		"series": "jjk",
		"scene": "res://scenes/characters/megumi.tscn",
		"sprites": "res://assets/characters/megumi",
		"hair": Color(0.1, 0.11, 0.16),
		"skills": ["鷲(2格)", "玉犬(2格)", "式神合擊(需兩隻式神)"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"召喚式神「鷲」15 秒,定期從空中俯衝攻擊對手(牠衝下來時往上或往下走開可以躲)。",
			"召喚式神「玉犬」15 秒,定期撲咬對手(牠撲出來時往上或往下走開可以躲)。",
			"鷲與玉犬同時在場才能用,不耗氣。兩隻式神合力攻擊,自己進入「咒力高漲」20 秒:自己與式神的傷害提高,回氣量大幅提高。",
			"氣量上限 4 格。場上有式神時持續回復氣量。本人徒手三連擊,主要靠式神一起圍攻。",
		],
		"summary": "氣量上限 4 格\n式神在場時持續回氣\n鷲:式神定期俯衝\n玉犬:式神定期撲咬\n式神合擊:進入咒力高漲",
	},
	{
		"name": "伏黑甚爾",
		"series": "jjk",
		"scene": "res://scenes/characters/toji.tscn",
		"sprites": "res://assets/characters/toji",
		"hair": Color(0.08, 0.08, 0.1),
		"skills": ["狼牙刀", "天逆牟", "咒縛狀態(冷卻30秒)"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"換成狼牙刀(大砍刀):普攻是兩刀後迴身踢飛。已經拿著狼牙刀就向前旋轉揮砍。",
			"換成天逆牟(短刀):普攻是四刀後閃到對手背後。已經拿著天逆牟就瞬身到背後揮出一刀,對手往上、往下走開也追得到。",
			"10 秒內所有攻擊傷害 2 倍,移動更快,受到的傷害減半。結束後冷卻 30 秒。",
			"天與咒縛:沒有氣格,招式都不耗氣,只看冷卻時間。移動速度是一般角色的 1.5 倍,並且會緩慢回血。",
		],
		"summary": "沒有氣格,招式不耗氣\n跑得快,緩慢回血\n狼牙刀:兩刀後踢飛\n天逆牟:四刀後閃到背後\n再按一次:旋斬 / 瞬身背刺\n咒縛狀態:10 秒強化",
	},
	{
		"name": "波風湊",
		"series": "naruto",
		"scene": "res://scenes/characters/minato.tscn",
		"sprites": "res://assets/characters/minato",
		"hair": Color(0.99, 0.84, 0.24),
		"skills": ["瞬身踢(1格)", "螺旋丸(1格)", "飛光連擊閃身二式(4格)"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"瞬身到前方抬腳往上踢。對手有術式:改成瞬身到背後往上踢。踢中後馬上按招式二(再 1 格):瞬身到上方用螺旋丸往下砸。",
			"凝聚螺旋丸直線往前衝,命中後連續傷害再擊飛。對手有術式:改成瞬身到上方把螺旋丸往下砸。",
			"丟出數枚苦無,連續瞬身到每一枚上,砍過對手並留下術式;最後叫出影分身架住對手,推出大型螺旋丸。",
			"氣量上限 5 格。飛雷神:苦無或大招的斬擊打中,對手身上留下術式,用掉之前不會消失;用掉術式的招式會直接瞬身到對手身邊,上下差多遠都打得到。普攻第四段丟苦無;按住後退則把苦無留在地上 3 秒,再按普攻瞬身過去滑行斬。",
		],
		"summary": "氣量上限 5 格\n普攻四段丟苦無:飛雷神\n按住後退:苦無留在地上\n再按普攻:瞬身滑行斬\n瞬身踢命中:可接螺旋丸\n有飛雷神:五段與招式強化",
	},
	{
		"name": "宇智波佐助",
		"series": "naruto",
		"scene": "res://scenes/characters/sasuke.tscn",
		"sprites": "res://assets/characters/sasuke",
		"hair": Color(0.1, 0.11, 0.18),
		"skills": ["千鳥(1格)/連段中:千鳥雷槍", "豪火球之術(1格)", "麒麟(5格)"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"凝聚雷電 0.3 秒後直線衝向前方(凝聚時被打會中斷;對手往上或往下走開就打不到)。普攻打到一半按下去變成千鳥雷槍:把人踢上空中,再射出一道長長的雷電。",
			"吐出一顆巨大的火球,打中的對手燃燒 5 秒持續扣血。火球碰到對手後 1 秒內按普攻:瞬身到面前接著打。",
			"一拳把對手打飛,射出雷槍麻痺他 2 秒,再蓄力 1 秒讓龍形的雷電從天而降。那一拳沒打中就只扣 1 格氣。",
			"氣量上限 5 格。大蛇之力(血條下方):隨時間與普攻命中累積,挨打會減少。滿了之後招式一變「蛇咬」、招式二變「蛇籠」(白蛇纏住踩到的人 3 秒),都不耗氣。",
		],
		"summary": "氣量上限 5 格\n千鳥:蓄力後直線突進\n普攻中按招式一:千鳥雷槍\n豪火球:命中後燃燒 5 秒\n麒麟:出拳、雷槍、落雷\n大蛇之力滿:蛇咬 / 蛇籠",
	},
	{
		"name": "金木研",
		"series": "tokyo_ghoul",
		"scene": "res://scenes/characters/kaneki.tscn",
		"sprites": "res://assets/characters/kaneki",
		"hair": Color(0.93, 0.93, 0.96),
		"skills": ["跳擊(1格)", "尾殺(2格)", "獵殺本能(3格)"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"往前撲過去,打中就短暫壓制對手,有幾條尾巴就追擊幾下,最後一下把人挑飛。",
			"尾巴往身前大範圍橫掃,尾巴越多傷害越高。",
			"直線往前高速突進,抓到對手就瘋狂撕咬,把造成傷害的一半回復成自己的血量。咬完進入「亢奮」15 秒:移動速度與傷害 +30%。",
			"氣量上限 5 格。赫胞(血條下方,共三層):打中對手、自己挨打都會累積,每滿一層背後多一條赫子尾巴。開場一條,最多四條,整場對戰保留;四條時普攻多出第五段。",
		],
		"summary": "氣量上限 5 格\n赫胞:攻擊與挨打都累積\n每滿一層多一條尾巴\n最多四條,整場保留\n跳擊尾殺:尾巴越多越強\n獵殺本能:撕咬回血\n亢奮:速度傷害 +30%",
	},
	{
		"name": "卡卡西",
		"series": "naruto",
		"scene": "res://scenes/characters/kakashi.tscn",
		"sprites": "res://assets/characters/kakashi",
		"hair": Color(0.83, 0.85, 0.91),
		"skills": ["雷切(1格)", "水遁.水龍波(2格)", "寫輪眼(滿3格)"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"短暫蓄力後往前直線刺出雷電,貫穿對手。",
			"原地結印 0.5 秒,身後凝聚的水龍往前撲去。打中後馬上按普攻:用土流壁把人頂飛,再用「雷流引」電擊。",
			"氣量滿 3 格才能開,開的時候不扣氣,之後氣量持續流失;再按一次或氣量歸零就關閉。期間出招快 50%、傷害 +20%。",
			"氣量上限 5 格。拷貝(計量條):對手每用一次招式累積一格,滿 5 格後招式一、招式二變成對手的招式(各 1 格氣),用掉一個就清空。開著寫輪眼時,對手每用一次招式就能拷貝。",
		],
		"summary": "氣量上限 5 格\n普攻:兩拳、下踢、土流壁\n雷切:蓄力後往前貫穿\n水龍波命中:按普攻接\n土流壁與雷流引\n寫輪眼:持續耗氣,再按關閉\n出招快 50%、傷害 +20%\n拷貝:對手用 5 次招式後\n招式換成對手的(1格)",
	},
	{
		"name": "漩渦鳴人",
		"series": "naruto",
		"scene": "res://scenes/characters/naruto.tscn",
		"sprites": "res://assets/characters/naruto",
		"hair": Color(0.99, 0.82, 0.2),
		"skills": ["影分身之術(2格)", "螺旋丸(1格)", "鳴人連擊(3格)"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"叫出一個影分身,會自己走到對手身邊出拳。分身的血量是本體的 10%,場上最多兩個。",
			"原地凝聚後往前推出去。場上有分身時,分身會瞬身過來幫忙,變成傷害更高的大玉螺旋丸。",
			"八個分身圍住對手輪流毆打、一起把人踢上天,本體再跳上去用螺旋丸把人砸回地面。",
			"氣量上限 5 格。尾獸爆走(每回合一次):快被打倒時不會倒下,血量回到 30% 並爆走 30 秒:出手、傷害、移動都快 30%,招式換成爪擊與尾獸螺旋丸,不能放大招。結束後虛脫,那一回合只剩普攻。",
		],
		"summary": "氣量上限 5 格\n普攻:拳腳、拳、上踢\n第四下:分身下打接重拳\n影分身:最多兩個,自己出拳\n螺旋丸:有分身變大玉\n鳴人連擊:八個分身圍毆\n瀕死:尾獸爆走 30 秒\n回血 30%,速度傷害 +30%\n招式變爪擊、尾獸螺旋丸\n結束後虛脫,只剩普攻",
	},
	{
		"name": "夏油傑",
		"series": "jjk",
		"scene": "res://scenes/characters/geto.tscn",
		"sprites": "res://assets/characters/geto",
		"hair": Color(0.09, 0.09, 0.12),
		"skills": ["蜈蚣咒靈(1格)", "鯊魚咒靈(2格)", "極之番「漩渦」(3格)"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"用 1 顆咒靈召喚蜈蚣(血量 500),會自己爬去定期啃咬對手,被打掉才消失。場上最多兩隻。",
			"用 1 顆咒靈:對手腳下出現一攤水,0.5 秒後鯊魚躍起撕咬。咬中附加流血與緩速(移動 -30%)8 秒。",
			"用 3 顆咒靈:身後凝聚漩渦,1 秒後往前射出咒靈衝擊波,持續傷害並緩速。放完進入咒力滿盈 30 秒,自動回氣。",
			"氣量上限 5 格。咒靈(血條下方):放招式除了耗氣還要用掉咒靈。開場 3 顆,每 20 秒 +1,最多 5 顆,整場對戰延續。氣越多普攻越痛,滿氣時 +30%。",
		],
		"summary": "氣量上限 5 格\n咒靈:開場 3 顆,每 20 秒 +1\n最多 5 顆,整場延續\n氣多普攻更痛,最多 +30%\n普攻:兩棍、打飛拉回、踢\n蜈蚣(1 顆):定期啃咬\n鯊魚(1 顆):流血與緩速 8 秒\n漩渦(3 顆):咒靈衝擊波\n放完咒力滿盈 30 秒",
		"forms": [
			{
				"name": "夏油傑(青年)",
				"scene": "res://scenes/characters/geto_young.tscn",
				"sprites": "res://assets/characters/geto_young",
				"hair": Color(0.09, 0.09, 0.12),
				"skills": ["蠕蟲咒靈(1格)", "魟魚咒靈(3格)", "來吧!虹龍(4格)"],
				# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
				"info": [
					"用 1 顆咒靈:蠕蟲從前方地面竄出來,打中一片範圍,附加流血 5 秒。",
					"用 1 顆咒靈:騎上魟魚飛行 10 秒,高度自動,再按一次跳就下來;期間只能用普攻,改成朝對手連射飛魚。被擊飛或定身會摔下來。",
					"用 1 顆咒靈:虹龍往前衝,咬住對手連續撕咬,再把人拖上半空俯衝砸回地面。龍只會直直衝,往上或往下走開就咬不到。",
					"氣量上限 5 格。咒靈(血條下方):放招式除了耗氣還要用掉咒靈。開場 3 顆,每 20 秒 +1,最多 5 顆,整場對戰延續。氣越多普攻越痛,滿氣時 +30%。",
				],
				"summary": "氣量上限 5 格\n咒靈:開場 3 顆,每 20 秒 +1\n最多 5 顆,整場延續\n氣多普攻更痛,最多 +30%\n普攻:拳踢拳、重拳接飛魚\n蠕蟲(1 顆):範圍,流血 5 秒\n魟魚(1 顆):騎上飛行 10 秒\n再按跳就下來,普攻射飛魚\n虹龍(1 顆):撕咬後砸落地面",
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
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"點一下:往前推出螺旋丸。按住:邊走邊凝聚,最多 3 秒,傷害與突進距離最多 2 倍(期間可以上下左右走,不能跳),推出去後只會直線往前。仙人模式變成大玉螺旋丸。",
			"頭髮變成尖刺包住全身:2 秒無敵,碰到的對手會被刺傷。仙人模式變成蛤蟆油炎彈:噴出一攤油,再按一次點火,燒傷對手。",
			"仙人能量滿了才能開:持續 40 秒,速度、攻擊、跳躍 +20%。仙人模式中再放(4 格):超大玉螺旋丸,閃到對手背後,躲不掉、必定破壁。",
			"氣量上限 5 格。仙人能量:按住大招原地結印集氣,6 秒集滿,被打到會中斷(已經集到的會留著)。仙人模式中把對手打到破壁,蛤蟆文太會出來追擊,傷害更高。",
		],
		"summary": "氣量上限 5 格\n仙人能量:按住大招集氣\n6 秒集滿,被打到會中斷\n滿了放大招(3 格):仙人模式\n持續 40 秒,速攻跳 +20%\n螺旋丸:可按住邊走邊凝聚\n最多 3 秒,傷害距離 2 倍\n毛蝟:2 秒無敵,尖刺反擊\n蛤蟆油:再按一次點火燒傷\n超大玉:躲不掉、必定破壁\n仙人模式破壁:文太追擊",
	},
	{
		"name": "芙莉蓮",
		"series": "frieren",
		"scene": "res://scenes/characters/frieren.tscn",
		"sprites": "res://assets/characters/frieren",
		"hair": Color(0.9, 0.92, 0.96),
		"skills": ["連續光束魔法(1~5格)", "魔力解放(冷卻25秒)", "元素轟炸(6格)"],
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"短暫蓄力後射出一道光束。按住不放就一道接一道射,每一道 1 格氣,最多 5 道。",
			"不耗氣:恢復 5 格氣,並讓下一個招式(含大招)的傷害 +30%。冷卻 25 秒。",
			"飄上半空詠唱 3 秒(可以被打斷),接著對地面轟炸 8 秒。每一發都落在對手站的地方,看地上的預告往左右或上下走開;轟炸期間她無敵。",
			"氣量上限 10 格。防禦魔法:被打中時自動用掉一個魔法陣擋下那一擊;開場 3 個,每 12 秒 +1,最多 8 個。飛行:空中再按一次跳躍,自動升到固定高度,上下一樣是往裡往外走;每 3 秒耗 1 格氣,再按一次跳躍解除。飛行中的魔法自動瞄準高低。",
		],
		"summary": "氣量上限 10 格
防禦魔法:自動擋下攻擊
開場 3 個,每 12 秒 +1
最多 8 個,整場延續
普攻:魔力彈接光束
連續光束:按住連射 5 道
魔力解放:恢復 5 格氣
下一招傷害 +30%
元素轟炸:詠唱 3 秒
轟炸 8 秒,看預告走開
飛行:空中再按一次跳躍
每 3 秒 1 格氣,再跳一次解除
飛行瞄準高低,不能放大招",
	},
	{
		"name": "成振宇",
		"series": "solo_leveling",
		"scene": "res://scenes/characters/jinwoo.tscn",
		"sprites": "res://assets/characters/jinwoo",
		"hair": Color(0.08, 0.08, 0.12),
		"skills": ["隱身(1格)", "武器招式(1格)", "升級系統(3格)"],
		# 鍵盤提示多列一顆「切換」鍵(P1 是 Y、P2 是數字鍵 7)
		"swap": "切換武器",
		# 選角說明視窗的文字,依序是:招式一、招式二、大招、特殊機制
		"info": [
			"隱身 3 秒:對手看不到你(走動時地上有淡淡的腳步),但還是打得到你,被打中就現形。隱身中按普攻會瞬身到對手背後出手,同時解除隱身。",
			"跟著手上的武器變化。雙匕首「迴旋斬」:向前滑步旋轉,斬擊周圍一圈。長槍「架式」:1 秒內不能移動,這時被任何攻擊打中會瞬身到對手背後,用長槍把人挑起再砸向地面。雙槍「賦魔」:5 秒內槍擊會讓對手燒傷。",
			"時間暫停,從兩張卡牌選一張(10 秒內),效果維持到整場比賽結束。一共 12 張,拿過的不會再出現:力量、體力、敏捷、感知、智力、魔力容量、暗殺者、武器大師、短劍精通、長槍精通、槍械精通、吸血。",
			"武器系統:切換鍵輪流換雙匕首(移動速度 +10%)、長槍、雙槍,冷卻 5 秒。普攻各不相同:匕首近身四連擊、長槍三連刺加橫掃、雙槍遠距離射擊。
武器連擊:地面普攻途中按切換鍵,邊換武器邊出招,之後冷卻 10 秒。匕首→長槍:衝刺刺中,挑過頭頂砸在身後,對手陷地 1 秒。長槍→雙槍:挑空後連開五槍,打完可接著開槍追打。雙槍→匕首:瞬移到對手身邊(推搖桿則照方向),斬擊一圈讓對手浮空。",
		],
		"summary": "武器系統:切換鍵換武器
雙匕首 → 長槍 → 雙槍
每次切換冷卻 5 秒
普攻中切換:武器連擊
隱身:3 秒,普攻瞬身背刺
招式二跟著武器變化
迴旋斬 / 架式反擊 / 賦魔
升級系統:暫停選卡牌
卡牌效果整場保留",
	},
]

## 雙方選到的角色索引。直接執行對戰場景時使用這組預設值。
static var selection: Array[int] = [0, 1]
## 雙方選到的型態:0 是角色原本的樣子,1 以後是該角色 "forms" 裡的第幾個。
static var forms: Array[int] = [0, 0]
## 選角畫面上次看的是哪個系列(SERIES 的索引);-1 代表還沒選過,進選角畫面先看到系列清單。
static var series: int = -1
static var cpu_enabled: bool = true
## 每場對戰第一回合開打前要不要演雙方的開場演出(見 main.gd 的 _begin_intros)。測試時可以關掉,直接開打。
static var intros_enabled: bool = true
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
## 第 7 個原本是衝刺(已經拿掉),現在是「切換」(有武器切換的角色用)。
const NET_ACTIONS: Array[String] = ["left", "right", "up", "down", "attack", "jump", "swap", "special", "escape", "skill",
		"skill2", "super", "teleport"]
## 連線雙方的遊戲內容要一樣才能同步。改了會影響對戰結果的東西(招式數值、角色、同步的做法)就把這個數字加一,
## 版本不同的兩個人會在房間裡被擋下來,不會打到一半才不同步。
const NET_VERSION := 20
# 方向鍵是上下左右走動(場地有縱深);每一招有自己的按鍵,沒有「方向 + 按鍵」的組合。
# 防禦、衝刺、幽步已經拿掉:NET_ACTIONS 裡的 teleport 留著位置但沒有按鍵會按它。
# swap 是「切換」(成振宇換武器):P1 是 Y、P2 是數字鍵 7。
const P1_KEYS := {
	"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S,
	"attack": KEY_J, "jump": KEY_K,
	"skill": KEY_U, "skill2": KEY_I, "super": KEY_O,
	"special": KEY_L, "escape": KEY_H, "swap": KEY_Y,
}
const P2_KEYS := {
	"left": KEY_LEFT, "right": KEY_RIGHT, "up": KEY_UP, "down": KEY_DOWN,
	"attack": KEY_KP_1, "jump": KEY_KP_2,
	"skill": KEY_KP_4, "skill2": KEY_KP_5, "super": KEY_KP_6,
	"special": KEY_KP_3, "escape": KEY_KP_0, "swap": KEY_KP_7,
}
const PAD_BUTTONS := {
	"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
	"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN,
	"attack": JOY_BUTTON_X, "jump": JOY_BUTTON_A,
	"skill": JOY_BUTTON_LEFT_SHOULDER, "skill2": JOY_BUTTON_RIGHT_SHOULDER, "super": JOY_BUTTON_Y,
	"special": JOY_BUTTON_B, "escape": JOY_BUTTON_RIGHT_STICK, "swap": JOY_BUTTON_LEFT_STICK,
}
## 手把的左搖桿也可以走動:推過這個量才算。
const PAD_STICK := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
		"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0]}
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
	for action_name: String in PAD_STICK:
		var motion := InputEventJoypadMotion.new()
		motion.device = 0
		motion.axis = PAD_STICK[action_name][0]
		motion.axis_value = PAD_STICK[action_name][1]
		InputMap.action_add_event(_ensure_action(player_id, action_name), motion)


static func _ensure_action(player_id: int, action_name: String) -> String:
	var action_id := action(player_id, action_name)
	if not InputMap.has_action(action_id):
		InputMap.add_action(action_id)
	return action_id
