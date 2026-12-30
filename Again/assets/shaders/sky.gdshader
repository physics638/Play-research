shader_type canvas_item;
uniform vec3 sky_top = vec3(0.035, 0.055, 0.085);
uniform vec3 sky_mid = vec3(0.115, 0.165, 0.215);
uniform vec3 sky_bot = vec3(0.055, 0.095, 0.130);
uniform vec3 sun_col = vec3(1.000, 0.720, 0.380);
uniform vec2 sun_pos = vec2(0.66, 0.26);
uniform float sun_strength = 0.75;
uniform float eclipse_mode = 0.0;
uniform float wind_fx = 0.0;
uniform float star_fx = 0.25;
uniform float vignette = 0.52;

float noise_at(vec2 uv) {
	return fract(52.982 * fract(dot(uv, vec2(0.06711, 0.00583))));
}

void fragment() {
	vec2 p = UV;
	float a = TIME * (0.07 + wind_fx * 0.28);
	vec2 d = (p - sun_pos) * vec2(1.778, 1.0);
	float r = length(d);

	vec3 c = mix(sky_top, sky_mid, smoothstep(-0.05, 0.58, p.y));
	c = mix(c, sky_bot, smoothstep(0.56, 1.0, p.y));

	// Moody diagonal chiaroscuro light shafts
	float shaft = sin((p.x + 0.32 * p.y) * 34.0 + a + sin((p.x + 0.28 * p.y) * 15.0 + a) * 2.0);
	c += sun_col * 0.075 * sun_strength * smoothstep(0.32, 1.0, shaft) * (0.92 - p.y);

	// Subtle starlight / cavern dust shimmer
	if (star_fx > 0.01) {
		float star = smoothstep(0.9935, 1.0, noise_at(floor(p * vec2(340.0, 190.0))));
		float tw = 0.50 + 0.50 * sin(TIME * 2.6 + p.x * 91.0 + p.y * 57.0);
		c += vec3(0.95, 0.88, 1.0) * star * tw * star_fx * (1.0 - p.y * 0.85);
	}

	// Celestial light source: warm shrouded moon/torch OR dramatic Black Sun Eclipse!
	if (eclipse_mode > 0.5) {
		float corona = exp(-abs(r - 0.068) * 26.0) * 1.15 + exp(-r * 4.2) * 0.48;
		c += sun_col * corona * sun_strength;
		float disc = 1.0 - smoothstep(0.063, 0.067, r);
		c = mix(c, vec3(0.025, 0.018, 0.045), disc);
	} else {
		// Soft diffused volumetric atmospheric glow (zero hard-edged shader disc behind arches!)
		c = mix(c, sun_col, exp(-r * 3.6) * 0.50 * sun_strength);
		c += sun_col * 0.24 * sun_strength * exp(-r * 7.8);
		c += mix(sun_col, vec3(1.0, 0.96, 0.86), 0.50) * (exp(-r * r * 145.0) * 0.42 * sun_strength);
	}

	// Rich cinema vignette around screen edges for moody indie depth
	vec2 vc = p - vec2(0.5, 0.5);
	float vig = clamp(1.0 - dot(vc * vec2(1.18, 1.32), vc * vec2(1.18, 1.32)) * vignette, 0.28, 1.0);
	c *= vig;
	c += vec3((noise_at(FRAGCOORD.xy) - 0.5) * 0.024);
	COLOR = vec4(c, 1.0);
}
