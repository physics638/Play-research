shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
void fragment() {
	vec2 p = UV;
	float u = p.y;
	float a = TIME * 1.15;
	float swell = sin(p.x * 21.0 + a + sin(p.x * 48.4 + a)) * 0.008 + sin(p.x * 94.0 - a * 1.6) * 0.004;
	float dep = p.y - swell - 0.019;
	vec2 offset = vec2(sin(dep * 62.0 - a * 1.7) * 0.007 + sin(dep * 109.0 + a) * 0.005, sin(p.x * 46.0 + dep * 31.0 + a) * 0.006);
	vec2 sampleuv = SCREEN_UV + offset * (0.4 + u) - vec2(0.0, dep * 0.36);
	vec3 refl = texture(scene, sampleuv).rgb;
	vec3 tint = mix(vec3(0.095, 0.441, 0.452), vec3(0.015, 0.099, 0.155), u);
	vec3 outcolor = mix(tint, refl, clamp(0.58 - u * 0.44, 0.0, 1.0));
	float gleam = sin(327.0 * p.x + sin(dep * 43.0 + a) * 9.0 + a + sin(p.x * 121.0 + a * 1.4) * 4.0 + sin(u * 121.0 - a) * 2.0);
	float banda = sin(u * 99.0 + p.x * 9.0 + a * 2.0 + sin(p.x * 32.0 + a));
	outcolor += vec3(0.34, 0.57, 0.47) * smoothstep(0.82, 0.99, gleam) * smoothstep(0.88, 0.996, banda) * (0.98 - u);
	outcolor += vec3(0.44, 0.80, 0.69) * smoothstep(0.029, 0.0, abs(dep));
	COLOR = vec4(outcolor, smoothstep(-0.009, 0.006, dep));
}
