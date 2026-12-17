extends "res://scripts/fun_base.gd"
# v2.1 趣味模式「露珠节拍」：露珠跟着音乐落下，在它碰到花朵的一瞬间按下对应的键

const LANES := ["dew", "marigold", "bell", "hyacinth"]
const KEYS := ["D", "F", "J", "K"]
const HIT_Y := 560.0
const TOP_Y := 120.0
const FALL := 1.6
const PERFECT := 0.07
const GOOD := 0.14
const BPM := 100.0

var notes: Array = []     # {t, lane, done}
var song_t := -1.0
var song_len := 76.8
var combo := 0
var best_combo := 0
var perfect := 0
var good := 0
var miss := 0
var pops: Array = []      # {lane, text, col, t}
var lane_atk := [-1.0, -1.0, -1.0, -1.0]
var lane_flash := [0.0, 0.0, 0.0, 0.0]
var _last := {}
var stream: AudioStream = null

func _setup() -> void:
	mode = "rhythm"
	title_text = "露珠节拍"
	music = "fun"
	rules = "四朵花排成一排，露珠会跟着音乐的节拍落下来。\n露珠碰到花的一瞬间，按下这一列的按键（D F J K，或方向键），手机上直接点这一列。\n越准分数越高，连击还有加成。准确率 50% / 75% / 90% 分别拿 1 / 2 / 3 颗星。"

func lane_x(i: int) -> float:
	return 640.0 + (float(i) - 1.5) * 150.0

func _start() -> void:
	var path := "res://music/rhythm.ogg"
	if ResourceLoader.exists(path):
		stream = load(path)
		song_len = stream.get_length()
	var beat := 60.0 / BPM
	var total := int(floor(song_len / beat))
	var r := RandomNumberGenerator.new()
	r.seed = 2101
	notes = []
	var last := -1
	var same := 0
	for b in range(4, total - 3):
		var bar := b / 4
		var in_b := (bar / 8) % 2 == 1
		var p := 0.72 if not in_b else 0.82
		if r.randf() < p:
			var ln := r.randi_range(0, 3)
			if ln == last:
				same += 1
				if same >= 2:
					ln = (ln + r.randi_range(1, 3)) % 4
					same = 0
			else:
				same = 0
			last = ln
			notes.append({"t": float(b) * beat, "lane": ln, "done": false})
			if r.randf() < 0.06:
				notes.append({"t": float(b) * beat, "lane": (ln + 2) % 4, "done": false})
		if in_b and b % 2 == 1 and r.randf() < 0.3:
			notes.append({"t": (float(b) + 0.5) * beat, "lane": r.randi_range(0, 3), "done": false})
	notes.sort_custom(func(a, c): return float(a["t"]) < float(c["t"]))
	combo = 0
	best_combo = 0
	perfect = 0
	good = 0
	miss = 0
	song_t = 0.0
	if stream != null and G.music != null:
		stream.loop = false
		G.music_name = "rhythm"
		G.music.stream = stream
		G.music.volume_db = 0.0
		G.music.play()

func _exit_tree() -> void:
	if stream != null:
		stream.loop = true

func _unhandled_input(ev: InputEvent) -> void:
	if state != "play":
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var k: int = ev.keycode
		var m := {KEY_D: 0, KEY_F: 1, KEY_J: 2, KEY_K: 3, KEY_LEFT: 0, KEY_DOWN: 1, KEY_UP: 2, KEY_RIGHT: 3, KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_4: 3}
		if m.has(k):
			_press(m[k])
			get_viewport().set_input_as_handled()

func _gui_input(ev: InputEvent) -> void:
	var pos := Vector2.INF
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		pos = ev.position
	elif ev is InputEventScreenTouch and ev.pressed:
		pos = ev.position
	if pos == Vector2.INF or state != "play" or pos.y < 100.0:
		return
	for i in 4:
		if absf(pos.x - lane_x(i)) < 75.0:
			# 触摸 + 模拟鼠标会重复：同一列 60ms 内只算一次
			var now := Time.get_ticks_msec()
			if now - int(_last.get(i, -1000)) < 60:
				return
			_last[i] = now
			_press(i)
			return

func _press(ln: int) -> void:
	lane_flash[ln] = 0.12
	var best = null
	var bd := 9.0
	for n in notes:
		if n["done"] or int(n["lane"]) != ln:
			continue
		var d := absf(float(n["t"]) - song_t)
		if d < bd:
			bd = d
			best = n
		if float(n["t"]) > song_t + GOOD:
			break
	if best == null or bd > GOOD:
		return
	best["done"] = true
	combo += 1
	best_combo = maxi(best_combo, combo)
	var mul := 1.0 + minf(1.0, float(combo) / 20.0)
	if bd <= PERFECT:
		perfect += 1
		score += int(100.0 * mul)
		pops.append({"lane": ln, "text": "完美", "col": Color(1, 0.9, 0.3), "t": 0.6})
		G.play("beat_hit", 0.0)
	else:
		good += 1
		score += int(50.0 * mul)
		pops.append({"lane": ln, "text": "不错", "col": Color(0.6, 0.95, 0.6), "t": 0.6})
		G.play("beat_good", 0.0)
	lane_atk[ln] = 0.0

