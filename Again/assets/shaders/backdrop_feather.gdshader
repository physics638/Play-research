shader_type canvas_item;

uniform float fade_l = 0.16;
uniform float fade_r = 0.16;
uniform float fade_t = 0.12;
uniform float fade_b = 0.12;
uniform float alpha_mul = 0.80;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float ml = smoothstep(0.0, max(0.001, fade_l), UV.x);
	float mr = smoothstep(0.0, max(0.001, fade_r), 1.0 - UV.x);
	float mt = smoothstep(0.0, max(0.001, fade_t), UV.y);
	float mb = smoothstep(0.0, max(0.001, fade_b), 1.0 - UV.y);
	float m = ml * mr * mt * mb;
	COLOR = vec4(tex.rgb * COLOR.rgb, tex.a * COLOR.a * m * alpha_mul);
}
