class_name RankBadge
extends Control
## 牌位的徽章:一面盾牌,顏色是牌位的顏色;盾面上的菱形是小階(III 一顆、II 兩顆、I 三顆)。
## 大師以上盾牌兩側多一對翅膀,傳說頭上再多一頂皇冠。照控制項的大小畫,不用圖檔。

const SHIELD: Array[Vector2] = [
	Vector2(-0.34, -0.36), Vector2(0.34, -0.36), Vector2(0.38, -0.02), Vector2(0.27, 0.24), Vector2(0.0, 0.44),
	Vector2(-0.27, 0.24), Vector2(-0.38, -0.02),
]
const WING: Array[Vector2] = [Vector2(0.3, -0.3), Vector2(0.5, -0.38), Vector2(0.46, -0.08), Vector2(0.4, 0.1), Vector2(0.3, 0.12)]
const CROWN: Array[Vector2] = [
	Vector2(-0.2, -0.36), Vector2(-0.24, -0.5), Vector2(-0.1, -0.42), Vector2(0.0, -0.52), Vector2(0.1, -0.42),
	Vector2(0.24, -0.5), Vector2(0.2, -0.36),
]

var rating := 0: set = set_rating


func _init(start_rating: int = 0, side: float = 64.0) -> void:
	rating = start_rating
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_rating(value: int) -> void:
	rating = value
	queue_redraw()


func _draw() -> void:
	var side := minf(size.x, size.y)
	var center := size / 2.0 + Vector2(0, side * 0.03)
	var color: Color = Ranked.tier_info(rating).color
	var dark := color.darkened(0.55)
	var tier := Ranked.tier_of(rating)
	if tier >= Ranked.BOOST_TIER:
		for mirror: float in [1.0, -1.0]:
			draw_colored_polygon(_points(WING, center, side * 1.06, mirror), dark)
			draw_colored_polygon(_points(WING, center, side * 0.96, mirror), color.lightened(0.25))
	draw_colored_polygon(_points(SHIELD, center, side * 1.12), dark)
	draw_colored_polygon(_points(SHIELD, center, side), color)
	# 左半邊比較亮,盾面才有一點立體感
	var left: Array[Vector2] = [SHIELD[0], Vector2(0.0, -0.36), Vector2(0.0, 0.44), SHIELD[5], SHIELD[6]]
	draw_colored_polygon(_points(left, center, side), color.lightened(0.22))
	draw_colored_polygon(_points(SHIELD, center, side * 0.62), color.darkened(0.3))
	if tier >= Ranked.TIERS.size() - 1:
		draw_colored_polygon(_points(CROWN, center, side * 1.1), dark)
		draw_colored_polygon(_points(CROWN, center + Vector2(0, side * 0.02), side * 0.94), Color(1.0, 0.9, 0.45))
	# 小階:菱形排成一列
	var pips := Ranked.step_of(rating) % Ranked.DIVISIONS + 1
	var gap := side * 0.15
	for index in pips:
		var at := center + Vector2((index - (pips - 1) / 2.0) * gap, -side * 0.02)
		var half := side * 0.07
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -half * 1.4), at + Vector2(half, 0), at + Vector2(0, half * 1.4), at + Vector2(-half, 0)]),
				Color(1, 1, 1, 0.95))


func _points(shape: Array[Vector2], center: Vector2, side: float, mirror: float = 1.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point in shape:
		points.append(center + Vector2(point.x * mirror, point.y) * side)
	return points
