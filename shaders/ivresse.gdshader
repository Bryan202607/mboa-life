shader_type canvas_item;

uniform float intensite : hint_range(0.0, 1.0) = 0.0;
uniform vec4 teinte : source_color = vec4(0.94, 0.28, 0.44, 1.0);

void fragment() {
	vec2 centrage = UV - vec2(0.5);
	float vignette = smoothstep(0.15, 0.75, length(centrage));
	float pulse = 0.5 + 0.5 * sin(TIME * 5.0);
	float alpha = intensite * (vignette * 0.35 + pulse * 0.04);
	COLOR = vec4(teinte.rgb, alpha);
}
