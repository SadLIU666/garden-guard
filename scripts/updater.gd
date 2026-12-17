extends Control
# v2.2 「检查更新」：查询 GitHub 最新 Release，比较版本，按平台下载并安装。
# 绝不读写或删除存档；下载文件只放在 user://updates/。
# 测试参数：--update-api=<url> 指定接口；--update-as=<版本> 假装当前版本；--update-dry 下载后只校验不安装；--update-auto 启动后自动检查。

const UI = preload("res://scripts/ui.gd")
const API := "https://api.github.com/repos/SadLIU666/garden-guard/releases/latest"
const RELEASES_PAGE := "https://github.com/SadLIU666/garden-guard/releases/latest"
const DL_DIR := "user://updates"

var panel: Control = null
var req: HTTPRequest = null
var latest: Dictionary = {}
var asset: Dictionary = {}
var dl_path := ""
var prog: ProgressBar = null
var prog_lbl: Label = null
var downloading := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = G.BASE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	check()

func cur_version() -> String:
	var fake := G.arg_value("--update-as", "")
	return (fake if fake != "" else G.VERSION).trim_prefix("v")

static func vparts(v: String) -> Array:
	var out: Array = []
	for p in v.trim_prefix("v").strip_edges().split("."):
		out.append(int(p))
	while out.size() < 3:
		out.append(0)
	return out

static func is_newer(remote: String, local: String) -> bool:
	var a := vparts(remote)
	var b := vparts(local)
	for i in 3:
		if a[i] != b[i]:
			return a[i] > b[i]
	return false

func _show(title: String, sub: String, buttons: Array, extra: Control = null) -> void:
	if panel != null and is_instance_valid(panel):
		panel.hide()
		UI.close(panel)
	panel = UI.panel(title, sub, buttons, extra, false)
	add_child(panel)

func _close_all() -> void:
	if panel != null and is_instance_valid(panel):
		UI.close(panel)
	panel = null
	UI.close(self)

func check() -> void:
	_show("检查更新", "正在连接 GitHub 检查最新版本…", [["取消", _close_all]])
	if req != null and is_instance_valid(req):
		UI.close(req)
	req = HTTPRequest.new()
	req.timeout = 12.0
	req.use_threads = true
	add_child(req)
	req.request_completed.connect(_on_check)
	var url := G.arg_value("--update-api", API)
	var err := req.request(url, ["User-Agent: GardenGuard-Updater", "Accept: application/vnd.github+json"])
	if err != OK:
		_fail("无法发起网络请求（错误码 %d）。" % err)

func _fail(why: String) -> void:
	_show("检查更新失败", why + "\n请检查网络连接后重试，或到 GitHub 发布页查看。", [
		["重试", func(): check()],
		["打开发布页", func(): OS.shell_open(RELEASES_PAGE)],
		["关闭", _close_all]])

func _on_check(result: int, code: int, _headers: PackedStringArray, body_bytes: PackedByteArray) -> void:
	if not is_inside_tree():
		return
	if result == HTTPRequest.RESULT_TIMEOUT:
		_fail("连接超时。")
		return
	if result != HTTPRequest.RESULT_SUCCESS:
		_fail("网络不可用或无法连接 GitHub。")
		return
	if code == 403 or code == 429:
		_fail("GitHub 暂时限制了访问，请稍后再试。")
		return
	if code != 200:
		_fail("服务器返回错误（HTTP %d）。" % code)
		return
	var data = JSON.parse_string(body_bytes.get_string_from_utf8())
	if not (data is Dictionary) or not (data as Dictionary).has("tag_name"):
		_fail("返回的数据无法识别。")
		return
	latest = data
	var tag := str(latest.get("tag_name", ""))
	var cur := cur_version()
	print("UPDATE check latest=", tag, " current=v", cur)
	if not is_newer(tag, cur):
		_show("检查更新", "已是最新版本 v%s。" % cur, [["好的", _close_all]])
		return
	var notes := _summary(str(latest.get("body", "")))
	var txt := "当前版本：v%s\n最新版本：%s\n\n%s" % [cur, tag, notes]
	_show("发现新版本", txt, [["更新", _start_update], ["以后再说", _close_all]])
	if OS.is_debug_build() and G.has_arg("--update-autogo"):
		await get_tree().create_timer(3.0).timeout
		_start_update()

