shader_type canvas_item;
// Full-screen finish: soft vignette, chromatic split on big hits, a red edge when hurt.
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;   // keep the pixels sharp
uniform float aberration = 0.0;
uniform float hurt = 0.0;
uniform float vignette = 0.3;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	float a = aberration * 0.008;
	vec3 c;
	c.r = texture(screen_tex, uv + d * a).r;
	c.g = texture(screen_tex, uv).g;
	c.b = texture(screen_tex, uv - d * a).b;
	float r = length(d * vec2(1.0, 0.85));
	c *= mix(1.0, smoothstep(0.95, 0.3, r), vignette);
	c = mix(c, vec3(1.0, 0.04, 0.16), hurt * smoothstep(0.25, 0.75, r) * 0.65);
	COLOR = vec4(c, 1.0);
}
