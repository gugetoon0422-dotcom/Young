class_name Chars
## 캐릭터 데이터. 인물은 스토리 스레드의 확정 내용(docs/story/characters.md)을 따른다.
##   name   화면에 보이는 이름,  full 정식 이름,  role 어울리는 자리(control 조종 / buff 버프 / auto 오토),  note 한 줄 소개
##   temp   true 면 아직 스토리에서 정해지지 않은 임시 인물(프로토타입의 이름을 그대로 쓴다)
##   atk    공격력 배율,  tempo 동작 길이 배율(클수록 느리고 묵직함),  reach 공격 범위 배율
##   main/sub 이펙트 주색·보조색
##   buff   버프 출전 시 팀 전체에 주는 효과:
##          atk 공격력 / hp 최대 체력 / cd 스킬 대기 / gate 성문 내구도 / tag 교대 대기
##          regen 전투 중 아군 체력을 초마다 회복(최대 체력 대비) / save 쓰러질 일격을 한 번 버팀(1) / vuln 적이 받는 피해 증가
##   skills 장착한 스킬 2개(Anims.MOVES 의 이름), ult 오의.  face 는 컷인에 쓰는 일러스트의 얼굴 위치 [중심 x, 중심 y, 반지름]
## 기본 공격 동작은 지금 모두 같은 세트를 쓰고 위 배율로만 차이를 둔다. 스킬과 오의의 동작은 기존 것을 빌려 쓴 임시 조합이고,
## 이름만 스토리의 예시를 따랐다. 리아의 원거리 마법, 로제타의 발톱처럼 인물 고유의 동작은 아직 없다.