func _summary(md: String) -> String:
	var lines: Array = []
	for raw in md.split("\n"):
		var l := raw.strip_edges()
		if l == "":
			continue
		l = l.replace("#", "").replace("**", "").replace("\u0060", "").strip_edges()
		if l.begins_with("- "):
			l = "· " + l.substr(2)
		if l.length() > 17:
			l = l.substr(0, 17) + "……"
		lines.append(l)
		if lines.size() >= 4:
			lines.append("……（完整说明见发布页）")
			break
	var s := "\n".join(lines)
	return s if s != "" else "（没有更新说明）"

func platform_kind() -> String:
	var forced := G.arg_value("--update-platform", "")
	if forced != "":
		return forced
	if OS.has_feature("web"):
		return "web"
	if OS.has_feature("android"):
		return "android"
	if OS.has_feature("windows"):
		var dir := OS.get_executable_path().get_base_dir()
		return "win_setup" if FileAccess.file_exists(dir.path_join("Uninstall.exe")) else "win_portable"
	return "linux"

func _pick_asset(kind: String) -> Dictionary:
	var want := ""
	match kind:
		"win_setup": want = "Windows-Setup.exe"
		"win_portable": want = "Windows-Portable.zip"
		"linux": want = "Linux-x86_64.zip"
		"android":
			var arm32 := false
			for f in ["armeabi-v7a", "arm32", "x86_32"]:
				if OS.has_feature(f):
					arm32 = true
			if OS.has_feature("arm64") or OS.has_feature("x86_64"):
				arm32 = false
			want = "Android-armv7-32bit.apk" if arm32 else "Android.apk"
		"web": want = "Web.zip"
	for a in latest.get("assets", []):
		if str(a.get("name", "")).ends_with(want):
			return a
	return {}

func _start_update() -> void:
	if panel != null and is_instance_valid(panel):
		panel.hide()
		UI.close(panel)
		panel = null
	var kind := platform_kind()
	if kind == "web":
		_show("更新网页版", "网页版会自动使用最新版本。\n点「刷新页面」重新加载即可。", [
			["刷新页面", func(): JavaScriptBridge.eval("location.reload(true)", true)],
			["打开发布页", func(): OS.shell_open(RELEASES_PAGE)],
			["关闭", _close_all]])
		return
	asset = _pick_asset(kind)
	if asset.is_empty():
		_show("无法自动更新", "最新版本里没有适合本平台的安装包，请到发布页手动下载。", [
			["打开发布页", func(): OS.shell_open(RELEASES_PAGE)], ["关闭", _close_all]])
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DL_DIR))
	dl_path = DL_DIR.path_join(str(asset["name"]))
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	prog = ProgressBar.new()
	prog.custom_minimum_size = Vector2(520, 28)
	prog.min_value = 0
	prog.max_value = 100
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(0.80, 0.74, 0.60)
	sbg.set_corner_radius_all(8)
	var sfg := StyleBoxFlat.new()
	sfg.bg_color = Color(0.36, 0.62, 0.28)
	sfg.set_corner_radius_all(8)
	prog.add_theme_stylebox_override("background", sbg)
	prog.add_theme_stylebox_override("fill", sfg)
	prog.show_percentage = false
	box.add_child(prog)
	prog_lbl = UI.label("准备下载…", 20, Color(0.35, 0.28, 0.18))
	box.add_child(prog_lbl)
	_show("正在下载更新", "%s\n存档不会受到影响。" % str(asset["name"]), [["取消下载", _cancel_download]], box)
	if req != null and is_instance_valid(req):
		UI.close(req)
	req = HTTPRequest.new()
	req.use_threads = true
	req.download_file = dl_path
	add_child(req)
	req.request_completed.connect(_on_download)
	downloading = true
	var err := req.request(str(asset["browser_download_url"]), ["User-Agent: GardenGuard-Updater"])
	if err != OK:
		downloading = false
		_dl_fail("无法开始下载（错误码 %d）。" % err)

func _cancel_download() -> void:
	if req != null and is_instance_valid(req):
		req.cancel_request()
	downloading = false
	_close_all()

func _process(_d: float) -> void:
	if not downloading or req == null or not is_instance_valid(req) or prog == null or not is_instance_valid(prog):
		return
	var got := req.get_downloaded_bytes()
	var total := req.get_body_size()
	if total <= 0:
		total = int(asset.get("size", 0))
	if total > 0:
		prog.value = clampf(100.0 * float(got) / float(total), 0.0, 100.0)
		prog_lbl.text = "%.1f / %.1f MB（%d%%）" % [got / 1048576.0, total / 1048576.0, int(prog.value)]
	else:
		prog_lbl.text = "%.1f MB" % (got / 1048576.0)

