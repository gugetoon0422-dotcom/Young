class_name Ui
## UI 공통 모양: 고풍스러운 바로크(디렉터 확정). 검붉은 판·와인빛 진홍에 청동·금선. 장식 부품 그림은 art/ui/kit/ 의 것을 쓴다.
## 기준은 docs/STANDARDS.md 의 UI 장. 화면을 그리는 스크립트가 여기의 색과 함수를 함께 쓴다.

const BASE := Color("0e0a0c")        # 가장 어두운 바탕
const PLATE := Color("1a0e12")       # 판(패널)의 색
const PLATE_HI := Color("5c1218")    # 고른 항목의 판
const GOLD := Color("d9b25f")        # 금선
const GOLD_HI := Color("f6e2a6")     # 밝은 금(강조, 고른 것)
const GOLD_DIM := Color("8a7440")    # 어두운 금(속선, 덜 중요한 것)
const TEXT := Color("f4efe6")        # 본문 글자(따뜻한 흰색)
const SUB := Color("c9c2dc")         # 덜 중요한 글자, 해설
const RIFT := Color("c04ad8")        # 균열·적의 색

static var title_font: Font          # 제목·이름표용 명조
static var body_font: Font           # 본문용 고딕(가는 것)
static var bold_font: Font           # 수치·버튼용 고딕(굵은 것)


static var kit_tex := {}            # UI 부품 그림 (이름 → 그림, 없으면 null)


## UI 부품 그림. 다듬은 것(art/ui/kit/)이 있으면 그것을, 없으면 막 만든 것(art/ui/kit/raw/)을 쓴다. 둘 다 없으면 null
static func kit(name: String) -> Texture2D:
	if not kit_tex.has(name):
		kit_tex[name] = null
		for dir in ["res://art/ui/kit/", "res://art/ui/kit/raw/"]:
			if ResourceLoader.exists(dir + name + ".png"):
				kit_tex[name] = ImageTexture.create_from_image(load(dir + name + ".png").get_image())  # 투명 정보를 잃지 않게 그림 데이터에서 만든다
				break
	return kit_tex[name]


static var pictures := {}           # 큰 그림(배경 등): 경로 → 그림(없으면 null)


## 그림 파일을 읽는다(한 번 읽으면 기억해 둔다). 없으면 null
static func picture(path: String) -> Texture2D:
	if not pictures.has(path):
		pictures[path] = load(path) if ResourceLoader.exists(path) else null
	return pictures[path]


static var kit_info := {}           # 부품의 9분할 여백과 조각 (art/ui/kit/kit.json)


## 다듬은 부품을 9분할로 그린다: 귀퉁이 장식은 그대로 두고 가운데만 늘린다. 조각(위·아래 가운데 장식)이 있으면 얹는다.
## 그 부품이 없으면 false 를 돌려준다
static func frame(ci: CanvasItem, name: String, r: Rect2, mod := Color.WHITE) -> bool:
	if kit_info.is_empty() and FileAccess.file_exists("res://art/ui/kit/kit.json"):
		kit_info = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui/kit/kit.json"))
	var info: Dictionary = kit_info.get(name, {})
	var tex := kit(name)
	if info.is_empty() or tex == null:
		return false
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.modulate_color = mod
	var m: Array = info["margin"]
	box.texture_margin_left = m[0]
	box.texture_margin_top = m[1]
	box.texture_margin_right = m[2]
	box.texture_margin_bottom = m[3]
	ci.draw_style_box(box, r)
	var pieces: Dictionary = info.get("pieces", {})
	for where in pieces.keys():
		var pt := kit(String(pieces[where]["file"]).trim_suffix(".png"))
		if pt == null:
			continue
		var sz := Vector2(pt.get_width(), pt.get_height())
		var pos := Vector2(r.position.x + (r.size.x - sz.x) * 0.5, r.position.y)
		match where:
			"bottom":
				pos.y = r.end.y - sz.y
			"left":
				pos = Vector2(r.position.x, r.position.y + (r.size.y - sz.y) * 0.5)
			"right":
				pos = Vector2(r.end.x - sz.x, r.position.y + (r.size.y - sz.y) * 0.5)
			"center":
				pos.y = r.position.y + (r.size.y - sz.y) * 0.5
		ci.draw_texture(pt, pos, mod)
	return true


static func load_fonts() -> void:
	if title_font == null:
		title_font = load("res://fonts/DNFForgedBlade-Medium.otf")
		body_font = load("res://fonts/NexonLv1Gothic-Regular.otf")
		bold_font = load("res://fonts/NexonLv1Gothic-Bold.otf")


## 글자가 틀 안쪽 너비(max_w)를 넘지 않게 크기를 줄여서 돌려준다. 틀에 꽉 차거나 넘치지 않게 하려고 쓴다
static func fit(font: Font, s: String, size: int, max_w: float, min_size := 14) -> int:
	while size > min_size and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
		size -= 1
	return size


