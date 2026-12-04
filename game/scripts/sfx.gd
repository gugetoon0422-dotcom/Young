class_name Sfx
## 효과음. 게임 코드는 "무슨 일이 일어났는지"(사건 이름)만 알리고, 어떤 소리를 낼지는 game/sfx/ 의 파일이 정한다.
##   Sfx.play("hit")  →  res://sfx/hit.ogg (또는 .wav). 같은 이름에 _0 ~ _3 이 있으면 돌아가며 골라 같은 소리가 되풀이되지 않게 한다.
##   파일이 없는 사건은 조용히 넘어간다. 그래서 소리는 하나씩 채워 넣으면 된다.
## 사건 이름 목록과 소리 넣는 법은 docs/SFX.md (효과음 스레드 담당). 음량은 설정의 "효과음"(Opt)을 따른다.

const VOICES := 12               # 동시에 낼 수 있는 소리 수
const COOLDOWN := 0.03           # 같은 사건이 이 시간 안에 또 오면 건너뛴다(한 프레임에 수십 번 겹치는 것을 막는다)

static var players: Array = []
static var next := 0
static var streams := {}        # 사건 이름 → 소리들(없으면 빈 배열)
static var last_take := {}
static var last_time := {}


## 게임이 시작될 때 한 번 부른다
static func setup(parent: Node) -> void:
	for i in range(VOICES):
		var p := AudioStreamPlayer.new()
		parent.add_child(p)
		players.append(p)


static func _load(name: String) -> Array:
	if not streams.has(name):
		var found: Array = []
		for base in [name, name + "_0", name + "_1", name + "_2", name + "_3"]:
			for ext in ["ogg", "wav"]:
				var path := "res://sfx/%s.%s" % [base, ext]
				if ResourceLoader.exists(path):
					found.append(load(path))
					break
		streams[name] = found
	return streams[name]


## 사건 하나를 알린다. volume 0~1, pitch 는 빠르기(1 = 그대로)
static func play(name: String, volume := 1.0, pitch := 1.0) -> void:
	if players.is_empty():
		return
	var list := _load(name)
	if list.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last_time.get(name, -1.0)) < COOLDOWN:
		return
	last_time[name] = now
	var take := randi() % list.size()
	if list.size() > 1 and take == int(last_take.get(name, -1)):
		take = (take + 1) % list.size()
	last_take[name] = take
	var master: float = float(Opt.value("sfx")) if Opt.has("sfx") else 1.0
	if master <= 0.0:
		return
	var p: AudioStreamPlayer = players[next]
	next = (next + 1) % players.size()
	p.stream = list[take]
	p.volume_db = linear_to_db(clampf(volume * master, 0.001, 1.0))
	p.pitch_scale = pitch
	p.play()
