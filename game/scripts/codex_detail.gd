class_name CodexDetail
## 귀족 도감의 상세 화면(카드에서 Enter). 규격은 docs/UI_V2.md 2장. Menus 위에 그린다.

const MENU := [["상세", "DETAILS", ""], ["장비", "ARMOURY", "equip"], ["교류", "BONDS", "bond"]]
const INK := Color("2a2226")
const INK_SUB := Color("6a5c5e")
const IVORY := Color("f4ead6")
const GOLD := Color("b09260")


static func _head(m: Menus, y: float, ko: String, en: String) -> void:
	Ui.diamond(m, Vector2(1160, y - 9.0), 6.0, GOLD)
	m.draw_string(Ui.title_font, Vector2(1178, y), ko, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK)
	var w := Ui.title_font.get_string_size(ko, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	CodexList.spaced(m, Vector2(1190 + w, y - 2.0), en, 13, INK_SUB, 3.0)
	m.draw_line(Vector2(1196 + w + en.length() * 13.0, y - 9.0), Vector2(1840, y - 9.0), Color(GOLD, 0.8), 1.0)


static func _go(m: Menus, i: int) -> void:
	if MENU[i][2] == "equip":
		m.key(KEY_E)
	elif MENU[i][2] != "":
		m.bond_i = m.noble_i
		m.open(MENU[i][2])


static func draw(m: Menus) -> void:
	Ui.load_fonts()
	if m.nations.is_empty():
		m.nations = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui/nations.json"))
	var keys: Array = Chars.keys()
	m.noble_i = clampi(m.noble_i, 0, keys.size() - 1)
	var k: String = keys[m.noble_i]
	var c: Dictionary = Chars.LIST[k]
	var nat: Dictionary = m.nations.get(c["nation"], {})
	var has_nat := not nat.is_empty()
	var n_top := Color(nat["top"]) if has_nat else Color("3a3440")
	var n_bot := Color(nat["bottom"]) if has_nat else Color("7a7284")
	CodexList.paper(m, n_top, n_bot, 770.0, 520.0)
	var crest := CodexList.crest(m, c["nation"])
	if crest != null:  # 아주 흐린 문장: 색 면 위에 크게, 밝은 면 오른쪽 아래에 더 흐리게
		m.draw_texture_rect(crest, Rect2(10, 260, 560, 560), false, Color(1, 1, 1, 0.13))
		m.draw_texture_rect(crest, Rect2(1500, 640, 460, 460), false, Color(1, 1, 1, 0.07))
	CodexList.side(m, MENU, 0, -1, 200.0, func(i: int) -> void: _go(m, i))
	CodexList.topbar(m)
	# 인물: 색 면과 밝은 면의 경계에 걸쳐 크게
	var tex := m._codex_tex(k)
	if tex != null:
		var h := 1380.0
		var w := tex.get_width() * h / tex.get_height()
		var body := Rect2(730.0 - w * 0.5, 60.0, w, h)
		m.draw_texture_rect(tex, Rect2(body.position + Vector2(20, 16), body.size), false, Color(0, 0, 0, 0.22))
		m.draw_texture_rect(tex, body, false)
	# 양옆 화살표: 이전·다음 귀족
	var arrow := Ui.kit("arrow_right")
	if arrow != null and keys.size() > 1:
		for d in [-1, 1]:
			var ar := Rect2(1000 if d > 0 else 440 - 110, 520 - 30, 110, 59)
			var over := ar.has_point(m.mouse_pos)
			m.draw_set_transform(ar.get_center(), 0.0, Vector2(float(d), 1.0))
			m.draw_texture_rect(arrow, Rect2(-55, -30, 110, 59), false, Color(1, 1, 1, 1.0 if over else 0.85))
			m.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			m._hot(ar, func() -> void: pass, func() -> void: m.noble_i = (m.noble_i + keys.size() + d) % keys.size())
	# 대표 그림 바꾸기
	var labels: Array = m._codex_entry(k).get("labels", [])
	var pics: Array = m._codex_pics(k)
	if pics.size() > 1 and labels.size() == pics.size():
		var parts: Array = []
		var lw := 0.0
		for i in range(labels.size()):
			parts.append(labels[i])
			lw += Ui.bold_font.get_string_size(labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		lw += (labels.size() - 1) * 44.0
		var pr := Rect2(760.0 - lw * 0.5 - 60.0, 892, lw + 120.0, 48)
		m.draw_set_transform(pr.position, 0.0, Vector2(0.75, 0.75))  # 판을 0.75배로
		Ui.frame(m, "btn_dark", Rect2(0, 0, pr.size.x / 0.75, 64))
		m.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var cx := 760.0 - lw * 0.5
		for i in range(parts.size()):
			var cur: bool = i == m._codex_pick(k)
			m.draw_string(Ui.bold_font, Vector2(cx, 925), parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("f6e2a6") if cur else Color(1, 1, 1, 0.55))
			cx += Ui.bold_font.get_string_size(parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			if i < parts.size() - 1:
				m.draw_string(Ui.bold_font, Vector2(cx, 925), "·", HORIZONTAL_ALIGNMENT_CENTER, 44, 20, Color("d8c08c"))
				cx += 44.0
		m._hot(pr, func() -> void: pass, func() -> void: m.codex_pick[k] = (m._codex_pick(k) + 1) % labels.size())
	# 아래 얼굴 고르기
	var fx0 := 760.0 - (keys.size() - 1) * 46.0
	for i in range(keys.size()):
		var fk: String = keys[i]
		var on := i == m.noble_i
		var size := 104.0 if on else 80.0
		var fr := Rect2(fx0 + i * 92.0 - size * 0.5, 1000.0 - size * 0.5, size, size)
		var fn: Dictionary = m.nations.get(Chars.LIST[fk]["nation"], {})
		var face := Ui.face(fk, m.illust.get(fk), Chars.LIST[fk]["face"]) if m.illust.has(fk) else null
		Ui.medallion(m, "medallion_rose" if on else "medallion_plain", fr, Color(fn["top"]) if not fn.is_empty() else Color("3a3440"), face, 1.0, Color.WHITE if on else Color(0.75, 0.75, 0.75))
		m._hot(fr, func() -> void: pass, func() -> void: m.noble_i = i)
	# ── 오른쪽 정보 ──
	Ui.medallion(m, "medallion_rose", Rect2(1144, 96, 112, 112), n_top, crest, 0.82)
	var nsize := Ui.fit(Ui.title_font, c["full"], 64, 570.0, 36)
	m.draw_string(Ui.title_font, Vector2(1264, 150), c["full"], HORIZONTAL_ALIGNMENT_LEFT, -1, nsize, n_top)
	CodexList.spaced(m, Vector2(1268, 186), "NOBLE  ◆  %s" % (nat["en"] if has_nat else "—"), 15, INK_SUB, 3.5)
	var st: Dictionary = Save.data["chars"].get(k, {"lv": 1, "exp": 0})
	var lv := int(st.get("lv", 1))
	var need := Growth.need(lv)
	m.draw_string(Ui.title_font, Vector2(1160, 240), "Lv. %d" % lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK)
	m.draw_string(Ui.bold_font, Vector2(1540, 240), "%s / %s" % [CodexList._comma(int(st.get("exp", 0))), CodexList._comma(need)], HORIZONTAL_ALIGNMENT_RIGHT, 300, 18, INK_SUB)
	var gin: Array = Ui.kit_info["gauge_frame"]["inner"]
	var gr := Rect2(1150 + 30, 244 + gin[0], 700 - 60, gin[1] - gin[0])
	m.draw_rect(gr, Color(0.16, 0.12, 0.13, 0.85))
	var ek := clampf(float(st.get("exp", 0)) / need, 0.0, 1.0)
	if ek > 0.0:
		var fr2 := Rect2(gr.position, Vector2(gr.size.x * ek, gr.size.y))
		m.draw_polygon(PackedVector2Array([fr2.position, Vector2(fr2.end.x, fr2.position.y), fr2.end, Vector2(fr2.position.x, fr2.end.y)]), PackedColorArray([Color("f6e2a6"), Color("f6e2a6"), Color("be9650"), Color("be9650")]))
	Ui.frame(m, "gauge_frame", Rect2(1150, 244, 700, 56))
	# 한 줄 소개
	var note_w := clampf(Ui.bold_font.get_string_size(c["note"], HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 240.0, 420.0, 690.0)
	m.draw_set_transform(Vector2(1156, 306), 0.0, Vector2(0.9, 0.9))
	Ui.frame(m, "btn_crimson", Rect2(0, 0, note_w / 0.9, 64))
	m.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	m.draw_string(Ui.bold_font, Vector2(1156, 342), c["note"], HORIZONTAL_ALIGNMENT_CENTER, note_w, 21, IVORY)
	# 능력치
	_head(m, 420.0, "능력치", "STATUS")
	var stats := [["체력", "hp", c["hp"], 140.0, c["hp"]], ["공격력", "atk", c["atk"], 1.5, c["atk"] * 100.0], ["이동 속도", "speed", c["speed"], 700.0, c["speed"]],
		["공격 속도", "tempo", c["tempo"], 1.3, c["tempo"] * 100.0], ["사거리", "reach", c["reach"], 1.4, c["reach"] * 100.0]]
	var bar := StyleBoxFlat.new()
	bar.set_corner_radius_all(5)
	for i in range(stats.size()):
		var sy := 462.0 + i * 44.0
		var icon := Ui.kit("icon_" + String(stats[i][1]))
		if icon != null:
			m.draw_texture_rect(icon, Rect2(1160, sy - 18.0, 36, 36), false)
		m.draw_string(Ui.bold_font, Vector2(1210, sy + 8.0), stats[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, INK)
		m.draw_line(Vector2(1340, sy), Vector2(1700, sy), Color(GOLD, 0.35), 1.0)
		bar.bg_color = Color(INK, 0.92)
		m.draw_style_box(bar, Rect2(1380, sy - 5.0, 300, 10))
		bar.bg_color = n_bot
		m.draw_style_box(bar, Rect2(1380, sy - 5.0, 300.0 * clampf(float(stats[i][2]) / stats[i][3], 0.04, 1.0), 10))
		m.draw_string(Ui.bold_font, Vector2(1640, sy + 9.0), str(roundi(stats[i][4])), HORIZONTAL_ALIGNMENT_RIGHT, 200, 24, INK)
	# 기술
	_head(m, 700.0, "기술", "SKILLS")
	var moves := [["K", c["skill_names"][0], "기술 1", "atk"], ["L", c["skill_names"][1], "기술 2", "tempo"], ["오의", c["ult_name"], "오의", "reach"]]
	for i in range(moves.size()):
		var mx := 1160.0 + i * 230.0
		Ui.medallion(m, "medallion_plain", Rect2(mx, 716, 104, 104), n_bot.lerp(n_top, 0.25), Ui.kit("icon_" + String(moves[i][3])), 0.62)
		CodexList.out(m, Ui.title_font, Vector2(mx, 822), moves[i][0], 20, IVORY, Color(n_top, 0.95), 3, HORIZONTAL_ALIGNMENT_CENTER, 104)
		m.draw_string(Ui.bold_font, Vector2(mx + 114.0, 762), moves[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.fit(Ui.bold_font, moves[i][1], 22, 112.0, 15), INK)
		m.draw_string(Ui.bold_font, Vector2(mx + 114.0, 790), moves[i][2], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK_SUB)
	# 교대 효과, 소속과 무기
	m.draw_string(Ui.bold_font, Vector2(1160, 872), "교대 효과", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK_SUB)
	m.draw_string(Ui.bold_font, Vector2(1270, 872), c["buff_text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	var org := "%s   ·   %s   ·   %s" % [c["org"], c["weapon"], Chars.ROLE_NAMES[c["role"]]]
	m.draw_string(Ui.bold_font, Vector2(1160, 906), org, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.fit(Ui.bold_font, org, 18, 680.0, 13), INK_SUB)
	# 단추
	var btns := [["btn_gold", "스테이터스", Color("3a2410"), KEY_ENTER], ["btn_crimson", "장비", IVORY, KEY_E]]
	for i in range(btns.size()):
		var br := Rect2(1154 + i * 350, 930, 330, 64)
		var over := br.has_point(m.mouse_pos)
		Ui.frame(m, btns[i][0], br, Color(1.12, 1.12, 1.12) if over else Color.WHITE)
		m.draw_string(Ui.title_font, Vector2(br.position.x, br.position.y + 42.0), btns[i][1], HORIZONTAL_ALIGNMENT_CENTER, 330, 26, btns[i][2])
		var kc: int = btns[i][3]
		m._hot(br, func() -> void: pass, func() -> void: m.key(kc))
	var help := "↑ ↓  귀족      Enter  스테이터스      E  장비      Esc  목록으로"
	if pics.size() > 1:
		help = "← →  그림 바꾸기      " + help
	m.draw_string(Ui.bold_font, Vector2(1040, 1056), help, HORIZONTAL_ALIGNMENT_RIGHT, 820, 19, INK_SUB)
