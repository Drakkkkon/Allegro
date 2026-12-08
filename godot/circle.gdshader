shader_type canvas_item;
uniform vec4 ring : source_color = vec4(0.91, 0.75, 0.45, 1.0);
uniform float w = 0.05;
void fragment() {
	float d = length(UV - vec2(0.5));
	vec4 t = texture(TEXTURE, UV);
	COLOR = mix(ring, t, smoothstep(0.5 - w, 0.5 - w - 0.02, d));
	COLOR.a *= smoothstep(0.5, 0.485, d);
}
