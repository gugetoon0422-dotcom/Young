shader_type canvas_item;
// 전투 화면을 흐리게 한다(카드 고르기 동안). amount 0 이면 그대로.
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	if (amount <= 0.001) {
		COLOR = texture(TEXTURE, UV);
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE * amount * 5.0;
		vec4 sum = vec4(0.0);
		float total = 0.0;
		for (int x = -4; x <= 4; x++) {
			for (int y = -4; y <= 4; y++) {
				float w = 1.0 / (1.0 + float(x * x + y * y) * 0.35);
				sum += texture(TEXTURE, UV + vec2(float(x), float(y)) * px) * w;
				total += w;
			}
		}
		COLOR = sum / total;
	}
}
