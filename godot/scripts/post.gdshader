shader_type canvas_item;
// Full-screen finish: soft vignette, chromatic split on big hits, a red edge when hurt.
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;   // keep the pixels sharp
uniform float aberration = 0.0;
uniform float hurt = 0.0;
uniform float vignette = 0.3;
uniform float dark = 0.0;          // Blackout Lantern: the room goes dark...
uniform vec2 dark_at = vec2(0.5);  // ...but for a ring of light round the chef (screen uv)
uniform float dark_r = 0.25;       // its radius, in screen heights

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
	if (dark > 0.0) {
		vec2 dd = (uv - dark_at) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
		c *= mix(1.0, mix(0.1, 1.0, smoothstep(dark_r, dark_r * 0.7, length(dd))), dark);
	}
	c = mix(c, vec3(1.0, 0.04, 0.16), hurt * smoothstep(0.25, 0.75, r) * 0.65);
	COLOR = vec4(c, 1.0);
}
