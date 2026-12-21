extends RefCounted
# 战斗实时统计与战后「本局最佳植物 / 输出榜」面板

const D = preload("res://scripts/data.gd")
const UI = preload("res://scripts/ui.gd")

class PlantMiniIcon extends Control:
	var pid := ""
	func _draw() -> void:
		if pid != "":
			G.draw_spr_fit(self, pid, Rect2(Vector2(2, 2), size - Vector2(4, 4)))

var by_plant: Dictionary = {}   # pid -> {"damage": float, "dew": int, "kills": int, "planted": int}
var total_kills := 0
var total_planted := 0
var dew_got := 0
var dew_spent := 0

func _entry(pid: String) -> Dictionary:
	if not by_plant.has(pid):
		by_plant[pid] = {"damage": 0.0, "dew": 0, "kills": 0, "planted": 0}
	return by_plant[pid]

func record_dmg(pid: String, dmg: float, killed: bool) -> void:
	if pid != "":
		var e := _entry(pid)
		e["damage"] = float(e["damage"]) + maxf(0.0, dmg)
		if killed:
			e["kills"] = int(e["kills"]) + 1
	if killed:
		total_kills += 1

func record_dew(pid: String, amount: int) -> void:
	if pid != "" and amount > 0:
		var e := _entry(pid)
		e["dew"] = int(e["dew"]) + amount

func record_planted(pid: String) -> void:
	if pid != "":
		var e := _entry(pid)
		e["planted"] = int(e["planted"]) + 1
	total_planted += 1

func record_dew_got(v: int) -> void:
	dew_got += v

func record_dew_spent(v: int) -> void:
	dew_spent += v

func to_dict() -> Dictionary:
	return {
		"by_plant": by_plant.duplicate(true),
		"total_kills": total_kills,
		"total_planted": total_planted,
		"dew_got": dew_got,
		"dew_spent": dew_spent,
	}

func from_dict(d: Dictionary) -> void:
	by_plant = {}
	if d.get("by_plant") is Dictionary:
		for k in (d["by_plant"] as Dictionary).keys():
			var e = d["by_plant"][k]
			if e is Dictionary:
				by_plant[str(k)] = {
					"damage": float(e.get("damage", 0.0)),
					"dew": int(e.get("dew", 0)),
					"kills": int(e.get("kills", 0)),
					"planted": int(e.get("planted", 0)),
				}
	total_kills = int(d.get("total_kills", 0))
	total_planted = int(d.get("total_planted", 0))
	dew_got = int(d.get("dew_got", 0))
	dew_spent = int(d.get("dew_spent", 0))

func _plant_name(pid: String) -> String:
	return str(D.PLANTS[pid]["name"]) if D.PLANTS.has(pid) else pid

func _mvp_score(e: Dictionary) -> float:
	return float(e["damage"]) + float(e["dew"]) * 6.0 + float(e["kills"]) * 45.0

func _fmt_num(n: int) -> String:
	if n >= 10000:
		return "%.1fw" % (float(n) / 10000.0)
	return str(n)

func _pick_mvp() -> String:
	var best_pid := ""
	var best_sc := 0.0
	for pid in by_plant.keys():
		var sc := _mvp_score(by_plant[pid])
		if sc > best_sc:
			best_sc = sc
			best_pid = str(pid)
	return best_pid

func _top_by(field: String, limit: int = 3) -> Array:
	var arr: Array = []
	for pid in by_plant.keys():
		var v := float(by_plant[pid][field])
		if v > 0.0:
			arr.append([str(pid), v])
	arr.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	return arr.slice(0, mini(limit, arr.size()))

func _make_mini_icon(pid: String, sz: float) -> Control:
	var ic := PlantMiniIcon.new()
	ic.pid = pid
	ic.custom_minimum_size = Vector2(sz, sz)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic

func _make_rank_card(tag: String, tag_col: Color, pid: String, metric_txt: String, sub_txt: String) -> Control:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.95, 0.84, 0.95)
	sb.border_color = tag_col.darkened(0.15)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	pc.add_theme_stylebox_override("panel", sb)
	pc.custom_minimum_size = Vector2(168, 64)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	pc.add_child(hb)

	hb.add_child(_make_mini_icon(pid, 40.0))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)

	var tl := UI.label(tag, 12, tag_col.darkened(0.18), true)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(tl)

	var nl := UI.label(_plant_name(pid), 15, Color(0.32, 0.18, 0.06), true)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(nl)

	var ml := UI.label(metric_txt + ((" · " + sub_txt) if sub_txt != "" else ""), 13, Color(0.52, 0.30, 0.10))
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(ml)
	return pc

