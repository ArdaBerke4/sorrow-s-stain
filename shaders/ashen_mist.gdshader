shader_type canvas_item;

// Whisper-soft pale ashen mist drifting slowly across the gothic ruins & meadow.
// Keeps pixel art crisp while adding a haunting, pale-ash ethereal atmosphere.
uniform vec4 mist_color : source_color = vec4(0.74, 0.76, 0.82, 0.16);
uniform float drift_speed : hint_range(0.0, 0.5) = 0.022;
uniform float vertical_fade_top : hint_range(0.0, 1.0) = 0.12;
uniform float vertical_fade_bottom : hint_range(0.0, 1.0) = 0.88;
uniform float pixel_steps : hint_range(32.0, 480.0) = 192.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 3; i++) {
		v += amp * vnoise(p);
		p = p * 2.03 + vec2(11.7, 5.3);
		amp *= 0.48;
	}
	return v;
}

void fragment() {
	// Gently step UV to match pixel-art resolution so mist blends cohesively!
	vec2 uv = floor(UV * vec2(pixel_steps, pixel_steps * 0.5625)) / vec2(pixel_steps, pixel_steps * 0.5625);
	float t = TIME * drift_speed;

	float n1 = fbm(vec2(uv.x * 3.4 - t * 1.4, uv.y * 2.2 + sin(t * 2.0) * 0.08));
	float n2 = fbm(vec2(uv.x * 5.8 - t * 2.3 + 4.1, uv.y * 3.0 - t * 0.4));
	float wisps = smoothstep(0.28, 0.84, n1 * 0.65 + n2 * 0.35);

	float v_mask = smoothstep(vertical_fade_top, vertical_fade_top + 0.32, uv.y)
		* (1.0 - smoothstep(vertical_fade_bottom - 0.14, vertical_fade_bottom + 0.12, uv.y));

	// Slight gentle bottom pooling near the horizon / grass tops
	float alpha = mist_color.a * (0.42 + 0.58 * wisps) * v_mask;
	COLOR = vec4(mist_color.rgb, alpha);
}
