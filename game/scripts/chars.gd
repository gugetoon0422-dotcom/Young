class_name Chars
## 캐릭터 데이터. 인물은 스토리 스레드의 확정 내용(docs/story/characters.md)을 따른다.
##   name   화면에 보이는 이름,  full 정식 이름,  role 어울리는 자리(control 조종 / buff 버프 / auto 오토),  note 한 줄 소개
##   height 키(cm). 전투 그림의 도트 키는 Scale.dots(height). 디렉터 확정(docs/story/characters.md 의 키 표)
##   nation 소속 나라 키(game/art/ui/nations.json. 없으면 ""),  org 소속을 적은 한 줄,  weapon 무기 이름,  romance 연인 루트가 있는지 (도감 화면용)
##   ranged true 면 원거리: 기본 공격과 스킬의 타격이 화살로 나간다(제자리에서 쏘고, 강한 일격은 여러 적을 꿰뚫는다)
##   moves  그 캐릭터만 기술의 일부를 바꿔 쓴다 {기술 이름: {바꿀 항목}} (예: 찌르기 섬광 대신 참격 궤적). 타격 판정은 건드리지 않는다
##   join   그 스테이지를 막아야 합류한다(없으면 처음부터 함께한다). 스토리의 합류 시점(docs/story/characters.md)을 따른다.
##          "3장" "4장" "고백 후" 처럼 아직 게임에 없는 시점을 적어 두면 그때까지 합류하지 않는다.
##          아르시아는 합류 전까지 위기 때만 나타나는 손님(World 의 guest)이다
##   버프 원칙(디렉터): 조종형·오토형도 버프 효과를 갖지만 버프형보다 수치가 낮다
##   atk    공격력 배율,  tempo 동작 길이 배율(클수록 느리고 묵직함),  reach 공격 범위 배율
##   main/sub 이펙트 주색·보조색
##   buff   버프 출전 시 팀 전체에 주는 효과:
##          atk 공격력 / hp 최대 체력 / cd 스킬 대기 / gate 성문 내구도 / tag 교대 대기
##          regen 전투 중 아군 체력을 초마다 회복(최대 체력 대비) / save 쓰러질 일격을 한 번 버팀(1) / vuln 적이 받는 피해 증가
##   skills 장착한 스킬 2개(Anims.MOVES 의 이름), ult 오의.  face 는 컷인에 쓰는 일러스트의 얼굴 위치 [중심 x, 중심 y, 반지름]
## 기본 공격 동작은 지금 모두 같은 세트를 쓰고 위 배율로만 차이를 둔다. 스킬과 오의의 동작은 기존 것을 빌려 쓴 임시 조합이고,
## 이름만 스토리의 예시를 따랐다. 리아의 원거리 마법, 로제타의 발톱처럼 인물 고유의 동작은 아직 없다.

