shader_type canvas_item;

uniform float sheen_progress : hint_range(-0.5, 1.5) = -0.5;
uniform float sheen_width : hint_range(0.02, 0.5) = 0.16;
uniform float sheen_intensity : hint_range(0.0, 2.0) = 0.65;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float diag = (UV.x * 0.72 + UV.y * 0.28);
	float dist = abs(diag - sheen_progress);
	float band = smoothstep(sheen_width, 0.0, dist);
	vec3 lit = tex.rgb + vec3(1.0, 0.98, 0.92) * band * sheen_intensity * tex.a;
	COLOR = vec4(lit, tex.a) * COLOR;
}