## 네 모서리를 비스듬히 깎은 판의 꼭짓점들
static func cut_rect(r: Rect2, cut: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([
		Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])


static func _loop(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, col, w)


## 작은 마름모(문장 장식)
static func diamond(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)


## 판: 모서리를 깎은 짙은 판 + 금선 + 속선 + 네 모서리의 마름모. on 이면 고른 상태(밝은 금)
static func plate(ci: CanvasItem, r: Rect2, on := false, alpha := 0.94, cut := 18.0) -> void:
	var fill := PLATE_HI if on else PLATE
	ci.draw_colored_polygon(cut_rect(r, cut), Color(fill, alpha))
	_loop(ci, cut_rect(r, cut), GOLD_HI if on else GOLD, 3.0 if on else 2.0)
	_loop(ci, cut_rect(r.grow(-9.0), maxf(4.0, cut - 5.0)), Color(GOLD_DIM, 0.7), 1.0)
	for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var inward: Vector2 = (r.get_center() - c).sign()
		diamond(ci, c + inward * (cut * 0.5), 5.0, GOLD_HI if on else GOLD)


## 양 끝이 뾰족한 띠(이름표, 선택지)
static func ribbon(ci: CanvasItem, r: Rect2, on := false, alpha := 0.96) -> void:
	var tip := r.size.y * 0.5
	var pts := PackedVector2Array([
		Vector2(r.position.x + tip, r.position.y), Vector2(r.end.x - tip, r.position.y), Vector2(r.end.x, r.position.y + tip),
		Vector2(r.end.x - tip, r.end.y), Vector2(r.position.x + tip, r.end.y), Vector2(r.position.x, r.position.y + tip)])
	ci.draw_colored_polygon(pts, Color(PLATE_HI if on else PLATE, alpha))
	_loop(ci, pts, GOLD_HI if on else GOLD, 3.0 if on else 2.0)
	if on:
		diamond(ci, Vector2(r.position.x - 16.0, r.position.y + tip), 7.0, GOLD_HI)
		diamond(ci, Vector2(r.end.x + 16.0, r.position.y + tip), 7.0, GOLD_HI)


## 가운데에 마름모가 있는 가는 금선(구분선)
static func rule(ci: CanvasItem, from: Vector2, width: float, col := GOLD_DIM) -> void:
	var mid := from + Vector2(width * 0.5, 0)
	ci.draw_line(from, mid - Vector2(14, 0), col, 1.0)
	ci.draw_line(mid + Vector2(14, 0), from + Vector2(width, 0), col, 1.0)
	diamond(ci, mid, 5.0, col)


## 위에서 아래로 짙어지는 그늘(글자가 그림에 묻히지 않게)
static func shade(ci: CanvasItem, r: Rect2, top_alpha: float, bottom_alpha: float) -> void:
	var a := Color(BASE, top_alpha)
	var b := Color(BASE, bottom_alpha)
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b]))


## 글자. 테두리 없이 옅은 그림자만 둔다(금박 느낌을 살리려고)
static func text(ci: CanvasItem, font: Font, pos: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	ci.draw_string(font, pos + Vector2(0, 2), s, align, width, size, Color(0, 0, 0, 0.55))
	ci.draw_string(font, pos, s, align, width, size, col)


static var faces := {}              # 귀족 키 → 둥글게 자른 얼굴 그림

## 대화 일러스트에서 얼굴 둘레를 둥글게 잘라 낸 그림(둥근 테두리 안에 깐다). face = [가운데 x, 가운데 y, 반지름]
static func face(key: String, illust: Texture2D, f: Array) -> Texture2D:
	if not faces.has(key):
		faces[key] = null
		if illust != null:
			var src := illust.get_image()
			src.convert(Image.FORMAT_RGBA8)
			var r := int(float(f[2]) * 1.15)
			var cut := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
			cut.blit_rect(src, Rect2i(int(f[0]) - r, int(f[1]) - r, r * 2, r * 2), Vector2i.ZERO)
			var n := 160
			cut.resize(n, n, Image.INTERPOLATE_LANCZOS)
			for y in range(n):
				for x in range(n):
					var d := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length()
					if d > n * 0.5 - 1.5:
						var c := cut.get_pixel(x, y)
						c.a *= clampf(n * 0.5 - d, 0.0, 1.0)
						cut.set_pixel(x, y, c)
			faces[key] = ImageTexture.create_from_image(cut)
	return faces[key]


## 둥근 테두리 부품(medallion_*, portrait_ring_big, orb_frame)을 그린다. r = 화면에서의 자리(정사각형).
## 테두리의 안쪽 원(ring)에 bg 색 원을 깔고, inner 그림을 그 원에 맞춰(k 배) 넣은 뒤 테두리를 얹는다.
static func medallion(ci: CanvasItem, name: String, r: Rect2, bg: Color, inner: Texture2D = null, k := 1.0, mod := Color.WHITE) -> void:
	if kit_info.is_empty() and FileAccess.file_exists("res://art/ui/kit/kit.json"):
		kit_info = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui/kit/kit.json"))
	var info: Dictionary = kit_info.get(name, {})
	var tex := kit(name)
	if tex == null or not info.has("ring"):
		return
	var s: float = r.size.x / float(info["size"][0])
	var c: Vector2 = r.position + Vector2(info["ring"][0], info["ring"][1]) * s
	var rad: float = float(info["ring"][2]) * s
	if bg.a > 0.0:
		ci.draw_circle(c, rad, bg * mod)
	if inner != null:
		ci.draw_texture_rect(inner, Rect2(c - Vector2(rad, rad) * k, Vector2(rad, rad) * 2.0 * k), false, mod)
	ci.draw_texture_rect(tex, r, false, mod)