func _dl_fail(why: String) -> void:
	_show("下载失败", why + "\n可以重试，或到发布页手动下载。", [
		["重试", _start_update],
		["打开发布页", func(): OS.shell_open(str(latest.get("html_url", RELEASES_PAGE)))],
		["关闭", _close_all]])

func _on_download(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	if not downloading:
		return
	downloading = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_dl_fail("下载中断（结果 %d，HTTP %d）。" % [result, code])
		return
	var abs_dl := ProjectSettings.globalize_path(dl_path)
	var digest := str(asset.get("digest", "")) if asset.get("digest") != null else ""
	if digest.begins_with("sha256:"):
		var f := FileAccess.open(dl_path, FileAccess.READ)
		if f == null:
			_dl_fail("找不到下载的文件。")
			return
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		while f.get_position() < f.get_length():
			ctx.update(f.get_buffer(mini(1 << 20, f.get_length() - f.get_position())))
		f.close()
		var hex := ctx.finish().hex_encode()
		if hex != digest.trim_prefix("sha256:"):
			DirAccess.remove_absolute(abs_dl)
			_dl_fail("文件校验失败（SHA-256 不一致），已删除下载文件。")
			return
		print("UPDATE sha256 OK ", hex)
	var expect := int(asset.get("size", 0))
	var got_size := 0
	var ff := FileAccess.open(dl_path, FileAccess.READ)
	if ff != null:
		got_size = ff.get_length()
		ff.close()
	if expect > 0 and got_size != expect:
		_dl_fail("下载的文件大小不正确。")
		return
	print("UPDATE downloaded ", abs_dl, " size=", got_size)
	if G.has_arg("--update-dry"):
		_show("下载完成（测试）", "已下载并校验：%s\n测试模式，不进行安装。" % str(asset["name"]), [["关闭", _close_all]])
		return
	_install(platform_kind(), abs_dl)


# 用引擎自带的 ZIPReader 解压（不依赖 PowerShell / unzip），返回解压后的源目录（绝对路径）
func _extract_zip(zip_abs: String) -> String:
	var out_dir := DL_DIR.path_join("extract")
	var out_abs := ProjectSettings.globalize_path(out_dir)
	if DirAccess.dir_exists_absolute(out_abs):
		_rm_rf(out_abs)
	DirAccess.make_dir_recursive_absolute(out_abs)
	var zr := ZIPReader.new()
	if zr.open(zip_abs) != OK:
		return ""
	for name in zr.get_files():
		if name.ends_with("/"):
			continue
		if name.contains(".."):
			continue
		var dst := out_abs.path_join(name)
		DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
		var f := FileAccess.open(dst, FileAccess.WRITE)
		if f == null:
			zr.close()
			return ""
		f.store_buffer(zr.read_file(name))
		f.close()
	zr.close()
	var src := out_abs
	if DirAccess.dir_exists_absolute(out_abs.path_join("GardenGuard")):
		src = out_abs.path_join("GardenGuard")
	return src

func _rm_rf(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	d.include_hidden = true
	for sub in d.get_directories():
		_rm_rf(path.path_join(sub))
	for fn in d.get_files():
		DirAccess.remove_absolute(path.path_join(fn))
	DirAccess.remove_absolute(path)

func _writable(dir: String) -> bool:
	var p := dir.path_join(".gg_write_test")
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(p)
	return true

func _fallback_page(why: String) -> void:
	OS.shell_open(str(asset.get("browser_download_url", RELEASES_PAGE)))
	_show("请手动完成更新", why + "\n已在浏览器中打开下载链接，下载后覆盖安装即可，存档会保留。", [["关闭", _close_all]])

func _install(kind: String, abs_dl: String) -> void:
	print("UPDATE install kind=", kind, " exe=", OS.get_executable_path())
	var exe := OS.get_executable_path()
	var dir := exe.get_base_dir()
	var pid := OS.get_process_id()
	print("UPDATE pid=", pid)
	var tmp := ProjectSettings.globalize_path(DL_DIR)
	match kind:
		"win_setup":
			var e := OS.create_process(abs_dl, PackedStringArray())
			if e <= 0 and OS.shell_open(abs_dl) != OK:
				_fallback_page("无法启动安装程序。")
				return
			get_tree().quit()
		"win_portable":
			if not _writable(dir):
				_fallback_page("游戏所在文件夹不可写。")
				return
			var src := _extract_zip(abs_dl)
			if src == "":
				_fallback_page("解压更新包失败。")
				return
			var wsrc := src.replace("/", "\\")
			var bat := tmp.path_join("gg_update.bat")
			var wdir := dir.replace("/", "\\")
			var f := FileAccess.open(bat, FileAccess.WRITE)
			var lines := [
				"@echo off",
				"set PID=" + str(pid),
				":wait",
				"tasklist /FI \"PID eq %PID%\" 2>nul | find \"%PID%\" >nul",
				"if not errorlevel 1 (ping -n 2 127.0.0.1 >nul & goto wait)",
				"xcopy /E /Y /Q /H \"%GG_UPD_SRC%\\*\" \"%GG_UPD_DST%\" >nul",
				"start \"\" \"%GG_UPD_EXE%\"",
				"del \"%~f0\"",
				""]
			f.store_string("\r\n".join(lines))
			f.close()
			print("UPDATE bat written ", bat, " exists=", FileAccess.file_exists(bat))
			# 路径通过环境变量传递，避免中文路径（用户目录含「花园守卫战」）在 bat 里乱码
			OS.set_environment("GG_UPD_SRC", src.replace("/", "\\"))
			OS.set_environment("GG_UPD_DST", dir.replace("/", "\\"))
			OS.set_environment("GG_UPD_EXE", exe.replace("/", "\\"))
			var cp := OS.create_process("cmd.exe", PackedStringArray(["/C", "start", "", "/MIN", bat.replace("/", "\\")]))
			print("UPDATE bat launched pid=", cp, " path=", bat)
			get_tree().quit()
		"linux":
			if not _writable(dir):
				_fallback_page("游戏所在文件夹不可写。")
				return
			var lsrc := _extract_zip(abs_dl)
			if lsrc == "":
				_fallback_page("解压更新包失败。")
				return
			var sh := tmp.path_join("gg_update.sh")
			var f := FileAccess.open(sh, FileAccess.WRITE)
			var lines := [
				"#!/bin/sh",
				"PID=%d" % pid,
				"while kill -0 \"$PID\" 2>/dev/null; do sleep 0.3; done",
				"S='%s'" % lsrc,
				"cp -f \"$S\"/* '%s'/ || exit 1" % dir,
				"rm -rf \"$S\"",
				"chmod +x '%s'" % exe,
				"cd '%s' && '%s' >/dev/null 2>&1 &" % [dir, exe],
				"rm -f \"$0\"",
				""]
			f.store_string("\n".join(lines))
			f.close()
			FileAccess.set_unix_permissions(sh, 493)
			OS.create_process("/bin/sh", PackedStringArray([sh]))
			get_tree().quit()
		"android":
			if _android_install(abs_dl):
				_show("安装更新", "已打开系统安装界面，按提示安装即可。\n同一签名，会覆盖安装并保留存档。", [["关闭", _close_all]])
			else:
				_fallback_page("无法直接打开系统安装界面（可能需要先允许「安装未知应用」）。")

func _android_install(abs_dl: String) -> bool:
	if not Engine.has_singleton("JavaClassWrapper") or not Engine.has_singleton("AndroidRuntime"):
		return false
	var jcw = Engine.get_singleton("JavaClassWrapper")
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if activity == null:
		return false
	var Intent = jcw.wrap("android.content.Intent")
	var Uri = jcw.wrap("android.net.Uri")
	var FP = jcw.wrap("androidx.core.content.FileProvider")
	var JFile = jcw.wrap("java.io.File")
	var BuildVer = jcw.wrap("android.os.Build$VERSION")
	if Intent == null or FP == null or JFile == null:
		return false
	if BuildVer != null and int(BuildVer.SDK_INT) >= 26:
		var pm = activity.getPackageManager()
		if pm != null and not pm.canRequestPackageInstalls():
			var it = Intent.Intent("android.settings.MANAGE_UNKNOWN_APP_SOURCES", Uri.parse("package:" + activity.getPackageName()))
			activity.startActivity(it)
			return false
	var uri = FP.getUriForFile(activity, activity.getPackageName() + ".fileprovider", JFile.File(abs_dl))
	if uri == null:
		return false
	var intent = Intent.Intent("android.intent.action.VIEW")
	intent.setDataAndType(uri, "application/vnd.android.package-archive")
	intent.addFlags(1)
	intent.addFlags(268435456)
	activity.startActivity(intent)
	return true