const LIST := {
	"adel": {"height": 162, "nation": "hartwal", "org": "하르트발 왕국 · 로웬가", "weapon": "세검", "romance": true, "name": "아델린", "full": "로웬 아델린", "role": "control", "note": "검술 명문 로웬가의 딸. 영주의 소꿉친구", "hp": 100.0, "speed": 600.0, "atk": 1.0, "tempo": 1.0, "reach": 1.0, "main": "ff2f6e", "sub": "8a4dff",
		"skills": ["pierce", "flurry"], "skill_names": ["오러 찌르기", "오러 연격"], "ult": "ult_flurry", "ult_name": "천화난무", "ult_sub": "千花亂舞", "face": [486, 214, 118],
		"buff": {"atk": 0.08}, "buff_text": "공격력 +8%",
		# 3타는 찌르기가 아니라 한 바퀴 도는 돌려베기다: 섬광 대신 앞-뒤-앞으로 큰 참격 궤적을 그린다
		"moves": {"g3": {"thrusts": [], "arcs": [{"t": 0.07, "a0": -150.0, "a1": 40.0, "r": 300.0, "flat": 0.35, "big": true},
			{"t": 0.16, "a0": 30.0, "a1": 220.0, "r": 300.0, "flat": 0.35, "big": true}, {"t": 0.25, "a0": 190.0, "a1": -20.0, "r": 330.0, "flat": 0.35, "big": true}]}}},
	"karin": {"height": 170, "nation": "hartwal", "org": "하르트발 왕국 · 스카르델 공작가", "weapon": "양손 장검", "romance": true, "name": "카린", "full": "카린 스카르델", "role": "control", "note": "하르트발 제1검. 스카르델 공작가의 여기사", "hp": 110.0, "speed": 570.0, "atk": 1.1, "tempo": 1.05, "reach": 1.0, "main": "ff3a4a", "sub": "eef2f8",
		"skills": ["pierce", "flurry"], "skill_names": ["돌격", "연격"], "ult": "ult_flurry", "ult_name": "천명일섬", "ult_sub": "天命一閃", "face": [512, 150, 132],
		"buff": {"tag": 0.15}, "buff_text": "교대 대기 -15%"},
	"elli": {"height": 160, "nation": "lumiere", "org": "루미에르 왕국 · 성광신전", "weapon": "성광 지팡이", "romance": true, "name": "엘리아나", "full": "엘리아나", "role": "buff", "note": "성광신전의 성녀", "join": "4장", "hp": 90.0, "speed": 510.0, "atk": 0.85, "tempo": 1.05, "reach": 1.2, "main": "ffe9a8", "sub": "7fd8ff",
		"skills": ["nova", "pillars"], "skill_names": ["성광의 원", "빛기둥"], "ult": "ult_bloom", "ult_name": "성광의 은총", "ult_sub": "聖光恩寵", "face": [507, 200, 120],
		"buff": {"regen": 0.012, "save": 1.0}, "buff_text": "아군 체력 서서히 회복 · 쓰러질 일격을 한 번 버팀"},
	"bella": {"height": 168, "nation": "lumiere", "org": "루미에르 왕가 · 나비 봉인", "weapon": "나비 단검", "romance": true, "name": "벨라", "full": "벨라", "role": "buff", "note": "왕가의 서출, 나비 봉인의 수장", "join": "3장", "hp": 95.0, "speed": 600.0, "atk": 0.95, "tempo": 0.9, "reach": 0.9, "main": "b06cff", "sub": "ff7ad0",
		"skills": ["pierce", "flurry"], "skill_names": ["나비 찌르기", "환영 난무"], "ult": "ult_flurry", "ult_name": "나비의 봉인", "ult_sub": "蝶封", "face": [550, 169, 118],
		"buff": {"vuln": 0.15}, "buff_text": "약점 간파: 적이 받는 피해 +15%"},
	"lia": {"height": 155, "nation": "lumiere", "org": "루미에르 왕국 · 대마탑", "weapon": "마법", "romance": true, "name": "리아", "full": "리아", "role": "control", "note": "대마탑의 천재 마법사", "join": "1-5", "hp": 80.0, "speed": 540.0, "atk": 1.05, "tempo": 1.0, "reach": 1.35, "main": "ffd95a", "sub": "8a6cff",
		"skills": ["pillars", "nova"], "skill_names": ["빛의 탄환", "떠오르는 마법진"], "ult": "ult_pillars", "ult_name": "빛의 방정식", "ult_sub": "光方程式", "face": [517, 169, 118],
		"buff": {"cd": 0.12}, "buff_text": "스킬 대기 -12%"},
	"arcia": {"height": 167, "nation": "", "org": "용족", "weapon": "부채", "romance": true, "name": "아르시아", "full": "아르시아", "role": "auto", "note": "원정대를 이끄는 용족", "join": "고백 후", "hp": 130.0, "speed": 555.0, "atk": 1.4, "tempo": 1.1, "reach": 1.25, "main": "ff5a4a", "sub": "ffc04a",
		"skills": ["nova", "pierce"], "skill_names": ["용의 부채", "화염 돌파"], "ult": "ult_rain", "ult_name": "용의 숨결", "ult_sub": "龍息", "face": [501, 200, 120],
		"buff": {"atk": 0.1}, "buff_text": "공격력 +10%"},
	"ersia": {"height": 172, "nation": "silvanen", "org": "실바넨 왕국 · 원정대 대표", "weapon": "정령목 장궁", "romance": true, "name": "에르시아", "full": "에르시아 실버리프", "role": "control", "note": "실바넨 최고의 궁수. 은빛 화살", "join": "1-5",
		"ranged": true, "hp": 85.0, "speed": 570.0, "atk": 1.0, "tempo": 1.0, "reach": 1.0, "main": "9fe8b0", "sub": "ffd766",
		"skills": ["flurry", "pillars"], "skill_names": ["연속 사격", "화살비"], "ult": "ult_rain", "ult_name": "천엽일시", "ult_sub": "千葉一矢", "face": [510, 205, 112],
		"buff": {"atk": 0.08}, "buff_text": "공격력 +8%"},
	"rosetta": {"height": 175, "nation": "kazarin", "org": "카자린 왕국 · 사브리아 용병 길드", "weapon": "발톱 건틀릿", "romance": true, "name": "로제타", "full": "로제타", "role": "auto", "note": "늑대 수인 용병", "join": "1-5", "hp": 125.0, "speed": 660.0, "atk": 1.15, "tempo": 0.85, "reach": 0.9, "main": "c8d0e0", "sub": "ffb040",
		"skills": ["pierce", "flurry"], "skill_names": ["늑대 돌진", "발톱 연타"], "ult": "ult_flurry", "ult_name": "달 사냥", "ult_sub": "月狩", "face": [504, 169, 118],
		"buff": {"tag": 0.18}, "buff_text": "교대 대기 -18%"},
}

