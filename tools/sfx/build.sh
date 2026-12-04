#!/usr/bin/env bash
# 효과음을 다시 만든다. tools/sfx/defs/<사건>.json (plinkfx 소리 정의) → game/sfx/<사건>_0~3.ogg
#   bash tools/sfx/build.sh            전부
#   bash tools/sfx/build.sh hit jump   고른 것만
#   PREVIEW=미리듣기.wav bash tools/sfx/build.sh   사건 순서대로 이어 붙인 미리듣기도 만든다
# 순서: plinkfx 로 마른 소리 → post.py 로 울림·무게 → 음량 맞춰 OGG.
# 필요한 것: node(npx), ffmpeg, python3 + numpy. 음량은 events.tsv 의 목표 피크에 맞춘다(네 벌 중 가장 큰 것 기준, 벌끼리의 차이는 남긴다).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
out="$here/../../game/sfx"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
PLINK="npx --yes plinkfx@0.3.0"
mkdir -p "$out"
peak() { ffmpeg -nostdin -hide_banner -nostats -i "$1" -af volumedetect -f null - 2>&1 | sed -n 's/.*max_volume: \(.*\) dB/\1/p'; }
list=()
while IFS=$'\t' read -r ev target room _ <&3; do
  [[ -z "$ev" || "$ev" == \#* ]] && continue
  if (( $# )) && [[ ! " $* " == *" $ev "* ]]; then continue; fi
  max=-99
  for n in 0 1 2 3; do
    $PLINK render "$here/defs/$ev.json" --variant $n --rate 48000 -o "$tmp/dry_${ev}_$n.wav" >/dev/null
    python3 "$here/post.py" "$tmp/dry_${ev}_$n.wav" "$tmp/${ev}_$n.wav" "$room"
    p=$(peak "$tmp/${ev}_$n.wav"); max=$(awk -v a="$max" -v b="$p" 'BEGIN{print (b>a)?b:a}')
  done
  gain=$(awk -v t="$target" -v m="$max" 'BEGIN{printf "%.2f", t-m}')
  for n in 0 1 2 3; do
    enc() { ffmpeg -nostdin -hide_banner -loglevel error -y -i "$tmp/${ev}_$n.wav" -af "volume=${1}dB" -ac 1 -ar 48000 -c:a libvorbis -q:a 6 "$out/${ev}_$n.ogg"; }
    enc "$gain"
    # OGG 로 줄이면 피크가 조금 튈 수 있다. 목표를 넘으면 그만큼 내려 다시 굽는다.
    over=$(awk -v p="$(peak "$out/${ev}_$n.ogg")" -v t="$target" 'BEGIN{printf "%.2f", p-t}')
    if awk -v o="$over" 'BEGIN{exit !(o>0.2)}'; then enc "$(awk -v g="$gain" -v o="$over" 'BEGIN{printf "%.2f", g-o}')"; fi
    list+=("$out/${ev}_$n.ogg")
  done
  echo "$ev: 목표 ${target} dB, 보정 ${gain} dB"
done 3< "$here/events.tsv"
if [[ -n "${PREVIEW:-}" ]]; then
  : > "$tmp/list.txt"
  ffmpeg -hide_banner -loglevel error -y -f lavfi -i anullsrc=r=48000:cl=mono -t 0.5 "$tmp/gap.wav"
  for f in "${list[@]}"; do
    ffmpeg -hide_banner -loglevel error -y -i "$f" -ac 1 -ar 48000 "$tmp/p_$(basename "$f" .ogg).wav"
    printf "file '%s'\nfile '%s'\n" "$tmp/p_$(basename "$f" .ogg).wav" "$tmp/gap.wav" >> "$tmp/list.txt"
  done
  ffmpeg -hide_banner -loglevel error -y -f concat -safe 0 -i "$tmp/list.txt" "$PREVIEW"
  echo "미리듣기: $PREVIEW"
fi
