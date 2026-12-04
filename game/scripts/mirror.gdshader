shader_type canvas_item;
// 교류 화면의 거울 속 초상화: 거울 면 모양으로 자르고, 떠오를 때 동심원 물결로 일렁인다 (docs/MIRROR_ROOM.md)
uniform sampler2D portrait : filter_linear;
uniform sampler2D mask : filter_linear;
uniform sampler2D glass : filter_linear;
uniform float amount = 0.0;   // 진하기 0~0.88
uniform float ripple = 0.0;   // 물결 세기 1 → 0
uniform float rise = 0.0;     // 아래에서 올라오는 거리(px)
uniform vec2 size = vec2(580.0, 880.0);
uniform vec4 glass_rect = vec4(50.0, 60.0, 482.0, 784.0);  // 틀 안에서의 거울 면 자리
uniform float glass_mix = 0.18; // 거울 면 그림을 겹치는 정도(영상 위에서는 0)
uniform float aspect = 0.6667;  // 초상화의 가로/세로

void fragment() {
	vec2 px = UV * size;
	vec2 c = glass_rect.xy + glass_rect.zw * vec2(0.5, 0.45);
	float d = distance(px, c);
	vec2 dir = d > 0.001 ? (px - c) / d : vec2(0.0);
	vec2 p = px + dir * sin(d / 18.0 - ripple * 9.0) * 7.0 * ripple;
	float pw = glass_rect.w * aspect;
	vec2 uv = (p - vec2(glass_rect.x + (glass_rect.z - pw) * 0.5, glass_rect.y + rise)) / vec2(pw, glass_rect.w);
	vec4 col = texture(portrait, clamp(uv, vec2(0.0), vec2(1.0)));
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	vec4 g = texture(glass, UV);
	col.rgb = mix(col.rgb, g.rgb, glass_mix);
	vec2 e = (px - (glass_rect.xy + glass_rect.zw * 0.5)) / (glass_rect.zw * 0.5);
	float edge = 1.0 - smoothstep(0.80, 1.08, length(e));
	float m = texture(mask, UV).r;
	COLOR = vec4(col.rgb * mix(0.55, 1.0, edge), amount * m * inside * mix(0.3, 1.0, edge));
}
