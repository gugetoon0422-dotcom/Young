class_name Music
## 배경음악. 게임은 매 프레임 "지금 어느 자리인지"(곡 이름)만 알리고, 곡 파일은 game/music/<이름>.ogg 가 정한다.
##   Music.tick(delta, "battle")  →  res://music/battle.ogg 로 부드럽게 넘어간다. 같은 곡이면 그대로 이어서 튼다.
##   "" 는 음악 없음. 파일이 없는 이름도 조용히 넘어간다.
## 곡은 끝맺음이 있어서, 끝나면 잠깐 쉬었다가 처음부터 다시 튼다.
## 곡 배치표는 docs/SFX.md 의 "배경음악" 절 (효과음 스레드 담당). 음량은 설정의 "배경음악"(Opt)을 따른다.

const BUS := "Music"
const FADE := 0.8        # 곡이 바뀔 때 줄어드는/커지는 시간(초)
const REST := 1.5        # 곡이 끝나고 다시 시작하기까지 쉬는 시간(초)
const BASE_DB := -6.0    # 설정이 "보통"일 때의 크기: 효과음보다 작게
const DUCK := 0.3        # 승리·패배 종소리가 날 때 줄이는 비율

static var player: AudioStreamPlayer
static var now := ""     # 지금 틀고 있는 곡
static var level := 0.0  # 0~1, 페이드
static var duck := 1.0
static var rest_t := 0.0
static var streams := {}
static var log := false   # 검증용(--musiclog): 곡이 바뀔 때마다 적는다


static func setup(parent: Node) -> void:
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		var bi := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, BUS)
		AudioServer.set_bus_send(bi, "Master")
	player = AudioStreamPlayer.new()
	player.bus = BUS
	parent.add_child(player)


static func _stream(name: String) -> AudioStream:
	if not streams.has(name):
		var path := "res://music/%s.ogg" % name
		streams[name] = load(path) if ResourceLoader.exists(path) else null
	return streams[name]


## want = 지금 틀어야 할 곡 이름, quiet = 종소리 등이 나는 동안 잠깐 줄인다
static func tick(delta: float, want: String, quiet := false) -> void:
	if player == null:
		return
	if want != "" and _stream(want) == null:
		want = ""
	var master: float = float(Opt.value("music")) if Opt.has("music") else 0.7
	if master <= 0.0:
		want = ""
	if want != now:  # 지금 곡을 줄이고, 다 줄면 새 곡으로 바꾼다
		level = maxf(0.0, level - delta / FADE)
		if level <= 0.0 or not player.playing:
			now = want
			if log:
				print("MUSIC ", now if now != "" else "(없음)")
			level = 0.0
			rest_t = 0.0
			player.stop()
			if now != "":
				player.stream = _stream(now)
				player.play()
	else:
		level = minf(1.0, level + delta / FADE)
		if now != "" and not player.playing:  # 곡이 끝났다: 잠깐 쉬고 처음부터
			rest_t += delta
			if rest_t >= REST:
				rest_t = 0.0
				player.play()
	duck = move_toward(duck, DUCK if quiet else 1.0, delta / 0.5)
	player.volume_db = BASE_DB + linear_to_db(clampf(level * duck * master / 0.7, 0.001, 1.5))
