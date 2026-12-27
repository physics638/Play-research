shader_type canvas_item;
// AGAIN v17.0 — Real-Time Chiaroscuro Post-Processing & Dynamic Local Light Pools
// Crushes distant unlit cavern corners to velvet shadow while carving crisp warm lantern/brazier
// pools and cold moonlight shafts around playable ledges, props, and characters.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 lights[8];       // xy = UV (0..1), z = radius (in aspect-corrected height units), w = intensity
uniform vec4 light_cols[8];   // rgb = tint color, a = active (>0.5)
uniform float ambient_floor = 0.82;
uniform float contrast_pow = 1.06;
uniform float grain_amt = 0.018;
uniform float vig_strength = 0.42;
uniform float tint_mul = 0.16;
uniform float desat = 0.0;
uniform vec3 grade_tint = vec3(1.0, 1.0, 1.0);
uniform float exposure_mul = 1.0;

float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec4 src = texture(screen_tex, uv);
	vec3 col = src.rgb;

	// Balanced filmic S-curve: preserves rich velvet shadows WITHOUT crushing stone masonry & husks to #000!
	vec3 contrasted = pow(max(col, vec3(0.0)), vec3(contrast_pow));
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	float rim_keep = smoothstep(0.08, 0.44, lum);
	col = mix(contrasted * 0.96, col * 1.12, rim_keep);

	// Dynamic aspect-corrected local light pools (player rim, lantern, braziers, moon shafts, pendulum, bells)
	float light_sum = ambient_floor;
	vec3 light_tint = vec3(0.0);
	vec2 aspect = vec2(1600.0 / 900.0, 1.0);
	for (int i = 0; i < 8; i++) {
		if (light_cols[i].a < 0.5) {
			continue;
		}
		float d = length((uv - lights[i].xy) * aspect);
		float r = max(0.06, lights[i].z);
		float fall = exp(-(d * d) / (r * r * 0.62));
		float w = fall * lights[i].w;
		light_sum += w;
		light_tint += light_cols[i].rgb * w;
	}

	// Carve dramatic warm amber & cold moonlight pools out of readable slate shadows!
	vec3 lit = col * clamp(light_sum, 0.58, 1.62);
	lit += light_tint * tint_mul * (0.20 + lum * 0.85);
	float l2 = dot(lit, vec3(0.299, 0.587, 0.114));
	lit = mix(lit, vec3(l2), desat) * grade_tint * exposure_mul;

	// Subtle cinema edge vignette
	vec2 vc = uv - vec2(0.5, 0.5);
	float vig = clamp(1.0 - dot(vc * vec2(1.08, 1.20), vc * vec2(1.08, 1.20)) * vig_strength, 0.44, 1.0);
	lit *= vig;

	// Subtle moving 35mm analog film grain
	float g = (hash12(FRAGCOORD.xy + vec2(fract(TIME * 7.3) * 191.0, fract(TIME * 5.1) * 137.0)) - 0.5) * grain_amt;
	lit += vec3(g);

	COLOR = vec4(clamp(lit, vec3(0.0), vec3(1.0)), 1.0);
}