func _tick(delta: float) -> void:
	song_t += delta
	if stream != null and G.music != null and G.music.playing and G.music.stream == stream:
		var p := G.music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		if absf(p - song_t) < 0.25:
			song_t = lerpf(song_t, p, 0.1)
	for n in notes:
		if not n["done"] and float(n["t"]) < song_t - GOOD:
			n["done"] = true
			n["missed"] = true
			miss += 1
			combo = 0
			pops.append({"lane": int(n["lane"]), "text": "错过", "col": Color(0.8, 0.8, 0.85), "t": 0.6})
			G.play("beat_miss", 0.05)
	for i in 4:
		lane_flash[i] = maxf(0.0, lane_flash[i] - delta)
		if lane_atk[i] >= 0.0:
			lane_atk[i] += delta
			if lane_atk[i] * G.ANIM_FPS * 1.5 >= 8.0:
				lane_atk[i] = -1.0
	for p in pops:
		p["t"] = float(p["t"]) - delta
	pops = pops.filter(func(p): return float(p["t"]) > 0.0)
	if not notes.is_empty() and song_t > float(notes[-1]["t"]) + 1.5:
		var acc := _acc()
		var st := 0
		for th in [0.5, 0.75, 0.9]:
			if acc >= th:
				st += 1
		_finish(st, score, "演奏结束！" if st > 0 else "节奏没跟上…", "准确率 %d%% · 完美 %d · 不错 %d · 错过 %d\n最高连击 %d · 得分 %d" % [int(acc * 100.0), perfect, good, miss, best_combo, score])

func _acc() -> float:
	var judged := perfect + good + miss
	if judged <= 0:
		return 1.0 if state == "play" else 0.0
	return (float(perfect) + 0.6 * float(good)) / float(judged)

func _auto_tick(_delta: float) -> void:
	for n in notes:
		if not n["done"] and absf(float(n["t"]) - song_t) < 0.02:
			_press(int(n["lane"]))

func _draw() -> void:
	draw_bg_tex(5, 0.45)
	var o := G.off()
	# 节拍脉冲
	var beat := 60.0 / BPM
	var ph := fposmod(song_t, beat) / beat if song_t >= 0.0 else 1.0
	for i in 4:
		var x := lane_x(i)
		var r := Rect2(x - 66, 100, 132, 560)
		draw_rect(r, Color(1, 1, 1, 0.08 + lane_flash[i] * 1.5))
		draw_rect(r, Color(1, 1, 1, 0.25), false, 2.0)
	draw_rect(Rect2(lane_x(0) - 80, HIT_Y - 4, lane_x(3) - lane_x(0) + 160, 8), Color(1, 0.95, 0.6, 0.45 + 0.4 * (1.0 - ph)))
	# 花
	for i in 4:
		var x := lane_x(i)
		var feet := Vector2(x, 650)
		draw_circle(Vector2(x, HIT_Y), 40.0 + 6.0 * (1.0 - ph), Color(1, 1, 1, 0.12))
		draw_arc(Vector2(x, HIT_Y), 40.0, 0, TAU, 32, Color(1, 1, 1, 0.7), 3.0)
		G.draw_shadow(self, feet, 40, 10)
		var atk := int(lane_atk[i] * G.ANIM_FPS * 1.5) if lane_atk[i] >= 0.0 else -1
		G.draw_spr(self, LANES[i], int(t * G.ANIM_FPS + i * 2), feet, 0.85, Color.WHITE, atk)
		draw_pill(Rect2(x - 26, 668, 52, 34), KEYS[i] if not G.is_touch() else str(i + 1), 20)
	# 露珠
	for n in notes:
		if n["done"]:
			continue
		var dt := float(n["t"]) - song_t
		if dt > FALL:
			break
		var y := HIT_Y - dt / FALL * (HIT_Y - TOP_Y)
		G.draw_spr(self, "proj_dew", 0, Vector2(lane_x(int(n["lane"])), y + 30.0), 1.4)
	for p in pops:
		var a := clampf(float(p["t"]) / 0.3, 0.0, 1.0)
		var c: Color = p["col"]
		c.a = a
		draw_string(G.font_bold, Vector2(lane_x(int(p["lane"])) - 60, HIT_Y - 70 - (0.6 - float(p["t"])) * 60.0), str(p["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 32, c)
	# HUD
	draw_pill(Rect2(960, 104, 280, 42), "得分 %d" % score, 24)
	draw_pill(Rect2(40, 104, 220, 42), "连击 %d" % combo, 24, Color(0.25, 0.14, 0.06, 0.8), Color(1, 0.9, 0.4) if combo >= 10 else Color(1, 0.95, 0.8))
	draw_pill(Rect2(40, 154, 220, 36), "准确率 %d%%" % int(_acc() * 100.0), 18)
	var k := clampf(song_t / maxf(1.0, song_len), 0.0, 1.0)
	draw_rect(Rect2(960, 156, 280, 10), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(960, 156, 280 * k, 10), Color(0.55, 0.85, 1.0))
