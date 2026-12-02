class_name Chars
## 캐릭터 데이터. 이름·성격은 스토리 스레드에서 확정되기 전의 임시 값이다.
##   atk    공격력 배율,  tempo 동작 길이 배율(클수록 느리고 묵직함),  reach 공격 범위 배율
##   main/sub 이펙트 주색·보조색
##   buff   버프 출전 시 팀 전체에 주는 효과:  atk 공격력 / hp 최대 체력 / cd 스킬 대기 / gate 성문 내구도 / tag 교대 대기
##   skills 장착한 스킬 2개(Anims.MOVES 의 이름), ult 오의.  face 는 컷인에 쓰는 일러스트의 얼굴 위치 [중심 x, 중심 y, 반지름]
## 기본 공격 동작은 지금 모두 같은 세트를 쓰고 위 배율로만 차이를 둔다. 스킬과 오의는 캐릭터마다 조합이 다르다.

const LIST := {
	"adel": {"name": "아델하이트", "hp": 100.0, "speed": 200.0, "atk": 1.0, "tempo": 1.0, "reach": 1.0, "main": "ff2f6e", "sub": "8a4dff",
		"skills": ["pierce", "flurry"], "skill_names": ["로즈 피어스", "장미 난무"], "ult": "ult_flurry", "ult_name": "천화난무", "ult_sub": "千花亂舞", "face": [486, 214, 118],
		"buff": {"atk": 0.12}, "buff_text": "공격력 +12%"},
	"isol": {"name": "이졸데", "hp": 140.0, "speed": 165.0, "atk": 1.7, "tempo": 1.35, "reach": 1.3, "main": "2fd0b8", "sub": "3a6cff",
		"skills": ["pillars", "nova"], "skill_names": ["지평 가르기", "벽옥 선풍"], "ult": "ult_pillars", "ult_name": "벽옥낙뢰", "ult_sub": "碧玉落雷", "face": [486, 212, 118],
		"buff": {"hp": 0.2}, "buff_text": "최대 체력 +20%"},
	"sera": {"name": "세라피나", "hp": 85.0, "speed": 185.0, "atk": 0.9, "tempo": 0.95, "reach": 1.15, "main": "b07cff", "sub": "ffd95a",
		"skills": ["nova", "pillars"], "skill_names": ["성좌의 원", "별기둥"], "ult": "ult_rain", "ult_name": "유성우", "ult_sub": "流星雨", "face": [486, 186, 118],
		"buff": {"cd": 0.2}, "buff_text": "스킬 대기 -20%"},
	"brun": {"name": "브루넬라", "hp": 120.0, "speed": 180.0, "atk": 1.25, "tempo": 1.15, "reach": 1.25, "main": "ffb040", "sub": "7ad06a",
		"skills": ["pillars", "pierce"], "skill_names": ["대지의 가시", "돌파"], "ult": "ult_bloom", "ult_name": "풍요의 대지", "ult_sub": "豊穣大地", "face": [482, 222, 118],
		"buff": {"gate": 0.25}, "buff_text": "성문 내구도 +25%"},
	"karin": {"name": "카린", "hp": 110.0, "speed": 190.0, "atk": 1.1, "tempo": 1.05, "reach": 1.0, "main": "5aa8ff", "sub": "e8f4ff",
		"skills": ["pierce", "flurry"], "skill_names": ["돌격", "연격"], "ult": "ult_flurry", "ult_name": "섬광 난무", "ult_sub": "閃光亂舞", "face": [512, 150, 132],
		"buff": {"tag": 0.25}, "buff_text": "교대 대기 -25%"},
}

## 전투 명단 5명: 조종 3 + 버프 1 + 오토 1. (편성 화면이 생기기 전의 기본값)
const DEFAULT_ROSTER := {"party": ["adel", "isol", "sera"], "buff": "brun", "auto": "karin"}
