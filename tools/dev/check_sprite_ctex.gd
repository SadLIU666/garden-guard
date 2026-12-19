extends SceneTree
# Sample art/sprites textures after import; report near-black opaque frames.
func _init() -> void:
	var dir := DirAccess.open("res://art/sprites")
	if dir == null:
		push_error("no sprites dir")
		quit(2)
		return
	var files: PackedStringArray = dir.get_files()
	var bad: Array = []
	var ok := 0
	var checked := 0
	for f in files:
		if not f.ends_with(".png"):
			continue
		var path := "res://art/sprites/%s" % f
		var tex: Texture2D = load(path)
		if tex == null:
			bad.append("%s:LOAD_FAIL" % f)
			continue
		var img: Image = tex.get_image()
		if img == null:
			# CompressedTexture2D may need decompress
			img = Image.new()
			# try ResourceLoader
			bad.append("%s:NO_IMAGE" % f)
			continue
		checked += 1
		var w := img.get_width()
		var h := img.get_height()
		var n := w * h
		if n <= 0:
			bad.append("%s:EMPTY" % f)
			continue
		var dark := 0
		var opaque := 0
		for y in h:
			for x in w:
				var c := img.get_pixel(x, y)
				if c.a > 0.8:
					opaque += 1
					if c.r + c.g + c.b < 0.15:
						dark += 1
		var opaque_frac := float(opaque) / float(n)
		var dark_of_opaque := float(dark) / float(maxi(opaque, 1))
		if opaque_frac > 0.5 and dark_of_opaque > 0.85:
			bad.append("%s:opaque=%.2f dark=%.2f" % [f, opaque_frac, dark_of_opaque])
		else:
			ok += 1
	print("CTEX_CHECK checked=%d ok=%d bad=%d" % [checked, ok, bad.size()])
	for b in bad:
		print("BAD ", b)
	quit(0 if bad.is_empty() else 1)
