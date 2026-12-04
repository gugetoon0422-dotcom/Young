class_name Scale
## 크기 기준. 전투 화면의 모든 크기(인물, 적, 발판)를 여기 수치에 맞춘다. 설명은 docs/SCALE_GUIDE.md
## 단위는 1920×1080 화면의 도트.
## UNIT · TIER · MAX_TIER 와 world.gd 의 GROUND_Y 는 고정 규칙이다(docs/MAP_RULES.md). 디렉터의 결정 없이 바꾸지 않는다.

const UNIT := 60.0           # 1칸. 맵을 그릴 때 쓰는 눈금
const TIER := 180.0          # 발판 한 단의 높이(3칸). 제자리 점프(약 240)로 여유 있게 오른다
const MAX_TIER := 3          # 발판은 3단(540)까지. 그 위는 HUD 에 가린다
const PLAT_THICK := 24.0     # 발판 두께
const PLAT_MIN_W := 240.0    # 발판 최소 너비(4칸)
const CM_REF := 170.0        # 기준 인물(카린)의 키
const DOT_REF := 236.0       # 그 키의 도트 수


## 키(cm)를 전투 그림의 도트 키로
static func dots(cm: float) -> int:
	return int(round(cm * DOT_REF / CM_REF))


## 발판 n단의 높이(지면에서 위로)
static func tier(n: int) -> float:
	return TIER * float(n)
