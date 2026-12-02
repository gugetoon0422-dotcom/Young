class_name GameInput
extends RefCounted
## 키 입력. 시연용 자동 입력(virtual)도 같은 통로로 들어온다.

const KEYS := {
	"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE], "attack": [KEY_J, KEY_Z], "skill": [KEY_K, KEY_X], "skill2": [KEY_L, KEY_C], "ult": [KEY_O, KEY_V], "dash": [KEY_SHIFT],
	"tag": [KEY_I, KEY_U], "slot1": [KEY_1], "slot2": [KEY_2], "slot3": [KEY_3],
}
var now := {}
var prev := {}
var virtual := {}
var use_keys := true   # 오토 캐릭터는 키보드를 읽지 않는다


func poll() -> void:
	prev = now.duplicate()
	for a in KEYS.keys():
		var d: bool = virtual.get(a, false)
		for k in KEYS[a]:
			if use_keys and Input.is_physical_key_pressed(k):
				d = true
		now[a] = d


func down(a: String) -> bool:
	return now.get(a, false)


func hit(a: String) -> bool:
	return now.get(a, false) and not prev.get(a, false)