func build_end_card() -> Control:
	var panel := PanelContainer.new()
	var psb: StyleBox = UI.wood("wood_card", 12.0)
	panel.add_theme_stylebox_override("panel", psb)
	panel.custom_minimum_size = Vector2(540, 0)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	# 顶部标题与总览
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	vb.add_child(top)
	var hdr := UI.label("🏆 本局最佳植物", 20, Color(0.40, 0.22, 0.06), true)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top.add_child(hdr)
	var sum_lbl := UI.label("击杀 %d  ·  种植 %d  ·  露珠 +%d / -%d" % [total_kills, total_planted, dew_got, dew_spent], 14, Color(0.48, 0.33, 0.16), true)
	sum_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sum_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sum_lbl)

	var mvp_pid := _pick_mvp()
	if mvp_pid != "":
		var me: Dictionary = by_plant[mvp_pid]
		var mvp_box := PanelContainer.new()
		var msb := StyleBoxFlat.new()
		msb.bg_color = Color(1.0, 0.93, 0.68, 0.92)
		msb.border_color = Color(0.86, 0.58, 0.12)
		msb.set_border_width_all(2)
		msb.set_corner_radius_all(12)
		msb.content_margin_left = 10
		msb.content_margin_right = 12
		msb.content_margin_top = 4
		msb.content_margin_bottom = 4
		mvp_box.add_theme_stylebox_override("panel", msb)
		vb.add_child(mvp_box)

		var mhb := HBoxContainer.new()
		mhb.add_theme_constant_override("separation", 10)
		mhb.alignment = BoxContainer.ALIGNMENT_CENTER
		mvp_box.add_child(mhb)

		mhb.add_child(_make_mini_icon(mvp_pid, 44.0))

		var badge := PanelContainer.new()
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.90, 0.42, 0.12)
		bsb.set_corner_radius_all(8)
		bsb.content_margin_left = 7
		bsb.content_margin_right = 7
		bsb.content_margin_top = 2
		bsb.content_margin_bottom = 2
		badge.add_theme_stylebox_override("panel", bsb)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_child(UI.label("MVP", 14, Color(1.0, 0.97, 0.85), true))
		mhb.add_child(badge)

		var nm_lbl := UI.label(_plant_name(mvp_pid), 19, Color(0.36, 0.18, 0.04), true)
		mhb.add_child(nm_lbl)

		var parts: Array = []
		var d_val := int(round(float(me["damage"])))
		var w_val := int(me["dew"])
		var k_val := int(me["kills"])
		if d_val > 0:
			parts.append("输出 %s" % _fmt_num(d_val))
		if w_val > 0:
			parts.append("产露 %s" % _fmt_num(w_val))
		if k_val > 0:
			parts.append("击杀 %d" % k_val)
		if parts.is_empty():
			parts.append("种植 %d 株" % int(me["planted"]))
		var stat_lbl := UI.label("  ·  ".join(parts), 15, Color(0.55, 0.30, 0.08), true)
		stat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		mhb.add_child(stat_lbl)

	# 分类前三名卡片：输出榜 / 产露榜 / 击杀榜（若某项为空则用输出榜第 2、3 名补齐）
	var top_dmg := _top_by("damage", 3)
	var top_dew := _top_by("dew", 1)
	var top_kil := _top_by("kills", 1)
	var cards_data: Array = []
	var used_dmg_idx := 0
	if not top_dmg.is_empty():
		var p0: String = str(top_dmg[0][0])
		var k0 := int(by_plant[p0]["kills"])
		cards_data.append(["输出王", Color(0.92, 0.40, 0.18), p0, "%s伤" % _fmt_num(int(round(float(top_dmg[0][1])))), ("%d杀" % k0) if k0 > 0 else ""])
		used_dmg_idx = 1
	if not top_dew.is_empty():
		var pd: String = str(top_dew[0][0])
		cards_data.append(["产露王", Color(0.18, 0.62, 0.85), pd, "+%s露" % _fmt_num(int(top_dew[0][1])), "%d株" % int(by_plant[pd]["planted"])])
	if not top_kil.is_empty():
		var pk: String = str(top_kil[0][0])
		cards_data.append(["击杀王", Color(0.75, 0.25, 0.35), pk, "%d击杀" % int(top_kil[0][1]), "%s伤" % _fmt_num(int(round(float(by_plant[pk]["damage"]))))])
	while cards_data.size() < 3 and used_dmg_idx < top_dmg.size():
		var px: String = str(top_dmg[used_dmg_idx][0])
		var kx := int(by_plant[px]["kills"])
		cards_data.append(["输出 #%d" % (used_dmg_idx + 1), Color(0.82, 0.48, 0.16), px, "%s伤" % _fmt_num(int(round(float(top_dmg[used_dmg_idx][1])))), ("%d杀" % kx) if kx > 0 else ""])
		used_dmg_idx += 1

	if not cards_data.is_empty():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_child(row)
		for cd in cards_data:
			row.add_child(_make_rank_card(cd[0], cd[1], cd[2], cd[3], cd[4]))

	return panel
