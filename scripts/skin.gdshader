shader_type canvas_item;
// v1.2 植物皮肤：在 HSV 空间里改颜色。mode 0 全身 / 1 只改叶子 / 2 只改花朵和身体（眼睛、高光不动）
uniform int mode = 0;
uniform float shift = 0.0;
uniform float set_hue = -1.0;
uniform float sat = 1.0;
uniform float val = 1.0;
uniform vec3 tint = vec3(1.0);

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// 只处理角色精灵这样的大贴图，血条、光圈这些纯色绘制保持原样
	if (TEXTURE_PIXEL_SIZE.x < 0.006) {
		vec3 h = rgb2hsv(c.rgb);
		float leaf = smoothstep(0.16, 0.21, h.x) * (1.0 - smoothstep(0.46, 0.52, h.x)) * smoothstep(0.12, 0.25, h.y);
		float m = 1.0;
		if (mode == 1) {
			m = leaf;
		} else if (mode == 2) {
			m = (1.0 - leaf) * smoothstep(0.1, 0.25, h.y);
		}
		vec3 n = h;
		n.x = set_hue >= 0.0 ? set_hue : fract(h.x + shift);
		n.y = clamp(h.y * sat, 0.0, 1.0);
		n.z = clamp(h.z * val, 0.0, 1.0);
		vec3 rgb = hsv2rgb(n) * tint;
		c.rgb = mix(c.rgb, rgb, m);
	}
	COLOR = c * COLOR;
}
