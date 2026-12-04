class_name Sfx
## 효과음. 게임 코드는 "무슨 일이 일어났는지"(사건 이름)만 알리고, 어떤 소리를 낼지는 game/sfx/ 의 파일이 정한다.
##   Sfx.play("hit")  →  res://sfx/hit.ogg (또는 .wav). 같은 이름에 _0 ~ _3 이 있으면 돌아가며 골라 같은 소리가 되풀이되지 않게 한다.
##   파일이 없는 사건은 조용히 넘어간다. 그래서 소리는 하나씩 채워 넣으면 된다.
## 사건 이름 목록과 소리 넣는 법은 docs/SFX.md (효과음 스레드 담당). 음량은 설정의 "효과음"(Opt)을 따른다.

const VOICES := 12               # 동시에 낼 수 있는 소리 수
const COOLDOWN := 0.03           # 같은 사건이 이 시간 안에 또 오면 건너뛴다(한 프레임에 수십 번 겹치는 것을 막는다)
const SAME_MAX := 3              # 같은 사건이 동시에 날 수 있는 수. 넘으면 가장 오래된 것을 끊고 새로 낸다
const BUS := "Sfx"               # 효과음 전용 통로: 겹쳐서 넘치지 않게 리미터(천장 -1 dB)를 건다

static var players: Array = []
static var next := 0
static var streams := {}        # 사건 이름 → 소리들(없으면 빈 배열)
static var last_take := {}
static var last_time := {}
static var playing := {}        # 재생기 → [사건 이름, 시작한 시각]


## 게임이 시작될 때 한 번 부른다
static func setup(parent: Node) -> void:
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		var bi := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, BUS)
		AudioServer.set_bus_send(bi, "Master")
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.0
		lim.pre_gain_db = 0.0
		AudioServer.add_bus_effect(bi, lim)
	players = []
	for i in range(VOICES):
		var p := AudioStreamPlayer.new()
		p.bus = BUS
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
	# 낼 자리 고르기: 같은 사건이 이미 SAME_MAX 개 나고 있으면 그중 가장 오래된 것, 아니면 쉬는 자리, 그것도 없으면 가장 오래된 자리
	var p: AudioStreamPlayer = null
	var same: Array = []
	var oldest: AudioStreamPlayer = null
	for q in players:
		if not q.playing:
			if p == null:
				p = q
			continue
		var info: Array = playing.get(q, ["", 0.0])
		if info[0] == name:
			same.append(q)
		if oldest == null or info[1] < playing.get(oldest, ["", 0.0])[1]:
			oldest = q
	if same.size() >= SAME_MAX:
		p = same[0]
		for q in same:
			if playing[q][1] < playing[p][1]:
				p = q
	elif p == null:
		p = oldest
	playing[p] = [name, now]
	p.stream = list[take]
	p.volume_db = linear_to_db(clampf(volume * master, 0.001, 1.0))
	p.pitch_scale = pitch
	p.play()