const ROLE_NAMES := {"control": "조종형", "buff": "버프형", "auto": "오토형"}

## 기술 동작의 한 줄 설명 (도감 화면용. 지금은 동작을 빌려 쓰고 있어 인물이 달라도 같은 문구가 나온다)
const MOVE_DESC := {
	"pierce": "앞으로 크게 파고드는 찌르기",
	"flurry": "빠르게 이어지는 여러 번의 베기",
	"pillars": "앞쪽으로 차례로 솟는 빛기둥",
	"nova": "주변을 휩쓸어 띄우는 충격",
	"ult_flurry": "주변의 적을 수없이 베고 크게 가른다",
	"ult_pillars": "거대한 빛기둥이 앞으로 줄지어 솟는다",
	"ult_rain": "적들의 머리 위로 빛이 쏟아진다",
	"ult_bloom": "파동으로 적을 밀어내고 성문과 아군을 회복한다",
}

## 전투 명단: 조종 1~3 + 버프 0~1 + 오토 0~1. 버프와 오토는 "" 로 비워 둘 수 있다. (처음 시작할 때의 기본값)
const DEFAULT_ROSTER := {"party": ["adel", "karin"], "buff": "", "auto": ""}
const GUEST := "arcia"            # 위기 때 잠깐 나타나 돕는 손님
const GUEST_NAME := "후드의 인물"
const GUEST_FROM := "1-5"         # 손님은 이 스테이지부터 나타난다(1-1~1-4 는 균열을 모르는 일상이라 나오지 않는다)


## 그 귀족이 지금 함께하고 있는지
static func joined(key: String) -> bool:
	var need: String = LIST[key].get("join", "")
	return need == "" or Save.is_cleared(need)


## 명단에 든 귀족들의 키(빈 자리는 뺀다)
static func members(roster: Dictionary) -> Array:
	var out: Array = roster["party"].duplicate()
	for k in [roster["buff"], roster["auto"]]:
		if k != "":
			out.append(k)
	return out


## 지금 함께하는 귀족들의 키
static func keys() -> Array:
	return LIST.keys().filter(func(k: String) -> bool: return joined(k))


## 그 스테이지를 막으면 새로 합류하는 귀족들의 이름
static func joining_at(stage_id: String) -> Array:
	var out: Array = []
	for k in LIST.keys():
		if LIST[k].get("join", "") == stage_id:
			out.append(LIST[k]["name"])
	return out