const LIST := {
	"adel": {"name": "아델린", "full": "로웬 아델린", "role": "control", "note": "검술 명문 로웬가의 딸. 영주의 소꿉친구", "hp": 100.0, "speed": 600.0, "atk": 1.0, "tempo": 1.0, "reach": 1.0, "main": "ff2f6e", "sub": "8a4dff",
		"skills": ["pierce", "flurry"], "skill_names": ["오러 찌르기", "오러 연격"], "ult": "ult_flurry", "ult_name": "천화난무", "ult_sub": "千花亂舞", "face": [486, 214, 118],
		"buff": {"atk": 0.12}, "buff_text": "공격력 +12%"},
	"isol": {"name": "이졸데", "full": "이졸데", "role": "control", "note": "(임시 인물)", "temp": true, "hp": 140.0, "speed": 495.0, "atk": 1.7, "tempo": 1.35, "reach": 1.3, "main": "2fd0b8", "sub": "3a6cff",
		"skills": ["pillars", "nova"], "skill_names": ["지평 가르기", "벽옥 선풍"], "ult": "ult_pillars", "ult_name": "벽옥낙뢰", "ult_sub": "碧玉落雷", "face": [486, 212, 118],
		"buff": {"hp": 0.2}, "buff_text": "최대 체력 +20%"},
	"sera": {"name": "세라피나", "full": "세라피나", "role": "control", "note": "(임시 인물)", "temp": true, "hp": 85.0, "speed": 555.0, "atk": 0.9, "tempo": 0.95, "reach": 1.15, "main": "b07cff", "sub": "ffd95a",
		"skills": ["nova", "pillars"], "skill_names": ["성좌의 원", "별기둥"], "ult": "ult_rain", "ult_name": "유성우", "ult_sub": "流星雨", "face": [486, 186, 118],
		"buff": {"cd": 0.2}, "buff_text": "스킬 대기 -20%"},
	"brun": {"name": "브루넬라", "full": "브루넬라", "role": "buff", "note": "(임시 인물)", "temp": true, "hp": 120.0, "speed": 540.0, "atk": 1.25, "tempo": 1.15, "reach": 1.25, "main": "ffb040", "sub": "7ad06a",
		"skills": ["pillars", "pierce"], "skill_names": ["대지의 가시", "돌파"], "ult": "ult_bloom", "ult_name": "풍요의 대지", "ult_sub": "豊穣大地", "face": [482, 222, 118],
		"buff": {"gate": 0.25}, "buff_text": "성문 내구도 +25%"},
	"karin": {"name": "카린", "full": "카린", "role": "control", "note": "스카르델 공작가의 여기사", "hp": 110.0, "speed": 570.0, "atk": 1.1, "tempo": 1.05, "reach": 1.0, "main": "5aa8ff", "sub": "e8f4ff",
		"skills": ["pierce", "flurry"], "skill_names": ["돌격", "연격"], "ult": "ult_flurry", "ult_name": "섬광 난무", "ult_sub": "閃光亂舞", "face": [512, 150, 132],
		"buff": {"tag": 0.25}, "buff_text": "교대 대기 -25%"},
	"elli": {"name": "엘리아나", "full": "엘리아나", "role": "buff", "note": "성광신전의 성녀", "hp": 90.0, "speed": 510.0, "atk": 0.85, "tempo": 1.05, "reach": 1.2, "main": "ffe9a8", "sub": "7fd8ff",
		"skills": ["nova", "pillars"], "skill_names": ["성광의 원", "빛기둥"], "ult": "ult_bloom", "ult_name": "성광의 은총", "ult_sub": "聖光恩寵", "face": [507, 200, 120],
		"buff": {"regen": 0.012, "save": 1.0}, "buff_text": "아군 체력 서서히 회복 · 쓰러질 일격을 한 번 버팀"},
	"bella": {"name": "벨라", "full": "벨라", "role": "buff", "note": "왕가의 서출, 나비 봉인의 수장", "hp": 95.0, "speed": 600.0, "atk": 0.95, "tempo": 0.9, "reach": 0.9, "main": "b06cff", "sub": "ff7ad0",
		"skills": ["pierce", "flurry"], "skill_names": ["나비 찌르기", "환영 난무"], "ult": "ult_flurry", "ult_name": "나비의 봉인", "ult_sub": "蝶封", "face": [550, 169, 118],
		"buff": {"vuln": 0.15}, "buff_text": "약점 간파: 적이 받는 피해 +15%"},
	"lia": {"name": "리아", "full": "리아", "role": "control", "note": "대마탑의 천재 마법사", "hp": 80.0, "speed": 540.0, "atk": 1.05, "tempo": 1.0, "reach": 1.35, "main": "ffd95a", "sub": "8a6cff",
		"skills": ["pillars", "nova"], "skill_names": ["빛의 탄환", "떠오르는 마법진"], "ult": "ult_pillars", "ult_name": "빛의 방정식", "ult_sub": "光方程式", "face": [517, 169, 118],
		"buff": {"cd": 0.2}, "buff_text": "스킬 대기 -20%"},
	"arcia": {"name": "아르시아", "full": "아르시아", "role": "auto", "note": "원정대를 이끄는 용족", "hp": 130.0, "speed": 555.0, "atk": 1.4, "tempo": 1.1, "reach": 1.25, "main": "ff5a4a", "sub": "ffc04a",
		"skills": ["nova", "pierce"], "skill_names": ["용의 부채", "화염 돌파"], "ult": "ult_rain", "ult_name": "용의 숨결", "ult_sub": "龍息", "face": [501, 200, 120],
		"buff": {"atk": 0.15}, "buff_text": "공격력 +15%"},
	"rosetta": {"name": "로제타", "full": "로제타", "role": "auto", "note": "늑대 수인 용병", "hp": 125.0, "speed": 660.0, "atk": 1.15, "tempo": 0.85, "reach": 0.9, "main": "c8d0e0", "sub": "ffb040",
		"skills": ["pierce", "flurry"], "skill_names": ["늑대 돌진", "발톱 연타"], "ult": "ult_flurry", "ult_name": "달 사냥", "ult_sub": "月狩", "face": [504, 169, 118],
		"buff": {"tag": 0.3}, "buff_text": "교대 대기 -30%"},
}

const ROLE_NAMES := {"control": "조종형", "buff": "버프형", "auto": "오토형"}

## 전투 명단 5명: 조종 3 + 버프 1 + 오토 1. (편성 화면이 생기기 전의 기본값)
const DEFAULT_ROSTER := {"party": ["adel", "karin", "lia"], "buff": "elli", "auto": "rosetta"}
