class_name Chars
## 캐릭터 데이터. 이름·성격은 스토리 스레드에서 확정되기 전의 임시 값이다.
##   atk    공격력 배율,  tempo 동작 길이 배율(클수록 느리고 묵직함),  reach 공격 범위 배율
##   main/sub 이펙트 주색·보조색
##   buff   버프 출전 시 팀 전체에 주는 효과:  atk 공격력 / hp 최대 체력 / cd 스킬 대기 / gate 성문 내구도 / tag 교대 대기
## 동작은 지금 모두 같은 기본 세트(Anims.MOVES)를 쓰고, 위 배율로만 차이를 둔다.

const LIST := {
	"adel": {"name": "아델하이트", "hp": 100.0, "speed": 200.0, "atk": 1.0, "tempo": 1.0, "reach": 1.0, "main": "ff2f6e", "sub": "8a4dff",
		"buff": {"atk": 0.12}, "buff_text": "공격력 +12%"},
	"isol": {"name": "이졸데", "hp": 140.0, "speed": 165.0, "atk": 1.7, "tempo": 1.35, "reach": 1.3, "main": "2fd0b8", "sub": "3a6cff",
		"buff": {"hp": 0.2}, "buff_text": "최대 체력 +20%"},
	"sera": {"name": "세라피나", "hp": 85.0, "speed": 185.0, "atk": 0.9, "tempo": 0.95, "reach": 1.15, "main": "b07cff", "sub": "ffd95a",
		"buff": {"cd": 0.2}, "buff_text": "스킬 대기 -20%"},
	"brun": {"name": "브루넬라", "hp": 120.0, "speed": 180.0, "atk": 1.25, "tempo": 1.15, "reach": 1.25, "main": "ffb040", "sub": "7ad06a",
		"buff": {"gate": 0.25}, "buff_text": "성문 내구도 +25%"},
	"karin": {"name": "카린", "hp": 110.0, "speed": 190.0, "atk": 1.1, "tempo": 1.05, "reach": 1.0, "main": "5aa8ff", "sub": "e8f4ff",
		"buff": {"tag": 0.25}, "buff_text": "교대 대기 -25%"},
}

## 전투 명단 5명: 조종 3 + 버프 1 + 오토 1. (편성 화면이 생기기 전의 기본값)
const DEFAULT_ROSTER := {"party": ["adel", "isol", "sera"], "buff": "brun", "auto": "karin"}
